import LeanGraphAssessment.Observers

namespace ColouringLab

/-- Insert into a sorted list using a decidable Boolean comparison.
    Explicit structural recursion permits kernel reduction in concrete tests. -/
private def wpInsert {α : Type} (before : α → α → Bool) (x : α) :
    List α → List α
  | [] => [x]
  | y :: ys => if before x y then x :: y :: ys else y :: wpInsert before x ys

/-- Transparent insertion sort; order construction has quadratic worst-case
    comparison count. The underlying degree computation also has a cost. -/
private def wpSort {α : Type} (before : α → α → Bool) : List α → List α
  | [] => []
  | x :: xs => wpInsert before x (wpSort before xs)

/-- Welsh-Powell: descending degree, breaking ties by smaller vertex ID.
    Cache each degree once before sorting. -/
def welshPowellOrder {n : Nat} (G : FinGraph n) : List (Verts n) :=
  let degrees := (List.finRange n).map (fun v => (v, G.outDegree v))
  (wpSort (fun u v =>
    if u.2 = v.2 then decide (u.1.val ≤ v.1.val)
    else decide (u.2 > v.2)) degrees).map Prod.fst

/-- Degree in the subgraph induced by the remaining vertices. -/
def remainingDegree {n : Nat} (G : FinGraph n)
    (remaining : List (Verts n)) (v : Verts n) : Nat :=
  ((G.neighbours v).filter (fun w => remaining.contains w)).length

/-- Select a minimum-current-degree vertex, with an explicit ID tie-break. -/
def minRemaining {n : Nat} (G : FinGraph n) (remaining : List (Verts n))
    (first : Verts n) (rest : List (Verts n)) : Verts n :=
  rest.foldl (fun best v =>
    let db := remainingDegree G remaining best
    let dv := remainingDegree G remaining v
    if dv < db ∨ (dv = db ∧ v.val < best.val) then v else best) first

/-- Prepend each removed vertex, producing reverse removal order.
    Fuel is the initial number of vertices; exactly one is removed per step. -/
def smallestLastAux {n : Nat} (G : FinGraph n) :
    Nat → List (Verts n) → List (Verts n) → List (Verts n)
  | 0, _, order => order
  | _ + 1, [], order => order
  | fuel + 1, v :: rest, order =>
    let remaining := v :: rest
    let chosen := minRemaining G remaining v rest
    smallestLastAux G fuel (remaining.filter (fun w => w != chosen))
      (chosen :: order)

/-- Smallest-last: repeatedly remove a vertex of minimum induced degree. -/
def smallestLastOrder {n : Nat} (G : FinGraph n) : List (Verts n) :=
  smallestLastAux G n (List.finRange n) []

-- Both strategies reuse the existing greedy algorithm and any observer.
def runWelshPowell {n : Nat} (obs : Observer (Event n)) (G : FinGraph n) :=
  runGreedy obs G (welshPowellOrder G)

def runSmallestLast {n : Nat} (obs : Observer (Event n)) (G : FinGraph n) :=
  runGreedy obs G (smallestLastOrder G)

-- Concrete regression tests: orders, permutations, properness and colour counts.
example : welshPowellOrder (path 4) = [1, 2, 0, 3] := by decide
example : smallestLastOrder (path 4) = [3, 2, 1, 0] := by decide
example : welshPowellOrder graph = [2, 1, 3, 0, 4] := by decide
example : smallestLastOrder graph = [4, 3, 2, 1, 0] := by decide
example : (welshPowellOrder graph).Perm (List.finRange 5) := by decide
example : (smallestLastOrder graph).Perm (List.finRange 5) := by decide
example : proper graph (runWelshPowell ignore graph).colouring := by decide
example : proper graph (runSmallestLast ignore graph).colouring := by decide
example : coloursUsed (runWelshPowell ignore (path 4)).colouring = 2 := by decide
example : coloursUsed (runSmallestLast ignore (path 4)).colouring = 2 := by decide
example : coloursUsed (runWelshPowell ignore (complete 5)).colouring = 5 := by decide
example : coloursUsed (runSmallestLast ignore (complete 5)).colouring = 5 := by decide
example : welshPowellOrder (path 0) = [] := by decide
example : smallestLastOrder (path 0) = [] := by decide
example : smallestLastOrder (path 1) = [0] := by decide

end ColouringLab
