import LeanGraphAssessment.ColouringOrders

namespace ColouringLab

/-- Logical equality comparisons in a short-circuit list membership search.
    This is an operation-count model, not an elapsed-time measurement. -/
def containsComparisons (candidate : Nat) : List Nat → Nat
  | [] => 0
  | k :: ks => if k == candidate then 1 else 1 + containsComparisons candidate ks

structure MembershipProfile where
  usedRev : List Nat := []
  comparisons : Nat := 0
  rejectedComparisons : Nat := 0
  acceptedComparisons : Nat := 0
  deriving Repr

/-- Reconstruct the ordered list of already-coloured neighbours from inspect
    events, then count the comparisons for every testColour event.
    The observer never participates in colour selection. -/
def membershipProfile {n : Nat} : Observer (Event n) where
  State := MembershipProfile
  initial := {}
  observe p e := match e with
    | .startVertex _ => {p with usedRev := []}
    | .inspect _ _ (some k) => {p with usedRev := k :: p.usedRev}
    | .testColour k occupied =>
      let count := containsComparisons k p.usedRev.reverse
      {p with comparisons := p.comparisons + count
              rejectedComparisons := p.rejectedComparisons + (if occupied then count else 0)
              acceptedComparisons := p.acceptedComparisons + (if occupied then 0 else count)}
    | _ => p

def reverseNeighbourRows {n : Nat} (G : FinGraph n) : FinGraph n :=
  ⟨fun v => (G.neighbours v).reverse⟩

-- The original observer misses the difference: the same colours and profile
-- counts are produced, yet the modeled membership comparisons differ.
example : display (runGreedy ignore graph order₁).colouring =
    display (runGreedy ignore (reverseNeighbourRows graph) order₁).colouring := by decide
example : (runGreedy profile graph order₁).observation =
    (runGreedy profile (reverseNeighbourRows graph) order₁).observation := by decide
example : (runGreedy membershipProfile graph order₁).observation.comparisons = 13 := by decide
example : (runGreedy membershipProfile (reverseNeighbourRows graph) order₁).observation.comparisons = 12 := by decide

-- The final absent-colour scans contribute one comparison per undirected edge.
example : (runGreedy membershipProfile graph order₁).observation.acceptedComparisons = 7 := by decide
example : (runGreedy membershipProfile graph order₁).observation.rejectedComparisons = 6 := by decide
example : (runGreedy membershipProfile (reverseNeighbourRows graph) order₁).observation.acceptedComparisons = 7 := by decide
example : (runGreedy membershipProfile (reverseNeighbourRows graph) order₁).observation.rejectedComparisons = 5 := by decide

end ColouringLab
