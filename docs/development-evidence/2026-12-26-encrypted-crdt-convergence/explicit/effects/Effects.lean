-- Direct insertions versus a complete declared prefix on the three-edit trace.
-- Inputs are authenticated immutable claims with genuine IDs and well-formed
-- references. No assumption of delivery or fairness. One root field.
namespace Effects

inductive Verdict where
  | absent | unproved | denied | waiting | blocked | accepted
  deriving DecidableEq, Repr
open Verdict

-- An event includes its occurrence and the grant slot required for that event.
structure Key where
  event : Nat
  grant : Nat
  deriving DecidableEq

structure Evidence where
  has : Nat → Bool
  permission : Nat → Option Bool
  excluded : Nat → Bool
  withdrawn : Bool

-- The extra observation on a start insertion is a distinct signed contract.
-- 'start' is the direct contract. Both target the root regardless of history.
inductive Action where
  | start (k : Key)
  | after (k : Key) (anchor : Action)
  | startObserving (k : Key) (past : Action)

def key : Action → Key
  | .start k | .after k _ | .startObserving k _ => k

def target : Action → Option Nat
  | .after _ a => some (key a).event
  | _ => none

def needs : Action → List Key
  | .start k => [k]
  | .after k a | .startObserving k a => k :: needs a

def gate (e : Evidence) (k : Key) (prior : Verdict) : Verdict :=
  if !e.has k.event then absent
  else match e.permission k.grant with
  | none => unproved
  | some allowed =>
    if !allowed || e.excluded k.event then denied
    else match prior with
    | .denied | .blocked => blocked
    | .accepted => accepted
    | _ => waiting

def decide (e : Evidence) : Action → Verdict
  | .start k => gate e k accepted
  | .after k a | .startObserving k a => gate e k (decide e a)

def admittedTarget (e : Evidence) (a : Action) : Option (Option Nat) :=
  if decide e a = accepted then some (target a) else none

def agree (e f : Evidence) (k : Key) :=
  e.has k.event = f.has k.event ∧ e.permission k.grant = f.permission k.grant ∧
  e.excluded k.event = f.excluded k.event

theorem sameGate {e f : Evidence} {k : Key} (h : agree e f k) (v : Verdict) :
    gate e k v = gate f k v := by
  unfold gate
  rw [h.1, h.2.1, h.2.2]

-- The policy inputs needed for every named creation are derived recursively.
-- Hidden state is separate. A restriction on the field may still hide it.
theorem locality (e f : Evidence) (a : Action)
    (h : ∀ k ∈ needs a, agree e f k) : decide e a = decide f a := by
  induction a with
  | start k => exact sameGate (h k (by simp [needs])) _
  | after k a ih | startObserving k a ih =>
    have inner := ih (fun i hi => h i (by simp [needs, hi]))
    simp only [decide, inner]
    exact sameGate (h k (by simp [needs])) _

theorem stableTarget (e f : Evidence) (a : Action)
    (h : ∀ k ∈ needs a, agree e f k) :
    admittedTarget e a = admittedTarget f a := by
  simp only [admittedTarget, locality e f a h]

-- Positive availability, to exclude a constant-rejection implementation.
theorem independent (e : Evidence) (k : Key) (p : e.has k.event = true)
    (g : e.permission k.grant = some true) (d : e.excluded k.event = false) :
    admittedTarget e (.start k) = some none := by
  simp [admittedTarget, decide, gate, p, g, d, target]

theorem realLoss (e : Evidence) (k : Key) (a : Action) (p : e.has k.event = true)
    (g : e.permission k.grant = some true) (d : e.excluded k.event = false)
    (lost : decide e a = denied) : decide e (.after k a) = blocked := by
  simp [decide, gate, p, g, d, lost]

def x := Action.start ⟨0,3⟩
def z := Action.after ⟨1,4⟩ x
def r := Action.start ⟨2,4⟩
def full := Action.startObserving ⟨2,4⟩ z

def atCut (m : Nat) : Evidence where
  has := m.testBit
  permission := fun k => if m.testBit k then some (k != 3 || m.testBit 5) else none
  excluded := fun i => i == 0 && m.testBit 6
  withdrawn := m.testBit 7

def label : Verdict → String
  | absent => "absent"
  | unproved => "unproved"
  | denied => "denied"
  | waiting => "waiting"
  | blocked => "blocked"
  | accepted => "accepted"

-- Independent editorial oracle for this trace only. No RGA code here.
def display (e : Evidence) (last : Action) : String :=
  let showIf := fun a c => if decide e a = accepted then c else ""
  if e.withdrawn then "-" else showIf last "r" ++ showIf x "x" ++ showIf z "z"

-- Same location, different evidence. Change a real dependency and a
-- withdrawal separately. Denied x, then missing x, then visible again.
example : decide (atCut 31) r = accepted ∧ decide (atCut 31) full = blocked ∧
    decide (atCut 31) z = blocked := by decide
example : decide (atCut 62) full = waiting ∧ decide (atCut 63) full = accepted := by decide
example : display (atCut 63) r = "rxz" ∧ display (atCut 191) r = "-" := by decide

def row (m : Nat) (mode : String) : String :=
  let e := atCut m
  let last := if mode == "direct" then r else full
  String.intercalate "," [mode,toString m,label (decide e x),label (decide e z),
    label (decide e last),display e last]
end Effects

def main : IO Unit := do
  for mode in ["direct","heads","cursor"] do
    for m in List.range 256 do
      IO.println (Effects.row m mode)
