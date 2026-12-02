import LeanGraphAssessment.StructuralTheory

namespace ColouringLab

-- Full-statement proof attempt, outside default build until checked.
-- No sorry or axiom declarations. Compiler diagnostics may require repairs.
private def stepColour {n : Nat} (G : FinGraph n) (v : Verts n)
    (s : State n profile) : Nat :=
  let t := inspectNeighbours G v (startVertex v s)
  (chooseColour t.1 t.2).1

private def stepState {n : Nat} (G : FinGraph n) (v : Verts n)
    (s : State n profile) : State n profile :=
  let t := inspectNeighbours G v (startVertex v s)
  let result := chooseColour t.1 t.2
  assignColour v result.1 result.2

private theorem inspect_colour {n : Nat} (v : Verts n)
    (row : List (Verts n)) (s : State n profile) :
    (inspectEntries v row s).2.colouring = s.colouring := by
  induction row generalizing s with
  | nil => rfl
  | cons w rest ih =>
    cases h : s.colouring w <;>
      simp only [inspectEntries, h] <;>
      rw [ih] <;> rfl

private theorem chooseFrom_colour {n : Nat} (used candidates : List Nat)
    (s : State n profile) :
    (chooseFrom used candidates s).2.colouring = s.colouring := by
  induction candidates generalizing s with
  | nil => rfl
  | cons k rest ih =>
    by_cases h : (testColour used k s).1 = true
    · simp only [chooseFrom, h, if_true]
      rw [ih] <;> rfl
    · simp only [chooseFrom, h, if_false]
      rfl

private theorem step_self {n : Nat} (G : FinGraph n) (v : Verts n)
    (s : State n profile) :
    (stepState G v s).colouring v = some (stepColour G v s) := by
  simp [stepState, stepColour, assignColour, put]

private theorem step_other {n : Nat} (G : FinGraph n) (v w : Verts n)
    (s : State n profile) (h : w ≠ v) :
    (stepState G v s).colouring w = s.colouring w := by
  simp only [stepState, assignColour, put, if_neg h, chooseColour]
  rw [chooseFrom_colour]
  unfold inspectNeighbours
  rw [inspect_colour] <;> rfl

private theorem greedy_unvisited {n : Nat} (G : FinGraph n)
    (order : List (Verts n)) (s : State n profile) (w : Verts n)
    (h : w ∉ order) :
    (greedy G order s).colouring w = s.colouring w := by
  induction order generalizing s with
  | nil => rfl
  | cons v rest ih =>
    have hv : w ≠ v := fun e => h (by simp [e])
    have hr : w ∉ rest := fun e => h (List.mem_cons_of_mem v e)
    change (greedy G rest (stepState G v s)).colouring w = s.colouring w
    rw [ih (s := stepState G v s) hr]
    exact step_other G v w s hv

private theorem budget_final {n : Nat} (G : FinGraph n)
    (order : List (Verts n)) (s : State n profile) (h : order.Nodup) :
    greedyAssignmentBudget G order s =
      (order.map (fun v => ((greedy G order s).colouring v).getD 0 + 1)).sum := by
  induction order generalizing s with
  | nil => rfl
  | cons v rest ih =>
    have hv := (List.nodup_cons.mp h).1
    have hr := (List.nodup_cons.mp h).2
    change stepColour G v s + 1 + greedyAssignmentBudget G rest (stepState G v s) =
      ((v :: rest).map (fun w =>
        ((greedy G rest (stepState G v s)).colouring w).getD 0 + 1)).sum
    rw [ih (s := stepState G v s) hr]
    simp only [List.map_cons, List.sum_cons]
    rw [greedy_unvisited G rest (stepState G v s) v hv, step_self] <;> rfl

private theorem sum_map_add_one {α : Type} (xs : List α) (f : α → Nat) :
    (xs.map (fun v => f v + 1)).sum = xs.length + (xs.map f).sum := by
  induction xs with
  | nil => rfl
  | cons v rest ih =>
    simp only [List.map_cons, List.sum_cons, List.length_cons, ih]
    omega

/-- Final-colouring identity for every duplicate-free order; in particular for
    any full permutation. The sum is over precisely the vertices visited. -/
theorem runGreedy_final_colour_tests {n : Nat} (G : FinGraph n)
    (order : List (Verts n)) (h : order.Nodup) :
    (runGreedy profile G order).observation.tests =
      order.length + (order.map (fun v =>
        ((runGreedy profile G order).colouring v).getD 0)).sum := by
  let s : State n profile := ⟨fun _ => none, {}⟩
  have ht := greedy_tests_assignmentBudget G order s
  rw [budget_final G order s h, sum_map_add_one] at ht
  simpa [s, runGreedy, profile] using ht

end ColouringLab

#print axioms ColouringLab.runGreedy_final_colour_tests
