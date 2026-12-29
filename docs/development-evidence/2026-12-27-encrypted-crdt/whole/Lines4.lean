import Coming6
import Said
/-! **What coming and going has to keep** (RIGHTS-6, 8, 23, 24, 33, 36, 37), said of whoever decides. A verdict goes by that and by nothing else (`MERGE_14`), so it holds for every library that does. -/
namespace Ecrdt.One

/-! ## A verdict after one ending more -/
section
variable {S : Stage} {out : Record → Right → Prop}
theorem levelled_out {r : Record} (l : Levelled { S with out := out } r) : Levelled S r := by
  induction l with | settled r l => exact .settled r l | zero r n z => exact .zero r n z | next r y a i o _ ih => exact .next r y a i o ih
theorem raised_out {r : Record} (l : Raised S r) : Raised { S with out := out } r := by
  induction l with | start r n z => exact .start r n z | jump r y a i ne => exact .jump r y a i ne | on r y a i o _ ih => exact .on r y a i o ih
/-- What is shut out matters to a yes only where somebody may not. -/
theorem good_out (one : ∀ r x, S.there r → ¬ r.isWord → Takes S r x → S.may r x → ¬ S.out r x) {r : Record} (hr : S.there r) (g : Good { S with out := out } r) : Good S r := by
  induction g with
  | settled r made l => exact .settled r made l
  | fit r made clear sky known level found here _ ih =>
    refine .fit r made ⟨clear.1, fun c => ?_, clear.2.2⟩ sky known (levelled_out level) found here fun n m => ih n m (here n m).1
    have no := clear.2.1 c
    cases c with
    | right => exact fun ⟨x, t, o⟩ => one r x hr made.acts t (clear.1 x t) o
    | untrue => exact fun u => no (u.imp id (Or.imp raised_out id))
    | _ => exact no
end
section
variable {a : Deciding} {h : List Fact} {s r : Record}
/-- **One word more that is about people, and that nobody had named.** If it leaves every other word as it was, and every right that an act takes that this one rests on, then this one counts as before. -/
theorem good_word (L : a.Lawful) (one : OneName (.record s :: h)) (ws : s.isWord) (about : ∀ (S : Stage) y v, s.body = .says v → ¬ Regards S y s v ∧ ∀ g ds n m sh, v ≠ .terms g ds n m sh) (un : ∀ y, Here h y → ¬ y.near s.name) (hr : Here h r)
    (counts : ∀ t v, Here h t → t.body = .says v → (∀ w x, v ≠ .lend w x) → (a.counts (.record s :: h) t ↔ a.counts h t)) (once : ∀ z, a.once (.record s :: h) z ↔ a.once h z) (most : ∀ w, a.most (.record s :: h) w r.part = a.most h w r.part)
    (may : ∀ y x, At h r.part y → ¬ y.isWord → x.ofActs = true → (a.may (.record s :: h) y x ↔ a.may h y x)) (newer : ∀ q x l, .newer q x l ∈ h → q.doc = home → (a.may (.record s :: h) q x ↔ a.may h q x)) (acts : ∀ y, Under (stage a h r.part) r y → ¬ y.isWord) :
    Good (stage a (.record s :: h) r.part) r ↔ Good (stage a h r.part) r := by
  let S := stage a h r.part
  let T := stage a (.record s :: h) r.part
  have eff : s.effects = [] := by obtain ⟨v, b⟩ := ws; unfold Record.effects; rw [b]
  have here_ : ∀ {y}, Under S r y → At h r.part y := fun u => by cases u with | self => exact ⟨hr, rfl⟩ | more _ _ _ i _ => exact i
  have climbs : ∀ {y z}, Under S r y → Climbs S y z → At h r.part z := fun u c => by cases c with | self => exact here_ u | up _ _ _ i _ => exact i
  -- Nothing names it, and it is no act.
  have ap : Apart S r s := ⟨⟨fun _ _ _ _ _ _ _ act => absurd ws act, fun y c g ds need most sh u cl b => absurd rfl ((about S y _ b).2 _ _ _ _ _)⟩,
    fun y u => ⟨un y (here_ u).1, fun n e b at_ g _ => by rw [eff] at g; cases g⟩, fun y z u c e => un z (climbs u c).1 (.inr (above_names e))⟩
  have ap2 : NoSay S r s := { ap with room := fun y u x => x.1 ws }
  let M : Stage := S.with_ (At (.record s :: h) r.part)
  have first : Good M r ↔ Good S r := (no_say ap2 (T := At (.record s :: h) r.part) (fun _ => at_more.1) fun _ => at_more.2).1
  -- And whatever it says is nothing to them.
  have old : ∀ {t}, At (.record s :: h) r.part t → ¬ t.isWord → At h r.part t := fun z no => (at_more.2 z).resolve_left fun e => no (e ▸ ws)
  have under : ∀ {y}, Under M r y → Under S r y := fun {y} u => by
    induction u with
    | self => exact .self
    | more y x _ is n ih => exact .more y x ih ((at_more.2 is).resolve_left fun e => (ap.unnamed y ih).1 (.inr (e ▸ needs_names n))) n
  let T' : Stage := { T with out := M.out }
  have says : ∀ {t}, a.counts (.record s :: h) t ∨ a.counts h t → Here (.record s :: h) t := fun x => x.elim (fun x => (L.here x).1) fun x => have y := (L.here x).1; ⟨.tail _ y.1, y.2⟩
  have takes_acts : ∀ {S : Stage} {y : Record} {x}, Takes S y x → x.ofActs = true := fun {S y x} t => by cases x <;> first | rfl | exact t.elim
  have near : Near_ M T' r := by
    refine ⟨rfl, fun y u t v b g => and_congr_left fun _ => ?_, fun t u ht hu e => ?_, fun y u x tk => ⟨?_, .rfl⟩, fun y z u hz az e => ?_, fun y u => most _, fun y u => ?_⟩
    · by_cases ts : t = s
      · subst ts; exact absurd g (about M y v b).1
      · refine ⟨fun c => (counts t v ((here_beside ts).mp (says (.inl c))) b fun w x e => ?_).mp c, fun c => (counts t v ((here_beside ts).mp (says (.inr c))) b fun w x e => ?_).mpr c⟩ <;> (subst e; exact g)
    · have all : ∀ {t}, M.there t ∨ M.says t ∨ T'.says t → Here (.record s :: h) t := fun x => x.elim (·.1) fun x => x.elim (fun x => says (.inr x.1)) fun x => says (.inl x.1)
      exact one t u (all ht) (all hu) e
    · exact and_congr_right fun _ => may y x (here_ (under u)) (acts y (under u)) (takes_acts tk)
    · exact and_congr_right fun _ => or_congr (once z) (may z .add (old hz az) az rfl)
    · refine exists_congr fun q => exists_congr fun x => exists_congr fun l => ?_
      exact ⟨fun ⟨i, d, n, m, z⟩ => have i := (List.mem_cons.mp i).resolve_left (by simp); ⟨i, d, n, (newer q x l i d).mp m, z⟩, fun ⟨i, d, n, m, z⟩ => ⟨.tail _ i, d, n, (newer q x l i d).mpr m, z⟩⟩
  have rT : At (.record s :: h) r.part r := ⟨⟨.tail _ hr.1, hr.2⟩, rfl⟩
  refine ⟨fun g => first.mp ((good_same near .self).mp (good_out (S := T') (out := T.out) (fun y x z az tk m o => ?_) rT g)), fun g => good_out (S := T) (out := M.out) (fun _ _ _ _ _ m o => L.one m.2 o.2) rT ((good_same near .self).mpr (first.mpr g))⟩
  exact L.one ((may y x (old z az) az (takes_acts tk)).mp m.2) o.2
end
end Ecrdt.One
