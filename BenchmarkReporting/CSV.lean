import Lean

/-! The project's schema and a small strict CSV codec, including quoted newlines. -/
namespace BenchmarkReporting
abbrev Row := Array String

def header : Row := #[
  "schema_version", "dataset_id", "run_id", "utc_timestamp",
  "benchmark_id", "graph_family", "vertex_count", "adjacency_entries",
  "vertex_order", "observer", "warmup_count", "repetition_count", "sample_index",
  "elapsed_ns", "median_ns", "vertex_starts", "neighbour_inspections",
  "candidate_colour_tests", "assignments", "weighted_abstract_cost",
  "weight_start", "weight_inspection", "weight_test", "weight_assignment",
  "source_sha256", "git_commit", "git_source_status", "lean_version", "native_config"]

namespace CSV

def field (s : String) : String :=
  if s.toList.any (fun c => c == ',' || c == '"' || c == '\n' || c == '\r') then
    "\"" ++ s.replace "\"" "\"\"" ++ "\""
  else s

def encode (rows : Array Row) : String :=
  String.join (rows.toList.map fun row => String.intercalate "," (row.toList.map field) ++ "\n")

private inductive State where
  | start | plain | quoted | closed
  deriving BEq

/-- Require a complete final record. Accept LF and CRLF, preserving quoted bytes. -/
def decode (text : String) : Except String (Array Row) := do
  let mut rows := #[]
  let mut row := #[]
  let mut value := ""
  let mut state := State.start
  let mut afterCR := false
  for c in text.toList do
    if afterCR then
      if c != '\n' then throw "CSV: expected LF after CR"
      afterCR := false
      continue
    if state == .quoted then
      if c == '"' then state := .closed else value := value.push c
    else if c == '"' then
      if state == .start then state := .quoted
      else if state == .closed then
        value := value.push '"'
        state := .quoted
      else throw "CSV: quotation mark inside unquoted field"
    else if c == ',' || c == '\n' || c == '\r' then
      row := row.push value
      value := ""
      state := .start
      if c != ',' then
        rows := rows.push row
        row := #[]
        afterCR := c == '\r'
    else
      if state == .closed then throw "CSV: unexpected text after closing quote"
      value := value.push c
      state := .plain
  if state != .start || !row.isEmpty || !value.isEmpty || afterCR then
    throw "CSV: incomplete final record (a record must end with a newline)"
  return rows
end CSV

/-- Check all groups, not only the last row, to reject interrupted/duplicate samples. -/
def validateRows (rows : Array Row) : Except String Unit := do
  let mut groups : Std.HashMap (String × String) (Array Row) := {}
  for row in rows do
    if row.size != header.size || row[0]! != "1" || row[1]!.isEmpty || row[2]!.isEmpty then
      throw "incompatible CSV schema/version, dataset identifier or row width"
    for i in #[6, 7, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23] do
      if row[i]!.toNat?.isNone then throw s!"CSV: invalid integer in {header[i]!}"
    let key := (row[2]!, row[4]!)
    groups := groups.insert key ((groups[key]?.getD #[]).push row)
  for (_, group) in groups.toArray do
    let first := group[0]!
    let count := first[11]!.toNat!
    let indices := group.toList.map (fun r => r[12]!.toNat!) |>.mergeSort (· ≤ ·)
    if count == 0 || group.size != count || indices != List.range' 1 count then
      throw "CSV: incomplete or duplicate timing sample group"
    let fixed := first.set! 12 "" |>.set! 13 ""
    if group.any (fun r => (r.set! 12 "" |>.set! 13 "") != fixed) then
      throw "CSV: inconsistent benchmark metadata"

/-- Validate an existing schema-v1 file; header-only datasets remain usable. -/
def readDataset (text : String) : Except String (Array Row) := do
  let records ← CSV.decode text
  if records[0]? != some header then throw "incompatible CSV header (expected benchmark schema 1)"
  let rows := records.extract 1 records.size
  validateRows rows
  if let some first := rows[0]? then
    if rows.any (fun r => r[1]! != first[1]!) then throw "CSV: inconsistent dataset identifiers"
  return rows
end BenchmarkReporting
