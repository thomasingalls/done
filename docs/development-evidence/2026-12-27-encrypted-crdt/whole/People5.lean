import People8
/-! **Lines about coming and going where nothing works.** Alice sends Dana a link, Dana uses it, Alice says that it was she, and nothing follows. And a word that takes an ending back does nothing. -/
namespace Ecrdt.One
open Ranks
variable {g : Grouping}
/-- Alice says that it was Dana (9). -/
def says9 : Record := { name := 3, who := 0, under := [1, 2], heard := [1, 2], body := .says (.admit 2 9) }
/-- **Managers in ranks with nothing in front know nothing of invitations**, and break the last half of `RIGHTS_23`. (As that line was first stated they kept it, because all of its halves said who has nothing.) -/
theorem nobody_comes_breaks_RIGHTS_23 : ¬ RIGHTS_23 (ranks .today) := fun line => by
  let l := [link, stranger, says9]
  let h : List Fact := l.map .record
  have mem : ∀ {r}, Here h r → r = link ∨ r = stranger ∨ r = says9 := fun a => by have := listed_here (l := l) ⟨.inl a.1, a.2⟩; simpa [l] using this
  have c : ∀ {t}, Here h t → t.who = 0 → aboutRight t = false → t.isWord → (ranks .today).counts h t := fun m z n w => by
    refine ⟨m, w, ?_⟩; rw [n]; exact fun _ _ _ _ => first_has z
  have cu : (ranks .today).counts h stranger := by
    refine ⟨⟨.tail _ (.head _), rfl⟩, ⟨_, rfl⟩, ?_⟩
    rw [show aboutRight stranger = false from rfl]; exact fun v x e t => by cases e; cases t
  have cs : (ranks .today).counts h says9 := c ⟨.tail _ (.tail _ (.head _)), rfl⟩ rfl rfl ⟨_, rfl⟩
  have ad : (ranks .today).Admits h link says9 9 := ⟨stranger, 40, 41, [.add], none, cu, rfl, rfl, rfl, rfl, rfl, by decide, by decide, rfl, by simp [Record.inTime, link]⟩
  have only : ∀ s v, (ranks .today).counts h s → (ranks .today).Admits h link s v → v = 9 := fun s v cs ⟨u, _, _, _, _, _, _, _, _, _, _, _, _, b, _⟩ => by
    rcases mem ((ranks_lawful .today).here cs).1 with e | e | e <;> subst e
    · cases b
    · cases b
    · exact (by simpa [says9] using b : 2 = u.name ∧ 9 = v).2.symm
  have n := (line h link (timely_all (by decide)) (fun {r t} a b e => one_named (l := l) (by decide) (listed_here ⟨.inl a.1, a.2⟩) (listed_here ⟨.inl b.1, b.2⟩) e) (c ⟨.head _, rfl⟩ rfl rfl ⟨_, rfl⟩) ⟨_, _, _, rfl⟩).2.2.2.2.2.2
    9 .add says9 40 [.add] none rfl (.head _) rfl (first_has rfl) (fun t u v m b i => nomatch i) cs ad (fun s' v c' _ a' => only s' v c' a')
    (fun d m cd b => by rcases mem ((ranks_lawful .today).here cd).1 with e | e | e <;> subst e <;> cases b) (fun d y m cd b => by rcases mem ((ranks_lawful .today).here cd).1 with e | e | e <;> subst e <;> cases b) ⟨0, trivial⟩
  rcases n with e | ⟨k, ek, r, st, _⟩
  · cases e
  · rcases mem st.1.here.1 with e | e | e <;> subst e <;> exact nomatch st.2.1.1
/-- And a word that takes an ending back does nothing at all there, and `RIGHTS_33`, `RIGHTS_6`, `RIGHTS_36` and `RIGHTS_8` hold: no line says that it does. -/
theorem taking_back_does_nothing (g : Grouping) {h : List Fact} {s : Record} {n : Name} {l : List Name} (b : s.body = .says (.takeBack n l)) :
    (RIGHTS_33 (ranks g) ∧ RIGHTS_6 (ranks g) ∧ RIGHTS_36 (ranks g) ∧ RIGHTS_8 (ranks g)) ∧ (∀ r x, (ranks g).may (.record s :: h) r x ↔ (ranks g).may h r x) ∧ ∀ w p x, (ranks g).now (.record s :: h) w p x ↔ (ranks g).now h w p x := by
  have side : aboutRight s = false := by unfold aboutRight; rw [b]
  exact ⟨⟨follow_RIGHTS_33 (ranks_writes g), follow_RIGHTS_6 (ranks_lawful g) (ranks_writes g), follow_RIGHTS_36 (ranks_writes g), follow_RIGHTS_8 (ranks_lawful g) (ranks_frank g) (ranks_writes g)⟩,
    fun _ x => has_all (fun q => (same_beside side _ q).1) _ _ x, fun _ p x => has_all (fun q => (same_beside side p q).1) _ _ x⟩
end Ecrdt.One
