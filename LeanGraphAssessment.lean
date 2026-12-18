import LeanGraphAssessment.Visualisation
import LeanGraphAssessment.ColouringOrders
import LeanGraphAssessment.RepresentationTheory

/-! Start here: edit the graph and orders, then inspect each result in Infoview.
Supplied definitions and reference checks live in LeanGraphAssessment/.
Vertices and colour identifiers start at zero. -/
namespace Experiments
open ColouringLab

-- Verts 5 is the vertex set {0,1,2,3,4}; each row lists a vertex's neighbours.
def myGraph : FinGraph 5 where
  neighbours
    | 0 => [1, 2]
    | 1 => [0, 2, 3]
    | 2 => [0, 1, 3, 4]
    | 3 => [1, 2, 4]
    | 4 => [2, 3]

example : myGraph.Simple := by decide

def myOrder : List (Verts 5) := [0, 1, 2, 3, 4]
def alternativeOrder : List (Verts 5) := [2, 0, 4, 1, 3]

-- runGreedy starts with every vertex uncoloured and initialises the observer.
def myColouring := (runGreedy ignore myGraph myOrder).colouring
def alternativeColouring := (runGreedy ignore myGraph alternativeOrder).colouring
#eval display myColouring
#eval display alternativeColouring
#eval (coloursUsed myColouring, coloursUsed alternativeColouring)

-- by decide checks these concrete propositions. An edit can make a check false.
example : proper myGraph myColouring := by decide
example : proper myGraph alternativeColouring := by decide
example : myOrder.Perm (List.finRange 5) := by decide
example : alternativeOrder.Perm (List.finRange 5) := by decide

-- The observer records operations without changing colour choices.
def myProfile := (runGreedy profile myGraph myOrder).observation
def alternativeProfile := (runGreedy profile myGraph alternativeOrder).observation
#eval myProfile
#eval alternativeProfile
#eval cost myProfile 1 2 5 1
#eval cost alternativeProfile 1 2 5 1
#eval (runGreedy trace myGraph myOrder).observation.reverse.take 10
-- Uncomment for a full textual trace:
-- #eval (view (runGreedy trace myGraph myOrder).observation.reverse).forM IO.println

-- This undirected picture requires symmetry and myGraph to be loopfree.
-- If either by decide fails after an edit, inspect the corresponding property.
open ColouringView
def myViewer := viewerData myGraph (by decide) (by decide)
  [("Original order", myOrder), ("Alternative order", alternativeOrder)]
#widget colouringStepper with (Lean.toJson myViewer)

-- Supplied families also support different sizes and partial vertex orders.
#widget colouringStepper with (Lean.toJson pathData)
#widget colouringStepper with (Lean.toJson completeData)
#eval (runGreedy profile (path 8) (List.finRange 8)).observation
#eval (runGreedy profile (complete 6) (List.finRange 6)).observation
-- For native running-time experiments, use: lake exe benchmarks
-- Coursework: compare all three algorithms on the same graph.
#eval (welshPowellOrder myGraph).map Fin.val
#eval (smallestLastOrder myGraph).map Fin.val
#eval coloursUsed (runWelshPowell ignore myGraph).colouring
#eval coloursUsed (runSmallestLast ignore myGraph).colouring
#eval (runWelshPowell profile myGraph).observation
#eval (runSmallestLast profile myGraph).observation

end Experiments
