/- A single delete, after fixing the receiver's history, local creation and
   any external schedule or random choices. The receiver can use time and
   everything it sees in Evidence. Only the specification sees the target.
   This file is independent of the Veil search and has no solver imports. -/
namespace Address

variable {Creation Evidence : Type}

/-- Possible includes local branches and stale writers that can produce an edit,
    even if their creation will ultimately be refused on this receiver. -/
def Contract (here : Creation) (possible : Creation → Prop)
    (observe : Creation → Evidence) (run : Evidence → Nat → Bool) : Prop :=
  ∀ target, possible target →
    ((∃ turn, run (observe target) turn = true) ↔ target = here)

def Separates (here : Creation) (possible : Creation → Prop)
    (observe : Creation → Evidence) : Prop :=
  ∀ target, possible target → observe target = observe here → target = here

-- Waiting, retrying or replaying longer cannot recover an absent distinction.
theorem necessary {here : Creation} {possible : Creation → Prop}
    {observe : Creation → Evidence} {run : Evidence → Nat → Bool}
    (present : possible here) (ok : Contract here possible observe run) :
    Separates here possible observe := by
  intro target hp same
  apply (ok target hp).mp
  rw [same]
  exact (ok here present).mpr rfl

-- At a ready processing turn with validated evidence, equality then suffices.
-- Nothing here establishes when that turn occurs or how evidence is obtained.
theorem sufficient [DecidableEq Evidence] {here : Creation} {possible : Creation → Prop}
    {observe : Creation → Evidence} (sep : Separates here possible observe) :
    Contract here possible observe (fun e turn => decide (turn = 0 ∧ e = observe here)) := by
  intro target hp
  constructor
  · rintro ⟨_, h⟩
    exact sep target hp (of_decide_eq_true h).2
  · intro h
    subst target
    exact ⟨0, by simp⟩

structure Item where
  writer : Nat
  clock : Nat
  credential : Nat
  original : Nat   -- abstract occurrence, distinct even on a reused writer
  deriving DecidableEq

def slot (i : Item) := (i.writer, i.clock)
def withOwner (i : Item) := (i.writer, i.clock, i.credential)
def a : Item := ⟨73, 0, 1, 0⟩
def b : Item := ⟨73, 0, 2, 1⟩
def restored : Item := ⟨73, 0, 1, 1⟩
def eitherOf (other target : Item) := target = a ∨ target = other

theorem legacy (run : Nat × Nat → Nat → Bool) :
    ¬ Contract a (eitherOf b) slot run := by
  intro ok
  have wrong : b = a := necessary (here := a) (possible := eitherOf b) (Or.inl rfl) ok b (Or.inr rfl) rfl
  exact (by decide : b ≠ a) wrong

theorem clone (run : Nat × Nat × Nat → Nat → Bool) :
    ¬ Contract a (eitherOf restored) withOwner run := by
  intro ok
  have wrong : restored = a := necessary (here := a) (possible := eitherOf restored) (Or.inl rfl) ok restored (Or.inr rfl) rfl
  exact (by decide : restored ≠ a) wrong

-- Owner evidence can separate these two devices when the grant really excludes reuse.
theorem separateDevices : Separates a (eitherOf b) withOwner := by
  intro i hi same
  rcases hi with h | h
  · exact h
  · subst i
    exact False.elim ((by decide : withOwner b ≠ withOwner a) same)

theorem exactOrigin (here : Item) (possible : Item → Prop) :
    Separates here possible id := by
  intro _ _ equal
  exact equal

#print axioms necessary
#print axioms sufficient
#print axioms legacy
#print axioms clone
#print axioms separateDevices
#print axioms exactOrigin
end Address
