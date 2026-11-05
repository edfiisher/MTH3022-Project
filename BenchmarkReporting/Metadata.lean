import BenchmarkReporting.CSV
import Std.Time

namespace BenchmarkReporting
open System

structure Metadata where
  runId : String
  timestamp : String
  filenameStamp : String
  sourceHash : String
  gitCommit : String
  gitStatus : String
  leanVersion : String
  nativeConfig : String

/-- Linux OS randomness, read through Lean IO. Collision-resistant, not a uniqueness proof. -/
def newId : IO String := do
  let h ← IO.FS.Handle.mk "/dev/urandom" .read
  let bytes ← h.read 16
  if bytes.size != 16 then throw <| IO.userError "cannot read 128 bits of OS randomness"
  let hex := "0123456789abcdef".toList.toArray
  return String.ofList <| bytes.data.toList.flatMap fun b =>
    [hex[b.toNat / 16]!, hex[b.toNat % 16]!]

def utcNow : IO (String × String) := do
  let now := Std.Time.DateTime.ofTimestamp (← Std.Time.Timestamp.now) .UTC
  return (now.format "uuuu-MM-dd'T'HH:mm:ss.SSSSSSSSS'Z'",
    now.format "uuuuMMdd'T'HHmmss'Z'")

/-- Only subprocess failure for optional Git metadata is converted to unavailable. -/
def optionalCommand (root : FilePath) (cmd : String) (args : Array String) : IO (Option String) := do
  try
    let result ← IO.Process.output {cmd, args, cwd := some root}
    return if result.exitCode == 0 then some result.stdout.trimAscii.toString else none
  catch _ => return none

def gitMetadata (root : FilePath) (git : String := "git") : IO (String × String) := do
  let specs := #["--", "*.lean", "lakefile.toml", "lean-toolchain", "lake-manifest.json"]
  let commit ← optionalCommand root git #["rev-parse", "HEAD"]
  let tracked ← optionalCommand root git (#["status", "--porcelain=v1", "--untracked-files=no"] ++ specs)
  let untracked ← optionalCommand root git (#["ls-files", "--others", "--exclude-standard"] ++ specs)
  let status := match tracked, untracked with
    | some t, some u => s!"tracked={if t.isEmpty then "clean" else "modified"};untracked_source={if u.isEmpty then "no" else "yes"}"
    | _, _ => "unavailable"
  return (commit.getD "unavailable", status)

/-- The repository uses simple one-line imports. Follow every local module on those
lines; toolchain imports are identified by their absent repository-relative paths. -/
def sourcePaths (root : FilePath) : IO (Array String) := do
  let mut pending := #["Benchmarks.lean"]
  let mut found : Array String := #[]
  while !pending.isEmpty do
    let name := pending.back!
    pending := pending.pop
    if found.contains name then continue
    let text ← IO.FS.readFile (root / name)
    found := found.push name
    for line in text.splitOn "\n" do
      let tokens := line.trimAscii.toString.splitOn " " |>.filter (!·.isEmpty)
      if tokens.head? == some "import" then
        for token in tokens.drop 1 do
          if token.startsWith "--" then break
          let path := token.replace "." "/" ++ ".lean"
          if ← (root / path).pathExists then pending := pending.push path
          else if token.startsWith "BenchmarkReporting." || token.startsWith "LeanGraphAssessment." then
            throw <| IO.userError s!"missing benchmark source: {path}"
  for required in #["LeanGraphAssessment/Graph.lean", "LeanGraphAssessment/GreedyColouring.lean",
      "LeanGraphAssessment/Observers.lean", "lakefile.toml", "lean-toolchain"] do
    if !found.contains required then found := found.push required
  return found.toList.mergeSort (· ≤ ·) |>.toArray

private def lengthBytes (n : Nat) : ByteArray := Id.run do
  let mut bytes := ByteArray.empty
  for i in [:8] do
    bytes := bytes.push (UInt8.ofNat (n / 256 ^ (7-i) % 256))
  return bytes

/-- The previous format's exact encoding: unsigned 64-bit big-endian byte lengths,
UTF-8 relative paths and unchanged content bytes. The temporary file is auto-cleaned. -/
def fingerprint (root : FilePath) (paths : Array String) : IO String :=
  IO.FS.withTempFile fun h path => do
    for name in paths.toList.mergeSort (· ≤ ·) do
      let bytes ← IO.FS.readBinFile (root / name)
      let nameBytes := name.toUTF8
      h.write (lengthBytes nameBytes.size)
      h.write nameBytes
      h.write (lengthBytes bytes.size)
      h.write bytes
    h.flush
    let out ← IO.Process.output {cmd := "sha256sum", args := #["--", path.toString]}
    if out.exitCode != 0 then
      throw <| IO.userError s!"sha256sum failed ({out.exitCode}): {out.stderr}"
    let hash := (out.stdout.splitOn " ").head!
    if hash.length != 64 || !hash.toList.all (fun c => c.isDigit || ('a' ≤ c && c ≤ 'f')) then
      throw <| IO.userError "sha256sum returned an invalid fingerprint"
    return hash

def collectMetadata (root : FilePath := ".") : IO Metadata := do
  let (timestamp, filenameStamp) ← utcNow
  let runId ← newId
  let sourceHash ← fingerprint root (← sourcePaths root)
  let (gitCommit, gitStatus) ← gitMetadata root
  let mut flags : List (String × Lean.Json) := []
  for key in ["LEAN_CC", "LEAN_CFLAGS", "LEAN_LDFLAGS", "CC", "CFLAGS", "LDFLAGS"] do
    if let some value ← IO.getEnv key then flags := flags ++ [(key, Lean.toJson value)]
  let config := Lean.Json.mkObj [
    ("lakefile.toml", Lean.toJson (← IO.FS.readFile (root / "lakefile.toml"))),
    ("lean-toolchain", Lean.toJson (← IO.FS.readFile (root / "lean-toolchain"))),
    ("environment", Lean.Json.mkObj flags),
    ("build", Lean.toJson "Lake native executable; default configuration unless overridden")]
  return {
    runId := runId
    timestamp := timestamp
    filenameStamp := filenameStamp
    sourceHash := sourceHash
    gitCommit := gitCommit
    gitStatus := gitStatus
    leanVersion := Lean.versionString
    nativeConfig := config.compress }
end BenchmarkReporting
