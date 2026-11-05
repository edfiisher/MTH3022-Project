import BenchmarkReporting.Datasets

/-! Fast native tests with temporary directories and synthetic records; no graph timings. -/
namespace BenchmarkReporting.Tests
open System

def check (condition : Bool) (message : String) : IO Unit :=
  unless condition do throw <| IO.userError s!"test failed: {message}"

def expectError (action : IO α) : IO Unit := do
  let failed ← try discard action; pure false catch _ => pure true
  check failed "expected an error"

def fixture (run : String) : Metadata := {
  runId := run
  timestamp := "2026-10-21T17:10:00.000000000Z"
  filenameStamp := "20261021T171000Z"
  sourceHash := String.ofList (List.replicate 64 'a')
  gitCommit := "unavailable"
  gitStatus := "unavailable"
  leanVersion := "4.33.1"
  nativeConfig := "flags, \"quoted\"\nsecond line" }

def samples : Array Row := (List.range 5).toArray.map fun i =>
  #["path-2-ascending-ignore", "path", "2", "2", "ascending", "ignore", "1", "5",
    toString (i+1), toString ((i+1)*100), "300", "2", "2", "3", "2", "23", "1", "2", "5", "1"]

def readRows (path : FilePath) : IO (Array Row) := do
  IO.ofExcept (readDataset (← IO.FS.readFile path))

def testCSV : IO Unit := do
  let rows : Array Row := #[#["", "a,b", "say \"hello\"", "line\nnext", "CR\rLF\r\n", "λ 🦉", "end"]]
  check ((CSV.decode (CSV.encode rows)).toOption == some rows) "CSV escaping/Unicode/newline round trip"
  check ((CSV.decode "a,\"b\"\r\n").toOption == some #[#["a", "b"]]) "CRLF records"
  for invalid in ["a,b", "a,\"b\n", "a,\"b\"extra\n", "a,b\"c\n", "a,b\r"] do
    check ((CSV.decode invalid).toOption.isNone) "malformed/final-incomplete CSV rejected"

def testDatasets (root : FilePath) : IO Unit := do
  let a ← save root .active (fixture "first") samples
  check (a.fileName == some "benchmarks-20261021T171000Z.csv") "first timestamped dataset"
  let original ← IO.FS.readFile a
  let a2 ← save root .active (fixture "second") samples
  check (a == a2) "default append uses same file"
  let appended ← IO.FS.readFile a
  check (appended.startsWith original) "append preserves all previous bytes"
  check ((← readRows a).size == 10) "two runs, ten samples"
  let decoded ← IO.ofExcept (CSV.decode appended)
  check ((decoded.filter (· == header)).size == 1) "header appears once"
  let rows ← readRows a
  check ((rows.filter (fun r => r[2]! == "first")).size == 5) "first run grouping"
  check ((rows.filter (fun r => r[2]! == "second")).size == 5) "second run grouping"
  check (rows[0]![28]! == (fixture "first").nativeConfig) "quoted metadata preserved"
  let b ← save root .fresh (fixture "third") samples
  check (b != a && b.fileName == some "benchmarks-20261021T171000Z-1.csv") "fresh collision suffix"
  check ((← IO.FS.readFile a) == appended) "fresh preserves old dataset"
  let pointer := root / "results/.active-dataset"
  let beforePointer ← IO.FS.readFile pointer
  let explicit ← save root (.output "results/explicit.csv") (fixture "explicit") samples
  discard <| save root (.output explicit) (fixture "explicit-again") samples
  check ((← readRows explicit).size == 10) "explicit create and append"
  check ((← IO.FS.readFile pointer) == beforePointer) "explicit leaves pointer unchanged"
  let before ← IO.FS.readFile explicit
  expectError (save root (.output explicit) (fixture "explicit") samples)
  check ((← IO.FS.readFile explicit) == before) "duplicate run preserves file"
  for bad in ["wrong\n", CSV.encode #[header] ++ "2,broken\n",
      before.dropEnd 1 |>.toString, before ++ "\"unfinished"] do
    let path := root / "bad.csv"
    IO.FS.writeFile path bad
    expectError (save root (.output path) (fixture "bad") samples)
    check ((← IO.FS.readFile path) == bad) "invalid CSV preserved"
  for badRows in #[rows.map (fun r => r.set! 0 "2"), rows.extract 0 4,
      rows.set! 1 (rows[1]!.set! 12 "1")] do
    let path := root / "bad-schema.csv"
    let bad := CSV.encode (#[header] ++ badRows)
    IO.FS.writeFile path bad
    expectError (save root (.output path) (fixture "bad-schema") samples)
    check ((← IO.FS.readFile path) == bad) "unsupported version/incomplete or duplicate groups preserved"
  let headerOnly := root / "header.csv"
  IO.FS.writeFile headerOnly (CSV.encode #[header])
  discard <| save root (.output headerOnly) (fixture "header") samples
  check ((← readRows headerOnly).size == 5) "header-only compatible file"
  IO.FS.writeFile pointer "missing.csv\n"
  expectError (save root .active (fixture "missing") samples)
  IO.FS.writeFile pointer "../unsafe.csv\n"
  expectError (save root .active (fixture "invalid") samples)
  discard <| save root .fresh (fixture "recover") samples
  for args in [["--unknown"], ["--output"], ["--fresh", "--output", "bad.csv"], ["--output", "--fresh"]] do
    check ((parseArgs args).toOption.isNone) "invalid args rejected"
  check ((parseArgs ["--help"]).toOption == some .help) "help accepted"
  expectError (save root .help (fixture "help") samples)
  check ((← IO.FS.readFile a) == appended) "invalid args/help preserve datasets"
  let blocked := root / "not-a-directory"
  IO.FS.writeFile blocked "preserve"
  expectError (save root (.output (blocked / "out.csv")) (fixture "blocked") samples)
  check ((← IO.FS.readFile blocked) == "preserve") "invalid/unwritable path preserved"
  let protectedDir := root / "protected"
  IO.FS.createDir protectedDir
  let protectedFile ← save root (.output (protectedDir / "data.csv")) (fixture "protected") samples
  let protectedBytes ← IO.FS.readBinFile protectedFile
  -- POSIX 0500: a staged append must fail before changing the original file.
  IO.setAccessRights protectedDir {user := {read := true, execution := true}}
  try
    expectError (save root (.output protectedFile) (fixture "failed-write") samples)
    check ((← IO.FS.readBinFile protectedFile) == protectedBytes) "failed staging preserves dataset"
  finally IO.setAccessRights protectedDir {user := {read := true, write := true, execution := true}}
  IO.FS.withTempDir fun isolated => do
    discard <| save isolated (.output "explicit.csv") (fixture "alone") samples
    check (!(← (isolated / "results/.active-dataset").pathExists)) "explicit first run has no pointer"

def testMetadata (root : FilePath) : IO Unit := do
  let paths ← sourcePaths "."
  check (paths.contains "BenchmarkReporting/CSV.lean" && paths.contains "BenchmarkReporting/Datasets.lean" &&
    paths.contains "BenchmarkReporting/Metadata.lean") "reporting import closure"
  for path in paths do
    let target := root / path
    if let some parent := target.parent then IO.FS.createDirAll parent
    IO.FS.writeBinFile target (← IO.FS.readBinFile path)
  let hash ← fingerprint root paths
  check (hash == (← fingerprint root paths.reverse)) "stable hashes sorted by path"
  let file := root / "LeanGraphAssessment/Graph.lean"
  IO.FS.withFile file .append fun h => h.putStr "\n-- changed source\n"
  check (hash != (← fingerprint root paths)) "source edit changes fingerprint"
  IO.FS.removeFile file
  expectError (fingerprint root paths)
  IO.FS.writeBinFile file (← IO.FS.readBinFile "LeanGraphAssessment/Graph.lean")
  let sourceOnly ← collectMetadata root
  check (sourceOnly.gitCommit == "unavailable" && sourceOnly.gitStatus == "unavailable" &&
    sourceOnly.sourceHash == hash) "full metadata collection continues without Git"
  check ((← gitMetadata root "definitely-missing-git-command") == ("unavailable", "unavailable")) "missing Git executable"
  check ((← gitMetadata root) == ("unavailable", "unavailable")) "source-only directory"
  let (utc, stamp) ← utcNow
  check (utc.endsWith "Z" && stamp.endsWith "Z" && stamp.length == 16) "native UTC formatting"
  let app ← IO.appPath
  let first ← IO.Process.run {cmd := app.toString, args := #["--id"]}
  let second ← IO.Process.run {cmd := app.toString, args := #["--id"]}
  check (first != second && first.trimAscii.toString.length == 32) "IDs across invocations"

def testProcesses (root : FilePath) : IO Unit := do
  let app ← IO.appPath
  let mut children : Array (IO.Process.Child {}) := #[]
  for i in [:4] do
    let child ← IO.Process.spawn {
      cmd := app.toString, args := #["--save-test", root.toString, s!"process-{i}"] }
    children := children.push child
  for child in children do
    check ((← child.wait) == 0) "separate reporting processes succeed"
  let name := (← IO.FS.readFile (root / "results/.active-dataset")).trimAscii.toString
  let rows ← readRows (root / "results" / name)
  check (rows.size == 20) "native locking preserves all four separate-process appends"

/-- Manual compatibility check copies an old dataset before appending synthetic rows. -/
def testLegacy (path : FilePath) : IO Unit := IO.FS.withTempDir fun root => do
  let old ← IO.FS.readBinFile path
  let rows ← readRows path
  let copy := root / "legacy.csv"
  IO.FS.writeBinFile copy old
  discard <| save root (.output copy) (fixture (← newId)) samples
  let updated ← IO.FS.readBinFile copy
  check (updated.extract 0 old.size == old) "legacy bytes preserved"
  check ((← readRows copy).size == rows.size + 5) "legacy append compatibility"
  IO.println s!"Legacy compatibility passed: {rows.size} existing rows preserved"
end BenchmarkReporting.Tests

def main (args : List String) : IO UInt32 := do
  try
    if args == ["--id"] then
      IO.println (← BenchmarkReporting.newId)
      return 0
    if let ["--save-test", root, run] := args then
      discard <| BenchmarkReporting.save root .active (BenchmarkReporting.Tests.fixture run)
        BenchmarkReporting.Tests.samples
      return 0
    BenchmarkReporting.Tests.testCSV
    IO.FS.withTempDir BenchmarkReporting.Tests.testDatasets
    IO.FS.withTempDir BenchmarkReporting.Tests.testMetadata
    IO.FS.withTempDir BenchmarkReporting.Tests.testProcesses
    if let ["--legacy", path] := args then BenchmarkReporting.Tests.testLegacy path
    else if !args.isEmpty then throw <| IO.userError "Usage: lake exe reportingTests [--legacy PATH]"
    IO.println "Lean reporting tests passed (CSV, datasets, metadata, CLI; no timing experiments)."
    return 0
  catch error =>
    IO.eprintln s!"{error}"
    return 1
