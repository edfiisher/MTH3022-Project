import LeanGraphAssessment.Graph

namespace ColouringLab

inductive Event (n : Nat) where
  | startVertex (v : Verts n)
  | inspect (v neighbour : Verts n) (colour : Option Nat)
  | testColour (candidate : Nat) (alreadyUsed : Bool)
  | assign (v : Verts n) (colour : Nat)
  deriving Repr, DecidableEq

structure Observer (E : Type) where
  State : Type
  initial : State
  observe : State → E → State

-- The observer carries its observation type; State is indexed by that observer.
-- Helpers infer it from the typed state. Only runGreedy selects an observer explicitly.
-- Each helper changes the observation but never reads it to choose a colour.
structure State (n : Nat) (observer : Observer (Event n)) where
  colouring : Colouring n
  observation : observer.State

def startVertex {n : Nat} {observer : Observer (Event n)}
    (v : Verts n) (state : State n observer) : State n observer :=
  {state with observation := observer.observe state.observation (.startVertex v)}

-- Traverse the actual stored list, emitting one event per entry, even repeats.
def inspectEntries {n : Nat} {observer : Observer (Event n)} (v : Verts n) :
    List (Verts n) → State n observer → List Nat × State n observer
  | [], state => ([], state)
  | w :: rest, state =>
    let colour := state.colouring w
    let state := {state with observation := observer.observe state.observation (.inspect v w colour)}
    let (used, state) := inspectEntries v rest state
    match colour with
    | none => (used, state)
    | some k => (k :: used, state)

def inspectNeighbours {n : Nat} {observer : Observer (Event n)}
    (G : FinGraph n) (v : Verts n) (state : State n observer) :=
  inspectEntries v (G.neighbours v) state

def testColour {n : Nat} {observer : Observer (Event n)}
    (used : List Nat) (candidate : Nat) (state : State n observer) : Bool × State n observer :=
  let occupied := used.contains candidate
  (occupied, {state with observation := observer.observe state.observation (.testColour candidate occupied)})

-- Bounded enumeration makes termination transparent, even with repeated colours.
-- k entries cannot contain all k+1 distinct candidates 0,...,k.
-- Hence chooseColour never exhausts its candidates: see chooseColour_spec in Observers.lean.
def chooseFrom {n : Nat} {observer : Observer (Event n)} (used : List Nat) :
    List Nat → State n observer → Nat × State n observer
  | [], state => (used.length+1, state) -- unreachable from chooseColour
  | candidate :: rest, state =>
    let (occupied, state) := testColour used candidate state
    if occupied then chooseFrom used rest state else (candidate, state)

def chooseColour {n : Nat} {observer : Observer (Event n)}
    (used : List Nat) (state : State n observer) :=
  chooseFrom used (List.range (used.length+1)) state

def assignColour {n : Nat} {observer : Observer (Event n)}
    (v : Verts n) (k : Nat) (state : State n observer) : State n observer :=
  {colouring := put state.colouring v k
   observation := observer.observe state.observation (.assign v k)}

-- The central algorithm: four meaningful operations, repeated over the order.
def greedy {n : Nat} {observer : Observer (Event n)}
    (G : FinGraph n) : List (Verts n) → State n observer → State n observer
  | [], state => state
  | v :: remaining, state =>
    let state := startVertex v state
    let (used, state) := inspectNeighbours G v state
    let (colour, state) := chooseColour used state
    let state := assignColour v colour state
    greedy G remaining state

abbrev ignore {n : Nat} : Observer (Event n) where
  State := Unit
  initial := ()
  observe s _ := s

/-- Initialise an empty colouring and the observer, then execute greedy. -/
def runGreedy {n : Nat} (observer : Observer (Event n))
    (G : FinGraph n) (order : List (Verts n)) : State n observer :=
  greedy G order ⟨(fun _ => none), observer.initial⟩

end ColouringLab
