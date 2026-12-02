import LeanGraphAssessment.ColouringOrders
import LeanGraphAssessment.MembershipObserver
import LeanGraphAssessment.ColouringTheory
import LeanGraphAssessment.StrategyTimings

namespace ColouringLab

/-- Insert an element at each position, then recursively enumerate permutations.
    Inputs to this function are duplicate-free vertex lists. -/
def insertEverywhere {α : Type} (x : α) : List α → List (List α)
  | [] => [[x]]
  | y :: ys => (x :: y :: ys) :: (insertEverywhere x ys).map (fun zs => y :: zs)

def allOrders {α : Type} : List α → List (List α)
  | [] => [[]]
  | x :: xs => (allOrders xs).flatMap (insertEverywhere x)

/-- p lists old IDs in new-ID order. For a permutation p this constructs
    an isomorphic copy of a simple graph, with sorted adjacency rows.
    Restrict to simple graphs: filtering would discard multiplicities. -/
def relabelSimple {n : Nat} (G : FinGraph n) (p : List (Verts n)) : FinGraph n :=
  let old := fun (v : Verts n) => (p[v.val]?).getD v
  ⟨fun v => (List.finRange n).filter (fun w => (G.neighbours (old v)).contains (old w))⟩

/-- Reverse stored adjacency rows without changing the underlying graph. -/
def reverseRows {n : Nat} (G : FinGraph n) : FinGraph n :=
  ⟨fun v => (G.neighbours v).reverse⟩

def cycleGraph (n : Nat) : FinGraph n where
  neighbours v := (List.finRange n).filter (fun w =>
    v != w && ((v.val + 1) % n == w.val || (w.val + 1) % n == v.val))

def starGraph (n : Nat) : FinGraph n where
  neighbours v := (List.finRange n).filter (fun w =>
    v != w && (v.val == 0 || w.val == 0))

def bipartiteGraph (a b : Nat) : FinGraph (a+b) where
  neighbours v := (List.finRange (a+b)).filter (fun w =>
    decide (v.val < a) != decide (w.val < a))

/-- K_{m,m} minus a perfect matching, with parts 0,...,m-1 and m,...,2m-1. -/
def crownGraph (m : Nat) : FinGraph (2*m) where
  neighbours v := (List.finRange (2*m)).filter (fun w =>
    (decide (v.val < m) != decide (w.val < m)) && v.val % m != w.val % m)

def strategyOrders {n : Nat} (G : FinGraph n) : List (String × List (Verts n)) :=
  [("greedy", List.finRange n), ("welsh-powell", welshPowellOrder G),
   ("smallest-last", smallestLastOrder G)]

def orderText {n : Nat} (vs : List (Verts n)) : String :=
  String.intercalate ";" (vs.map (fun v => toString v.val))

/-- An operation-count experiment, not a timing benchmark.
    Each relabelled graph is materialised before the three strategies are run.
    Rows contain full order and permutation metadata for reproducibility. -/
def relabellingRows {n : Nat} (family : String) (G : FinGraph n) : Array String := Id.run do
  let mut rows : Array String := #[]
  let mut idx := 0
  for p in allOrders (List.finRange n) do
    let H := relabelSimple G p
    let adj := ((List.finRange n).map H.neighbours).toArray
    let H : FinGraph n := ⟨fun v => adj[v.val]!⟩
    for (method, order) in strategyOrders H do
      let result := runGreedy profile H order
      let stats := result.observation
      let fields := [family, toString n, toString idx, orderText p,
        method, orderText order, toString (coloursUsed result.colouring),
        toString stats.starts, toString stats.inspections,
        toString stats.tests, toString stats.assignments]
      rows := rows.push (String.intercalate "," fields)
    idx := idx + 1
  return rows

example : (allOrders (List.finRange 4)).length = 24 := by decide
example : (cycleGraph 5).Simple := by decide
example : (starGraph 6).Simple := by decide
example : (bipartiteGraph 3 3).Simple := by decide
example : (crownGraph 3).Simple := by decide
example : (crownGraph 4).Simple := by decide
example : (crownGraph 4).totalOutDegree = 24 := by decide

-- Explicit worst-order witness: pair a_i,b_i before moving to the next pair.
def crown4BadOrder : List (Verts 8) := [0,4,1,5,2,6,3,7]
example : coloursUsed (runGreedy ignore (crownGraph 4) crown4BadOrder).colouring = 4 := by decide
example : proper (crownGraph 4) (runGreedy ignore (crownGraph 4) crown4BadOrder).colouring := by decide
example : coloursUsed (runGreedy ignore (crownGraph 4) (List.finRange 8)).colouring = 2 := by decide

/-- Hold vertex order fixed and change only the adjacency-list representation. -/
def representationRows {n : Nat} (family : String) (G : FinGraph n) : Array String := Id.run do
  let mut rows : Array String := #[]
  let R := reverseNeighbourRows G
  for order in allOrders (List.finRange n) do
    let original := runGreedy profile G order
    let reversed := runGreedy profile R order
    let comparisons := (runGreedy membershipProfile G order).observation.comparisons
    let reversedComparisons := (runGreedy membershipProfile R order).observation.comparisons
    let fields := [family, orderText order,
      toString (display original.colouring == display reversed.colouring),
      toString (decide (original.observation = reversed.observation)),
      toString comparisons, toString reversedComparisons]
    rows := rows.push (String.intercalate "," fields)
  return rows

end ColouringLab

open ColouringLab

def runTimings : IO Unit := do
  let mut rows := #["family,n,adjacency_entries,algorithm,phase,batch,sample,elapsed_ns,median_batch_ns"]
  for n in [32, 64, 128] do
    rows := rows ++ (← strategyTimingRows "path" (path n))
  for m in [8, 16, 32] do
    rows := rows ++ (← strategyTimingRows "crown" (crownGraph m))
  for n in [16, 32, 64] do
    rows := rows ++ (← strategyTimingRows "complete" (complete n))
  IO.FS.createDirAll "results"
  IO.FS.writeFile "results/strategy-timings.csv" (String.intercalate "\n" rows.toList ++ "\n")
  IO.FS.writeFile "results/strategy-timing-toolchain.txt" (← IO.FS.readFile "lean-toolchain")
  IO.println s!"Wrote {rows.size - 1} timing rows."

def main (args : List String) : IO Unit := do
  if args == ["--timings"] then
    return ← runTimings
  let mut rows := #["family,n,relabel_id,new_to_old,algorithm,colour_order,colours,starts,inspections,tests,assignments"]
  rows := rows ++ relabellingRows "template5" graph
  rows := rows ++ relabellingRows "path6" (path 6)
  rows := rows ++ relabellingRows "cycle5" (cycleGraph 5)
  rows := rows ++ relabellingRows "star6" (starGraph 6)
  rows := rows ++ relabellingRows "complete6" (complete 6)
  rows := rows ++ relabellingRows "bipartite6" (bipartiteGraph 3 3)
  rows := rows ++ relabellingRows "crown6" (crownGraph 3)
  rows := rows ++ relabellingRows "crown8" (crownGraph 4)
  IO.FS.createDirAll "results"
  IO.FS.writeFile "results/relabellings-lean.csv" (String.intercalate "\n" rows.toList ++ "\n")
  IO.println s!"Wrote {rows.size - 1} experiment rows to results/relabellings-lean.csv"

  let mut reprRows := #["family,order,same_colouring,same_profile,original_comparisons,reversed_comparisons"]
  reprRows := reprRows ++ representationRows "template5" graph
  reprRows := reprRows ++ representationRows "path6" (path 6)
  reprRows := reprRows ++ representationRows "star6" (starGraph 6)
  reprRows := reprRows ++ representationRows "crown6" (crownGraph 3)
  reprRows := reprRows ++ representationRows "complete6" (complete 6)
  IO.FS.writeFile "results/representations-lean.csv" (String.intercalate "\n" reprRows.toList ++ "\n")
