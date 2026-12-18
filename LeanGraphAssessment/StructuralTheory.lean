import LeanGraphAssessment.ColouringTheory
import LeanGraphAssessment.MembershipObserver

namespace ColouringLab

/-- Counterexample: two four-cycles joined by a path of length two.
    The degree-two cut vertex has ID 0, so numeric tie-breaking removes it first. -/
def bipartiteSLWitness : FinGraph 9 where
  neighbours
    | 0 => [1,6]
    | 1 => [0,2,4]
    | 2 => [1,3]
    | 3 => [2,4]
    | 4 => [1,3]
    | 5 => [6,8]
    | 6 => [0,5,7]
    | 7 => [6,8]
    | 8 => [5,7]

def witnessTwoColouring : Colouring 9 :=
  fun v => some (if v.val == 0 || v.val == 2 || v.val == 4 ||
                    v.val == 5 || v.val == 7 then 0 else 1)

example : bipartiteSLWitness.Simple := by decide
example : proper bipartiteSLWitness witnessTwoColouring := by decide
example : coloursUsed witnessTwoColouring = 2 := by decide
example : smallestLastOrder bipartiteSLWitness = [8,7,6,5,4,3,2,1,0] := by decide
example : proper bipartiteSLWitness
    (runSmallestLast ignore bipartiteSLWitness).colouring := by decide
example : coloursUsed (runSmallestLast ignore bipartiteSLWitness).colouring = 3 := by decide
example : (runSmallestLast profile bipartiteSLWitness).observation.tests = 15 := by decide

/-- A draft general result: the test budget along actual greedy transitions.
    This is the sum of one plus each assigned colour, including repeated
    assignments if the input order repeats vertices. A further theorem
    relating the list of assignments to the final colouring needs Nodup. -/
def greedyAssignmentBudget {n : Nat} (G : FinGraph n) :
    List (Verts n) → State n profile → Nat
  | [], _ => 0
  | v :: rest, state =>
    let state := startVertex v state
    let (used, state) := inspectNeighbours G v state
    let (k, state) := chooseColour used state
    k + 1 + greedyAssignmentBudget G rest (assignColour v k state)

theorem inspectEntries_preserves_tests {n : Nat} (v : Verts n)
    (row : List (Verts n)) (state : State n profile) :
    (inspectEntries v row state).2.observation.tests =
      state.observation.tests := by
  induction row generalizing state with
  | nil => rfl
  | cons w rest ih =>
    cases colour : state.colouring w <;>
      simp only [inspectEntries, colour] <;>
      rw [ih] <;> rfl

theorem greedy_tests_assignmentBudget {n : Nat} (G : FinGraph n)
    (order : List (Verts n)) (state : State n profile) :
    (greedy G order state).observation.tests =
      state.observation.tests + greedyAssignmentBudget G order state := by
  induction order generalizing state with
  | nil => simp [greedy, greedyAssignmentBudget]
  | cons v rest ih =>
    simp only [greedy, greedyAssignmentBudget]
    rw [ih]
    have h := chooseColour_tests
      (inspectNeighbours G v (startVertex v state)).1
      (inspectNeighbours G v (startVertex v state)).2
    have h' := inspectEntries_preserves_tests v (G.neighbours v)
      (startVertex v state)
    change (inspectNeighbours G v (startVertex v state)).2.observation.tests =
      state.observation.tests at h'
    rw [h'] at h
    simp only [assignColour, profile]
    omega

end ColouringLab
