/- A release is the irreversible disclosure of an opening. Observations
   include everything available to the deciding parties before it. -/
namespace Dana

variable {World Transcript : Type}
def exact (see : World → Transcript) (may : World → Prop) : Prop :=
  ∃ decide : Transcript → Prop, ∀ w, decide (see w) ↔ may w

-- Information criterion. The existential predicate need not be computable.
theorem possible_iff (see : World → Transcript) (may : World → Prop) :
    exact see may ↔ ∀ a b, see a = see b → (may a ↔ may b) := by
  constructor
  · rintro ⟨decide, spec⟩ a b h
    rw [← spec a, ← spec b, h]
  · intro agree
    refine ⟨fun t => ∃ w, see w = t ∧ may w, ?_⟩
    intro w
    exact Iff.intro (fun ⟨u,h,m⟩ => (agree u w h).mp m) (fun m => ⟨w,rfl,m⟩)

-- The same authenticated answer, same challenge, same proofs and same x.
-- In one run a valid delete exists outside everyone's reachable view.
inductive Run where
  | live
  | deletedElsewhere

def entitled (w : Run) := w = Run.live

theorem withheld_delete (answer : Transcript) :
    ¬ exact (fun _ : Run => answer) entitled := by
  intro p
  have wrong := ((possible_iff _ _).mp p .live .deletedElsewhere rfl).mp rfl
  cases wrong

-- Direct immutable grant and target checks are already established.
-- These are *effective* restrictions. Each is a separate premise about
-- the policy and evidence outside the proof system.
inductive Stop where
  | erased (event : Nat)
  | excluded (ancestorOrSelf : Nat)
  | withdrawn (field : Nat)

structure Slot where
  event : Nat
  field : Nat
  ancestors : List Nat

def affects (x : Slot) : Stop → Prop
  | .erased i => i = x.event
  | .excluded i => i = x.event ∨ i ∈ x.ancestors
  | .withdrawn f => f = x.field

def clear (x : Slot) (seen : Stop → Prop) :=
  ∀ r, affects x r → ¬ seen r

theorem safe (x : Slot) (reported actual : Stop → Prop)
    (covers : ∀ r, affects x r → actual r → reported r) :
    clear x reported → clear x actual :=
  fun allowed r relevant present => allowed r relevant (covers r relevant present)

theorem available (x : Slot) (reported actual : Stop → Prop)
    (sound : ∀ r, affects x r → reported r → actual r) :
    clear x actual → clear x reported :=
  fun allowed r relevant present => allowed r relevant (sound r relevant present)

-- A deletion of another occurrence is irrelevant to this slot, even
-- when the other occurrence is its anchor. An exclusion is different.
theorem deleted_parent (x : Slot) (p : Nat) (other : p ≠ x.event) :
    clear x (fun r => r = .erased p) := by
  intro r relevant eq
  subst r
  exact other relevant

theorem excluded_parent (x : Slot) (p : Nat) (ancestor : p ∈ x.ancestors) :
    ¬ clear x (fun r => r = .excluded p) :=
  fun ok => ok (.excluded p) (Or.inr ancestor) rfl

end Dana
