import Breaks26
/-! **Where no bad library can hide.** Of ordinary acts, of all words, and of what a reader is shown, the lines leave nothing open: two libraries that keep them say the same. So whatever passes, passes elsewhere (`Breaks23`, `Breaks24`,
    `Breaks26`): in what somebody asks for, in what goes out, in what strangers are told, and in answers that no line asks for. What stays open here as well is which of several acts stands whose conditions stop each other
    (`APP_6`), and which reason is given where several are true (`KNOW_5`). -/
namespace Ecrdt.One
variable {K : Nat → Kind} {a : Deciding} {o : Placing} {L M : Library}

/-- Nobody set a condition in this part, and no record leads back to itself. -/
structure Ordinary (h : List Fact) (p : Part) : Prop where
  ground : Grounded h
  one : OneName h
  free : ∀ r, At h p r → r.only = []
/-- The lines that this takes. -/
structure Sound_ (K : Nat → Kind) (a : Deciding) (o : Placing) (L : Library) : Prop where
  merge_14 : MERGE_14 a L
  rights_5 : RIGHTS_5 a L
  type_3 : TYPE_3 K a o L
  know_8 : KNOW_8 K a o L
  reg_1 : REG_1 K a o L
  mark_2 : MARK_2 K a o L
theorem sound_of (law : a.Lawful) (order : o.Lawful) : Sound_ K a o (asMeant K a o) :=
  have k := asMeant_line (K := K) law order
  ⟨k .merge_14 (by decide), k .rights_5 (by decide), k .type_3 (by decide), k .know_8 (by decide), k .reg_1 (by decide), k .mark_2 (by decide)⟩
section
variable {me : Owner} {l : List Event} {p : Part}
theorem under_there {S : Stage} {r y : Record} (hr : S.there r) (u : Under S r y) : S.there y := by cases u with | self => exact hr | more _ _ _ is => exact is
/-- **Of an ordinary act the lines say whether it counts, is refused, or waits.** -/
theorem act_fixed (m : MERGE_14 a L) (c : Calm l) (od : Ordinary (held a me l) p) {r : Record} (x : At (held a me l) p r) (act : ¬ r.isWord) :
    (Acc L (L.run me l) r ↔ Good (stage a (held a me l) p) r) ∧ (Ref L (L.run me l) r ↔ Bad (stage a (held a me l) p) r) := by
  obtain ⟨he, rfl⟩ := x
  have ⟨u1, u2, u3, u4⟩ := m me l r c he act
  have up := u4 od.ground fun y u => od.free y (under_there (S := stage a (held a me l) r.part) ⟨he, rfl⟩ u)
  refine ⟨⟨u1, up⟩, ⟨fun f => (u3 f).resolve_right fun ⟨g, _⟩ => ?_, u2⟩⟩
  have := up g; unfold Ref at f; rw [show L.verdict (L.run me l) r = .accepted from this] at f; cases f
theorem waits_iff {v : Verdict} : v.isWaiting = true ↔ v ≠ .accepted ∧ ¬ v.isRefused = true := by cases v <;> simp [Verdict.isWaiting, Verdict.isRefused]
/-- Two libraries that keep the lines count the same, and hold the same back. -/
theorem same_verdicts (x : Sound_ K a o L) (y : Sound_ K a o M) (c : Calm l) (od : Ordinary (held a me l) p) {r : Record} (hr : At (held a me l) p r) :
    (Acc L (L.run me l) r ↔ Acc M (M.run me l) r) ∧ (¬ r.isWord → ((L.verdict (L.run me l) r).isWaiting = true ↔ (M.verdict (M.run me l) r).isWaiting = true)) := by
  by_cases w : r.isWord
  · exact ⟨((x.rights_5 me l c).2 r hr.1 w).trans ((y.rights_5 me l c).2 r hr.1 w).symm, fun act => absurd w act⟩
  · have s := act_fixed x.merge_14 c od hr w; have t := act_fixed y.merge_14 c od hr w
    exact ⟨s.1.trans t.1.symm, fun _ => waits_iff.trans ((and_congr (not_congr (s.1.trans t.1.symm)) (not_congr (s.2.trans t.2.symm))).trans waits_iff.symm)⟩
/-- So both work with the same scene. -/
theorem same_scene (x : Sound_ K a o L) (y : Sound_ K a o M) (c : Calm l) (od : Ordinary (held a me l) p) : scene a L (L.run me l) (held a me l) p = scene a M (M.run me l) (held a me l) p := by
  have : (fun r => At (held a me l) p r ∧ Acc L (L.run me l) r) = fun r => At (held a me l) p r ∧ Acc M (M.run me l) r := funext fun r => propext (and_congr_right fun hr => (same_verdicts x y c od hr).1)
  unfold scene; rw [this]
theorem page_one (order : o.Lawful) {c : Scene} (real : c.Real) {b : Option Id} {l k : List Id} (x : Page K o c b l) (y : Page K o c b k) : l = k :=
  one_order (lt := First K o c) (fun _ ⟨_, _, a, b, f⟩ => by cases one_place a b; exact firstP_once order real _ f) (fun {x y z} ⟨m, n, a, b, f⟩ ⟨n', k, b', d, f'⟩ => by cases one_place b b'; exact ⟨m, k, a, d, firstP_through order real f f'⟩)
    x.2.1 y.2.1 fun i => (x.2.2 i).trans (y.2.2 i).symm
theorem field_one {c : Scene} {b : Id} {k : Lock} {l m : List Id} (x : Field K o c b k l) (y : Field K o c b k m) : l = m :=
  one_order (lt := fun u v => ∃ m n, Lies K o c u m ∧ Lies K o c v n ∧ Earlier (n.line, n.at_) (m.line, m.at_)) (fun _ ⟨_, _, a, b, f⟩ => by cases one_place a b; exact Earlier.once _ f)
    (fun {x y z} ⟨m, n, a, b, f⟩ ⟨n', k, b', d, f'⟩ => by cases one_place b b'; exact ⟨m, k, a, d, Earlier.through f' f⟩) x.2 y.2 fun i => (x.1 i).trans (y.1 i).symm
/-- **Whoever may read is shown the same by both**: what becomes of each thing, where it lies, every page in its order, the values of every field, and what is marked. -/
theorem same_screen (order : o.Lawful) (x : Sound_ K a o L) (y : Sound_ K a o M) (c : Calm l) (od : Ordinary (held a me l) p) {w : Who} (rd : Reads a (held a me l) w p) :
    (∀ i, L.look (L.run me l) w p i = M.look (M.run me l) w p i) ∧ (∀ i, L.where_ (L.run me l) w p i = M.where_ (M.run me l) w p i) ∧ (∀ b, L.page (L.run me l) w p b = M.page (M.run me l) w p b) ∧
      (∀ b k, L.field (L.run me l) w p b k = M.field (M.run me l) w p b k) ∧ ∀ m i, L.marked (L.run me l) w p m i = M.marked (M.run me l) w p m i := by
  have sc := same_scene x y c od
  have t := x.type_3 me l w p c od.one rd; have u := y.type_3 me l w p c od.one rd
  have real : (scene a M (M.run me l) (held a me l) p).Real := ⟨⟨(held a me l).filterMap fun | .record r => some r | _ => none, fun _ x => List.mem_filterMap.mpr ⟨_, x.1.1, rfl⟩⟩, fun r s x y e => od.one r s x.1 y.1 e⟩
  simp only [sc] at t
  refine ⟨fun i => ?_, fun i => ?_, fun b => page_one order real (t.2.2 b) (u.2.2 b), fun b k => ?_, fun m i => ?_⟩
  · have e := x.know_8 me l w p i c rd; have f := y.know_8 me l w p i c rd
    simp only [sc] at e
    -- A thing waits for both or for neither.
    have ws : ∀ z, Source (scene a M (M.run me l) (held a me l) p).there i z → ((L.verdict (L.run me l) z).isWaiting = true ↔ (M.verdict (M.run me l) z).isWaiting = true) := fun z ⟨hz, n, g, ge, _⟩ =>
      (same_verdicts x y c od hz).2 fun ⟨_, b⟩ => by unfold Record.effects at ge; rw [b] at ge; cases ge
    obtain ⟨e1, e2, e3, e4, e5, e6, e7, e8⟩ := e; obtain ⟨f1, f2, f3, f4, f5, f6, f7, f8⟩ := f
    have w1 : (∃ x, Source (scene a M (M.run me l) (held a me l) p).there i x ∧ (L.verdict (L.run me l) x).isWaiting = true) ↔ ∃ x, Source (scene a M (M.run me l) (held a me l) p).there i x ∧ (M.verdict (M.run me l) x).isWaiting = true :=
      exists_congr fun z => and_congr_right (ws z)
    have w2 : (∀ x, Source (scene a M (M.run me l) (held a me l) p).there i x → ¬ (L.verdict (L.run me l) x).isWaiting = true) ↔ ∀ x, Source (scene a M (M.run me l) (held a me l) p).there i x → ¬ (M.verdict (M.run me l) x).isWaiting = true :=
      forall_congr' fun z => forall_congr' fun h => not_congr (ws z h)
    rw [w1] at e3; rw [w2] at e4
    -- For each answer but one they agree when it is given.
    have one : ∀ v, v ≠ .mayNotRead → (L.look (L.run me l) w p i = v ↔ M.look (M.run me l) w p i = v) := fun v n => by
      cases v
      · exact e1.trans f1.symm
      · exact e2.trans f2.symm
      · exact e3.trans f3.symm
      · exact e4.trans f4.symm
      · exact e5.trans f5.symm
      · exact e7.trans f7.symm
      · exact e8.trans f8.symm
      · exact e6.trans f6.symm
      · exact (t.1 i).trans (u.1 i).symm
      · exact absurd rfl n
    by_cases q : L.look (L.run me l) w p i = .mayNotRead
    · by_cases r : M.look (M.run me l) w p i = .mayNotRead
      · exact q.trans r.symm
      · exact (one _ r).mpr rfl
    · exact ((one _ q).mp rfl).symm
  · exact Option.ext fun sp => (t.2.1 i sp).trans (u.2.1 i sp).symm
  · have e := x.reg_1 me l w p b k c od.one rd; have f := y.reg_1 me l w p b k c od.one rd
    simp only [sc] at e; exact field_one e f
  · have e := (x.mark_2 me l w p m i c rd).1; have f := (y.mark_2 me l w p m i c rd).1
    simp only [sc] at e; exact Bool.eq_iff_iff.mpr (e.trans f.symm)
end
end Ecrdt.One
