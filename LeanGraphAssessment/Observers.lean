import LeanGraphAssessment.GreedyColouring

namespace ColouringLab

abbrev trace {n : Nat} : Observer (Event n) where
  State := List (Event n)
  initial := []
  observe events e := e :: events
def events := (runGreedy trace graph order₁).observation.reverse
-- Reverse once to present events chronologically.

structure Profile where
  starts : Nat := 0
  inspections : Nat := 0
  tests : Nat := 0
  assignments : Nat := 0
  deriving Repr, DecidableEq

abbrev profile {n : Nat} : Observer (Event n) where
  State := Profile
  initial := {}
  observe p e := match e with
    | .startVertex _ => {p with starts := p.starts+1}
    | .inspect _ _ _ => {p with inspections := p.inspections+1}
    | .testColour _ _ => {p with tests := p.tests+1}
    | .assign _ _ => {p with assignments := p.assignments+1}

-- S,I,T,A and αS+βI+γT+δA; change weights without editing greedy.
def cost (p : Profile) (α β γ δ : Nat) :=
  α*p.starts + β*p.inspections + γ*p.tests + δ*p.assignments
def p₁ := (runGreedy profile graph order₁).observation
def p₂ := (runGreedy profile graph order₂).observation

-- Concrete reference regressions; the editable experiments use myGraph instead.
example : proper graph (runGreedy ignore graph order₁).colouring := by decide
example : proper graph (runGreedy ignore graph order₂).colouring := by decide
example : order₁.Perm (List.finRange 5) := by decide
example : order₂.Perm (List.finRange 5) := by decide

-- Concrete, kernel-checked regressions, not a general independence theorem.
example : display (runGreedy ignore graph order₁).colouring = display (runGreedy trace graph order₁).colouring ∧
    display (runGreedy trace graph order₁).colouring = display (runGreedy profile graph order₁).colouring := by decide
example : display (runGreedy ignore graph order₂).colouring = display (runGreedy trace graph order₂).colouring ∧
    display (runGreedy trace graph order₂).colouring = display (runGreedy profile graph order₂).colouring := by decide
example : events.foldl profile.observe {} = p₁ := by decide
example : (runGreedy trace graph order₂).observation.reverse.foldl profile.observe {} = p₂ := by decide
example : coloursUsed (runGreedy ignore graph order₁).colouring = 3 ∧
    coloursUsed (runGreedy ignore graph order₂).colouring = 4 := by decide
-- Loops/repeated rows and repeated order entries execute, without implying properness.
example : (runGreedy profile (n := 1) ⟨fun _ => [0,0]⟩ [0,0]).observation =
    ⟨2,4,3,2⟩ := by decide
example : p₁ = ⟨5,14,9,5⟩ ∧ p₂ = ⟨5,14,12,5⟩ := by decide
example : (cost p₁ 1 1 1 1, cost p₂ 1 1 1 1) = (33,36) := by decide
example : (cost p₁ 1 2 5 1, cost p₂ 1 2 5 1) = (83,98) := by decide

-- A text viewer interpreting the actual trace, never recolouring the graph.
def colourText : Option Nat → String
  | none => "uncoloured"
  | some k => toString k

def view {n : Nat} (es : List (Event n)) : List String :=
  (es.foldl (fun (state : Colouring n × List String) e =>
    let (c, lines) := state
    let (c', line) := match e with
      | .startVertex v => (c, s!"start vertex {v.val}")
      | .inspect v w k => (c, s!"vertex {v.val}: inspect {w.val}: {colourText k}")
      | .testColour k used => (c, s!"test {k}: {if used then "rejected" else "available"}")
      | .assign v k =>
        let c' := put c v k
        (c', s!"assign {v.val} := {k}; state {repr (display c')}")
    (c', line :: lines)) ((fun _ => none), [])).2.reverse
-- A richer renderer should consume these same events; no widget is required.

-- A list of k entries cannot contain all k+1 distinct candidate colours.
theorem aFreeCandidate (used : List Nat) :
    ∃ k ∈ List.range (used.length+1), k ∉ used := by
  classical
  apply Classical.byContradiction
  intro h
  have subset : List.range (used.length+1) ⊆ used := by
    intro k hk
    apply Classical.byContradiction
    intro absent
    exact h ⟨k, hk, absent⟩
  have bound := List.nodup_range.length_le_of_subset subset
  simp only [List.length_range] at bound
  omega

-- When candidates include a free colour, the result belongs to the list and
-- is unused. The proof rules out the empty case on the successful search path.
theorem chooseFrom_findsFree {n : Nat} {observer : Observer (Event n)}
    (used candidates : List Nat) (state : State n observer)
    (h : ∃ k ∈ candidates, k ∉ used) :
    (chooseFrom used candidates state).1 ∈ candidates ∧
    (chooseFrom used candidates state).1 ∉ used := by
  induction candidates generalizing state with
  | nil => simp at h
  | cons k rest ih =>
    by_cases occupied : k ∈ used
    · have tailFree : ∃ j ∈ rest, j ∉ used := by
        obtain ⟨j, hj, free⟩ := h
        rcases List.mem_cons.mp hj with same | later
        · exact False.elim (free (same ▸ occupied))
        · exact ⟨j, later, free⟩
      have result := ih (testColour used k state).2 tailFree
      simpa [chooseFrom, testColour, occupied] using
        And.intro (List.mem_cons_of_mem k result.1) result.2
    · simp [chooseFrom, testColour, occupied]

-- The fallback is used.length+1, so this bound formally excludes returning it.
-- The code tests candidates in increasing order and stops at the first free one.
theorem chooseColour_spec {n : Nat} {observer : Observer (Event n)}
    (used : List Nat) (state : State n observer) :
    (chooseColour used state).1 ≤ used.length ∧
    (chooseColour used state).1 ∉ used := by
  have found := chooseFrom_findsFree used _ state (aFreeCandidate used)
  simpa only [chooseColour, List.mem_range, Nat.lt_succ_iff] using found

-- Exactly one inspection per entry in a scanned row, with no graph hypotheses.
theorem inspectEntries_count {n : Nat} (v : Verts n) (row : List (Verts n))
    (state : State n profile) :
    (inspectEntries v row state).2.observation.inspections =
      state.observation.inspections + row.length := by
  induction row generalizing state with
  | nil => simp [inspectEntries]
  | cons w rest ih =>
    cases colour : state.colouring w <;>
      simp only [inspectEntries, colour] <;>
      rw [ih] <;>
      simp [profile, Nat.add_comm, Nat.add_left_comm]

-- Lean 4.33.1 predates these newer names. Local, directly proved versions
-- supply the conditional rewrites used by the inspection-count proof.
private theorem ite_eq_left {p : Prop} [Decidable p] {α : Sort u} {a b : α}
    (h : p) : (if p then a else b) = a := by
  cases ‹Decidable p› with
  | isTrue _ => rfl
  | isFalse hn => exact (hn h).elim

private theorem ite_eq_right {p : Prop} [Decidable p] {α : Sort u} {a b : α}
    (h : ¬ p) : (if p then a else b) = b := by
  cases ‹Decidable p› with
  | isTrue hp => exact (h hp).elim
  | isFalse _ => rfl

-- Candidate tests do not count as neighbour inspections.
theorem chooseFrom_count {n : Nat} (used candidates : List Nat)
    (state : State n profile) :
    (chooseFrom used candidates state).2.observation.inspections =
      state.observation.inspections := by
  induction candidates generalizing state with
  | nil => rfl
  | cons k rest ih =>
    simp only [chooseFrom]
    by_cases occupied : (testColour used k state).1 = true
    · rw [ite_eq_left occupied]
      exact ih _
    · rw [ite_eq_right occupied]
      rfl

-- The representation identity holds even for directed data, loops and repeats.
theorem greedy_inspections {n : Nat} (G : FinGraph n) (order : List (Verts n))
    (state : State n profile) :
    (greedy G order state).observation.inspections =
      state.observation.inspections + (order.map G.outDegree).sum := by
  induction order generalizing state with
  | nil => simp [greedy]
  | cons v rest ih =>
    simp only [greedy]
    rw [ih]
    change (chooseFrom _ _ (inspectNeighbours G v (startVertex v state)).2).2.observation.inspections + _ = _
    rw [chooseFrom_count]
    unfold inspectNeighbours
    rw [inspectEntries_count]
    simp [startVertex, profile, FinGraph.outDegree, Nat.add_comm, Nat.add_left_comm]

theorem runGreedy_inspections {n : Nat} (G : FinGraph n) (order : List (Verts n)) :
    (runGreedy profile G order).observation.inspections = (order.map G.outDegree).sum := by
  simpa [runGreedy, profile] using greedy_inspections G order ⟨(fun _ => none), {}⟩

theorem runGreedy_all_inspections {n : Nat} (G : FinGraph n) :
    (runGreedy profile G (List.finRange n)).observation.inspections = G.totalOutDegree :=
  runGreedy_inspections G (List.finRange n)

-- A permutation changes only the order of summation, not its value.
theorem runGreedy_permutation_inspections {n : Nat} (G : FinGraph n) (order : List (Verts n))
    (h : order.Perm (List.finRange n)) :
    (runGreedy profile G order).observation.inspections = G.totalOutDegree := by
  rw [runGreedy_inspections]
  have sumInvariant {xs ys : List Nat} (hp : xs.Perm ys) : xs.sum = ys.sum := by
    induction hp with
    | nil => rfl
    | cons a _ ih => simpa using congrArg (a + ·) ih
    | swap a b rest => simp [Nat.add_left_comm]
    | trans _ _ ih₁ ih₂ => exact ih₁.trans ih₂
  exact sumInvariant (h.map G.outDegree)

example : (runGreedy profile (complete 5) (List.finRange 5)).observation =
    ⟨5,20,15,5⟩ := by decide

end ColouringLab
