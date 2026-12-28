import Std
namespace Power
-- Without an external order, a disconnected writer can produce the same
-- evidence immediately before or after a concurrent revocation.
theorem wallTime {Evidence : Type} (decide : Evidence → Bool)
    (earlier later : Evidence) (same : earlier = later)
    (preserve : decide earlier = true) (exclude : decide later = false) : False := by
  cases same
  simp_all
-- Restrict the comparison to a fixed valid capability path. A withdrawal
-- binds the set of old operation names it explicitly preserves.
def ok {R X : Type} (veto : R → X → Prop) (seen : R → Prop) (x : X) :=
  ∀ r, seen r → ¬ veto r x
theorem merged {R X : Type} (veto : R → X → Prop) (a b : R → Prop) (x : X) :
    ok veto (fun r => a r ∨ b r) x ↔ ok veto a x ∧ ok veto b x := by
  constructor
  · intro h
    exact ⟨fun r ha => h r (.inl ha),fun r hb => h r (.inr hb)⟩
  · rintro ⟨l,r⟩ p (hp|hp)
    · exact l p hp
    · exact r p hp
#print axioms wallTime
#print axioms merged
end Power