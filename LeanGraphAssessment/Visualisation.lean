import LeanGraphAssessment.Observers
import Lean.Widget.Commands

namespace ColouringLab

namespace ColouringView

structure Frame (n : Nat) where
  colouring : Colouring n
  assigned : Option (Verts n) := none
  caption : String := "All vertices uncoloured."
  current : Option (Verts n) := none
  inspected : Option (Verts n) := none
  encountered : List Nat := []
  candidate : Option Nat := none
  alreadyUsed : Option Bool := none
  event : Option (Event n) := none

-- Presentation only: six familiar fills, then golden-angle pastel hues.
-- There is no wraparound to a finite list. Hues can eventually look alike;
-- exact numerical class identifiers below, not swatches, identify the classes.
def palette (k : Nat) : String × String :=
  match k with
  | 0 => ("blue", "#4E79A7")
  | 1 => ("orange", "#F28E2B")
  | 2 => ("green", "#59A14F")
  | 3 => ("red", "#E15759")
  | 4 => ("purple", "#B07AA1")
  | 5 => ("teal", "#76B7B2")
  | _ =>
    let hue := k.toFloat * 137.50776405003785
    ("generated pastel", if hue.isFinite then s!"hsl({hue}, 65%, 80%)" else "#D1D5DB")
def swatch : Option Nat → String × String
  | none => ("uncoloured", "#E5E7EB")
  | some k => palette k

def classText : Option Nat → String
  | none => "uncoloured"
  | some k => s!"colour {k} ({(palette k).1})"

-- Only the original dark blue needs white; generated pastels use dark text.
def ink : Option Nat → String
  | some 0 => "#FFFFFF"
  | _ => "#111827"

-- Each transition consumes exactly one chronological event. Only assign changes fills.
def advance {n : Nat} (f : Frame n) (e : Event n) : Frame n :=
  let base := { f with
    assigned := none
    inspected := none
    candidate := none
    alreadyUsed := none
    event := some e }
  match e with
  | .startVertex v => { base with
      current := some v
      encountered := []
      caption := s!"Start colouring vertex {v.val}." }
  | .inspect v w k => { base with
      current := some v
      inspected := some w
      encountered := f.encountered ++ k.toList
      caption := s!"Inspect neighbour {w.val}: {match k with
        | none => "not yet coloured" | some c => s!"colour {c}"}." }
  | .testColour k used => { base with
      candidate := some k
      alreadyUsed := some used
      caption := s!"Try colour {k}: {if used then "already used" else "available"}." }
  | .assign v k => { base with
      colouring := put f.colouring v k
      current := some v
      assigned := some v
      caption := s!"Assign colour {k} to vertex {v.val}." }

def initialFrame (n : Nat) : Frame n := {colouring := fun _ => none}

def replay {n : Nat} (f : Frame n) : List (Event n) → List (Frame n)
  | [] => []
  | e :: rest => let next := advance f e; next :: replay next rest

def frames {n : Nat} (es : List (Event n)) : List (Frame n) :=
  initialFrame n :: replay (initialFrame n) es

def assignments {n : Nat} (es : List (Event n)) : List (Verts n) :=
  es.filterMap (fun e => match e with | .assign v _ => some v | _ => none)

-- These general replay facts apply to partial and repeated processing orders too.
theorem replay_length {n : Nat} (es : List (Event n)) (f : Frame n) :
    (replay f es).length = es.length := by
  induction es generalizing f with
  | nil => rfl
  | cons e es ih => simp [replay, ih]

theorem frames_length {n : Nat} (es : List (Event n)) :
    (frames es).length = 1 + es.length := by
  simp [frames, replay_length, Nat.add_comm]

theorem frames_initial {n : Nat} (es : List (Event n)) (v : Verts n) :
    (frames es).head?.bind (fun f => f.colouring v) = none := rfl

theorem advance_assignment {n : Nat} (f : Frame n) (v : Verts n) (k : Nat) :
    (advance f (.assign v k)).colouring = put f.colouring v k := rfl

theorem advance_nonassignment {n : Nat} (f : Frame n) (e : Event n)
    (h : ∀ v k, e ≠ .assign v k) : (advance f e).colouring = f.colouring := by
  cases e with
  | assign v k => exact (h v k rfl).elim
  | _ => rfl

-- Recover the exact event list, including repeated inspections, in order.
theorem replay_events {n : Nat} (es : List (Event n)) (f : Frame n) :
    (replay f es).filterMap Frame.event = es := by
  induction es generalizing f with
  | nil => rfl
  | cons e es ih => cases e <;> simp [replay, advance, ih]

theorem replay_highlights {n : Nat} (es : List (Event n)) (f : Frame n) :
    (replay f es).filterMap Frame.assigned = assignments es := by
  induction es generalizing f with
  | nil => rfl
  | cons e es ih => cases e <;> simp [replay, advance, assignments, ih]

theorem frames_highlights {n : Nat} (es : List (Event n)) :
    (frames es).filterMap Frame.assigned = assignments es := by
  simp [frames, initialFrame, replay_highlights]

def frameText {n : Nat} (f : Frame n) : String :=
  f.caption ++ "\n" ++ String.intercalate " | " ((List.finRange n).map (fun v =>
    s!"{v.val}={classText (f.colouring v)}{if f.assigned == some v then "*" else ""}"))

def otherEvents := (runGreedy trace graph order₂).observation.reverse

-- Presentation data, computed from the recorded events, not copied outcomes.
-- Plain JSON props are supported by Lean's #widget command on both toolchains.
structure DisplayFrame where
  caption : String
  colours : List String
  inks : List String
  -- Strings preserve arbitrarily large Nat identifiers across JSON/JavaScript.
  classLabels : List String
  assigned : Option Nat
  current : Option Nat
  inspected : Option Nat
  encountered : List String
  candidate : Option String
  alreadyUsed : Option Bool
  deriving Lean.ToJson, Lean.FromJson, DecidableEq

def displayFrame {n : Nat} (f : Frame n) : DisplayFrame :=
  ⟨f.caption, (List.finRange n).map (fun v => (swatch (f.colouring v)).2),
    (List.finRange n).map (fun v => ink (f.colouring v)),
    (List.finRange n).map (fun v => colourText (f.colouring v)), f.assigned.map Fin.val,
    f.current.map Fin.val, f.inspected.map Fin.val, f.encountered.map toString,
    f.candidate.map toString, f.alreadyUsed⟩

def widgetFrames : List (List DisplayFrame) :=
  [frames events, frames otherEvents].map (List.map displayFrame)

-- Undirected drawing assumes symmetric, loopfree adjacency. The proof arguments
-- prevent a directed/looped edit from silently becoming an undirected picture.
-- Keep only u<v and remove repeated pairs, even if a row contains duplicates.
def undirectedEdges {n : Nat} (G : FinGraph n) (_symmetric : G.Symmetric) (_loopfree : G.Loopfree) :
    List (List Nat) :=
  ((List.finRange n).flatMap (fun u => (G.neighbours u).filterMap (fun v =>
    if u.val < v.val then some [u.val, v.val] else none))).eraseDups

-- Endpoints are valid Verts n labels and strictly ordered, so no reversed pairs.
theorem edge_endpoints {n : Nat} (G : FinGraph n) (hs : G.Symmetric) (hl : G.Loopfree)
    (edge : List Nat) (h : edge ∈ undirectedEdges G hs hl) :
    ∃ u v : Verts n, u.val < v.val ∧ edge = [u.val, v.val] := by
  simp only [undirectedEdges, List.mem_eraseDups, List.mem_flatMap, List.mem_filterMap] at h
  obtain ⟨u, _, v, _, h⟩ := h
  split at h
  next ordered => exact ⟨u, v, ordered, (Option.some.inj h).symm⟩
  next => contradiction

def widgetEdges := undirectedEdges graph (by decide) (by decide)
example : widgetEdges = [[0,1],[0,2],[1,2],[1,3],[2,3],[2,4],[3,4]] := by decide

structure DisplayOrder where
  label : String
  frames : List DisplayFrame
  deriving Lean.ToJson, Lean.FromJson, DecidableEq

structure ViewerData where
  vertexCount : Nat
  edges : List (List Nat)
  orders : List DisplayOrder
  deriving Lean.ToJson, Lean.FromJson, DecidableEq

-- FinGraph, orders and traces all share Verts n. Each labelled order may be partial.
def viewerData {n : Nat} (G : FinGraph n) (symmetric : G.Symmetric) (loopfree : G.Loopfree)
    (orders : List (String × List (Verts n))) : ViewerData :=
  ⟨n, undirectedEdges G symmetric loopfree, orders.map (fun (label, order) =>
    ⟨label, (frames (runGreedy trace G order).observation.reverse).map displayFrame⟩)⟩

def stepperData := viewerData graph (by decide) (by decide)
  [("Order 1: 0,1,2,3,4", order₁), ("Order 2: 2,0,4,1,3", order₂)]
def stepperProps := Lean.toJson stepperData

-- Every frame has exactly n swatches and foregrounds, including n=0.
theorem displayFrame_size {n : Nat} (f : Frame n) :
    (displayFrame f).colours.length = n ∧ (displayFrame f).inks.length = n ∧
    (displayFrame f).classLabels.length = n := by
  simp [displayFrame]

-- Serialisation checks cover every field in all event-derived frames.
example : widgetFrames.map List.length = [34,37] := by decide
-- JSON decoding uses opaque library code, so check its executable round trips.
#eval show IO Unit from do
  unless (Lean.fromJson? (Lean.toJson widgetFrames)).toOption == some widgetFrames do
    throw (IO.userError "frame JSON round trip failed")
  unless (Lean.fromJson? stepperProps).toOption == some stepperData do
    throw (IO.userError "widget data round trip failed")
  let large : Frame 1 := {colouring := fun _ => some 9007199254740993, caption := "large identifier"}
  let encoded := Lean.toJson (displayFrame large)
  unless (encoded.getObjValAs? (List String) "classLabels").toOption ==
      some ["9007199254740993"] do
    throw (IO.userError "exact colour identifier lost in JSON")
example : ∀ es ∈ [events, otherEvents], ∀ f ∈ frames es,
    (displayFrame f).caption = f.caption ∧
    (displayFrame f).assigned = f.assigned.map Fin.val ∧
    (displayFrame f).colours.length = 5 ∧ (displayFrame f).inks.length = 5 := by decide

-- Candidate tests inherit the preceding vertex, and never assign a fill.
theorem test_context {n : Nat} (f : Frame n) (k : Nat) (used : Bool) :
    (advance f (.testColour k used)).current = f.current ∧
    (advance f (.testColour k used)).candidate = some k ∧
    (advance f (.testColour k used)).alreadyUsed = some used ∧
    (advance f (.testColour k used)).assigned = none := by
  exact ⟨rfl, rfl, rfl, rfl⟩

-- All vertex metadata is typed by Fin n before serialisation, even for n=0.
theorem displayFrame_vertices {n : Nat} (f : Frame n) :
    (∀ v ∈ (displayFrame f).current.toList, v < n) ∧
    (∀ v ∈ (displayFrame f).inspected.toList, v < n) ∧
    (∀ v ∈ (displayFrame f).assigned.toList, v < n) := by
  simp only [displayFrame]
  constructor
  · cases f.current <;> simp_all
  constructor
  · cases f.inspected <;> simp_all
  · cases f.assigned <;> simp_all

-- Focused checks use the real chronological trace, including separate acceptance/assignment.
example : ((frames events).drop 9 |>.take 4).map (fun f =>
    (f.current, f.candidate, f.alreadyUsed, f.assigned, f.colouring 1)) =
    [(some 1, none, none, none, none),
     (some 1, some 0, some true, none, none),
     (some 1, some 1, some false, none, none),
     (some 1, none, none, some 1, some 1)] := by decide
example : ((frames events).drop 7 |>.take 2).map (fun f =>
    (f.inspected, f.encountered, f.colouring 2, f.caption)) =
    [(some 0, [0], none, "Inspect neighbour 0: colour 0."),
     (some 2, [0], none, "Inspect neighbour 2: not yet coloured.")] := by decide

-- React keeps only the selected order and step. No colouring logic lives here.
@[widget_module]
def colouringStepper : Lean.Widget.Module where
  javascript := include_str "colouringStepper.js"

-- Concrete replay checks for both traces, separate from algorithm correctness.
abbrev replayChecks (es : List (Event 5)) (order : List (Verts 5)) : Prop :=
  (frames es).length = es.length + 1 ∧
  ((frames es).head?.map (fun f => display f.colouring)) = some (display (n := 5) (fun _ => none)) ∧
  ((frames es).getLast?.map (fun f => display f.colouring)) =
    some (display (runGreedy ignore graph order).colouring) ∧
  (frames es).filterMap (fun f => f.assigned) =
    es.filterMap (fun e => match e with | .assign v _ => some v | _ => none)
example : replayChecks events order₁ := by decide
example : replayChecks otherEvents order₂ := by decide
-- Check every assignment snapshot; advance_nonassignment covers intervening events.
example : (frames events).filterMap (fun f => f.assigned.map (fun _ => (List.finRange 5).map f.colouring)) =
    [[some 0,none,none,none,none],
     [some 0,some 1,none,none,none], [some 0,some 1,some 2,none,none],
     [some 0,some 1,some 2,some 0,none], [some 0,some 1,some 2,some 0,some 1]] := by decide
example : (frames otherEvents).filterMap (fun f => f.assigned.map (fun _ => (List.finRange 5).map f.colouring)) =
    [[none,none,some 0,none,none],
     [some 1,none,some 0,none,none], [some 1,none,some 0,none,some 1],
     [some 1,some 2,some 0,none,some 1], [some 1,some 2,some 0,some 3,some 1]] := by decide

end ColouringView

-- The SAME widget works for graph families. Change sizes/orders only in Lean.
namespace ColouringView

def pathData := viewerData (path 8) (by decide) (by decide)
  [("Ascending path", List.finRange 8), ("Partial: 0,2,4", [0,2,4]), ("No assignments", [])]
def completeData := viewerData (complete 6) (by decide) (by decide)
  [("Ascending complete graph", List.finRange 6)]
def emptyData := viewerData (path 0) (by decide) (by decide) [("Empty order", [])]
def singletonData := viewerData (complete 1) (by decide) (by decide) [("Singleton", [0])]

-- Concrete family checks supplement the general replay/size/endpoint theorems.
def dataChecks {n : Nat} (G : FinGraph n) (hs : G.Symmetric) (hl : G.Loopfree)
    (order : List (Verts n)) : Bool :=
  let data := viewerData G hs hl [("test", order)]
  let fs := frames (runGreedy trace G order).observation.reverse
  data.vertexCount == n &&
    (display (runGreedy ignore G order).colouring == display (runGreedy profile G order).colouring) &&
    (display (runGreedy ignore G order).colouring == display (runGreedy trace G order).colouring) &&
    (fs.filterMap Frame.event == (runGreedy trace G order).observation.reverse) &&
    (fs.getLast?.map (fun f => display f.colouring) == some (display (runGreedy ignore G order).colouring)) &&
    data.orders.all (fun o => o.frames.all (fun f =>
      f.colours.length == n && f.inks.length == n && f.classLabels.length == n &&
      [f.current, f.inspected, f.assigned].all (fun v => v.toList.all (fun w => w < n)))) &&
    data.edges.all (fun edge => edge.length == 2 && edge.all (fun v => v < n))

example : pathData.edges.length = 7 ∧ (pathData.orders.map (fun o => o.frames.length)) =
    [43,15,1] := by decide
example : completeData.edges.length = 15 ∧
    completeData.orders.map (fun o => o.frames.length) = [64] := by decide
-- In K₆ all six classes must remain distinct in BOTH fills and identifiers.
example : (completeData.orders.head?.bind (fun o => o.frames.getLast?)).map
    (fun f => (f.colours.eraseDups.length, f.classLabels)) =
    some (6, ["0","1","2","3","4","5"]) := by decide
example : emptyData.vertexCount = 0 ∧ emptyData.edges = [] ∧
    emptyData.orders.map (fun o => o.frames.length) = [1] := by decide
example : singletonData.vertexCount = 1 ∧ singletonData.edges = [] ∧
    singletonData.orders.map (fun o => o.frames.length) = [4] := by decide
example : dataChecks (path 8) (by decide) (by decide) (List.finRange 8) ∧
    dataChecks (path 8) (by decide) (by decide) [0,2,4] ∧
    dataChecks (path 8) (by decide) (by decide) [] ∧
    dataChecks (complete 6) (by decide) (by decide) (List.finRange 6) ∧
    dataChecks (path 0) (by decide) (by decide) [] ∧
    dataChecks (complete 1) (by decide) (by decide) [0] ∧
    dataChecks (path 2) (by decide) (by decide) [0,1] ∧
    dataChecks (n := 3) ⟨fun _ => []⟩ (by decide) (by decide) [0,1,2] := by decide
example : undirectedEdges (n := 2) ⟨fun v => if v == 0 then [1,1] else [0,0]⟩
    (by decide) (by decide) = [[0,1]] := by decide
-- Repeated neighbour entries remain separate events; repeated processing retains old fills.
def repeatedGraph : FinGraph 2 := ⟨fun v => if v == 0 then [1,1] else [0,0]⟩
def repeatedData := viewerData repeatedGraph (by decide) (by decide) [("Repeated", [0,1,0])]
example : dataChecks repeatedGraph (by decide) (by decide) [0,1,0] := by decide
example : (frames (runGreedy trace repeatedGraph [0,1,0]).observation.reverse).filterMap
    (fun f => f.inspected.map (fun w => (w, f.encountered))) =
    [(1, []), (1, []), (0, [0]), (0, [0,0]), (1, [1]), (1, [1,1])] := by decide
#eval show IO Unit from do
  for data in [stepperData, pathData, completeData, emptyData, singletonData, repeatedData] do
    unless (Lean.fromJson? (Lean.toJson data)).toOption == some data do
      throw (IO.userError "family widget JSON round trip failed")
end ColouringView

end ColouringLab
