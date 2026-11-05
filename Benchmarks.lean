import LeanGraphAssessment.Observers
import BenchmarkReporting.Datasets

namespace Benchmarks

/-- One warm-up, then an odd number of samples. The action must compute eagerly;
    pass input construction separately, and do not print inside the action. -/
def time (label : String) (action : IO UInt64) (repetitions : Nat := 5) : IO (Array Nat × Nat) := do
  if repetitions == 0 || repetitions % 2 == 0 then
    throw <| IO.userError "Use a positive odd number of repetitions."
  let mut checksum ← action -- warm-up; consume its result too
  let mut samples : Array Nat := #[]
  for _ in [:repetitions] do
    let start ← IO.monoNanosNow
    let result ← action
    let stop ← IO.monoNanosNow
    -- The action has returned a strict scalar before the clock stops.
    checksum := checksum + result
    samples := samples.push (stop - start)
  let sorted := samples.toList.mergeSort (· ≤ ·)
  let median := sorted[repetitions / 2]!
  IO.println s!"{label}: elapsed ns = {samples.toList}, median = {median} ns; checksum = {checksum}"

  return (samples, median)

open ColouringLab

/-- Materialise every adjacency list before timing; the tutorial families otherwise
    filter finRange on each call to neighbours. The algorithm stays unchanged. -/
def materialise {n : Nat} (G : FinGraph n) : FinGraph n :=
  let rows := ((List.finRange n).map G.neighbours).toArray
  ⟨fun v => rows[v.val]!⟩

/-- Read fresh runtime input each invocation. Force all colour lookups and consume
    the observation before returning a strict scalar to the timing helper. -/
@[noinline]
def colourInput {n : Nat} (observer : Observer (Event n))
    (consume : observer.State → Nat)
    (input : IO.Ref (FinGraph n × List (Verts n))) : IO UInt64 := do
  let (G, order) ← input.get
  let result := runGreedy observer G order
  let mut checksum := consume result.observation
  for v in List.finRange n do
    checksum := checksum + (result.colouring v).getD 0 + 1
  return UInt64.ofNat checksum

/-- Each row carries exact profile counts even for the ignoring/tracing actions. -/
def experiment {n : Nat} (family orderId : String) (G : FinGraph n)
    (order : List (Verts n)) : IO (Array BenchmarkReporting.Row) := do
  let G := materialise G
  let input ← IO.mkRef (G, order)
  let p := (runGreedy profile G order).observation
  IO.println s!"{family}, {orderId}: vertices={n}, adjacency entries={G.totalOutDegree}"
  IO.println s!"  events={repr p}; weighted cost (1,2,5,1)={cost p 1 2 5 1}"
  let mut rows := #[]
  for (observer, action) in [
      ("ignore", colourInput ignore (fun _ => 0) input),
      ("profile", colourInput profile (fun p => cost p 1 2 5 1) input),
      ("trace", colourInput trace List.length input)] do
    let (samples, median) ← time s!"  {observer}" action
    for i in [:samples.size] do
      let fields := [s!"{family}-{n}-{orderId}-{observer}", family, toString n,
        toString G.totalOutDegree, orderId, observer, "1", "5", toString (i+1),
        toString samples[i]!, toString median, toString p.starts,
        toString p.inspections, toString p.tests, toString p.assignments,
        toString (cost p 1 2 5 1), "1", "2", "5", "1"]
      rows := rows.push fields.toArray
  return rows

end Benchmarks

def main (args : List String) : IO UInt32 := do
  let options ← match BenchmarkReporting.parseArgs args with
    | .ok options => pure options
    | .error message =>
      IO.eprintln message
      return 1
  if options == .help then
    IO.println BenchmarkReporting.usage
    return 0
  try
    let metadata ← BenchmarkReporting.collectMetadata
    IO.println "Greedy colouring: one warm-up, five samples; nanoseconds, including result consumption."
    let mut rows ← Benchmarks.experiment "five-vertex" "order-1" ColouringLab.graph ColouringLab.order₁
    rows := rows ++ (← Benchmarks.experiment "five-vertex" "order-2" ColouringLab.graph ColouringLab.order₂)
    for n in [128, 256, 512] do
      rows := rows ++ (← Benchmarks.experiment "path" "ascending" (ColouringLab.path n) (List.finRange n))
    for n in [24, 48, 96] do
      rows := rows ++ (← Benchmarks.experiment "complete" "descending" (ColouringLab.complete n) (List.finRange n).reverse)
    let path ← BenchmarkReporting.save "." options metadata rows
    BenchmarkReporting.printSummary path metadata rows.size
    return 0
  catch error =>
    IO.eprintln s!"Benchmark reporting failed: {error}"
    return 1
