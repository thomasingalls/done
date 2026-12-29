import People9
/-! **What a way of deciding must not do if something stands in front of it** (`Deciding.Inner`), one mistake for each of the five that are not in the laws before. -/
namespace Ecrdt.One
open Ranks
variable {g : Grouping}
/-- `lasting`: whoever manages settles, and it holds as long as they manage. **Carol's phone is stolen and put out, with it goes the word that let her in, and the closed accounts are open again.** -/
noncomputable def whileThere_ (g : Grouping) : Deciding := { ranks g with counts := fun h s => Here h s ∧ s.isWord ∧ (ranks g).now h s.who s.part .manage }
def carolMay : Record := { name := 1, who := 0, body := .says (.give 1 .manage [] [0, 1]) }
def carolSettles : Record := { name := 3, who := 1, under := [1], heard := [1], body := .says (.settle none [7]) }
theorem whileThere_not_lasting : ¬ (whileThere_ g).Lasting := fun l => by
  have f : Fair carolMay := ⟨by decide, by decide, by decide⟩
  have t : target g carolMay = some (1, .manage) := by unfold target carolMay; simp [g.manage]
  have now : (ranks g).now [.record carolMay, .record carolSettles] 1 1 .manage := by
    refine .inr ⟨.manage, g.manage, carolMay, ⟨counts_iff.mpr ⟨⟨⟨⟨.head _, rfl⟩, rfl⟩, 1, .manage, t, f⟩, .inl rfl⟩, ⟨t, f⟩, rfl, (fun _ e => nomatch e), carolMay, .inl rfl, fun d e => ?_⟩, nofun⟩
    have := e.1.here.1.1; simp at this
    rcases this with q | q <;> subst q
    · exact nomatch e.2.2.1
    · have := e.2.1.1; unfold target carolSettles at this; cases this
  have stays : ∀ t v, Here [.record carolMay, .record carolSettles] t → t.body = .says v → v.lasts = true → Here [.record carolSettles] t := fun t v m b e => by
    have := m.1; simp at this
    rcases this with q | q <;> subst q
    · cases b; cases e
    · exact ⟨.head _, rfl⟩
  have c := l (h := [.record carolMay, .record carolSettles]) (k := [.record carolSettles]) (s := carolSettles) (.inl ⟨_, _, rfl⟩) ⟨⟨.tail _ (.head _), rfl⟩, ⟨_, rfl⟩, now⟩ stays
  rcases c.2.2 with e | ⟨_, _, r, st, _⟩
  · exact nomatch e
  · have := only st.1.here.1; subst this; exact nomatch st.2.2.1
where only {r t : Record} (m : Here [.record r] t) : t = r := by have := m.1; simpa using this
/-- `free`: words about devices count only if whoever says them manages. **So Dana, who may only read, can never put her stolen phone out.** -/
noncomputable def onlyManagers (g : Grouping) : Deciding := { ranks g with counts := fun h s => (ranks g).counts h s ∧ (ranks g).now h s.who s.part .manage }
theorem onlyManagers_not_free : ¬ (onlyManagers g).Free := fun f => by
  let s : Record := { name := 1, who := 4, part := everywhere, body := .says (.shut 2 []) }
  rcases (f (h := [.record s]) (s := s) ⟨.head _, rfl⟩ rfl rfl).2 with e | ⟨_, _, r, st, _⟩
  · cases e
  · have := st.1.here.1.1; simp at this; subst this; exact nomatch st.2.2.1
/-- `silent`: it does by itself what the step in front does already. **Somebody who leaves is out behind as well**, and stays out once they show their secret in front, because nothing tells the one behind. -/
noncomputable def twiceOut (g : Grouping) : Deciding := { ranks g with now := fun h w p x => (ranks g).now h w p x ∧ ¬ ∃ s k l, Here h s ∧ s.who = w ∧ s.body = .says (.leave k l) }
theorem twiceOut_not_silent (I : (twiceOut g).Inner) : False := by
  let s : Record := { name := 1, who := 0, part := everywhere, body := .says (.leave none []) }
  have := ((I.silent (h := []) (s := s) rfl rfl (fun _ m => nomatch m.1) fun _ m => m.1.elim (fun i => nomatch i) fun ⟨_, _, i⟩ => nomatch i).2 0 1 .add).mpr ⟨.inl rfl, fun ⟨_, _, _, m, _⟩ => nomatch m.1⟩
  exact this.2 ⟨s, _, _, ⟨.head _, rfl⟩, rfl, rfl⟩
/-- `place`: one list of rights for the whole document. **Whoever is put out in one part is out in all**, and what they did there would have to be listed in a part where nobody looks for it. -/
noncomputable def oneList (g : Grouping) : Deciding := { ranks g with saidIn := fun _ _ => everywhere }
theorem oneList_not_place (I : (oneList g).Inner) : False := absurd (show everywhere = 1 from I.place (p := 1) (x := .add) rfl) (by decide)
/-- `acts`: it asks for devices itself, and knows less of them than the step in front. **Then a device that was let in in front is still nobody's behind.** -/
noncomputable def ownList (named : Who → Device → Prop) (g : Grouping) : Deciding := { ranks g with acts := fun _ w d => named w d }
theorem ownList_not_acts {named : Who → Device → Prop} (no : ¬ named 0 13) (I : (ownList named g).Inner) : False := no (I.acts [] 0 13)
end Ecrdt.One
