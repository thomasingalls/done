-- Direct insertions. Earlier identity checks, decoding, exact parent bindings
-- and grant-to-actor associations are assumptions. No assumptions about
-- delivery or a total order. Only the *display* of the active view is modeled.
namespace Retire

abbrev Id := Nat
structure Atom where
  id : Id
  slot : Nat

-- Fixed edge to an exact insertion, or to the root. No guessed ancestors.
inductive Chain where
  | root (a : Atom)
  | child (a : Atom) (parent : Chain)

def top : Chain → Atom
  | .root a | .child a _ => a

structure Facts where
  seen : Id → Prop
  grant : Nat → Option Bool
  denied : Id → Prop
  bad : Id → Prop
  -- Authenticated, correctly addressed delete by the given grant slot.
  delete : Id → Nat → Prop
  withdrawn : Prop

-- One field. A slot never changes its answer once known. A newly discovered
-- control may further restrict effects. No retractions or re-use of IDs.
structure Extends (e f : Facts) : Prop where
  seen : ∀ i, e.seen i → f.seen i
  grant : ∀ i b, e.grant i = some b → f.grant i = some b
  deny : ∀ i, e.denied i → f.denied i
  invalid : ∀ i, e.bad i → f.bad i
  delete : ∀ i s, e.delete i s → f.delete i s
  hide : e.withdrawn → f.withdrawn

def admittedHere (e : Facts) (a : Atom) :=
  e.seen a.id ∧ e.grant a.slot = some true ∧ ¬ e.denied a.id ∧ ¬ e.bad a.id

def possibleHere (e : Facts) (a : Atom) :=
  e.grant a.slot ≠ some false ∧ ¬ e.denied a.id ∧ ¬ e.bad a.id

def admitted (e : Facts) : Chain → Prop
  | .root a => admittedHere e a
  | .child a p => admittedHere e a ∧ admitted e p

-- Absence or a missing grant alone never supplies a permanent refusal.
def possible (e : Facts) : Chain → Prop
  | .root a => possibleHere e a
  | .child a p => possibleHere e a ∧ possible e p

def tombstone (e : Facts) (i : Id) :=
  ∃ slot, e.delete i slot ∧ e.grant slot = some true

def visible (e : Facts) (c : Chain) :=
  admitted e c ∧ ¬ tombstone e (top c).id ∧ ¬ e.withdrawn

def keep (e : Facts) (c : Chain) :=
  possible e c ∧ ¬ tombstone e (top c).id ∧ ¬ e.withdrawn

theorem earlierPossible {e f : Facts} (h : Extends e f) (a : Atom)
    (ok : admittedHere f a) : possibleHere e a := by
  obtain ⟨_, grant, allowed, valid⟩ := ok
  refine ⟨?_, fun d => allowed (h.deny _ d), fun b => valid (h.invalid _ b)⟩
  intro refused
  have contra := h.grant _ _ refused
  rw [grant] at contra
  contradiction

theorem ancestors {e f : Facts} (h : Extends e f) (c : Chain)
    (ok : admitted f c) : possible e c := by
  induction c with
  | root a => exact earlierPossible h a ok
  | child a p ih => exact ⟨earlierPossible h a ok.1, ih ok.2⟩

theorem needed {e f : Facts} (h : Extends e f) (c : Chain)
    (showing : visible f c) : keep e c := by
  obtain ⟨eligible, live, allowed⟩ := showing
  refine ⟨ancestors h c eligible, ?_, fun gone => allowed (h.hide gone)⟩
  rintro ⟨slot, erased, permitted⟩
  exact live ⟨slot, h.delete _ _ erased, h.grant _ _ permitted⟩

-- Arbitrary future list order. The structural interpreter and exact creation
-- directory must be justified separately. Payloads never determine admission.
noncomputable section
open Classical
def retire (e : Facts) (payload : Chain → Option Nat) (c : Chain) : Option Nat :=
  if e.seen (top c).id ∧ ¬ keep e c then none else payload c

def display (f : Facts) (payload : Chain → Option Nat) (rows : List Chain) :=
  rows.filterMap (fun c => if visible f c then payload c else none)

theorem displayAfterCut {e f : Facts} (h : Extends e f) (rows : List Chain)
    (payload : Chain → Option Nat) :
    display f (retire e payload) rows = display f payload rows := by
  unfold display
  have eq : (fun c => if visible f c then retire e payload c else none) =
      (fun c => if visible f c then payload c else none) := by
    funext c
    by_cases v : visible f c
    · simp [v, retire, needed h c v]
    · simp [v]
  rw [eq]

theorem repeated (f : Facts) (rows : List Chain) (payload : Chain → Option Nat)
    (cuts : List Facts) (stable : ∀ e ∈ cuts, Extends e f) :
    display f (cuts.foldl (fun p e => retire e p) payload) rows =
      display f payload rows := by
  induction cuts generalizing payload with
  | nil => rfl
  | cons e rest ih =>
    rw [List.foldl_cons, ih _ (fun i hi => stable i (by simp [hi]))]
    exact displayAfterCut (stable e (by simp)) _ _
end

-- A deleted parent does not block a live child. With a real exclusion it does.
def x : Chain := .root ⟨0,0⟩
def z : Chain := .child ⟨1,1⟩ x
def base : Facts where
  seen := fun _ => True
  grant := fun _ => some true
  denied := fun _ => False
  bad := fun _ => False
  delete := fun i s => i = 0 ∧ s = 1
  withdrawn := False

example : ¬ visible base x ∧ visible base z := by
  simp [visible, x, z, top, admitted, admittedHere, tombstone, base]
example : ¬ visible { base with denied := fun i => i = 0 } z := by
  simp [visible, x, z, admitted, admittedHere]
-- A real missing witness. Dropping every letter absent from today's display
-- loses z in a permitted extension, even when x itself never becomes visible.
def missing : Facts := { base with seen := fun i => i ≠ 0 }
example : Extends missing base ∧ ¬ visible missing z ∧ keep missing z ∧ visible base z := by
  refine ⟨⟨fun _ _ => trivial, fun _ _ g => g, fun _ d => d, fun _ b => b,
    fun _ _ d => d, fun w => w⟩, ?_⟩
  simp [missing, base, x, z, admitted, admittedHere, possible, possibleHere,
    visible, keep, top, tombstone]
-- If policy can independently retract a delete, retirement is unsound.
example : ¬ keep base x ∧ visible { base with delete := fun _ _ => False } x := by
  simp [visible, keep, x, top, admitted, admittedHere, possible, possibleHere, tombstone, base]

end Retire
