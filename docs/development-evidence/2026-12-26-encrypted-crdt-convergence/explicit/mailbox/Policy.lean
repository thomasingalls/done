import Std
namespace Mailbox
-- Two chains visible independently. Each contains a valid claimant of
-- the same exclusive slot. Isolated availability plus irrevocability?
inductive Claim where | left | right deriving DecidableEq
abbrev Seen := Claim → Prop
def subset (x y : Seen) := ∀ i, x i → y i
def both : Seen := fun _ => True
def just (i : Claim) : Seen := fun j => j = i
theorem noFinal (publish : Seen → Seen)
    (alone : ∀ i, publish (just i) i)
    (stable : ∀ x y, subset x y → subset (publish x) (publish y))
    (exclusive : ¬ (publish both .left ∧ publish both .right)) : False := by
  have keep (i : Claim) := stable (just i) both (fun _ _ => trivial) i (alone i)
  exact exclusive ⟨keep .left, keep .right⟩

-- Arbitrary sets of authentic facts. Any single-valued deterministic
-- materializer agrees after union, including one which retracts an effect.
def join {X : Type} (x y : X → Prop) := fun i => x i ∨ y i
theorem healed {X V : Type} (render : (X → Prop) → V) (x y : X → Prop) :
    render (join (join x y) x) = render (join y x) := by
  apply congrArg render
  funext i
  simp only [join]
  apply propext
  grind

def quarantine (x : Seen) (i : Claim) := x i ∧ ∀ j, x j → i = j
theorem aloneSafe (i : Claim) : quarantine (just i) i :=
  ⟨rfl, fun _ h => Eq.symm h⟩
theorem withdraw : ¬ quarantine both .left :=
  fun ok => Claim.noConfusion (ok.2 .right trivial)
#print axioms noFinal
#print axioms healed
#print axioms aloneSafe
#print axioms withdraw
end Mailbox
