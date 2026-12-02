import LeanGraphAssessment.Observers
import Init.Data.List.Range

namespace ColouringLab

/-- When the candidate list is consecutive and contains a free colour,
    the tests performed equal the distance from the first candidate
    to the selected colour, plus one. The addition-only formulation
    avoids truncated natural-number subtraction. -/
theorem chooseFrom_range_tests {n : Nat} (used : List Nat)
    (start len : Nat) (state : State n profile)
    (h : ∃ k ∈ List.range' start len, k ∉ used) :
    (chooseFrom used (List.range' start len) state).2.observation.tests + start =
      state.observation.tests +
        (chooseFrom used (List.range' start len) state).1 + 1 := by
  induction len generalizing start state with
  | zero => simp at h
  | succ len ih =>
    rw [List.range'_succ] at h ⊢
    by_cases occupied : start ∈ used
    · have freeTail : ∃ k ∈ List.range' (start+1) len, k ∉ used := by
        obtain ⟨k, hk, free⟩ := h
        rcases List.mem_cons.mp hk with same | later
        · exact False.elim (free (same ▸ occupied))
        · exact ⟨k, later, free⟩
      have ht : (testColour used start state).1 = true := by
        simp [testColour, occupied]
      have stepCount :
          (testColour used start state).2.observation.tests =
            state.observation.tests + 1 := rfl
      have ihResult := ih (start := start+1)
        (state := (testColour used start state).2) freeTail
      rw [stepCount] at ihResult
      simp only [chooseFrom, ht, if_true]
      omega
    · have ht : (testColour used start state).1 = false := by
        simp [testColour, occupied]
      have stepCount :
          (testColour used start state).2.observation.tests =
            state.observation.tests + 1 := rfl
      simp only [chooseFrom, ht, Bool.false_eq_true, if_false]
      rw [stepCount]
      omega

/-- For the actual greedy colour selection (starting at zero),
    selecting colour k requires exactly k+1 test events. -/
theorem chooseColour_tests {n : Nat} (used : List Nat)
    (state : State n profile) :
    (chooseColour used state).2.observation.tests =
      state.observation.tests + (chooseColour used state).1 + 1 := by
  have free : ∃ k ∈ List.range' 0 (used.length+1), k ∉ used := by
    simpa only [List.range_eq_range'] using aFreeCandidate used
  have result := chooseFrom_range_tests used 0 (used.length+1) state free
  simpa only [chooseColour, List.range_eq_range', Nat.add_zero] using result

end ColouringLab
