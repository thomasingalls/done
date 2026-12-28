-- Phase 973. Edges point from a checked registration to an immediate
-- prerequisite (writer predecessor, original reference, signed observation).
namespace Unseen

variable {E : Type}

def Closed (needs : E → E → Prop) (s : E → Prop) :=
  ∀ x y, s x → needs x y → s y

def Head (needs : E → E → Prop) (s : E → Prop) (x : E) :=
  s x ∧ ¬ ∃ y, s y ∧ needs y x

inductive From (needs : E → E → Prop) (tips : E → Prop) : E → Prop where
  | start {x} : tips x → From needs tips x
  | step {x y} : From needs tips x → needs x y → From needs tips y

-- Finite acyclic archives admit a height going DOWN from an event
-- to anyone who directly needs it. No ordering of concurrent events.
variable {needs : E → E → Prop} {s : E → Prop}

theorem coverage (height : E → Nat)
    (falls : ∀ x y, s x → s y → needs y x → height y < height x)
    (x : E) (hx : s x) : From needs (Head needs s) x := by
  by_cases h : ∃ y, s y ∧ needs y x
  · obtain ⟨y, hy, dep⟩ := h
    have := falls x y hx hy dep
    exact .step (coverage height falls y hy) dep
  · exact .start ⟨hx, h⟩
termination_by height x

theorem noAdditions (closed : Closed needs s) (x : E)
    (h : From needs (Head needs s) x) : s x := by
  induction h with
  | start ht => exact ht.1
  | step _ dep ih => exact closed _ _ ih dep

-- An exact criterion. Reaching additional rows after abbreviation
-- witnesses a source that wasn't closed in the first place.
theorem roundTrip (height : E → Nat)
    (falls : ∀ x y, s x → s y → needs y x → height y < height x) :
    Closed needs s ↔ ∀ x, From needs (Head needs s) x ↔ s x := by
  constructor
  · intro hs x
    exact ⟨noAdditions hs x, coverage height falls x⟩
  · intro eqv x y hx dep
    exact (eqv y).mp (.step ((eqv x).mpr hx) dep)

-- Facts outside the authenticated closure may be missing at the reader.
-- For each reachable fact the entire outgoing set must be fixed.
theorem portable {other : E → E → Prop} {tips : E → Prop}
    (exactEdges : ∀ x, From needs tips x → ∀ y, needs x y ↔ other x y)
    (x : E) : From needs tips x ↔ From other tips x := by
  constructor
  · intro h
    induction h with
    | start ht => exact .start ht
    | step h d ih => exact .step ih ((exactEdges _ h _).mp d)
  · intro h
    induction h with
    | start ht => exact .start ht
    | step _ d ih => exact .step ih ((exactEdges _ ih _).mpr d)

-- A silent omission. A new fact requires the old one.
-- The two sources have precisely the same maximal IDs.
def arrow (x y : Bool) := x = true ∧ y = false
example : (∀ x, Head arrow (fun _ => True) x ↔ Head arrow (fun y => y = true) x)
    ∧ ¬Closed arrow (fun y => y = true) := by
  constructor
  · intro x
    cases x <;> simp [Head, arrow]
  · intro h
    exact Bool.false_ne_true (h true false rfl ⟨rfl, rfl⟩)

def Delivery (edges : E → E → Prop) (time : E → Nat) :=
  Function.Injective time ∧ ∀ x y, edges x y → time y < time x

-- Given one legal finite delivery of all checked registrations, can
-- another legal delivery have exactly the declared set as its prefix?
-- Put all included events in the first block; keep order within blocks.
theorem possiblePrefix (time : E → Nat) (bound : Nat)
    (legal : Delivery needs time) (bounded : ∀ x, time x < bound) :
    Closed needs s ↔ ∃ order : E → Nat, Delivery needs order ∧
      ∀ x, s x ↔ order x < bound := by
  classical
  constructor
  · intro hs
    let move := fun x => if s x then time x else time x + bound
    have front : ∀ x, s x ↔ move x < bound := by
      intro x
      have := bounded x
      unfold move
      split <;> simp [*] <;> omega
    refine ⟨move, ⟨?_, ?_⟩, front⟩
    · intro x y heq
      have a := bounded x
      have b := bounded y
      apply legal.1
      unfold move at heq
      split at heq <;> split at heq <;> omega
    · intro x y edge
      have h := legal.2 x y edge
      have dep : s x → s y := fun hx => hs x y hx edge
      unfold move
      by_cases hx : s x
      · simp [hx, dep hx, h]
      · simp [hx]
        split <;> omega
  · rintro ⟨order, legal', front⟩ x y hx edge
    exact (front y).mpr (Nat.lt_trans (legal'.2 x y edge) ((front x).mp hx))

#print axioms Unseen.possiblePrefix
#print axioms Unseen.roundTrip
#print axioms Unseen.portable
end Unseen
