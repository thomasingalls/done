/-! Acts that stop each other and acts that need each other, together (APP-6 with GO-1).

    `Stops x e`: `x` tells against the condition of `e`. `Needs e n`: `e` counts only if `n` does. What needs what goes back in time, and what stops what can go round in circles.
    In a right answer (`Judged`) **everybody who fails has a true reason**. Something that stands stops them. Or something in their circle stops them, and somebody else in that circle stands. Or something that they need
    fails. So whoever set no condition fails only with something that they need. There always is one, and everybody finds the same one: that is in `Settle` and `Settling`. Nothing here knows what a record is. -/
namespace Ecrdt.One
section
variable {A : Type} (Stops Needs : A → A → Prop)
def Leads (S : A → Prop) : A → A → Prop := Relation.TransGen fun x y => S x ∧ (Stops x y ∨ Needs y x)
/-- They lie in one circle, in which each stops or carries the next. -/
def Round (S : A → Prop) (x y : A) : Prop := Leads Stops Needs S x y ∧ Leads Stops Needs S y x
/-- `s` is a right answer for the things in `S`. -/
def Judged (S s : A → Prop) : Prop := ∀ e, S e →
  (s e → (∀ x, S x → Stops x e → ¬ s x) ∧ ∀ n, Needs e n → S n ∧ s n) ∧
  (¬ s e → (∃ x, S x ∧ s x ∧ Stops x e) ∨ (∃ y x, S y ∧ Stops y e ∧ Round Stops Needs S y e ∧ S x ∧ s x ∧ Round Stops Needs S x e) ∨ ∃ n, S n ∧ Needs e n ∧ ¬ s n)

theorem leads_up {S T : A → Prop} (up : ∀ x, S x → T x) {x y : A} (t : Leads Stops Needs S x y) : Leads Stops Needs T x y := by
  induction t with | single s => exact .single ⟨up _ s.1, s.2⟩ | tail _ s ih => exact .tail ih ⟨up _ s.1, s.2⟩
theorem round_up {S T : A → Prop} (up : ∀ x, S x → T x) {x y : A} (t : Round Stops Needs S x y) : Round Stops Needs T x y := ⟨leads_up Stops Needs up t.1, leads_up Stops Needs up t.2⟩
/-- So whoever has no condition, and whose needs all stand, stands. -/
theorem Judged.stands {S s : A → Prop} (j : Judged Stops Needs S s) {e : A} (he : S e) (none_ : ∀ x, S x → ¬ Stops x e) (all : ∀ n, S n → Needs e n → s n) : s e :=
  Classical.byContradiction fun no => (((j e he).2 no).elim (fun ⟨x, hx, _, st⟩ => none_ x hx st) fun h => h.elim (fun ⟨y, _, hy, st, _⟩ => none_ y hy st) fun ⟨n, hn, h, no⟩ => no (all n hn h))
end
end Ecrdt.One
