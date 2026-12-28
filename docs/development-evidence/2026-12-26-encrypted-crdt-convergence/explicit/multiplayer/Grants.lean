import Closure
namespace Grants
open Closure

-- Editor permission attaches to authenticated positions, including rows
-- consisting solely of deletions. The existing grant still restricts clocks.
variable {O : Type} {h : History O} {a b : Accepted} {r : Row}
def gate (h : History O) (can : Row → Prop) : History O :=
  {h with wellFormed := fun p => h.wellFormed p ∧ can p}

variable {before after : Row → Prop}
theorem allowed (path : Run (gate h before) a) (yes : a r) : before r :=
  (justified path r yes).valid.2

-- Historical decisions need agree only on rows already admitted on this
-- path. Future editor authority may change. The row database, observations
-- and per-lifetime writer allocation remain common.
theorem transfer (path : Run (gate h before) a)
    (keep : ∀ p, a p → before p → after p) : Run (gate h after) a := by
  induction path with
  | start => exact .start
  | @add a r _ ok ih =>
    exact .add (ih (fun p y => keep p (.inl y)))
      ⟨ok.seen, ⟨ok.valid.1, keep r (.inr rfl) ok.valid.2⟩,
       ok.prior, ok.grant, ok.bound, ok.free⟩

theorem common (left : Run (gate h before) a) (right : Run (gate h after) b)
    (dl : Closed (gate h before) a) (dr : Closed (gate h after) b)
    (agreeOnDelivered : ∀ p, h.delivered p → (before p ↔ after p)) :
    a = b := by
  have l := transfer (after := after) left (fun p y =>
    (agreeOnDelivered p (justified left p y).seen).mp)
  have r' := transfer (after := before) right (fun p y =>
    (agreeOnDelivered p (justified right p y).seen).mpr)
  funext p
  exact propext ⟨included l right dr p, included r' left dl p⟩

-- Counts through the last old position. The base model is zero-indexed.
def endOfGrant (through : Nat → Nat) (p : Row) := p.2 < through p.1

theorem frozen (through : Nat → Nat) (right : Run (gate h (endOfGrant through)) b)
    (done : Closed (gate h (endOfGrant through)) b)
    (left : Run (gate h before) a)
    (bounded : ∀ p, a p → p.2 < through p.1) :
    (∀ p, a p → b p) ∧ (∀ p, through p.1 ≤ p.2 → ¬ b p) := by
  have ok := transfer (after := endOfGrant through) left (fun p y _ => bounded p y)
  exact ⟨included ok right done, fun _ late y => Nat.not_lt_of_ge late (allowed right y)⟩

#print axioms allowed
#print axioms transfer
#print axioms common
#print axioms frozen
end Grants
