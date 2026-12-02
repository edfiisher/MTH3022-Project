import LeanGraphAssessment.FinalColourIdentity

namespace ColouringLab

/-- The two colour maps agree after transport and the standard profiles agree. -/
def TransportedState {n : Nat} (f : Verts n → Verts n)
    (s t : State n profile) : Prop :=
  (∀ v, s.colouring v = t.colouring (f v)) ∧ s.observation = t.observation

private theorem inspectEntries_profile_form {n : Nat} (v : Verts n)
    (row : List (Verts n)) (s : State n profile) :
    inspectEntries v row s =
      (row.filterMap s.colouring,
       {s with observation :=
          {s.observation with inspections := s.observation.inspections + row.length}}) := by
  induction row generalizing s with
  | nil => cases s; simp [inspectEntries]
  | cons w rest ih =>
    cases h : s.colouring w <;>
      simp only [inspectEntries, h] <;>
      rw [ih] <;>
      simp [profile, List.filterMap, h, Nat.add_assoc, Nat.add_comm, Nat.add_left_comm]

private theorem filterMap_transport {n : Nat} (f : Verts n → Verts n)
    (s t : State n profile) (h : TransportedState f s t)
    (row : List (Verts n)) :
    row.filterMap s.colouring = (row.map f).filterMap t.colouring := by
  induction row with
  | nil => rfl
  | cons v rest ih => simp [List.filterMap, h.1 v, ih]

private theorem start_transport {n : Nat} (f : Verts n → Verts n)
    (v : Verts n) (s t : State n profile) (h : TransportedState f s t) :
    TransportedState f (startVertex v s) (startVertex (f v) t) := by
  constructor
  · exact h.1
  · simp [startVertex, profile, h.2]

private theorem test_transport {n : Nat} (f : Verts n → Verts n)
    (used other : List Nat) (k : Nat)
    (s t : State n profile) (h : TransportedState f s t) :
    TransportedState f (testColour used k s).2 (testColour other k t).2 := by
  constructor
  · exact h.1
  · simp [testColour, profile, h.2]

private theorem chooseFrom_transport {n : Nat} (f : Verts n → Verts n)
    {used other : List Nat} (hu : used.Perm other)
    (candidates : List Nat) (s t : State n profile)
    (h : TransportedState f s t) :
    (chooseFrom used candidates s).1 = (chooseFrom other candidates t).1 ∧
    TransportedState f (chooseFrom used candidates s).2
      (chooseFrom other candidates t).2 := by
  induction candidates generalizing s t with
  | nil =>
    exact ⟨congrArg (· + 1) hu.length_eq, h⟩
  | cons k rest ih =>
    have hs := test_transport f used other k s t h
    by_cases occupied : k ∈ used
    · have occupied' : k ∈ other := hu.mem_iff.mp occupied
      have ht : (testColour used k s).1 = true := by simp [testColour, occupied]
      have ht' : (testColour other k t).1 = true := by simp [testColour, occupied']
      simpa only [chooseFrom, ht, ht', if_true] using
        ih (testColour used k s).2 (testColour other k t).2 hs
    · have occupied' : k ∉ other := fun hk => occupied (hu.mem_iff.mpr hk)
      have ht : (testColour used k s).1 = false := by simp [testColour, occupied]
      have ht' : (testColour other k t).1 = false := by simp [testColour, occupied']
      simpa only [chooseFrom, ht, ht', Bool.false_eq_true, if_false] using
        And.intro (rfl : k = k) hs

private theorem chooseColour_transport {n : Nat} (f : Verts n → Verts n)
    {used other : List Nat} (hu : used.Perm other)
    (s t : State n profile) (h : TransportedState f s t) :
    (chooseColour used s).1 = (chooseColour other t).1 ∧
    TransportedState f (chooseColour used s).2 (chooseColour other t).2 := by
  unfold chooseColour
  rw [hu.length_eq]
  exact chooseFrom_transport f hu _ s t h

private theorem assign_transport {n : Nat} (f : Verts n → Verts n)
    (hf : ∀ u v, f u = f v → u = v)
    (v : Verts n) (k : Nat) (s t : State n profile)
    (h : TransportedState f s t) :
    TransportedState f (assignColour v k s) (assignColour (f v) k t) := by
  constructor
  · intro w
    by_cases eq : w = v
    · subst w
      simp [assignColour, put]
    · have neq : f w ≠ f v := fun he => eq (hf w v he)
      simp [assignColour, put, eq, neq, h.1 w]
  · simp [assignColour, profile, h.2]

/-- Transport the entire order and each adjacency row, allowing arbitrary
    permutations of the transported row. Then the greedy colouring and
    all four standard profile counters agree. No simplicity assumption:
    row multiplicities are preserved by the hypothesis. -/
theorem greedy_transport_profile {n : Nat} (G H : FinGraph n)
    (f : Verts n → Verts n) (hf : ∀ u v, f u = f v → u = v)
    (hrow : ∀ v, ((G.neighbours v).map f).Perm (H.neighbours (f v)))
    (order : List (Verts n)) (s t : State n profile)
    (hs : TransportedState f s t) :
    TransportedState f (greedy G order s) (greedy H (order.map f) t) := by
  induction order generalizing s t with
  | nil => exact hs
  | cons v rest ih =>
    let a := startVertex v s
    let b := startVertex (f v) t
    have hab : TransportedState f a b := start_transport f v s t hs
    have hlen : (G.neighbours v).length = (H.neighbours (f v)).length := by
      simpa using (hrow v).length_eq
    have hused : ((inspectNeighbours G v a).1).Perm
        ((inspectNeighbours H (f v) b).1) := by
      simp only [inspectNeighbours, inspectEntries_profile_form]
      rw [filterMap_transport f a b hab (G.neighbours v)]
      exact (hrow v).filterMap b.colouring
    have hinspect : TransportedState f (inspectNeighbours G v a).2
        (inspectNeighbours H (f v) b).2 := by
      simp only [inspectNeighbours, inspectEntries_profile_form]
      constructor
      · exact hab.1
      · simp [hab.2, hlen]
    have hc := chooseColour_transport f hused _ _ hinspect
    have ha := assign_transport f hf v
      (chooseColour (inspectNeighbours G v a).1 (inspectNeighbours G v a).2).1
      _ _ hc.2
    rw [hc.1] at ha
    -- Rewrite both assigned colours to the same value, then apply the induction hypothesis.
    simp only [greedy, List.map_cons]
    change TransportedState f
      (greedy G rest (assignColour v _ _))
      (greedy H (rest.map f) (assignColour (f v) _ _))
    rw [hc.1]
    exact ih _ _ ha

theorem runGreedy_transport_profile {n : Nat} (G H : FinGraph n)
    (f : Verts n → Verts n) (hf : ∀ u v, f u = f v → u = v)
    (hrow : ∀ v, ((G.neighbours v).map f).Perm (H.neighbours (f v)))
    (order : List (Verts n)) :
    TransportedState f (runGreedy profile G order)
      (runGreedy profile H (order.map f)) := by
  exact greedy_transport_profile G H f hf hrow order _ _
    ⟨fun _ => rfl, rfl⟩

end ColouringLab
