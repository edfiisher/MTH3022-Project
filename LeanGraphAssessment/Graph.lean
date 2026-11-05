namespace ColouringLab

abbrev Verts := Fin

-- Verts n supplies exactly the vertices 0,...,n-1 and their enumeration.
-- The stored lists can be executed and edited before any properties are proved.
/-- A computational representation on a fixed finite vertex set.
Neighbour-list order, repeats and self-adjacency are retained as data;
symmetry, looplessness and duplicate-free rows are separate properties. -/
structure FinGraph (n : Nat) where
  neighbours : Verts n → List (Verts n)

-- Transparent predicates: undirected adjacency, no loops, no repeated entries.
-- The number of directed arrows from u to v.
def FinGraph.multiplicity {n : Nat}
    (G : FinGraph n) (u v : Verts n) : Nat :=
  (G.neighbours u).count v

-- Equal multiplicities of arrows in both directions.
abbrev FinGraph.Symmetric {n : Nat} (G : FinGraph n) : Prop :=
  ∀ u v, G.multiplicity u v = G.multiplicity v u

abbrev FinGraph.Loopfree {n : Nat} (G : FinGraph n) : Prop :=
  ∀ v, v ∉ G.neighbours v

abbrev FinGraph.NoDuplicates {n : Nat} (G : FinGraph n) : Prop :=
  ∀ v, (G.neighbours v).Nodup

abbrev FinGraph.Simple {n : Nat} (G : FinGraph n) : Prop :=
  G.Symmetric ∧ G.Loopfree ∧ G.NoDuplicates

def graph : FinGraph 5 where
  neighbours
    | 0 => [1,2]
    | 1 => [0,2,3]
    | 2 => [0,1,3,4]
    | 3 => [1,2,4]
    | 4 => [2,3]
def order₁ : List (Verts 5) := [0,1,2,3,4]
def order₂ : List (Verts 5) := [2,0,4,1,3]
example : graph.Symmetric := by decide
example : graph.Loopfree := by decide
example : graph.NoDuplicates := by decide
example : graph.Simple := by decide
example : (1 : Verts 5) ∈ graph.neighbours 0 := by decide
example : (4 : Verts 5) ∉ graph.neighbours 0 := by decide

abbrev Colouring (n : Nat) := Verts n → Option Nat
def put {n : Nat} (c : Colouring n) (v : Verts n) (k : Nat) : Colouring n :=
  fun w => if w = v then some k else c w
def display {n : Nat} (c : Colouring n) := (List.finRange n).map (fun v => (v.val, c v))
def coloursUsed {n : Nat} (c : Colouring n) :=
  ((List.finRange n).filterMap c).eraseDups.length

-- Families are ordinary neighbour functions; no conversion is required.
def path (n : Nat) : FinGraph n where
  neighbours v := (List.finRange n).filter
    (fun w => v.val+1 == w.val || w.val+1 == v.val)
def complete (n : Nat) : FinGraph n where
  neighbours v := (List.finRange n).filter (fun w => w != v)
example : (path 5).Simple := by decide
example : (complete 5).Simple := by decide

-- Out-degree counts arrows, including multiplicities and loops.
def FinGraph.outDegree {n : Nat}
    (G : FinGraph n) (v : Verts n) : Nat :=
  (G.neighbours v).length

def FinGraph.totalOutDegree {n : Nat}
    (G : FinGraph n) : Nat :=
  ((List.finRange n).map G.outDegree).sum

-- Count arrows from lower-numbered to higher-numbered vertices.
-- For symmetric loopfree graphs, this counts undirected edges
-- with multiplicity.
def FinGraph.edgeCountNoLoops {n : Nat}
    (G : FinGraph n) : Nat :=
  ((List.finRange n).map (fun u =>
    ((G.neighbours u).filter (fun v => u < v)).length)).sum

example :
    graph.edgeCountNoLoops = 7 ∧
    graph.totalOutDegree = 2 * graph.edgeCountNoLoops := by decide

abbrev proper {n : Nat} (G : FinGraph n)
    (c : Colouring n) : Prop :=
  (∀ v, c v ≠ none) ∧
  (∀ u v, v ∈ G.neighbours u → c u ≠ c v)

end ColouringLab
