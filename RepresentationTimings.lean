import LeanGraphAssessment.MembershipObserver
import LeanGraphAssessment.StrategyTimings

open ColouringLab

-- Optional native executable; compile and validate before interpreting data.
-- Complete tripartite graph with equal parts, changing only row order in C.
def tripartiteRows (m : Nat) (interleaved : Bool) : FinGraph (3*m) :=
  let rows := ((List.finRange (3*m)).map (fun v =>
    let row := (List.finRange (3*m)).filter (fun w => v.val / m != w.val / m)
    if interleaved && decide (v.val >= 2*m) then
      row.mergeSort (fun u w => decide (u.val % m ≤ w.val % m))
    else row)).toArray
  ⟨fun v => rows[v.val]!⟩

def timedBatch (action : IO UInt64) (batch : Nat) : IO (Nat × UInt64) := do
  let mut check : UInt64 := 0
  let start ← IO.monoNanosNow
  for _ in [:batch] do
    check := check + (← action)
  let stop ← IO.monoNanosNow
  return (stop-start, check)

def pairedRows (m : Nat) : IO (Array String) := do
  let low := tripartiteRows m true
  let high := tripartiteRows m false
  let order := List.finRange (3*m)
  let p := (runGreedy profile low order).observation
  let q := (runGreedy profile high order).observation
  let ml := (runGreedy membershipProfile low order).observation
  let mh := (runGreedy membershipProfile high order).observation
  if decide (p ≠ q) || ml.comparisons != 3*m*m+4*m ||
      mh.comparisons != 4*m*m+3*m ||
      ml.acceptedComparisons != 3*m*m || mh.acceptedComparisons != 3*m*m then
    throw (IO.userError "Observer prediction mismatch")
  if display (runGreedy ignore low order).colouring !=
      display (runGreedy ignore high order).colouring then
    throw (IO.userError "Colouring mismatch")
  let il ← IO.mkRef low
  let ih ← IO.mkRef high
  let al := colourAction (fun _ => order) il
  let ah := colourAction (fun _ => order) ih
  let mut check : UInt64 := 0
  for _ in [:5] do
    check := check + (← al) + (← ah)
  let mut batch := 1
  for _ in [:12] do
    let (a,ca) ← timedBatch al batch
    let (b,cb) ← timedBatch ah batch
    check := check + ca + cb
    if min a b >= 20000000 then break
    batch := batch * 2
  let mut rows : Array String := #[]
  for block in [:15] do
    let actions := if block % 2 == 0 then
      [("min", al, ml), ("max", ah, mh)]
      else [("max", ah, mh), ("min", al, ml)]
    for (name,action,obs) in actions do
      let (elapsed,c) ← timedBatch action batch
      check := check + c
      rows := rows.push (String.intercalate "," [
        toString m, name, toString block, toString batch, toString elapsed,
        toString p.starts, toString p.inspections, toString p.tests,
        toString p.assignments, toString obs.comparisons,
        toString obs.acceptedComparisons, toString obs.rejectedComparisons,
        toString c])
  IO.println s!"m={m}, checksum={check}, batch={batch}"
  return rows

/-- Consume both the colour map and observation. This measures overhead rather
    than treating the instrumented execution as the uninstrumented cost. -/
@[noinline]
def observedAction {n : Nat} (obs : Observer (Event n))
    (consume : obs.State → Nat) (order : List (Verts n))
    (input : IO.Ref (FinGraph n)) : IO UInt64 := do
  let G ← input.get
  let result := runGreedy obs G order
  let mut checksum : UInt64 := 0
  for v in List.finRange n do
    checksum := checksum * 31 + UInt64.ofNat ((result.colouring v).getD 0 + 1)
  return checksum + UInt64.ofNat (consume result.observation)

def overheadRows (m : Nat) : IO (Array String) := do
  let G := tripartiteRows m false
  let order := List.finRange (3*m)
  let input ← IO.mkRef G
  let a := ("ignore", observedAction ignore (fun _ => 0) order input)
  let b := ("profile", observedAction profile
    (fun p => p.starts + p.inspections + p.tests + p.assignments) order input)
  let c := ("membership", observedAction membershipProfile
    (fun p => p.comparisons + p.acceptedComparisons + p.rejectedComparisons) order input)
  let mut check : UInt64 := 0
  for _ in [:5] do
    for (_, action) in [a,b,c] do
      check := check + (← action)
  let mut batch := 1
  for _ in [:12] do
    let (elapsed, ck) ← timedBatch a.2 batch
    check := check + ck
    if elapsed >= 20000000 then break
    batch := batch * 2
  let mut rows : Array String := #[]
  for block in [:15] do
    let methods := if block % 3 == 0 then [a,b,c]
      else if block % 3 == 1 then [b,c,a] else [c,a,b]
    for (name, action) in methods do
      let (elapsed, ck) ← timedBatch action batch
      check := check + ck
      rows := rows.push (String.intercalate "," [toString m, name, toString block,
        toString batch, toString elapsed, toString ck])
  IO.println s!"overhead m={m}, checksum={check}, batch={batch}"
  return rows

def main : IO Unit := do
  let mut rows := #["m,representation,block,batch,elapsed_ns,starts,inspections,tests,assignments,comparisons,accepted,rejected,checksum"]
  for m in [8,16,32,64] do
    rows := rows ++ (← pairedRows m)
  IO.FS.createDirAll "results"
  IO.FS.writeFile "results/representation-timings.csv" (String.intercalate "\n" rows.toList ++ "\n")
  let mut overhead := #["m,observer,block,batch,elapsed_ns,checksum"]
  for m in [8,16,32] do
    overhead := overhead ++ (← overheadRows m)
  IO.FS.writeFile "results/observer-overheads.csv" (String.intercalate "\n" overhead.toList ++ "\n")
