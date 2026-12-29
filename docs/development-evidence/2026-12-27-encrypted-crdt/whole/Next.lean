import One
/-! **What is left of the first layer, said exactly.** Nothing here is shown yet. `FIRST.md` says in which order to go about it and from what each can be had. -/
namespace Ecrdt.One

/-- Whatever reason is given is true, and there is one for every answer. A refusal is never put down to something that has not arrived. Also the first half of KNOW-14.
    `asMeant` gives the reason `form` for everything, so it does not keep this. -/
def KNOW_5 (a : Deciding) (L : Library) : Prop := ∀ me l r, let h := held a me l; let S := stage a h r.part; let s := L.run me l; let v := L.verdict s r; Calm l → Here h r → ¬ r.isWord →
  (v = .refused .form → ¬ r.WellMade) ∧ (∀ g, v = .refused (.ground g) → ¬ Listed S r ∧ Against S r g) ∧ (v = .refused .rests → ∃ x, S.there x ∧ x.name ∈ r.needs ∧ Bad S x) ∧
  (v = .refused .condition → Fit S r ∧ ((∃ x, Fit S x ∧ Acc L s x ∧ (Stops S x r ∨ Leads (Stops S) (Rests S) (Fit S) x r)) ∨ ∃ x, Fit S x ∧ ¬ Acc L s x ∧ x.name ∈ r.needs)) ∧
  (v = .waiting .newer → S.clouded r) ∧ (v = .waiting .noPermissionYet → ∃ x, Takes S r x ∧ ¬ S.may r x) ∧
  (v = .waiting .notAwarded → ∃ c, r.claims = some c ∧ ¬ Won S c.terms r.name c.much ∧ ¬ Shared S r c) ∧
  (v = .waiting .missing → (∃ i ∈ r.ids, ¬ Knows S.there i) ∨ ¬ Levelled S r ∨ ∃ n ∈ r.needs, ∀ x, S.there x → x.name = n → ¬ Good S x) ∧
  ∀ why, (v = .refused why → why ∈ [Why.form, .rests, .condition] ∨ ∃ g, why = .ground g) ∧ (v = .waiting why → why ∈ [Why.newer, .noPermissionYet, .notAwarded, .missing])

/-- Two groups worked apart, and now have everything of both. What counted on one side still does, unless a word from the other side concerns it. Left out are those that turn
    out to say something false, or are over their author's bound, once all is here. -/
def CHEAT_5 (a : Deciding) (L : Library) : Prop := ∀ me h k r, let S := stage a (h ++ k) r.part; Grounded (h ++ k) → OneName (h ++ k) → Here h r → ¬ r.isWord →
  (∀ y, Under S r y → y.only = [] ∧ ¬ Over S y ∧ ¬ Untrue S y) → (∀ x, .record x ∈ k → ¬ a.tells (h ++ k) x) → Acc L (L.on me h) r → ¬ Acc L (L.on me (h ++ k)) r →
  ∃ s g, .record s ∈ k ∧ s.isWord ∧ (∀ f ∈ g, f ∈ h ++ k) ∧ Concerns a g r s

/-- What a device writes about rights has the force that it should have. These three laws are RIGHTS-8, RIGHTS-36 and RIGHTS-38 of today for managers in ranks. -/
def RanksWrite : Prop := ranked.Writes
/-- Nobody takes anything from somebody who stands as high as they do, or gives back what somebody above them, or beside them, has ended. `height s` is what the maker of a word says of
    themselves in `place`, and `seat w` how low a permission put `w`. For managers in ranks only. Where all are equal it says nothing. -/
def RIGHTS_13 : Prop := ∀ h (s r : Record) q x, old1 s = some q → r.part = s.part →
  (∀ b, Ecrdt.Stands (old r.part h) r.who r.part .write (cite r) b → b.seat ≤ q.level → allowed h r.who r.part (cite r) .add → allowed (.record s :: h) r.who r.part (cite r) .add) ∧
  (q.allow = true → (∃ d, Ecrdt.Ending (old s.part h) q.who s.part q.kind d ∧ d.level ≤ q.level ∧ d.by_ ≠ q.by_ ∧ ∀ b, Ecrdt.Counts (old s.part h) b → Ecrdt.About b q.who s.part q.kind → b.allow = true →
      d.level < b.seat ∧ ¬ Ecrdt.Over b d) → kindOf x = some q.kind → ¬ allowed h q.who s.part none x → ¬ allowed (.record s :: h) q.who s.part none x)
end Ecrdt.One
