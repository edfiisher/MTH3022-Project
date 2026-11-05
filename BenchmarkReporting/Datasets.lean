import BenchmarkReporting.Metadata

namespace BenchmarkReporting
open System

inductive Options where
  | active | fresh | output (path : FilePath) | help
  deriving BEq, Inhabited

def usage := "Usage: lake exe benchmarks [--fresh | --output PATH | --help]"

def parseArgs : List String → Except String Options
  | [] => .ok .active
  | ["--fresh"] => .ok .fresh
  | ["--help"] => .ok .help
  | ["--output", path] =>
    if path.isEmpty || path.startsWith "--" then .error usage else .ok (.output path)
  | _ => .error usage

/-- Write a new file exclusively. An ordinary failed write removes just this new file. -/
def writeNew (path : FilePath) (bytes : ByteArray) : IO Unit := do
  let h ← IO.FS.Handle.mk path .writeNew
  try
    h.write bytes
    h.flush
  catch error =>
    IO.FS.removeFile path
    throw error

/-- A flushed sibling plus rename preserves the original on ordinary write errors.
This implements logical append without truncating or rewriting an existing handle. -/
private def replaceSafely (path : FilePath) (bytes : ByteArray) : IO Unit := do
  let temp := FilePath.mk (path.toString ++ "." ++ (← newId) ++ ".tmp")
  writeNew temp bytes
  try
    IO.FS.rename temp path
  finally
    if ← temp.pathExists then IO.FS.removeFile temp

/-- Native writeNew is the final collision check, including same-second invocations. -/
private def createTimestamped (results : FilePath) (stamp : String) (bytes : ByteArray) : IO FilePath := do
  let mut suffix := 0
  repeat
    let name := s!"benchmarks-{stamp}{if suffix == 0 then "" else s!"-{suffix}"}.csv"
    let path := results / name
    try
      writeNew path bytes
      return path
    catch error =>
      if error matches .alreadyExists .. then suffix := suffix + 1
      else throw error

private def rowsFor (dataset : String) (m : Metadata) (samples : Array Row) : Array Row :=
  samples.map fun sample =>
    #["1", dataset, m.runId, m.timestamp] ++ sample ++
      #[m.sourceHash, m.gitCommit, m.gitStatus, m.leanVersion, m.nativeConfig]

/-- All callers sharing this results directory cooperate on a stable native lock.
No graph work or timing takes place here. Root is explicit so tests use temp dirs. -/
def save (root : FilePath) (options : Options) (m : Metadata) (samples : Array Row) : IO FilePath := do
  if options == .help then throw <| IO.userError "help does not save results"
  if samples.isEmpty || samples.any (fun s => s.size != 20) then
    throw <| IO.userError "expected nonempty benchmark samples with 20 fields"
  let results := root / "results"
  IO.FS.createDirAll results
  IO.FS.withFile (results / ".benchmark.lock") .append fun lock => do
    lock.lock
    try
      let target ← match options with
        | .output path => pure (some (if path.isAbsolute then path else root / path))
        | .active => do
          let pointer := results / ".active-dataset"
          if !(← pointer.pathExists) then pure none
          else
            let name := (← IO.FS.readFile pointer).trimAscii.toString
            if name.isEmpty || name == ".csv" || name.contains '/' || name.contains '\\' || !name.endsWith ".csv" then
              throw <| IO.userError "invalid active dataset pointer; use --fresh to create a new dataset"
            let path := results / name
            if !(← path.pathExists) || (← path.isDir) then
              throw <| IO.userError "active dataset target is missing or invalid; use --fresh to create a new dataset"
            pure (some path)
        | _ => pure none
      let path ← match target with
        | none => do
          let rows := rowsFor (← newId) m samples
          IO.ofExcept (validateRows rows)
          createTimestamped results m.filenameStamp (CSV.encode (#[header] ++ rows)).toUTF8
        | some path => do
          if let some parent := path.parent then IO.FS.createDirAll parent
          let alreadyPresent ← path.pathExists
          let old ← if alreadyPresent then IO.FS.readBinFile path else pure ByteArray.empty
          let previous ← if alreadyPresent then do
            let text ← match String.fromUTF8? old with
              | some text => pure text
              | none => throw <| IO.userError "CSV is not valid UTF-8"
            IO.ofExcept (readDataset text)
            else pure #[]
          if previous.any (fun r => r[2]! == m.runId) then
            throw <| IO.userError "run identifier already alreadyPresent in this dataset; no data changed"
          let dataset ← match previous[0]? with
            | some row => pure row[1]!
            | none => newId
          let rows := rowsFor dataset m samples
          IO.ofExcept (validateRows rows)
          let addition := CSV.encode (if alreadyPresent then rows else #[header] ++ rows) |>.toUTF8
          if alreadyPresent then replaceSafely path (old ++ addition) else writeNew path addition
          pure path
      if options matches .output _ then pure ()
      else
        try replaceSafely (results / ".active-dataset") (path.fileName.get! ++ "\n").toUTF8
        catch error =>
          throw <| IO.userError s!"CSV saved at {path}, but active pointer update failed: {error}"
      return path
    finally lock.unlock

def printSummary (path : FilePath) (m : Metadata) (count : Nat) : IO Unit := do
  IO.println s!"CSV saved: {path}\nRun: {m.runId}\nUTC: {m.timestamp}\nSource SHA-256: {m.sourceHash}\nGit: {m.gitCommit} ({m.gitStatus})\nBenchmark samples recorded: {count}"
end BenchmarkReporting
