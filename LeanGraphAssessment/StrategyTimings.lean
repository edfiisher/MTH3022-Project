import LeanGraphAssessment.ColouringOrders

namespace ColouringLab

/-- Evaluate all order elements to a strict checksum; order construction is
    timed separately from colouring with a precomputed order. -/
@[noinline]
def orderAction {n : Nat} (makeOrder : FinGraph n → List (Verts n))
    (input : IO.Ref (FinGraph n)) : IO UInt64 := do
  let G ← input.get
  let order := makeOrder G
  return order.foldl (fun s v => s * 31 + UInt64.ofNat (v.val + 1)) 0

@[noinline]
def colourAction {n : Nat} (makeOrder : FinGraph n → List (Verts n))
    (input : IO.Ref (FinGraph n)) : IO UInt64 := do
  let G ← input.get
  let result := runGreedy ignore G (makeOrder G)
  let mut checksum : UInt64 := 0
  for v in List.finRange n do
    checksum := checksum * 31 + UInt64.ofNat ((result.colouring v).getD 0 + 1)
  return checksum

/-- Warm up, then measure seven batches of ten strict computations. The raw
    samples are retained; divide by batch size for ns per execution. -/
def strategySamples (action : IO UInt64) : IO (Array Nat) := do
  let mut checksum ← action
  let mut samples : Array Nat := #[]
  for _ in [:7] do
    let start ← IO.monoNanosNow
    for _ in [:10] do
      checksum := checksum + (← action)
    let stop ← IO.monoNanosNow
    samples := samples.push (stop-start)
  IO.println s!"checksum: {checksum}"
  return samples

/-- Compare order construction, colouring with a precomputed order, and
    end-to-end cost. Graph construction and materialisation are outside timing.
    Timings use the ignore observer to avoid instrumentation overhead. -/
def strategyTimingRows {n : Nat} (family : String) (G : FinGraph n) : IO (Array String) := do
  let adj := ((List.finRange n).map G.neighbours).toArray
  let G : FinGraph n := ⟨fun v => adj[v.val]!⟩
  let input ← IO.mkRef G
  let methods : List (String × (FinGraph n → List (Verts n))) :=
    [("greedy", fun _ => List.finRange n),
     ("welsh-powell", welshPowellOrder),
     ("smallest-last", smallestLastOrder)]
  let mut rows := #[]
  for (algorithm, makeOrder) in methods do
    let order := makeOrder G
    for (phase, action) in
      [("order-only", orderAction makeOrder input),
       ("colour-only", colourAction (fun _ => order) input),
       ("end-to-end", colourAction makeOrder input)] do
      IO.println s!"{family} {n} {algorithm} {phase}"
      let samples ← strategySamples action
      let median := (samples.toList.mergeSort (· ≤ ·))[3]!
      for i in [:samples.size] do
        rows := rows.push (String.intercalate ","
          [family, toString n, toString G.totalOutDegree, algorithm, phase,
           "10", toString (i+1), toString samples[i]!, toString median])
  return rows

end ColouringLab
