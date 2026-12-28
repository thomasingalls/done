import Meets1
/-! The model meets the specification: contradictions, permission, secrecy, joining, forgetting, one's own device. -/
namespace Ecrdt.Model
open Library

/-! ### Contradictions -/

theorem CHEAT_1 : Ecrdt.CHEAT_1 library := by
  intro h r d hr hd c; as_here
  exact (clashes_iff h _).mpr ⟨r, d, hr, hd, rfl, c⟩
theorem CHEAT_2 : Ecrdt.CHEAT_2 library := fun h w c => by as_here at c; exact (clashes_iff h w).mp c
theorem CHEAT_3 : Ecrdt.CHEAT_3 library := fun h e r off => by rw [acc, acc]; exact (rule_elsewhere off).symm
theorem CHEAT_4 : Ecrdt.CHEAT_4 library := fun a b me you p f both e ne => Classical.byContradiction fun no =>
  ne ((MERGE_8 a b me you).mp (fun g => Classical.byContradiction fun d => no ⟨g, d⟩) p both f e)
theorem CHEAT_5 : Ecrdt.CHEAT_5 library := by
  intro a b e one only g; rw [acc] at g ⊢; exact good_grows one (fun r hr => .inl (only r hr)) g
theorem shows_iff (h : List Fact) (n : Name) (c : Content) : shows h n c = true ↔ cell h n = .present ∧
    ∃ x s, Said h x ∧ x.name = n ∧ x.makes = true ∧ Good h x ∧ Fact.content n c s ∈ h ∧ x.lock = c + s := by
  unfold shows
  rw [Bool.and_eq_true, beq_iff_eq, holds_iff]
  refine and_congr Iff.rfl ⟨fun ⟨s, m, x, a, b, c, d, e⟩ => ⟨x, s, a, b, c, e, m, d⟩, fun ⟨x, s, a, b, c, d, e, f⟩ => ⟨s, e, x, a, b, c, f, d⟩⟩
theorem shown_iff {h : List Fact} {n : Name} {c : Content} : Shown library h n c ↔ shows h n c = true := by
  unfold Shown; rw [shows_iff]; simp only [on_cell, acc]
theorem CHEAT_7 : Ecrdt.CHEAT_7 library := fun h n c => by rw [shown_iff, on_shows]
theorem CHEAT_6 : Ecrdt.CHEAT_6 library := by
  intro h k n c c' one lock a b
  as_here at a b
  obtain ⟨_, x, s, sx, nx, _, _, m, l⟩ := (shows_iff h n c).mp a
  obtain ⟨_, x', s', sx', nx', _, _, m', l'⟩ := (shows_iff k n c').mp b
  have : x = x' := one.said (said_append.mpr (.inl sx)) (said_append.mpr (.inr sx')) (nx.trans nx'.symm)
  subst this
  exact lock n c s c' s' (List.mem_append.mpr (.inl m)) (List.mem_append.mpr (.inr m')) (l.symm.trans l')
/-- One permission more takes nothing away. -/
theorem allowing {h : List Fact} {a : Rule} (al : a.allow = true) : ∀ {e}, Good h e → Good (.rule a :: h) e := by
  intro e g
  have more : ∀ r, Ruled h r → Ruled (.rule a :: h) r := fun _ => ruled_old
  have still : ∀ {w p k}, ∀ d, Ruled (.rule a :: h) d → About d w p k → d.allow = false → Ruled h d := fun d hd _ ald =>
    (ruled_cases hd).resolve_left fun e => by rw [e, al] at ald; cases ald
  induction g with
  | mk e made straight may back covered found here rest ih =>
    exact .build made (fun x sx => straight x (said_rule.mp sx)) (may.imp id fun ⟨r, st⟩ => ⟨r, stands_grows more still st⟩)
      (fun ⟨x, sx, q⟩ => (back ⟨x, said_rule.mp sx, q⟩).imp id fun ⟨r, st, pa⟩ => ⟨r, stands_grows more still st, pa⟩)
      (fun n hn => (covered n hn).imp fun x q => ⟨said_rule.mpr q.1, q.2⟩) fun n hn => ⟨found n, said_rule.mpr (here n hn).1, (here n hn).2, ih n hn⟩
theorem CHEAT_8 : Ecrdt.CHEAT_8 library := by
  refine ⟨fun h a b _ _ _ ra rb => ⟨(acc h a).mpr (ready_good ra), (acc h b).mpr (ready_good rb)⟩, fun h a b same => ⟨fun w => ?_, fun ala e q => ?_⟩⟩
  · as_here; rw [← Bool.not_eq_true, clashes_iff]
    rintro ⟨r, d, hr, hd, _, c⟩
    have yes : ∀ s, Ruled [.rule a, .rule b] s → s.allow = b.allow := fun s hs => (ruled_cases hs).elim (fun e => e ▸ same) fun hs =>
      (ruled_cases hs).elim (fun e => e ▸ rfl) fun hs => (by cases hs.1)
    exact c.2.2.2.2.1 ((yes d hd).trans (yes r hr).symm)
  · simp only [acc] at q ⊢
    refine q.elim (fun g => ?_) (allowing ala)
    have s : Same (.rule b :: .rule a :: h) (.rule a :: .rule b :: h) := fun f => by simp [or_left_comm]
    exact (good_same (Same.said s) (Same.ruled s) e).mp (allowing (same ▸ ala) g)

/-! ### Permission -/

theorem RIGHTS_1 : Ecrdt.RIGHTS_1 library := by
  refine ⟨fun h e a => ⟨((acc h e).mp a).isMay, ((acc h e).mp a).isBack⟩, fun h y _ sy c => ?_⟩
  as_here at c
  have found : ∀ {x}, Said h x → Good h x → y.name ∈ x.covers → ∃ x, Said h x ∧ x.part = y.part ∧ y.name ∈ x.covers ∧ MayWrite h x :=
    fun {x} sx gx m => ⟨x, sx, ((gx.isStraight y sy).1 m).symm, m, gx.isMay⟩
  rcases c with c | c
  · obtain ⟨x, sx, gx, m, _⟩ := hidden_iff.mp (cell_hidden.mp c).2.2
    exact found sx gx (List.mem_append.mpr (.inl (List.mem_append.mpr (.inl m))))
  · obtain ⟨x, sx, gx, m⟩ := erased_iff.mp (cell_erased.mp c).2
    exact found sx gx (List.mem_append.mpr (.inr m))
theorem allowed_granted {h w p k n} (a : Allowed h w p k n) : Granted h w p k none :=
  a.imp id fun ⟨r, hr, ab, al, _⟩ => ⟨r, hr, ab, al, fun _ c => (by cases c)⟩
theorem RIGHTS_2 : Ecrdt.RIGHTS_2 library := fun h e _ ng a => ng (allowed_granted ((acc h e).mp a).isMay)
theorem RIGHTS_3 : Ecrdt.RIGHTS_3 library := by
  intro h e r k; rw [acc, acc]
  have no : ∀ w p, ¬ About r w p .write := fun w p ab => by have := ab.2.2; rw [k] at this; cases this
  exact ⟨fun g => (allowed_near (skip (no _ _))).mpr g.isMay, fun none => (rule_elsewhere fun y u t => t.elim (no _ _) fun q => none y u q.2).symm⟩
theorem RIGHTS_5 : Ecrdt.RIGHTS_5 library := fun _ _ s p w => (after_alike s).sealedTo p w
theorem RIGHTS_6 : Ecrdt.RIGHTS_6 library := fun h e a l c k => cut_off (e := { e with after := a, heard := l }) c ((acc h _).mp k).isMay
theorem cut_bad {h : List Fact} {e : Edit} (c : CutOff h e)
    (here : Granted h e.author e.part .write e.cited ∨ ∀ m ∈ e.permits, Arrived h e.author e.part m) : Bad h e :=
  have ⟨d, en, nk⟩ := c.2.1
  .denied e ⟨⟨⟨d, en, fun m hm => by cases hm; exact nk⟩, here.imp id fun all m hm => by cases hm; exact all⟩, cut_off c⟩
theorem RIGHTS_7 : Ecrdt.RIGHTS_7 library := fun h e c here => (ref h e).mpr (cut_bad c here)
/-- An ending that lists all it touches takes nothing away. -/
theorem listed_stays {h : List Fact} {e : Edit} {d : Rule} (a : Good h e)
    (listed : ∀ y, Under h e y → Touches h d y → y.name ∈ d.known) : Good (.rule d :: h) e := by
  have stand : ∀ {y : Edit} {k}, (About d y.author y.part k → y.name ∈ d.known) → ∀ r, Stands h y.author y.part k y.cited r →
      Stands (.rule d :: h) y.author y.part k y.cited r := fun list r ⟨hr, ab, alr, cv, no⟩ => ⟨ruled_old hr, ab, alr, cv, fun c en =>
    (ruled_cases en.1).elim (fun e => .inr ⟨_, rfl, e ▸ list (e ▸ en.2.1)⟩) fun hc => no c ⟨hc, en.2.1, en.2.2.1, fun c' hc' => en.2.2.2 c' (ruled_old hc')⟩⟩
  induction a with
  | mk e made straight may back covered found here rest ih =>
    refine .build made (fun x sx => straight x (said_rule.mp sx)) (may.imp id fun ⟨r, st⟩ => ⟨r, stand (fun ab => listed e (.inl rfl) (.inl ab)) r st⟩)
      (fun ⟨x, sx, q⟩ => ?_) (fun n hn => (covered n hn).imp fun x q => ⟨said_rule.mpr q.1, q.2⟩)
      fun n hn => ⟨found n, said_rule.mpr (here n hn).1, (here n hn).2, ih n hn fun y u => listed y ?_⟩
    · have some : Recalls h e := ⟨x, said_rule.mp sx, q⟩
      exact (back some).imp id fun ⟨r, st, pa⟩ => ⟨r, stand (fun ab => listed e (.inl rfl) (.inr ⟨ab, some⟩)) r st, pa⟩
    · have q := here n hn
      exact .inr (u.elim (fun e => ⟨.here _ _ (e ▸ q.2.symm ▸ hn), e ▸ q.1⟩) fun ⟨r, s⟩ => ⟨.there _ _ _ (q.2.symm ▸ hn) q.1 r, s⟩)
theorem touched {h : List Fact} {d : Rule} {y : Edit} (t : Touches h d y) : y.author = d.who ∧ y.part = d.part :=
  t.elim (fun ab => ⟨ab.2.1.symm, ab.1.2.1.symm⟩) fun ab => ⟨ab.1.2.1.symm, ab.1.1.2.1.symm⟩
theorem news_low {h : List Fact} {p new} (fresh : ∀ r, Ruled h r → r.name < new) : ∀ n ∈ news h p, n < new := fun n m => by
  obtain ⟨r, ⟨hr, _⟩, e⟩ := names_of.mp (mem_inOrder.mp m); exact e ▸ fresh r (mem_rules.mp hr)
theorem written_about {h : List Fact} {w p k al new l} (fresh : ∀ r, Ruled h r → r.name < new) : About (rule h w p k al new l) w p k :=
  ⟨⟨rfl, rfl, news_low fresh⟩, rfl, rfl⟩
theorem put_out {h : List Fact} {w p k new l} (nf : w ≠ founder) (fresh : ∀ r, Ruled h r → r.name < new) :
    ¬ Allowed (.rule (rule h w p k false new l) :: h) w p k none := by
  rintro (f | ⟨r, hr, ab, al, _, no⟩)
  · exact nf f
  · refine (no _ (new_ending rfl (written_about fresh) rfl fresh)).elim (fun m => ?_) fun ⟨_, q, _⟩ => by cases q
    exact (ruled_cases hr).elim (fun e => by rw [e] at al; cases al) fun hr => unheard fresh hr ab.1 m
theorem rule_live {me steps w p k al new l} : rule (now me [] steps) w p k al new l = rule (taken steps) w p k al new l := by
  unfold rule; rw [news_same fun _ _ => live_ruled]
theorem honoured_live {me steps w p k} : honoured (now me [] steps) w p k = honoured (taken steps) w p k := honoured_same (fun _ _ => live_said) fun _ _ => live_ruled
theorem RIGHTS_8 : Ecrdt.RIGHTS_8 library := by
  refine ⟨fun h e d _ a listed => by rw [acc] at a ⊢; exact listed_stays a listed, fun steps me w p new => ?_⟩
  have both : ∀ k, let d := rule (now me [] steps) w p k false new (honoured (now me [] steps) w p k)
      d = { name := new, who := w, part := p, kind := k, allow := false, known := d.known, heard := d.heard } ∧ d.known.Nodup ∧
      (∀ n ∈ d.known, Due (taken steps) w p k n) ∧ (w ≠ founder → Fresh (taken steps) new → ¬ Allowed (.rule d :: taken steps) w p k none) ∧
      ∀ later e, Accepted library (taken steps ++ later) e →
        (∀ y, Under (taken steps ++ later) e y → Touches (taken steps ++ later) d y → Due (taken steps) w p k y.name) →
        Accepted library (.rule d :: (taken steps ++ later)) e := by
    refine fun k => ⟨rfl, inOrder_nodup _, fun n m => ?_, fun nf fresh => ?_, fun later e a here => ?_⟩ <;> rw [honoured_live] at *
    · exact mem_honoured.mp m
    · rw [rule_live]; exact put_out nf fresh.2
    · rw [acc] at a ⊢; exact listed_stays a fun y u to => mem_honoured.mpr (here y u to)
  intro h s d k m
  simp only [List.mem_cons, Prod.mk.injEq, List.not_mem_nil, or_false] at m
  rcases m with ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩
  · exact both .write
  · exact both .read
theorem RIGHTS_9 : Ecrdt.RIGHTS_9 library := fun h e d off => by
  rw [acc, acc]; exact (rule_elsewhere fun y u => not_theirs (off y u)).symm
theorem live_writes (me : Who) (steps : List Step) : SameWriting library me (library.live me library.start steps) (taken steps) :=
  same_writing (fun _ => live_said) (fun _ => live_ruled) me
theorem mem_news {h : List Fact} {p m} : m ∈ news h p ↔ Heard h p m := by
  unfold news; rw [mem_inOrder, names_of]; simp only [mem_rules, on_iff, Heard, and_assoc]
theorem heard_old {h : List Fact} {d : Rule} {p n} : Heard h p n → Heard (.rule d :: h) p n := fun ⟨r, hr, q⟩ => ⟨r, ruled_old hr, q⟩
section
variable {h l : List Fact} {w : Who} {p : Part} {k : Kind} {new : Name}
/-- Whatever a removal that lists only what is due lets stand was not shut out before. Here `l` holds the rules of `h` and perhaps more acts. -/
theorem let_stand (one : OneName l) (more : ∀ x, Said h x → Said l x) (same : ∀ r, Ruled h r ↔ Ruled l r) (fresh : ∀ r, Ruled h r → r.name < new)
    {e : Edit} (se : Said l e) {j r} (st : Stands (.rule (rule h w p k false new (honoured h w p k)) :: l) e.author e.part j e.cited r) :
    Stands l e.author e.part j e.cited r ∨ (Barred l e.author e.part j e.cited ∧ ¬ Out l e j) := by
  let d := rule h w p k false new (honoured h w p k)
  have fresh_ : ∀ r, Ruled l r → r.name < new := fun r hr => fresh r ((same r).mpr hr)
  have hr : Ruled l r := (ruled_cases st.1).resolve_left fun q => by have := st.2.2.1; rw [q] at this; cases this
  by_cases b : Barred l e.author e.part j e.cited
  · by_cases ab : About d e.author e.part j
    · refine (st.2.2.2.2 d (new_ending rfl ab rfl fresh_)).elim (fun m => (unheard fresh_ hr st.2.1.1 m).elim) fun ⟨c, hc, m⟩ => .inr ⟨b, ?_⟩
      cases hc
      obtain ⟨⟨_, rfl, _⟩, rfl, rfl⟩ := ab
      rcases mem_honoured.mp m with ⟨x, sx, nx, _, _, no⟩ | ow
      · exact one.said (more x sx) se nx ▸ fun o => no ((out_same (fun r _ => same r) ..).mpr o)
      · obtain ⟨c, en, nk⟩ := b.1; exact (nk _ rfl (ow.2 c ((ending_near (fun r _ => same r) c).mpr en))).elim
    · exact .inl ((stands_near (skip ab) r).mpr st)
  · exact .inl (stands_or_barred hr st.2.1 st.2.2.1 st.2.2.2.1 b)
/-- So it makes nothing count that did not count before. -/
theorem nothing_back (one : OneName l) (more : ∀ x, Said h x → Said l x) (same : ∀ r, Ruled h r ↔ Ruled l r) (fresh : ∀ r, Ruled h r → r.name < new) :
    ∀ {e}, Good (.rule (rule h w p k false new (honoured h w p k)) :: l) e → Said l e → Good l e := by
  intro e g
  induction g with
  | mk e made straight may back covered found here rest ih =>
    intro se
    have key := fun {j r} => let_stand (w := w) (p := p) (k := k) one more same fresh se (j := j) (r := r)
    refine .build made (fun x sx => straight x (said_rule.mpr sx)) ?_ (fun ⟨x, sx, q⟩ => ?_) (fun n hn => (covered n hn).imp fun x q => ⟨said_rule.mp q.1, q.2⟩)
      fun n hn => ⟨found n, said_rule.mp (here n hn).1, (here n hn).2, ih n hn (said_rule.mp (here n hn).1)⟩
    · refine may.elim .inl fun ⟨r, st⟩ => (key st).elim (fun st => .inr ⟨r, st⟩) fun ⟨b, no⟩ => Classical.byContradiction fun m => no ⟨b, m⟩
    · refine (back ⟨x, said_rule.mpr sx, q⟩).elim .inl fun ⟨r, st, pa⟩ => (key st).elim (fun st => .inr ⟨r, st, pa⟩) fun ⟨b, no⟩ =>
        Classical.byContradiction fun m => no ⟨b, m⟩
/-- And whatever is here is shut out by it exactly if it was before. -/
theorem out_after (one : OneName h) (fresh : Fresh h new) {e : Edit} (se : Said h e) (wm : WellMade e) :
    Out (.rule (rule h w p k false new (honoured h w p k)) :: h) e .write ↔ Out h e .write := by
  let d := rule h w p k false new (honoured h w p k)
  have low : ∀ m ∈ e.permits, m < new := fun m hm => Nat.lt_of_le_of_lt (wm.cites m hm) (fresh.1 e (.inl se))
  constructor <;> intro o
  · obtain ⟨⟨⟨c, en, nk⟩, here⟩, may⟩ := o
    refine Classical.byContradiction fun no => ?_
    by_cases ab : About d e.author e.part .write
    · obtain ⟨⟨_, rfl, _⟩, rfl, rfl⟩ := ab
      rcases ruled_cases en.1 with rfl | hc
      · exact nk _ rfl (mem_honoured.mpr (.inl ⟨e, se, rfl, rfl, rfl, no⟩))
      · exact en.2.2.2 d (ruled_new rfl) (written_about fresh.2) rfl (mem_news.mpr ⟨c, hc, en.2.1.1, rfl⟩)
    · refine no ⟨⟨⟨c, (ending_near (skip ab) c).mpr en, nk⟩, here.imp (granted_near (skip ab)).mpr fun all c hc m hm => ?_⟩,
        fun m => may ((allowed_near (skip ab)).mp m)⟩
      cases hc
      obtain ⟨r, j, hr, q⟩ := all _ rfl m hm
      exact ⟨r, j, (ruled_cases hr).resolve_left fun e => Nat.lt_irrefl new (by have := low m hm; rwa [← q.2, e] at this), q⟩
  · obtain ⟨⟨⟨c, en, nk⟩, here⟩, may⟩ := o
    refine ⟨⟨?_, here.imp (·.imp id fun ⟨r, hr, q⟩ => ⟨r, ruled_old hr, q⟩)
      fun all c hc m hm => have ⟨r, j, hr, q⟩ := all c hc m hm; ⟨r, j, ruled_old hr, q⟩⟩, ?_⟩
    · by_cases ab : About d e.author e.part .write
      · refine ⟨d, new_ending rfl ab rfl fresh.2, fun c' hc m => ?_⟩
        cases hc
        obtain ⟨⟨_, rfl, _⟩, rfl, rfl⟩ := ab
        rcases mem_honoured.mp m with ⟨x, sx, nx, _, _, no⟩ | ow
        · exact no (one.said sx se nx ▸ ⟨⟨⟨c, en, nk⟩, here⟩, may⟩)
        · exact nk _ rfl (ow.2 c en)
      · exact ⟨c, (ending_near (skip ab) c).mp en, nk⟩
    · rintro (f | ⟨r, st⟩)
      · exact may (.inl f)
      · exact (let_stand one (fun _ => id) (fun _ => Iff.rfl) fresh.2 se st).elim (fun st => may (.inr ⟨r, st⟩)) fun q => q.2 ⟨⟨⟨c, en, nk⟩, here⟩, may⟩
/-- So the page of whoever makes it stays as it was. -/
theorem same_page (one : OneName h) (fresh : Fresh h new) (n : Name) : cell (.rule (rule h w p k false new (honoured h w p k)) :: h) n = cell h n := by
  let d := rule h w p k false new (honoured h w p k)
  have good : ∀ x, Said h x → (Good (.rule d :: h) x ↔ Good h x) := fun x sx => ⟨fun g => nothing_back one (fun _ => id) (fun _ => Iff.rfl) fresh.2 g sx, fun g =>
    listed_stays g fun y u to => mem_honoured.mpr (.inl ⟨y, u.elim (fun e => e ▸ sx) (·.2), rfl, (touched to).1, (touched to).2, fun o => by
      have gy := under_good one g u
      rcases to with ab | ⟨ab, some⟩
      · have kd : k = .write := ab.2.2
        subst kd; exact o.2 gy.isMay
      · have kd : k = .read := ab.2.2
        subst kd; exact o.2 (gy.isBack some)⟩)⟩
  have one' : OneName (.rule d :: h) := fun a b sa sb => one a b (by simpa [Acted, Said] using sa) (by simpa [Acted, Said] using sb)
  refine cell_by (fun _ => said_rule) good (fun x sx => ⟨fun b => ?_, fun b => ?_⟩) (fun x n => exists_congr fun y => ?_) n
  · exact bad_moves one' (fun _ => said_rule) (fun y sy wm => (out_after one fresh (said_rule.mp sy) wm).mp) b (said_rule.mpr sx)
  · exact bad_moves one (fun _ => said_rule.symm) (fun y sy wm => (out_after one fresh sy wm).mpr) b sx
  · -- Nobody who wrote before it had heard of it.
    rw [said_rule]
    refine and_congr_right fun sy => (and_congr (good y sy) Iff.rfl).trans (and_congr_right fun gy => or_congr Iff.rfl (and_congr Iff.rfl (and_congr Iff.rfl ?_)))
    have low : ∀ {m}, m ∈ y.told → m < new := fun m => Nat.lt_of_le_of_lt ((List.mem_append.mp m).elim (gy.wellMade.cites _) (gy.wellMade.hears _)) (fresh.1 y (.inl sy))
    have was : ∀ {r}, Ruled (.rule d :: h) r → r.name < new → Ruled h r := fun hr lt => (ruled_cases hr).resolve_left fun e => Nat.lt_irrefl new (by rw [e] at lt; exact lt)
    have by_ : ∀ r, Ruled (heardBy y (.rule d :: h)) r ↔ Ruled (heardBy y h) r := fun r => by
      rw [ruled_by, ruled_by]; exact and_congr_left fun m => ⟨fun hr => was hr (low m.1), ruled_old⟩
    refine and_congr ⟨fun q r hr o m i hi k => q r (ruled_old hr) o m i hi (heard_old k), fun q r hr o m i hi ⟨s, hs, os, ns⟩ =>
      q r (was hr (low m)) o m i hi ⟨s, was hs (ns ▸ Nat.lt_trans (o.2.2 i hi) (low m)), os, ns⟩⟩ (and_congr ?_ (allowed_near fun r _ => by_ r))
    rw [← refused_iff, ← refused_iff, verdict_same (fun _ => by rw [said_by, said_by, said_rule]) by_]
end
theorem RIGHTS_10 : Ecrdt.RIGHTS_10 library := by
  refine ⟨fun h x n one bad _ => ?_, fun h d y n al sy ay off => ?_, fun steps me w p new one fresh d m n => ?_⟩
  · have bad : ¬ Good (.said x :: h) x := fun g => bad ((acc _ x).mpr g)
    as_here
    refine ⟨fun c free => ?_, fun c => ?_⟩
    · exact (cell_after_uncounted one bad free n (cell_hidden.mp c).1).trans c
    · obtain ⟨m, e⟩ := cell_erased.mp c
      obtain ⟨z, sz, nz, mz, oz⟩ := made_iff.mp m
      obtain ⟨y, sy, gy, my⟩ := erased_iff.mp e
      exact cell_erased.mpr ⟨made_iff.mpr ⟨z, said_cons.mpr (.inr sz), nz, mz, (ok_iff ..).mpr (good_after_act one ((ok_iff ..).mp oz))⟩,
        erased_iff.mpr ⟨y, said_cons.mpr (.inr sy), good_after_act one gy, my⟩⟩
  · as_here
    have g : Good (.rule d :: h) y := (rule_elsewhere fun z u => not_theirs (off z u)).mp ((acc h y).mp ay)
    refine ⟨fun m => ?_, fun m free rests => ?_⟩
    · have e := erased_iff.mpr ⟨y, said_rule.mpr sy, g, m⟩
      constructor <;> intro c
      · have := (cell_present.mp c).2.1; rw [e] at this; cases this
      · have := (cell_hidden.mp c).2.1; rw [e] at this; cases this
    · intro c
      have := (cell_present.mp c).2.2
      rw [hidden_iff.mpr ⟨y, said_rule.mpr sy, g, m, fun ⟨z, sz, gz, q⟩ => free (lifted_iff.mpr ?_)⟩] at this
      · cases this
      -- This removal takes nothing in, so nobody has lifted what was not lifted before.
      have sz := said_rule.mp sz
      obtain ⟨counts, unheard_⟩ := rests z sz ((acc _ z).mpr gz)
      have near : ∀ {v p}, (v = d.who → d.name ∉ z.told) → ∀ r j, About r v p j → (Ruled (heardBy z h) r ↔ Ruled (heardBy z (.rule d :: h)) r) := fun ne r _ ab => by
        rw [ruled_by, ruled_by]
        refine and_congr_left fun ⟨inn, _⟩ => ⟨ruled_old, fun hr => (ruled_cases hr).resolve_left fun e => ?_⟩
        subst e; exact ne ab.2.1.symm inn
      refine ⟨z, sz, (acc h z).mp counts, q.imp id fun ⟨a, b, hole, bad, may⟩ => ⟨a, b, fun r hr o m i hi k => hole r (ruled_old hr) o m i hi (heard_old k), ?_, ?_⟩⟩
      · have ne : ∀ v, Under (heardBy z h) y v → v.author = d.who → d.name ∉ z.told := fun v u e => absurd e (off v (under_mono (fun _ => said_by.mp) u))
        exact (local_answer (Under (heardBy z h) y) (fun _ _ _ _ => by simp only [said_by, said_rule]) (fun _ u _ m s => under_closed u m s)
          (fun v u _ => barred_near (near (ne v u))) (fun v u _ => allowed_near fun r => near (ne v u) r _)
          (fun v u _ _ => recall_near fun r => near (ne v u) r _) y (.inl rfl)).2.mpr bad
      · exact (allowed_near fun r => near unheard_ r _).mpr may
  · have lw := (live_writes me steps).2 w p new
    as_here
    simp only [List.mem_cons, List.not_mem_nil, or_false] at m
    rcases m with rfl | rfl
    · exact lw.1 ▸ same_page one fresh n
    · exact lw.2.1 ▸ same_page one fresh n
theorem RIGHTS_36 : Ecrdt.RIGHTS_36 library := by
  refine ⟨?_, fun steps me w p new => ⟨fun fresh d m later one quiet e se a => ?_, fun k past take => ⟨rfl, fun fresh => ?_⟩⟩⟩
  · intro h a e al off
    rw [acc, acc, ref, ref]
    -- Whatever cites the permission says that it came after it.
    have uncited : ∀ {y : Edit} {k}, Under h e y → WellMade y → About a y.author y.part k → a.name ∉ y.permits ∧ y.name ∉ a.known := fun {y k} u wm ab => by
      have q := off y u ⟨ab.1, ab.2.1, rfl⟩
      exact ⟨fun m => q.1.elim (fun lt => absurd lt (Nat.not_lt.mpr (wm.cites _ m))) fun no => no m, q.2⟩
    have free : ∀ {y : Edit} {k}, Under h e y → WellMade y → About a y.author y.part k → ¬ Covers a y.cited := fun u wm ab cv =>
      have q := uncited u wm ab; (cv _ rfl).elim q.1 q.2
    have old : ∀ {d}, Ruled (.rule a :: h) d → d.allow = false → Ruled h d := fun hd ald => (ruled_cases hd).resolve_left fun e => by rw [e, al] at ald; cases ald
    have ends : ∀ {w p k} d, Ending h w p k d ↔ Ending (.rule a :: h) w p k d := fun d =>
      ⟨fun ⟨hd, ab, ald, no⟩ => ⟨ruled_old hd, ab, ald, fun c hc abc alc => no c (old hc alc) abc alc⟩,
        fun ⟨hd, ab, ald, no⟩ => ⟨old hd ald, ab, ald, fun c hc => no c (ruled_old hc)⟩⟩
    have stand : ∀ {y : Edit} {k}, Under h e y → WellMade y → ∀ r, Stands h y.author y.part k y.cited r ↔ Stands (.rule a :: h) y.author y.part k y.cited r :=
      fun u wm r => ⟨fun ⟨hr, ab, alr, cv, no⟩ => ⟨ruled_old hr, ab, alr, cv, fun d en => no d ((ends d).mpr en)⟩,
        fun ⟨hr, ab, alr, cv, no⟩ => ⟨(ruled_cases hr).resolve_left (fun e => free u wm (e ▸ ab) (e ▸ cv)), ab, alr, cv, fun d en => no d ((ends d).mp en)⟩⟩
    have grants : ∀ {y : Edit}, Under h e y → WellMade y → (Granted h y.author y.part .write y.cited ↔ Granted (.rule a :: h) y.author y.part .write y.cited) :=
      fun u wm => or_congr Iff.rfl (exists_congr fun r => ⟨fun ⟨hr, q⟩ => ⟨ruled_old hr, q⟩,
        fun ⟨hr, ab, alr, cv⟩ => ⟨(ruled_cases hr).resolve_left (fun e => free u wm (e ▸ ab) (e ▸ cv)), ab, alr, cv⟩⟩)
    have arrived_ : ∀ {y : Edit}, Under h e y → WellMade y → ∀ m ∈ y.permits, (Arrived h y.author y.part m ↔ Arrived (.rule a :: h) y.author y.part m) :=
      fun u wm m mm => exists_congr fun r => exists_congr fun k => ⟨fun ⟨hr, q⟩ => ⟨ruled_old hr, q⟩,
        fun ⟨hr, ab, nr⟩ => ⟨(ruled_cases hr).resolve_left (fun e => (uncited u wm (e ▸ ab)).1 (e ▸ nr ▸ mm)), ab, nr⟩⟩
    have q := local_answer (h := h) (k := .rule a :: h) (Under h e) (fun _ _ _ _ => said_rule.symm) (fun _ u _ m s => under_closed u m s)
      (fun y u wm => ?_) (fun y u wm => or_congr Iff.rfl (exists_congr (stand u wm)))
      (fun y u wm _ => or_congr Iff.rfl (exists_congr fun r => and_congr (stand u wm r) Iff.rfl)) e (.inl rfl)
    · exact ⟨q.1.symm, q.2.symm⟩
    · unfold Barred; rw [grants u wm]; simp only [ends]
      refine and_congr Iff.rfl (or_congr Iff.rfl (forall_congr' fun c => forall_congr' fun hc => ?_))
      cases hc
      exact forall_congr' fun m => forall_congr' fun mm => arrived_ u wm m mm
  · have lw := (live_writes me steps).2 w p new
    have same : ∀ r, Ruled (taken steps) r ↔ Ruled (taken steps ++ later) r := fun r =>
      ⟨fun s => ruled_append.mpr (.inl s), fun s => (ruled_append.mp s).resolve_right (quiet r)⟩
    have back := fun {k} => nothing_back (w := w) (p := p) (k := k) one (fun _ s => said_append.mpr (.inl s)) same fresh.2 (e := e)
    rw [acc] at a ⊢
    simp only [List.mem_cons, List.not_mem_nil, or_false] at m
    rcases m with rfl | rfl
    · exact back (lw.1 ▸ a) se
    · exact back (lw.2.1 ▸ a) se
  · have q : library.letIn (library.live me library.start steps) w p k past new take = { rule (taken steps) w p k true new take with past } :=
      congrArg (fun r : Rule => { r with past }) rule_live
    rw [q]
    exact .inr ⟨_, ruled_new rfl, written_about (al := true) (l := take) fresh.2, rfl, fun _ c => (by cases c), fun d en => .inl ((ruled_cases en.1).elim
      (fun e => by have := en.2.2.1; rw [e] at this; cases this) fun hd => mem_news.mpr ⟨d, hd, en.2.1.1, rfl⟩)⟩
theorem untouched (h : List Fact) (d a : Rule) (e : Edit) (_ : d.allow = false) (kd : d.kind = .write) (heard_ : d.name ∈ a.heard)
    (off : ∀ y, Under h e y → About d y.author y.part .write → Stands h y.author y.part .write y.cited a) :
    Accepted library (.rule d :: h) e ↔ Accepted library h e := by
  rw [acc, acc]
  refine (local_good (Under h e) (fun _ _ _ _ => said_rule.symm) (fun _ u _ m s => under_closed u m s) (fun y u _ => ?_)
    (fun y u _ _ => recall_near (skip fun ab => by have := ab.2.2; rw [kd] at this; cases this)) e (.inl rfl)).symm
  by_cases same : About d y.author y.part .write
  · have ⟨ha, ab, al, cv, no⟩ := off y u same
    exact ⟨fun _ => .inr ⟨a, ruled_old ha, ab, al, cv, fun c en => (ruled_cases en.1).elim (fun e => .inl (e ▸ heard_)) fun hc =>
      no c ⟨hc, en.2.1, en.2.2.1, fun c' hc' => en.2.2.2 c' (ruled_old hc')⟩⟩, fun _ => .inr ⟨a, ha, ab, al, cv, no⟩⟩
  · exact allowed_near (skip same)
theorem RIGHTS_12 : Ecrdt.RIGHTS_12 library := by
  intro h a d e c ag al ab no k
  have still : ∀ {d}, Against h e d → Against (.rule a :: h) e d := fun ⟨⟨hd, abd, ald, last⟩, nk⟩ => ⟨⟨ruled_old hd, abd, ald, fun c hc => (ruled_cases hc).elim
    (fun e _ f => by rw [e, al] at f; cases f) (last c)⟩, nk⟩
  exact cut_off (h := .rule a :: h) ⟨c.1, ⟨d, still ag⟩, fun r hr abr alr cv => (ruled_cases hr).elim (fun e => ⟨d, still ag, e ▸ no⟩) fun hr =>
    have ⟨d, ag, nh⟩ := c.2.2 r hr abr alr cv; ⟨d, still ag, nh⟩⟩ ((acc _ e).mp k).isMay
theorem RIGHTS_16 : Ecrdt.RIGHTS_16 library := by
  intro h r nf
  refine ⟨fun e => by rw [acc, acc]; exact (rule_elsewhere fun y _ t => nf (t.elim (·.1.1) (·.1.1.1))).symm, fun p w => ?_⟩
  rw [Bool.eq_iff_iff, sealed_iff, sealed_iff]; exact (allowed_near (skip fun ab => nf ab.1.1)).symm
theorem RIGHTS_17 : Ecrdt.RIGHTS_17 library := by
  intro w p q nf ne
  let a : Edit := { name := 1, author := w, part := p, permits := [1] }
  have wm : WellMade a := ⟨rfl, by simp [a, Edit.names, Edit.covers, Edit.lifts], by simp [a], by simp [a], by simp [a], by simp [a]⟩
  have only : ∀ {r}, Ruled [.rule (yes 1 w p)] r → r = yes 1 w p := fun hr => (ruled_cases hr).resolve_right fun q => by cases q.1
  refine ⟨[.rule (yes 1 w p)], a, rfl, rfl, (acc _ a).mpr (.build wm (no_covers_straight wm rfl) (.inr ⟨yes 1 w p, ?_⟩) (no_covers_back rfl)
    (by simp [a, Edit.covers, Edit.lifts]) (by simp [a])), fun k => ?_⟩
  · exact told_stands (ruled_new rfl) ⟨⟨rfl, rfl, fun _ m => by cases m⟩, rfl, rfl⟩ rfl (fun c hc => by cases hc; exact .inl (.head _)) fun d hd al _ => by
      rw [only hd] at al; cases al
  · rcases allowed_granted ((acc _ _).mp k).isMay with f | ⟨r, hr, ab, _⟩
    · exact nf f
    · rw [only hr] at ab; exact ne ab.1.2.1
theorem RIGHTS_20 : Ecrdt.RIGHTS_20 library := fun h p w s => ((sealed_iff h p w).mp s).imp id fun ⟨r, hr, ab, al, _⟩ => ⟨r, hr, ab, al⟩
theorem RIGHTS_24 : Ecrdt.RIGHTS_24 library := by
  intro h e r k off a
  have s : Same (unpack [{ facts := [.rule r] }, { facts := h, key := k }]) (unpack [{ facts := .rule r :: h }]) := fun f => by simp [unpack]
  refine ((after_alike s).verdict e).trans ((acc (.rule r :: h) e).mpr ?_)
  exact (rule_elsewhere fun y u => not_theirs (off y u)).mp ((acc h e).mp a)

/-! ### Secrecy -/

theorem SECRET_1 : Ecrdt.SECRET_1 library := fun _ _ e => e
theorem SECRET_4 : Ecrdt.SECRET_4 library := by
  refine ⟨fun p h k f g => ?_, fun p e d c s => ?_⟩ <;> show listed _ = listed _ <;>
    simp only [listed, List.length_append, List.length_cons, List.length_nil]
theorem live_length (me) : ∀ steps (s : List Fact), (now me s steps).length ≤ s.length + (taken steps).length
  | [], _ => Nat.le_refl _
  | .take p :: rest, s => by
    have := live_length me rest (s ++ ours p.facts)
    have le : (ours p.facts).length ≤ p.facts.length := List.length_filter_le _ _
    rw [List.length_append] at this; rw [show taken (.take p :: rest) = p.facts ++ taken rest from rfl, List.length_append]
    exact Nat.le_trans this (by omega)
  | .forget :: rest, s => Nat.le_trans (live_length me rest (forget me s)) (Nat.add_le_add_right (List.length_filter_le _ _) _)
theorem SECRET_3 : Ecrdt.SECRET_3 library := ⟨fun p h k _ _ => SECRET_4.1 p h k _ _, fun _ _ _ => ⟨rfl, rfl⟩,
  fun steps me => Nat.le_trans (once_length _) <| Nat.le_trans (live_length me steps []) (Nat.le_of_eq (Nat.zero_add _))⟩

theorem swap_content (n m : Name) (g : Content → Content) (c : Content) (s : Int) :
    swap n g (.content m c s) = if m = n then .content m (g c) (c + s - g c) else .content m c s := rfl
theorem swap_draft (n : Name) (e : Edit) (g : Content → Content) (c : Content) : swap n g (.draft e c) = if e.name = n then .draft e (g c) else .draft e c := rfl
theorem swap_said (n g x) (h : List Fact) : Said (h.map (swap n g)) x ↔ Said h x := by
  refine and_congr_left fun _ => ?_; rw [List.mem_map]
  constructor
  · rintro ⟨f, hf, e⟩
    cases f with
    | said y => exact (show Fact.said y = Fact.said x from e) ▸ hf
    | content m c s => rw [swap_content] at e; split at e <;> cases e
    | draft y c => rw [swap_draft] at e; split at e <;> cases e
    | _ => cases e
  · intro s; exact ⟨_, s, rfl⟩
theorem swap_ruled (n g x) (h : List Fact) : Ruled (h.map (swap n g)) x ↔ Ruled h x := by
  refine and_congr_left fun _ => ?_; rw [List.mem_map]
  constructor
  · rintro ⟨f, hf, e⟩
    cases f with
    | rule r => exact (show Fact.rule r = Fact.rule x from e) ▸ hf
    | content m c s => rw [swap_content] at e; split at e <;> cases e
    | draft y c => rw [swap_draft] at e; split at e <;> cases e
    | _ => cases e
  · intro s; exact ⟨_, s, rfl⟩
/-- Nor does whether something is kept. -/
theorem kept_swap (h : List Fact) (me n g f) : kept h me (swap n g f) = kept h me f := by
  cases f with
  | content m c s => rw [swap_content]; split <;> rfl
  | draft e c => rw [swap_draft]; split <;> rfl
  | _ => rfl
theorem foreign_swap (n g f) : foreign (swap n g f) = foreign f := by
  cases f with
  | content m c s => rw [swap_content]; split <;> rfl
  | draft e c => rw [swap_draft]; split <;> rfl
  | _ => rfl
/-- So a device that had other content behind the lock, and did all the same, holds the same with that content in it. -/
theorem live_swap (me n g) (steps : List Step) : ∀ s : List Fact, now me (s.map (swap n g)) (steps.map (swapStep n g)) = (now me s steps).map (swap n g) := by
  induction steps with
  | nil => intro s; rfl
  | cons t rest ih =>
    intro s
    cases t with
    | take p =>
      show now me (s.map (swap n g) ++ ours (p.facts.map (swap n g))) _ = _
      have : ours (p.facts.map (swap n g)) = (ours p.facts).map (swap n g) := by
        unfold ours; rw [List.filter_map]; congr 2; funext f; exact congrArg (!·) (foreign_swap n g f)
      rw [this, ← List.map_append]; exact ih _
    | forget =>
      show now me (forget me (s.map (swap n g))) _ = _
      have : forget me (s.map (swap n g)) = (forget me s).map (swap n g) := by
        unfold forget
        rw [kept_same (fun x => swap_said n g x s) me, List.filter_map]
        congr 2; funext f; exact kept_swap s me n g f
      rw [this]; exact ih _
/-- Whether something is released depends on the lock, never on what is behind it. -/
theorem released_swap (h : List Fact) (w n g f) : released h w (swap n g f) = released h w f := by
  cases f with
  | content m c s =>
    rw [swap_content]
    split
    · have : lockOf (g c) (↑c + s - ↑(g c)) = lockOf c s := by unfold lockOf; omega
      show made h m _ = made h m _; rw [this]
    · rfl
  | draft e c => rw [swap_draft]; split <;> rfl
  | _ => rfl
theorem give_swap {h : List Fact} {w n} (g) (none : ∀ c s, Fact.content n c s ∉ give h w) : give (h.map (swap n g)) w = give h w := by
  have none : ∀ c s, Fact.content n c s ∉ h.filter (released h w) := fun c s m => none c s (List.mem_eraseDups.mpr m)
  unfold give; congr 1
  rw [funext (released_same (fun x => swap_said n g x h) (fun r => swap_ruled n g r h) w), List.filter_map]
  have same : (released h w ∘ swap n g) = released h w := funext (released_swap h w n g)
  rw [same]
  refine (List.map_congr_left fun f hf => ?_).trans (List.map_id _)
  cases f with
  | content m c s =>
    rw [swap_content]
    split
    · rename_i e; subst e; exact absurd hf (none c s)
    · rfl
  | draft e c => have := (List.mem_filter.mp hf).2; cases this
  | _ => rfl
theorem swap_inj {n : Name} {g : Content → Content} (one : OneToOne g) : ∀ a b, swap n g a = swap n g b → a = b := by
  intro a b e
  cases a <;> cases b <;> simp only [swap] at e <;> repeat' split at e
  all_goals first
    | (injection e with e₁ e₂ e₃; have e₂ := one _ _ e₂; subst e₁; subst e₂; congr 1; omega)
    | (injection e with e₁ e₂; have e₂ := one _ _ e₂; subst e₁; subst e₂; rfl)
    | exact e
    | (cases e; done)
    | (injection e; simp_all)
theorem pack_wire (steps me n) {g : Content → Content} (one : OneToOne g) : library.wire (library.pack (library.live me library.start (steps.map (swapStep n g)))) =
    library.wire (library.pack (library.live me library.start steps)) := by
  show listed { facts := (now me ([].map (swap n g)) (steps.map (swapStep n g))).eraseDups } = listed { facts := (now me [] steps).eraseDups }
  rw [live_swap, once_map (swap_inj one)]; simp [listed]
theorem SECRET_2 : Ecrdt.SECRET_2 library := by
  refine ⟨fun p h k _ _ _ _ _ => SECRET_4.1 p h k _ _, fun steps me n _ one => pack_wire steps me n one, fun steps me w => ⟨?_, fun n g one => ?_⟩⟩
  · exact Nat.le_trans (once_length _) (Nat.le_trans (List.length_filter_le _ _) (Nat.le_trans (live_length me steps []) (by simp)))
  · show listed { facts := give (now me ([].map (swap n g)) (steps.map (swapStep n g))) w } = listed { facts := give (now me [] steps) w }
    rw [live_swap]
    have : give ((now me [] steps).map (swap n g)) w = (give (now me [] steps) w).map (swap n g) := by
      unfold give
      rw [funext (released_same (fun x => swap_said n g x _) (fun r => swap_ruled n g r _) w), List.filter_map, once_map (swap_inj one)]
      congr 3; exact funext (released_swap _ w n g)
    simp only [listed, this, List.length_map]
theorem give_live {me w n} (g) (steps : List Step) (none : Denied library (library.live me library.start steps) w n) :
    library.give (library.live me library.start (steps.map (swapStep n g))) w = library.give (library.live me library.start steps) w := by
  show give (now me ([].map (swap n g)) (steps.map (swapStep n g))) w = give (now me [] steps) w
  rw [live_swap]; exact give_swap g none
theorem SECRET_8 : Ecrdt.SECRET_8 library := by
  intro h w n c s none hc guess
  refine ⟨h.map (swap n fun _ => guess), c + s - guess, ?_, by omega, fun x => swap_said .., fun r => swap_ruled .., ?_⟩
  · exact List.mem_map.mpr ⟨_, hc, by simp [swap]⟩
  · unfold Denied at none; as_here at none; as_here; exact give_swap _ none
theorem SECRET_9 : Ecrdt.SECRET_9 library := fun steps me _ _ n g one none t =>
  ⟨give_live g (steps t) (none t).1, give_live g (steps t) (none t).2, pack_wire (steps t) me n one⟩
theorem mem_give {h : List Fact} {w f} : f ∈ library.give h w ↔ f ∈ h ∧ released h w f = true := List.mem_eraseDups.trans List.mem_filter
theorem released_content {h : List Fact} {w n c s} : released h w (.content n c s) = true ↔
    ∃ x, Said h x ∧ x.name = n ∧ x.makes = true ∧ Good h x ∧ x.lock = c + s ∧ Allowed h w x.part .read none ∧ Readable library h n (MayRecall h w x.part none) := by
  show made h n _ = true ↔ _
  rw [made_iff]
  refine exists_congr fun x => ?_
  rw [Bool.and_eq_true, Bool.and_eq_true, Bool.and_eq_true, Bool.or_eq_true, Bool.and_eq_true, ok_iff, beq_iff_eq, beq_iff_eq, beq_iff_eq, stands_iff, recalls_iff,
      and_assoc, and_assoc]
  rfl
theorem SECRET_13 : Ecrdt.SECRET_13 library := by
  intro h w n c s m
  unfold Readable; as_here at m ⊢
  obtain ⟨m, r⟩ := mem_give.mp m
  obtain ⟨x, sx, nx, _, gx, lx, ax, p⟩ := released_content.mp r
  exact ⟨m, x, sx, nx, (acc h x).mpr gx, lx, ax, p⟩
def open_ : Fact → Bool | .draft .. => false | _ => true
theorem open_said (h : List Fact) (x) : Said (h.filter open_) x ↔ Said h x := by unfold Said; rw [List.mem_filter]; simp [open_]
theorem open_ruled (h : List Fact) (x) : Ruled (h.filter open_) x ↔ Ruled h x := by unfold Ruled; rw [List.mem_filter]; simp [open_]
theorem live_open (me) : ∀ steps (s : List Fact), now me (s.filter open_) (steps.map noDrafts) = (now me s steps).filter open_
  | [], _ => rfl
  | .take p :: rest, s => by
    have := live_open me rest (s ++ ours p.facts)
    have e : (ours p.facts).filter open_ = ours (p.facts.filter open_) := by
      unfold ours; rw [List.filter_filter, List.filter_filter]; congr 1; funext f; exact Bool.and_comm ..
    rw [List.filter_append, e] at this; exact this
  | .forget :: rest, s => by
    have := live_open me rest (forget me s)
    have e : (forget me s).filter open_ = forget me (s.filter open_) := by
      unfold forget; rw [kept_same (open_said s) me, List.filter_filter, List.filter_filter]
      congr 1; funext f; exact Bool.and_comm ..
    rw [e] at this; exact this
theorem give_open (h : List Fact) (w) : give (h.filter open_) w = give h w := by
  unfold give; congr 1
  rw [funext (released_same (open_said h) (open_ruled h) w), List.filter_filter]
  congr 1; funext f; cases f <;> simp [released, open_]
theorem SECRET_17 : Ecrdt.SECRET_17 library := by
  refine ⟨fun h w p nf un => ?_, fun steps me w p new nf fresh => ?_⟩ <;> rw [← Bool.not_eq_true, sealed_iff]
  · rintro (f | ⟨r, hr, ab, al, _, no⟩)
    · exact nf f
    · obtain ⟨d, en, nh⟩ := un r hr ab al
      exact (no d en).elim nh fun ⟨_, hc, _⟩ => by cases hc
  · rw [(((live_writes me steps).2 w p new).2.1 : library.shut (library.live me library.start steps) w p new = _)]; exact put_out nf fresh.2
theorem no_part {h : List Fact} {w} (out : ¬ Member h w) (p) : holdsIn h w p = false := by
  rw [← Bool.not_eq_true, holdsIn_iff]; exact fun ⟨k, a⟩ => out (.inr ⟨p, k, a⟩)
theorem released_place {h : List Fact} {w f p} (e : place f = some p) (own : ∀ r, f = .rule r → r.who ≠ w) : released h w f = holdsIn h w p := by
  have d := place_home e
  cases f <;> simp only [foreign, bne_eq_false_iff_eq] at d
  case said x => rw [place_said d] at e; cases e; exact Bool.and_eq_right_iff_imp.mpr fun _ => beq_iff_eq.mpr d
  case newer x => rw [place_newer d] at e; cases e; exact Bool.and_eq_right_iff_imp.mpr fun _ => beq_iff_eq.mpr d
  case rule r =>
    rw [place_rule d] at e; cases e
    show (r.doc == home && (holdsIn h w r.part || r.who == w)) = _
    rw [beq_iff_eq.mpr d, show (r.who == w) = false by simpa using own r rfl, Bool.true_and, Bool.or_false]
  all_goals cases e
theorem SECRET_35 : Ecrdt.SECRET_35 library := by
  refine ⟨fun h w => ⟨fun x m => ?_, fun r m => ?_⟩, fun h f p me w pf no no' => ?_⟩ <;> try as_here at m
  · have q : ∀ {b}, (b && holdsIn h w x.part) = true → Holds_in h w x.part := fun q => (holdsIn_iff h w x.part).mp (Bool.and_eq_true_iff.mp q).2
    exact m.elim (fun m => q (mem_give.mp m).2) fun m => q (mem_give.mp m).2
  · have m : (r.doc == home && (holdsIn h w r.part || r.who == w)) = true := (mem_give.mp m).2
    rw [Bool.and_eq_true, Bool.or_eq_true, beq_iff_eq, beq_iff_eq] at m
    exact m.2.elim (fun a => .inr ((holdsIn_iff h w r.part).mp a)) .inl
  -- Whatever is about another part than `p` is as it was.
  have rule_ : ∀ {q}, q ≠ p → ∀ r : Rule, r.part = q → (Ruled (f :: h) r ↔ Ruled h r) := fun ne r pr => and_congr_left fun d => by
    rw [List.mem_cons]; exact ⟨fun a => a.resolve_left fun e => ne (by rw [← e, place_rule d] at pf; exact pr.symm.trans (Option.some.inj pf)), .inr⟩
  have near : ∀ {q v}, q ≠ p → (Holds_in (f :: h) v q ↔ Holds_in h v q) := fun ne => holds_near (rule_ ne)
  refine ⟨fun g => ?_, fun one sep own => ?_⟩
  · as_here; rw [Bool.eq_iff_iff]; refine digest_iff.trans (Iff.trans ?_ digest_iff.symm)
    constructor
    · rintro ⟨m, q, pg, a, b⟩
      by_cases e : q = p
      · exact absurd (e ▸ b) no'
      · exact ⟨(List.mem_cons.mp m).resolve_left fun i => e (by rw [i, pf] at pg; exact (Option.some.inj pg).symm), q, pg, (near e).mp a, (near e).mp b⟩
    · rintro ⟨m, q, pg, a, b⟩
      by_cases e : q = p
      · exact absurd (e ▸ b) no
      · exact ⟨List.mem_cons.mpr (.inr m), q, pg, (near e).mpr a, (near e).mpr b⟩
  · as_here
    have holds_ : ∀ q, holdsIn (f :: h) w q = holdsIn h w q := fun q => by
      rw [Bool.eq_iff_iff, holdsIn_iff, holdsIn_iff]
      by_cases e : q = p
      · subst e; exact iff_of_false no' no
      · exact near e
    have away : released (f :: h) w f = false := by
      rw [released_place pf own, holds_, ← Bool.not_eq_true, holdsIn_iff]; exact no
    unfold give; rw [List.filter_cons_of_neg (by rw [away]; exact Bool.false_ne_true)]
    congr 1; refine List.filter_congr fun g _ => ?_
    cases g with
    | said x => exact congrArg (x.doc == home && ·) (holds_ _)
    | newer x => exact congrArg (x.doc == home && ·) (holds_ _)
    | rule r => exact congrArg (fun b => r.doc == home && (b || r.who == w)) (holds_ _)
    | content n c s =>
      -- An item in a part of theirs that rests on nothing elsewhere counts as it did, and is on view as it was.
      have item : ∀ {x}, Said (f :: h) x → x.name = n → Allowed (f :: h) w x.part .read none →
          Said h x ∧ (Good (f :: h) x ↔ Good h x) ∧ cell h n = cell (f :: h) n ∧ (MayRecall (f :: h) w x.part none ↔ MayRecall h w x.part none) ∧
            Allowed h w x.part .read none := fun {x} sx nx ax => by
        have ne : x.part ≠ p := fun e => no' ⟨_, e ▸ ax⟩
        have sp := sep _ ((near ne).mp ⟨_, ax⟩)
        have acts : ∀ y : Edit, y.part = x.part → (Said (f :: h) y ↔ Said h y) := fun y py => and_congr_left fun d => by
          rw [List.mem_cons]; exact ⟨fun a => a.resolve_left fun e => ne (by rw [← e, place_said d] at pf; exact py.symm.trans (Option.some.inj pf)), .inr⟩
        have back : ∀ y, Said h y → Said (f :: h) y := fun y s => ⟨List.mem_cons_of_mem _ s.1, s.2⟩
        refine ⟨(acts x rfl).mp sx, (part_answer (fun y sy py => (sp y sy py).2) acts back (rule_ ne) rfl (sp x sx rfl).2).1,
          (page_of one sp acts back (rule_ ne)).2 n fun y sy ny => by rw [one.said sy sx (ny.trans nx.symm)],
          recall_near fun r ab => rule_ ne r ab.1.2.1, (allowed_near fun r ab => rule_ ne r ab.1.2.1).mp ax⟩
      rw [Bool.eq_iff_iff, released_content, released_content]
      refine exists_congr fun x => ⟨fun ⟨sx, nx, mkd, g, l, ax, rd⟩ => ?_, fun ⟨sx, nx, mkd, g, l, ax, rd⟩ => ?_⟩
      · obtain ⟨sx', gg, ce, rc, ax'⟩ := item sx nx ax
        exact ⟨sx', nx, mkd, gg.mp g, l, ax', rd.imp (ce.trans ·) fun q => ⟨ce.trans q.1, rc.mp q.2⟩⟩
      · have ne : x.part ≠ p := fun e => no ⟨_, e ▸ ax⟩
        obtain ⟨_, gg, ce, rc, _⟩ := item ⟨List.mem_cons_of_mem _ sx.1, sx.2⟩ nx ((allowed_near fun r ab => rule_ ne r ab.1.2.1).mpr ax)
        exact ⟨⟨List.mem_cons_of_mem _ sx.1, sx.2⟩, nx, mkd, gg.mpr g, l, (allowed_near fun r ab => rule_ ne r ab.1.2.1).mpr ax,
          rd.imp (ce.symm.trans ·) fun q => ⟨ce.symm.trans q.1, rc.mpr q.2⟩⟩
    | _ => rfl
theorem told_only (h : List Fact) (w : Who) (out : ¬ Member h w) : ∀ f ∈ library.give (library.on h) w, ∃ r, f = .rule r ∧ r.who = w := by
  intro f m
  as_here at m
  obtain ⟨_, r⟩ := mem_give.mp m
  cases f with
  | said x => rw [show released h w (.said x) = (_ && holdsIn h w x.part) from rfl, no_part out, Bool.and_false] at r; cases r
  | newer x => rw [show released h w (.newer x) = (_ && holdsIn h w x.part) from rfl, no_part out, Bool.and_false] at r; cases r
  | rule x =>
    rw [show released h w (.rule x) = (_ && (holdsIn h w x.part || x.who == w)) from rfl, no_part out, Bool.false_or, Bool.and_eq_true, beq_iff_eq] at r
    exact ⟨x, rfl, beq_iff_eq.mp r.2⟩
  | content n c s =>
    obtain ⟨x, _, _, _, _, _, ax, _⟩ := released_content.mp r
    exact absurd (.inr ⟨_, _, ax⟩) out
  | _ => cases r
theorem SECRET_26 : Ecrdt.SECRET_26 library := sealed_iff

theorem erases_gone {h : List Fact} {x : Edit} {n : Name} (e : Erases library h x n) : goneForGood h n = true := by
  obtain ⟨sx, ax, au, ne, un, ex⟩ := e
  have gx := (acc h x).mp ax
  refine (gone_iff h n).mpr ⟨x, sx, au, ex, ne, un, gx.wellMade, fun m hm => ?_⟩
  obtain ⟨y, sy, ny⟩ := gx.isCovered m hm
  exact ⟨y, sy, ny, (gx.isStraight y sy).1 (ny ▸ hm)⟩
theorem not_own {h : List Fact} {x : Edit} {n me} (e : Erases library h x n) (other : x.author = me ∨ ∀ y, Said h y → y.name = n → y.author ≠ me) :
    ownWords h me n = false := by
  rw [← Bool.not_eq_true, ownWords_iff]
  rintro ⟨⟨y, sy, ny, _, ay⟩, no⟩
  rcases other with a | a
  · exact no x e.1 a ((acc h x).mp e.2.1).wellMade e.2.2.2.2.2
  · exact a y sy ny ay
theorem has_false {h : List Fact} {f : Fact} (m : f ∉ h) : library.holds h f = false := by
  rw [← Bool.not_eq_true, has_iff]; exact m
/-- What an erasure drops from the whole history, no device of `me` still holds once it has tidied. -/
theorem not_left {me : Who} {steps : List Step} {f : Fact} (l : kept (taken steps) me f = false) : f ∉ forget me (now me [] steps) := by
  intro m
  have := (mem_forget.mp m).2
  rw [kept_same (fun _ => live_said) me, l] at this; cases this
theorem lost_content {h : List Fact} {me n c k} (g : goneForGood h n = true) (o : ownWords h me n = false) : kept h me (.content n c k) = false := by
  show (!_ || _) = false; rw [g, o]; rfl
theorem SECRET_30 : Ecrdt.SECRET_30 library := by
  intro steps n x me h s one e other
  have g := erases_gone e
  have o := not_own e other
  have lc : ∀ c k, kept h me (.content n c k) = false := fun c k => lost_content g o
  have ld : ∀ e' c, Fact.draft e' c ∈ h → e'.name = n → kept h me (.draft e' c) = false := by
    intro e' c he ne
    by_cases doc : e'.doc = home
    case neg => show (e'.doc == home && _) = false; rw [show (e'.doc == home) = false by simpa using doc]; rfl
    show (_ && (!_ || (_ && !_))) = false
    rw [ne, g, Bool.not_true, Bool.false_or, beq_iff_eq.mpr doc, Bool.true_and, Bool.and_eq_false_iff, Bool.not_eq_false']
    rcases other with a | a
    · exact .inr (erasedBy_iff.mpr ⟨x, e.1, a, ((acc h x).mp e.2.1).wellMade, e.2.2.2.2.2⟩)
    · obtain ⟨y, sy, ny⟩ := gone_known g
      have : e' = y := one e' y (.inr ⟨⟨c, he⟩, doc⟩) (.inl sy) (ne.trans ny.symm)
      exact .inl (by simpa [this] using a y sy ny)
  have mc : ∀ c k, Fact.content n c k ∉ forget me (now me [] steps) := fun c k => not_left (lc c k)
  have md : ∀ e' c, e'.name = n → Fact.draft e' c ∉ forget me (now me [] steps) := fun e' c ne m =>
    not_left (ld e' c (live_fewer me steps _ (mem_forget.mp m).1) ne) m
  refine ⟨fun c k => ⟨has_false (mc c k), fun q => mc c k (List.mem_eraseDups.mp q), fun w q => mc c k (mem_give.mp q).1⟩,
    fun e' c ne => ⟨has_false (md e' c ne), fun q => md e' c ne (List.mem_eraseDups.mp q)⟩, fun g' => ?_⟩
  show forget me (now me ([].map (swap n g')) (steps.map (swapStep n g'))) = forget me (now me [] steps)
  rw [live_swap]
  have : forget me ((now me [] steps).map (swap n g')) = (forget me (now me [] steps)).map (swap n g') := by
    unfold forget
    rw [kept_same (fun x => swap_said n g' x _) me, List.filter_map]
    congr 2; funext f; exact kept_swap _ me n g' f
  rw [this]
  refine (List.map_congr_left fun f hf => ?_).trans (List.map_id _)
  cases f with
  | content m c k =>
    rw [swap_content]; split
    · rename_i q; subst q; exact absurd hf (mc c k)
    · rfl
  | draft e' c =>
    rw [swap_draft]; split
    · rename_i q; exact absurd hf (md e' c q)
    · rfl
  | _ => rfl

/-! ### What the library writes -/

theorem SECRET_7 : Ecrdt.SECRET_7 library := by
  refine ⟨fun steps _ _ _ g none t => give_live g (steps t) (none t), fun steps me m g => ?_⟩
  have e : library.live me library.start (steps.map (swapStep m g)) = (now me [] steps).map (swap m g) := live_swap me m g steps []
  rw [e]; exact same_writing (fun x => swap_said m g x _) (fun r => swap_ruled m g r _) me
theorem SECRET_15 : Ecrdt.SECRET_15 library := by
  refine ⟨fun h w e c => ?_, fun steps me => ?_⟩
  · as_here
    refine ⟨fun m => (by have := (mem_give.mp m).2; cases this), fun me f => ?_⟩
    have near : ∀ {v p}, Holds_in (h ++ [.draft e c]) v p ↔ Holds_in h v p := holds_near fun r _ => by simp [Ruled]
    rw [Bool.eq_iff_iff]; refine digest_iff.trans (Iff.trans ?_ digest_iff.symm); unfold Both; simp only [near]
    refine and_congr_left fun ⟨p, pf, _⟩ => ?_
    rw [List.mem_append]; exact ⟨fun q => q.resolve_right fun q => (by rw [List.mem_singleton.mp q] at pf; cases pf), .inl⟩
  · have e : library.live me library.start (steps.map noDrafts) = (now me [] steps).filter open_ := live_open me steps []
    dsimp only; rw [e]
    exact ⟨fun w => give_open _ w, same_writing (open_said _) (open_ruled _) me⟩

theorem partOf_eq {h : List Fact} (one : OneName h) {x : Edit} (sx : Said h x) : partOf h x.name = x.part := by
  have mem : ∀ {q}, q ∈ ((acts h).filter (·.name == x.name)).map (·.part) ↔ q = x.part := fun {q} => by
    simp only [names_of, mem_acts, beq_iff_eq]
    exact ⟨fun ⟨y, ⟨sy, ny⟩, e⟩ => one.said sy sx ny ▸ e.symm, fun e => ⟨x, ⟨sx, rfl⟩, e.symm⟩⟩
  obtain ⟨t, e⟩ := some_highest (mem.mpr rfl)
  unfold partOf; rw [e]; exact mem.mp (highest.mp e).1
/-- The same rule, except that one of the two may claim to have heard of `m`. -/
def Twin (m : Name) (c d : Rule) : Prop := d.name = c.name ∧ (d.who, d.kind, d.allow, d.past, d.known) = (c.who, c.kind, c.allow, c.past, c.known) ∧
  (∀ p, c.On p ↔ d.On p) ∧ ∀ n, n ≠ m → (n ∈ c.heard ↔ n ∈ d.heard)
/-- Two histories that differ only in such claims, and nobody has `m`. -/
structure Twins (m : Name) (a b : List Fact) : Prop where
  there : ∀ c, Ruled a c → ∃ d, Ruled b d ∧ Twin m c d
  back : ∀ c, Ruled b c → ∃ d, Ruled a d ∧ Twin m c d
  old : ∀ c, Ruled a c → c.name ≠ m
theorem Twin.about {m} {c d : Rule} {w p k} (q : Twin m c d) : About c w p k ↔ About d w p k := by
  obtain ⟨_, q, on_, _⟩ := q; simp only [Prod.mk.injEq] at q
  unfold About; rw [on_, q.1, q.2.1]
section
variable {m : Name} {a b : List Fact} (t : Twins m a b)
include t
theorem Twins.ending {w p k c d} (hc : Ruled a c) (q : Twin m c d) (en : Ending b w p k d) : Ending a w p k c := by
  have e := q.2.1; simp only [Prod.mk.injEq] at e
  refine ⟨hc, q.about.mpr en.2.1, e.2.2.1 ▸ en.2.2.1, fun s hs ab al m => ?_⟩
  obtain ⟨s', hs', q'⟩ := t.there s hs
  have e' := q'.2.1; simp only [Prod.mk.injEq] at e'
  exact en.2.2.2 s' hs' (q'.about.mp ab) (e'.2.2.1.trans al) (q.1 ▸ (q'.2.2.2 _ (t.old c hc)).mp m)
theorem Twins.stands {w p k n r} (st : Stands a w p k n r) : ∃ s, Stands b w p k n s ∧ s.past = r.past := by
  obtain ⟨s, hs, q⟩ := t.there r st.1
  have e := q.2.1; simp only [Prod.mk.injEq] at e
  refine ⟨s, ⟨hs, q.about.mp st.2.1, e.2.2.1.trans st.2.2.1, fun c hc => ?_, fun d en => ?_⟩, e.2.2.2.1⟩
  · rw [q.1, e.2.2.2.2]; exact st.2.2.2.1 c hc
  · obtain ⟨c, hc, q'⟩ := t.back d en.1
    have q' : Twin m c d := ⟨q'.1.symm, q'.2.1.symm, fun p => (q'.2.2.1 p).symm, fun n ne => (q'.2.2.2 n ne).symm⟩
    have e' := q'.2.1; simp only [Prod.mk.injEq] at e'
    refine (st.2.2.2.2 c (t.ending hc q' en)).imp (fun i => q'.1 ▸ (q.2.2.2 _ (t.old c hc)).mp i) fun ⟨x, hx, i⟩ => ⟨x, hx, e'.2.2.2.2 ▸ i⟩
theorem Twins.allowed {w p k n} (q : Allowed a w p k n) : Allowed b w p k n := q.imp id fun ⟨_, st⟩ => have ⟨s, st, _⟩ := t.stands st; ⟨s, st⟩
theorem Twins.recall {w p n} (q : MayRecall a w p n) : MayRecall b w p n := q.imp id fun ⟨_, st, pa⟩ => have ⟨s, st, e⟩ := t.stands st; ⟨s, st, e.trans pa⟩
theorem Twins.granted {w p k n} (q : Granted a w p k n) : Granted b w p k n := q.imp id fun ⟨r, hr, ab, al, cv⟩ => by
  obtain ⟨s, hs, q⟩ := t.there r hr
  have e := q.2.1; simp only [Prod.mk.injEq] at e
  exact ⟨s, hs, q.about.mp ab, e.2.2.1.trans al, fun c hc => by rw [q.1, e.2.2.2.2]; exact cv c hc⟩
theorem Twins.barred {w p k n} (q : Barred a w p k n) (o : ∀ c, Ruled b c → c.name ≠ m) : Barred b w p k n := by
  obtain ⟨⟨d, en, nk⟩, here⟩ := q
  obtain ⟨c, hc, q⟩ := t.there d en.1
  have e := q.2.1; simp only [Prod.mk.injEq] at e
  have u : Twins m b a := ⟨t.back, t.there, o⟩
  refine ⟨⟨c, u.ending hc ⟨q.1.symm, q.2.1.symm, fun p => (q.2.2.1 p).symm, fun n ne => (q.2.2.2 n ne).symm⟩ en, fun x hx => by rw [e.2.2.2.2]; exact nk x hx⟩, ?_⟩
  refine here.imp t.granted fun all x hx i hi => ?_
  obtain ⟨r, k, hr, ab, nr⟩ := all x hx i hi
  obtain ⟨s, hs, q⟩ := t.there r hr; exact ⟨s, k, hs, q.about.mp ab, q.1.trans nr⟩
end
theorem claims_on {r : Rule} {m : Name} (lt : m < r.name) (p) : ({ r with heard := m :: r.heard } : Rule).On p ↔ r.On p := and_congr Iff.rfl (and_congr Iff.rfl
  ⟨fun q n hn => q n (List.mem_cons_of_mem _ hn), fun q n hn => (List.mem_cons.mp hn).elim (fun e => e ▸ lt) (q n)⟩)
/-- Whatever asks what somebody had heard asks about rules that are here, and `m` is not. -/
theorem made_up {h : List Fact} {r : Rule} {m : Name} (lt : m < r.name) (none_ : ∀ d, Ruled h d → d.name ≠ m) :
    (∀ e, verdict (.rule { r with heard := m :: r.heard } :: h) e = verdict (.rule r :: h) e) ∧
      ∀ w p k n, Allowed (.rule { r with heard := m :: r.heard } :: h) w p k n ↔ Allowed (.rule r :: h) w p k n := by
  let r' : Rule := { r with heard := m :: r.heard }
  have self : ∀ c, Twin m c c := fun c => ⟨rfl, rfl, fun _ => Iff.rfl, fun _ _ => Iff.rfl⟩
  have mem : ∀ n, n ≠ m → (n ∈ r'.heard ↔ n ∈ r.heard) := fun n ne => List.mem_cons.trans (or_iff_right ne)
  have there : ∀ c, Ruled (.rule r' :: h) c → ∃ d, Ruled (.rule r :: h) d ∧ Twin m c d := fun c hc => (ruled_cases hc).elim
    (fun e => ⟨r, ruled_new (e ▸ hc.2 : r'.doc = home), by rw [e]; exact ⟨rfl, rfl, claims_on lt, mem⟩⟩) fun hc => ⟨c, ruled_old hc, self c⟩
  have back : ∀ c, Ruled (.rule r :: h) c → ∃ d, Ruled (.rule r' :: h) d ∧ Twin m c d := fun c hc => (ruled_cases hc).elim
    (fun e => ⟨r', ruled_new (e ▸ hc.2 : r.doc = home), by rw [e]; exact ⟨rfl, rfl, fun p => (claims_on lt p).symm, fun n ne => (mem n ne).symm⟩⟩)
    fun hc => ⟨c, ruled_old hc, self c⟩
  have old : ∀ {s : Rule}, s.name = r.name → ∀ c, Ruled (.rule s :: h) c → c.name ≠ m := fun e c hc => (ruled_cases hc).elim
    (fun q => by rw [q, e]; exact Nat.ne_of_gt lt) (none_ c)
  have a : Twins m (.rule r' :: h) (.rule r :: h) := ⟨there, back, old rfl⟩
  have b : Twins m (.rule r :: h) (.rule r' :: h) := ⟨back, there, old rfl⟩
  exact ⟨fun _ => judge_by (fun _ => said_rule.trans said_rule.symm) (fun _ _ _ _ => ⟨a.granted, b.granted⟩) (fun _ _ _ _ => ⟨a.allowed, b.allowed⟩)
    (fun _ _ _ => ⟨a.recall, b.recall⟩) (fun _ _ _ _ => ⟨fun q => a.barred q b.old, fun q => b.barred q a.old⟩) _ _, fun _ _ _ _ => ⟨a.allowed, b.allowed⟩⟩
theorem RIGHTS_38 : Ecrdt.RIGHTS_38 library := by
  refine ⟨?_, fun h e l low => ?_, fun h r m lt none_ => ?_⟩
  · intro steps me new h s all
    have ok_ : ∀ p, all p (news h p) := fun p => ⟨inOrder_nodup _, fun _ => mem_news⟩
    have w := live_writes me steps
    refine ⟨fun n e m => ?_, fun w' p k past list r m => ?_⟩ <;> simp only [List.mem_cons, List.not_mem_nil, or_false] at m
    · obtain ⟨a, b, c, d⟩ := w.1 n new
      rcases m with rfl | rfl | rfl | rfl
      · rw [a]; exact ok_ _
      · rw [b]; exact ok_ _
      · rw [c]; exact ok_ _
      · rw [d]; exact ok_ _
    · obtain ⟨a, b, c⟩ := w.2 w' p new
      rcases m with rfl | rfl | rfl | rfl
      · rw [a]; exact ok_ _
      · rw [(c list).1]; exact ok_ _
      · rw [b]; exact ok_ _
      · rw [(c list).2 k past]; exact ok_ _
  · -- The list is asked for one thing only, that nothing on it is newer than the act.
    as_here
    have wm : wellMade { e with heard := l } = wellMade { e with heard := [] } := by
      have a : l.all (fun x => decide (x ≤ e.name)) = true := List.all_eq_true.mpr fun n hn => decide_eq_true (low n hn)
      show (_ && _ && l.all (fun x => decide (x ≤ e.name)) && _ && _) = (_ && _ && true && _ && _); rw [a]; rfl
    unfold verdict; rw [judge, judge]; dsimp only; rw [wm]; rfl
  · intro s t
    have q := made_up lt none_
    refine ⟨fun e => (on_verdict ..).trans ((q.1 e).trans (on_verdict ..).symm), fun n => (on_cell ..).trans (Eq.trans ?_ (on_cell ..).symm)⟩
    refine cell_by (fun _ => said_rule.trans said_rule.symm) (fun x _ => by rw [← accepted_iff, ← accepted_iff, q.1])
      (fun x _ => by rw [← refused_iff, ← refused_iff, q.1])
      (fun x n => exists_congr fun y => and_congr (said_rule.trans said_rule.symm) (and_congr (by rw [← accepted_iff, ← accepted_iff, q.1]) (or_congr Iff.rfl
        (and_congr Iff.rfl (and_congr Iff.rfl (and_congr ?_ ?_)))))) n
    · -- What a list leaves out counts only if it is here, and `m` is not.
      have he : ∀ {p i}, Heard (.rule { r with heard := m :: r.heard } :: h) p i ↔ Heard (.rule r :: h) p i := fun {p i} => by
        constructor <;> rintro ⟨s, hs, o, ns⟩ <;> rcases ruled_cases hs with rfl | hs
        · exact ⟨r, ruled_new hs.2, (claims_on lt p).mp o, ns⟩
        · exact ⟨s, ruled_old hs, o, ns⟩
        · exact ⟨_, ruled_new hs.2, (claims_on lt p).mpr o, ns⟩
        · exact ⟨s, ruled_old hs, o, ns⟩
      have no : ¬ Heard (.rule r :: h) y.part m := fun ⟨s, hs, _, ns⟩ => (ruled_cases hs).elim (fun e => Nat.ne_of_gt lt (e ▸ ns)) fun hs => none_ s hs ns
      constructor <;> intro hole s hs o ms i hi k <;> rcases ruled_cases hs with rfl | hs
      · exact hole _ (ruled_new hs.2) ((claims_on lt _).mpr o) ms i (List.mem_cons_of_mem _ hi) (he.mpr k)
      · exact hole s (ruled_old hs) o ms i hi (he.mpr k)
      · refine (List.mem_cons.mp hi).elim (fun e => absurd (e ▸ he.mp k) no) fun hi => hole r (ruled_new hs.2) ((claims_on lt _).mp o) ms i hi (he.mp k)
      · exact hole s (ruled_old hs) o ms i hi (he.mp k)
    · -- Going by the list of `y`, the rule is there both times or not at all.
      have q := made_up (h := heardBy y h) lt fun d hd => none_ d (ruled_by.mp hd).1
      unfold heardBy at q ⊢
      rw [List.filter_cons, List.filter_cons]; dsimp only
      split
      · exact and_congr (by rw [← refused_iff, ← refused_iff, q.1]) (q.2 ..)
      · exact Iff.rfl
/-- A permission that holds from now on holds for whatever it covers. -/
theorem stands_cover {h : List Fact} {w p k n r} (st : Stands h w p k none r) (cv : Covers r n) : Stands h w p k n r :=
  ⟨st.1, st.2.1, st.2.2.1, cv, fun d en => (st.2.2.2.2 d en).imp id fun ⟨_, q, _⟩ => by cases q⟩
/-- The permission that is cited, if any, holds now, and one is if any holds. -/
theorem current_spec (h : List Fact) (w p k also) : (∀ m ∈ (current h w p k also).toList, ∃ r, Stands h w p k none r ∧ also r = true ∧ r.name = m) ∧
    (∀ r, Stands h w p k none r → also r = true → ∃ s, Stands h w p k none s ∧ also s = true ∧ s.name ∈ (current h w p k also).toList) ∧
    (current h w p k also).toList.length ≤ 1 := by
  have q : ∀ m ∈ (current h w p k also).toList, ∃ r, Stands h w p k none r ∧ also r = true ∧ r.name = m := fun m hm =>
    current_iff.mp (highest.mp (Option.mem_toList.mp hm)).1
  refine ⟨q, fun r st al => ?_, by cases current h w p k also <;> simp⟩
  obtain ⟨m, e⟩ := some_highest (current_iff.mpr ⟨r, st, al, rfl⟩)
  have hm : m ∈ (current h w p k also).toList := Option.mem_toList.mpr e
  obtain ⟨s, st, al, ns⟩ := q m hm; exact ⟨s, st, al, ns ▸ hm⟩

theorem one_more {h : List Fact} {e : Edit} (one : OneName h) (fresh : Fresh h e.name) : OneName (.said e :: h) := by
  intro a b sa sb q
  have split : ∀ z, Acted (.said e :: h) z → z = e ∨ Acted h z := by
    rintro z (s | ⟨⟨c, s⟩, d⟩)
    · exact (said_cons.mp s).imp And.left .inl
    · exact .inr (.inr ⟨⟨c, (List.mem_cons.mp s).resolve_left (by simp)⟩, d⟩)
  rcases split a sa with ea | ha <;> rcases split b sb with eb | hb
  · rw [ea, eb]
  · exact absurd (fresh.1 b hb) (by rw [← q, ea]; exact Nat.lt_irrefl _)
  · exact absurd (fresh.1 a ha) (by rw [q, eb]; exact Nat.lt_irrefl _)
  · exact one a b ha hb q
/-- An act under a name that nobody has used counts as soon as its author has the rights, and what it needs counts and what it covers is there. -/
theorem fresh_good {h : List Fact} {e : Edit} (one : OneName h) (fresh : Fresh h e.name) (doc : e.doc = home) (un : e.undoes = none)
    (er : e.erases ≠ [] → e.author = founder) (cite : ∀ m ∈ e.permits, m ≤ e.name) (hears : ∀ m ∈ e.heard, m ≤ e.name) (may : MayWrite h e) (back : MayReverse h e)
    (cov : ∀ m ∈ e.covers, ∃ x, Said h x ∧ x.name = m ∧ x.part = e.part) (need : ∀ m ∈ e.needs, ∃ x, Said h x ∧ x.name = m ∧ Good h x) : Good (.said e :: h) e := by
  have old : ∀ x, Said h x → x.name < e.name := fun x sx => fresh.1 x (.inl sx)
  have rl : ∀ r, Ruled (.said e :: h) r ↔ Ruled h r := fun r => ruled_said
  refine .build ⟨doc, fun k hk => ?_, cite, hears, fun _ q => (by rw [un] at q; cases q), er⟩ (fun x sx => ⟨fun q => ?_, fun q => by rw [un] at q; cases q⟩)
    ((allowed_near fun r _ => rl r).mpr may) (fun ⟨x, sx, m, no⟩ => (recall_near fun r _ => rl r).mpr (back ?_)) (fun k hk => ?_) (fun k hk => ?_)
  · rcases List.mem_append.mp hk with q | q
    · obtain ⟨x, sx, nx, _⟩ := need k q; exact nx ▸ old x sx
    · obtain ⟨x, sx, nx, _⟩ := cov k q; exact nx ▸ old x sx
  · obtain ⟨y, sy, ny, py⟩ := cov _ q
    rcases said_cons.mp sx with ⟨rfl, _⟩ | sx
    · exact absurd (old y sy) (by rw [ny]; exact Nat.lt_irrefl _)
    · rw [← one.said sy sx ny]; exact py
  · exact ⟨x, (said_cons.mp sx).resolve_left fun q => no (by rw [q.1]), m, no⟩
  · obtain ⟨y, sy, ny, _⟩ := cov k hk; exact ⟨y, said_cons.mpr (.inr sy), ny⟩
  · obtain ⟨x, sx, nx, gx⟩ := need k hk
    exact ⟨x, said_cons.mpr (.inr sx), nx, good_after_act (one_more one fresh) gx⟩
/-- What is said of `act` by going through the rules and acts that are here. -/
theorem act_plain {me : Who} {h : List Fact} {n new : Name} (one : OneName h) : let e := act me h n new
    (∀ x, Said h x → x.name = n → e.part = x.part) ∧ e.permits.length ≤ 1 ∧ (∀ m ∈ e.permits, ∃ r k, Ruled h r ∧ About r me e.part k ∧ r.allow = true ∧ r.name = m) ∧
    ((∃ r, Stands h me e.part .write none r) → ∃ r, Stands h me e.part .write none r ∧ r.name ∈ e.permits) ∧
    ∀ k l, (∀ m ∈ e.permits, m ∈ l) → Allowed h me e.part .write none → Allowed h me e.part .write (some ⟨k, l⟩) := by
  intro e
  obtain ⟨a, b, c⟩ := current_spec h me e.part .write fun _ => true
  have some_ : (∃ r, Stands h me e.part .write none r) → ∃ r, Stands h me e.part .write none r ∧ r.name ∈ e.permits := fun ⟨r, st⟩ =>
    have ⟨s, st, _, m⟩ := b r st rfl; ⟨s, st, m⟩
  exact ⟨fun x sx nx => (congrArg (partOf h) nx.symm).trans (partOf_eq one sx), c, fun m hm => have ⟨r, st, _, nr⟩ := a m hm; ⟨r, _, st.1, st.2.1, st.2.2.1, nr⟩, some_,
    fun k l sub q => q.imp id fun q => have ⟨r, st, m⟩ := some_ q; ⟨r, stands_cover st fun c hc => by cases hc; exact .inl (sub _ m)⟩⟩
/-- Nothing that was there before an act mentions it. -/
theorem old_unmentioned {h : List Fact} {e : Edit} (one : OneName h) (fresh : ∀ x, Said h x → x.name < e.name) {y : Edit} (sy : Said h y) (g : Good h y) :
    ¬ Mentions h y e.name := fun ⟨z, u, m⟩ =>
  absurd (Nat.lt_trans ((under_good one g u).wellMade.backwards _ m) (fresh z (u.elim (fun q => q ▸ sy) (·.2)))) (Nat.lt_irrefl _)
theorem older {h : List Fact} {new : Name} {w p} {l : List Name} (fresh : Fresh h new)
    (q : ∀ m ∈ l, ∃ r k, Ruled h r ∧ About r w p k ∧ r.allow = true ∧ r.name = m) : ∀ m ∈ l, m ≤ new := fun m hm => by
  obtain ⟨r, _, hr, _, _, e⟩ := q m hm; exact e ▸ Nat.le_of_lt (fresh.2 r hr)
theorem heard_older {h : List Fact} {new : Name} {p} (fresh : Fresh h new) : ∀ m ∈ news h p, m ≤ new := fun m hm => Nat.le_of_lt (news_low fresh.2 m hm)
theorem EDIT_15 : Ecrdt.EDIT_15 library := by
  intro steps me n new
  obtain ⟨w1, w2, w3, w4⟩ := (live_writes me steps).1 n new
  dsimp only; rw [w1, w2, w3, w4]; clear w1 w2 w3 w4
  generalize taken steps = h
  intro one fresh known
  obtain ⟨part, few, cites, holding, may⟩ := act_plain (me := me) (n := n) (new := new) one
  let a := act me h n new
  have old := fun l q => older (l := l) (p := a.part) (w := me) fresh q
  -- At most one more permission is cited: the one to read what was deleted.
  obtain ⟨r1, r2, r3⟩ := current_spec h me a.part .read (·.past)
  have more : ∀ m ∈ (current h me a.part .read (·.past)).toList, ∃ r k, Ruled h r ∧ About r me a.part k ∧ r.allow = true ∧ r.name = m := fun m hm =>
    have ⟨r, st, _, nr⟩ := r1 m hm; ⟨r, _, st.1, st.2.1, st.2.2.1, nr⟩
  have final : ∀ m, last h a.part = some m → ∃ x, Said h x ∧ x.name = m ∧ x.part = a.part ∧ Accepted library h x := fun m e => last_iff.mp (highest.mp e).1
  have none_ : ∀ {α : Type} {m : α} {P : Prop}, (none : Option α) = some m → P := fun e => by cases e
  have few' : a.permits.length ≤ 2 := Nat.le_succ_of_le few
  obtain ⟨m, sm, nm⟩ := known
  have item : ∀ k ∈ [n], ∃ x, Said h x ∧ x.name = k ∧ x.part = a.part := fun k hk => ⟨m, sm, nm.trans (List.mem_singleton.mp hk).symm, (part m sm nm).symm⟩
  have listed : ∀ q, q ∈ (bringBack me h n new).reverses ↔ ∃ y, Said h y ∧ hides h n y = true ∧ (y.name, n) = q := fun q => by
    refine List.mem_map.trans ⟨fun ⟨k, hk, e⟩ => ?_, fun ⟨y, sy, hy, e⟩ => ⟨y.name, mem_inOrder.mpr (names_of.mpr ⟨y, ⟨mem_acts.mpr sy, hy⟩, rfl⟩), e⟩⟩
    obtain ⟨y, ⟨my, hy⟩, ny⟩ := names_of.mp (mem_inOrder.mp hk)
    exact ⟨y, mem_acts.mp my, hy, ny ▸ e⟩
  refine ⟨⟨rfl, part, final, few', cites, holding⟩, ⟨⟨rfl, part, fun _ => none_, few', cites, holding⟩, fun a => ?_⟩,
      ⟨⟨rfl, part, fun _ => none_, few', cites, holding⟩, fun f => ?_⟩, ⟨rfl, part, fun _ => none_, ?_, fun m hm => ?_, fun q => ?_⟩,
      List.pairwise_map.mpr ((inOrder_nodup _).imp fun ne e => ne (congrArg Prod.fst e)), fun q hq => ?_, fun a b => ?_⟩
  · rw [acc]
    exact fresh_good (e := remove me h n new) one fresh rfl rfl (fun q => absurd rfl q) (old _ cites) (heard_older fresh) (may new _ (fun _ => id) a)
      (fun ⟨_, _, q, _⟩ => by cases q) (fun k hk => item k (by simpa [Edit.covers, Edit.lifts, remove, act] using hk)) (fun _ q => by cases q)
  · rw [acc]
    exact fresh_good (e := erase me h n new) one fresh rfl rfl (fun _ => f) (old _ cites) (heard_older fresh) (.inl f) (fun ⟨_, _, q, _⟩ => by cases q)
      (fun k hk => item k (by simpa [Edit.covers, Edit.lifts, erase, act] using hk)) (fun _ q => by cases q)
  · show (a.permits ++ _).length ≤ 2
    rw [List.length_append]; exact Nat.add_le_add few r3
  · exact (List.mem_append.mp hm).elim (cites m) (more m)
  · exact (holding q).imp fun r q => ⟨q.1, List.mem_append.mpr (.inl q.2)⟩
  · obtain ⟨y, sy, hy, rfl⟩ := (listed q).mp hq
    obtain ⟨a, g, l⟩ := hides_iff.mp hy
    exact ⟨rfl, y, sy, rfl, a, (acc h y).mpr g, fun r => l (lifted_iff.mp r)⟩
  · as_here; rw [acc]
    let e := bringBack me h n new
    have back : MayReverse h e := fun some => (b some).imp id fun ⟨r, st, pa⟩ => by
      obtain ⟨t, st, pa, mt⟩ := r2 r st pa
      exact ⟨t, stands_cover st fun c hc => by cases hc; exact .inl (List.mem_append.mpr (.inr mt)), pa⟩
    have ge : Good (.said e :: h) e := fresh_good one fresh rfl rfl (fun q => absurd rfl q) (old _ fun m hm => (List.mem_append.mp hm).elim (cites m) (more m))
      (heard_older fresh) (may new _ (fun _ i => List.mem_append.mpr (.inl i)) a) back (fun k hk => by
      have hk : k ∈ e.lifts := by simpa [Edit.covers, e, bringBack, act] using hk
      obtain ⟨q, hq, rfl⟩ := List.mem_map.mp hk
      obtain ⟨y, sy, hy, rfl⟩ := (listed q).mp hq
      obtain ⟨hn, g, _⟩ := hides_iff.mp hy
      have near := (g.isStraight m sm).1 (by rw [nm]; exact List.mem_append.mpr (.inl (List.mem_append.mpr (.inl hn))))
      exact ⟨y, sy, rfl, near.symm.trans (part m sm nm).symm⟩) (fun _ q => by cases q)
    refine ⟨ge, fun c => ?_⟩
    have one' := one_more one fresh (e := e)
    have old : ∀ x, Said h x → x.name < e.name := fun x sx => fresh.1 x (.inl sx)
    -- Whatever was there before counts as it did.
    have before : ∀ {y}, Said h y → Good (.said e :: h) y → Good h y := fun {y} sy g => by
      refine (act_elsewhere (h := h) (x := e) ?_).1.mpr g
      rintro ⟨z, u, q⟩
      have gz := under_good one' g (under_mono (fun _ s => said_cons.mpr (.inr s)) u)
      exact absurd (Nat.lt_trans (gz.wellMade.backwards _ q) (old z (u.elim (fun q => q ▸ sy) (·.2)))) (Nat.lt_irrefl _)
    obtain ⟨mkd, ne, _⟩ := cell_hidden.mp c
    obtain ⟨x, sx, nx, mx, ox⟩ := made_iff.mp mkd
    refine cell_present.mpr ⟨made_iff.mpr ⟨x, said_cons.mpr (.inr sx), nx, mx, (ok_iff ..).mpr (good_after_act one' ((ok_iff ..).mp ox))⟩, ?_, ?_⟩
    · rw [← Bool.not_eq_true, erased_iff]; rintro ⟨y, sy, gy, ey⟩
      rcases said_cons.mp sy with ⟨rfl, _⟩ | sy
      · cases ey
      · rw [erased_iff.mpr ⟨y, sy, before sy gy, ey⟩] at ne; cases ne
    · rw [← Bool.not_eq_true, hidden_iff]; rintro ⟨y, sy, gy, hy, no⟩
      rcases said_cons.mp sy with ⟨rfl, _⟩ | sy
      · cases hy
      have gy := before sy gy
      refine no ?_
      by_cases l : Raised h y n
      · obtain ⟨z, sz, gz, q⟩ := l
        refine ⟨z, said_cons.mpr (.inr sz), good_after_act one' gz, q.imp id fun ⟨a, b, hole, bad, r⟩ => ⟨a, b, (hole_near fun _ _ => ruled_said).mpr hole, ?_, ?_⟩⟩
        · exact (act_elsewhere (h := heardBy z h) (x := e) (mentions_by (old_unmentioned one old sy gy))).2.mp bad
        · exact (allowed_near fun _ _ => ruled_said).mpr r
      · exact ⟨e, said_cons.mpr (.inl ⟨rfl, rfl⟩), ge, .inl ((listed _).mpr ⟨y, sy, hides_iff.mpr ⟨hy, gy, l⟩, rfl⟩)⟩
theorem under_need {h : List Fact} {y x v : Edit} (need : x.name ∈ y.needs) (said : Said h x) (u : Under h x v) : Under h y v :=
  .inr (u.elim (fun q => ⟨.here _ _ (q ▸ need), q ▸ said⟩) fun ⟨r, s⟩ => ⟨.there _ _ _ need said r, s⟩)
/-- Whatever was refused still is in a history with the same acts as a later one, and the same rules about that part as before. -/
theorem still_bad {h k l : List Fact} {p : Part} (one : OneName k) (more : ∀ x, Said h x → Said k x) (acts : ∀ x, Said l x ↔ Said k x)
    (rl : ∀ r : Rule, r.On p → (Ruled h r ↔ Ruled l r)) {y : Edit} (b : Bad h y) : Good k y → (∀ z, Under h y z → z.part = p) → Bad l y := by
  induction b with
  | unmade y f => exact fun g _ => absurd g.wellMade f
  | crosses y f => exact fun g _ => absurd (fun x sx => g.isStraight x (more x sx)) f
  | denied y o =>
    intro g near
    have pa := near y (.inl rfl)
    exact .denied y ⟨(barred_near fun r _ ab => rl r (pa ▸ ab.1)).mp o.1, fun m => o.2 ((allowed_near fun r ab => rl r (pa ▸ ab.1)).mpr m)⟩
  | rests y x need said _ _ ih =>
    intro g near
    obtain ⟨z, sz, nz, gz⟩ := g.isMet _ need
    have b := ih (one.said sz (more x said) nz ▸ gz) fun v u => near v (under_need need said u)
    exact .rests y x need ((acts x).mpr (more x said)) b fun v sv nv gv => not_both b (one.said ((acts v).mp sv) (more x said) nv ▸ gv)
theorem RIGHTS_11 : Ecrdt.RIGHTS_11 library := by
  refine ⟨untouched, fun steps me n new e => ?_⟩
  obtain ⟨w1, _, w3, _⟩ := (live_writes me steps).1 n new
  dsimp only; rw [w1, w3]; clear w1 w3
  generalize taken steps = h
  intro is
  refine ⟨?_, ?_⟩; rotate_left
  · intro reads later ok_ rules_ whole ae hid
    as_here at hid
    let k := .said e :: h ++ later
    obtain ⟨y, sy, gy, hy, no⟩ := hidden_iff.mp (cell_hidden.mp hid).2.2
    refine ⟨y, sy, (acc k y).mpr gy, hy, fun l => no (lifted_iff.mp l), fun shy ry => Classical.byContradiction fun far => no ?_⟩
    have near : ∀ z, Under h y z → z.part = e.part := fun z u => Classical.byContradiction fun q => far ⟨z, u, q⟩
    have more : ∀ x, Said h x → Said k x := fun x sx => said_append.mpr (.inl (said_cons.mpr (.inr sx)))
    have grow : ∀ r, Ruled h r → Ruled k r := fun r hr => ruled_append.mpr (.inl (ruled_said.mpr hr))
    -- Both acts are by `me`, name the item, and say that their author had heard of the rules about that part that were here.
    have named : ∀ {k also}, ∀ m ∈ (current h me (partOf h n) k also).toList, Heard h (partOf h n) m := fun {k also} m hm =>
      have ⟨r, st, _, nr⟩ := (current_spec h me (partOf h n) k also).1 m hm; ⟨r, st.1, st.2.1.1, nr⟩
    have ⟨au, at_, de, pe⟩ : e.author = me ∧ (n ∈ e.needs ∨ n ∈ e.returns) ∧ e.heard = news h e.part ∧ ∀ m ∈ e.permits, Heard h e.part m := by
      rcases is with rfl | ⟨rfl, c⟩
      · exact ⟨rfl, .inl (.head _), rfl, named⟩
      · as_here at c
        obtain ⟨x, sx, q⟩ := hidden_iff.mp (cell_hidden.mp c).2.2
        exact ⟨rfl, .inr (List.mem_map.mpr ⟨(x.name, n), List.mem_map.mpr ⟨x.name, mem_inOrder.mpr (names_of.mpr ⟨x, ⟨mem_acts.mpr sx,
          hides_iff.mpr ⟨q.2.1, q.1, q.2.2⟩⟩, rfl⟩), rfl⟩, rfl⟩), rfl,
          fun m hm => (List.mem_append.mp hm).elim (named m) (named m)⟩
    have listed : ∀ m, m ∈ e.told ↔ Heard h e.part m := fun m => List.mem_append.trans (by rw [de, mem_news]; exact ⟨(·.elim (pe m) id), .inr⟩)
    have was : ∀ {r}, Ruled k r → r.name ∈ e.told → Ruled h r := fun hr m => by
      obtain ⟨s, hs, _, ns⟩ := (listed _).mp m; exact rules_ s _ (grow s hs) hr ns ▸ hs
    have same : ∀ r : Rule, r.On e.part → (Ruled h r ↔ Ruled (heardBy e k) r) := fun r o => by
      rw [ruled_by]; exact ⟨fun hr => ⟨grow r hr, (listed _).mpr ⟨r, hr, o, rfl⟩, o.2.1⟩, fun ⟨hr, m, _⟩ => was hr m⟩
    exact ⟨e, said_append.mpr (.inl (said_cons.mpr (.inl ⟨rfl, ((acc k e).mp ae).wellMade.here⟩))), (acc k e).mp ae, .inr ⟨at_, (near y (.inl rfl)).symm,
      fun r hr o m i hi k => (listed i).mpr (whole r (was hr m) o i hi k), still_bad ok_ more (fun _ => said_by) same ((ref h y).mp ry) gy near,
      (allowed_near fun r ab => same r ab.1).mp (au.symm ▸ reads)⟩⟩
  · rw [acc]; rintro rfl one fresh ⟨x, sx, nx, gx⟩ may
    obtain ⟨_, _, cites, _, mays⟩ := act_plain (me := me) (n := n) (new := new) one
    exact fresh_good (e := write me h n new) one fresh rfl rfl (fun q => absurd rfl q) (older fresh cites) (heard_older fresh) (mays new _ (fun _ => id) may)
      (no_covers_back rfl) (fun _ q => by cases q) fun k hk => ⟨x, sx, nx.trans (List.mem_singleton.mp hk).symm, gx⟩
theorem COST_23 : Ecrdt.COST_23 library := by
  intro steps me more n new h s s' alike one bad quiet known
  have w := live_writes me steps
  have w' : SameWriting library me s' (h ++ more) := same_writing
    (fun x => (said_append (a := now me [] steps) (b := ours more)).trans ((or_congr live_said said_ours).trans said_append.symm))
    (fun r => (ruled_append (a := now me [] steps) (b := ours more)).trans ((or_congr live_ruled ruled_ours).trans ruled_append.symm)) me
  have back : ∀ r, r.by_ = founder → (Ruled (h ++ more) r ↔ Ruled h r) := fun r f =>
    ⟨fun hr => (ruled_append.mp hr).resolve_right fun hr => quiet r hr f, fun hr => ruled_append.mpr (.inl hr)⟩
  have pt : partOf (h ++ more) n = partOf h n := by
    obtain ⟨x, sx, rfl⟩ := known
    rw [partOf_eq one (said_append.mpr (.inl sx)), partOf_eq (one.fewer fun f q => List.mem_append.mpr (.inl q)) sx]
  have same : act me (h ++ more) n new = act me h n new := by unfold act; dsimp only; rw [pt, current_same back, news_same back]
  have eq : ∀ {a b}, a = b → alike a b := fun e => congrArg (fun a : Edit => { a with after := none }) e
  obtain ⟨a1, a2, a3, a4⟩ := w.1 n new; obtain ⟨b1, b2, b3, b4⟩ := w'.1 n new
  refine ⟨⟨?_, eq ?_, eq ?_⟩, fun free => eq ?_, fun w1 p others => ?_⟩
  · rw [a1, b1]; show { write me (h ++ more) n new with after := none } = { write me h n new with after := none }
    unfold write; rw [same, pt]
  · rw [a2, b2]; show remove me (h ++ more) n new = remove me h n new
    unfold remove; rw [same]
  · rw [a4, b4]; show erase me (h ++ more) n new = erase me h n new
    unfold erase; rw [same]
  · rw [a3, b3]; show bringBack me (h ++ more) n new = bringBack me h n new
    have bad' : ∀ x, Said more x → ¬ Good (h ++ more) x := fun x sx g => bad x sx ((acc _ x).mpr g)
    have both := uncounted one bad' quiet free
    have : inOrder (((Model.acts (h ++ more)).filter (hides (h ++ more) n)).map (·.name)) = inOrder (((Model.acts h).filter (hides h n)).map (·.name)) := by
      refine inOrder_same fun m => ?_
      simp only [names_of, mem_acts, hides_iff]
      refine exists_congr fun x => and_congr_left fun _ => ⟨fun ⟨sx, hx, g, l⟩ => ?_, fun ⟨sx, hx, g, l⟩ => ?_⟩
      · have q := (both x).mp ⟨sx, g⟩; exact ⟨q.1, hx, q.2, fun r => l ((raised_uncounted one bad' quiet free q.1 q.2 n).mpr r)⟩
      · have q := (both x).mpr ⟨sx, g⟩; exact ⟨q.1, hx, q.2, fun r => l ((raised_uncounted one bad' quiet free sx g n).mp r)⟩
    unfold bringBack; dsimp only; rw [same, this, current_same back]
  · have ho : ∀ k, honoured (h ++ more) w1 p k = honoured h w1 p k := fun k => honoured_same
      (fun x ax => ⟨fun sx => (said_append.mp sx).resolve_right fun sx => others x sx ax, fun sx => said_append.mpr (.inl sx)⟩) back
    have ru : ∀ k, rule (h ++ more) w1 p k false new (honoured (h ++ more) w1 p k) = rule h w1 p k false new (honoured h w1 p k) := fun k => by
      unfold rule; rw [ho, news_same back]
    exact ⟨(w'.2 w1 p new).1.trans ((ru .write).trans (w.2 w1 p new).1.symm), (w'.2 w1 p new).2.1.trans ((ru .read).trans (w.2 w1 p new).2.1.symm)⟩
theorem RIGHTS_33 : Ecrdt.RIGHTS_33 library := by
  intro steps me w p new keep h d
  have ed : d = rule h w p .write false new keep := (((live_writes me steps).2 w p new).2.2 keep).1
  refine ⟨by rw [ed]; rfl, fun nf fresh e au pa nk => ?_⟩
  have cut : CutOff (.rule d :: h) e := by
    rw [ed]; exact new_cut rfl (au ▸ pa ▸ written_about fresh.2) rfl fresh.2 nk (au ▸ nf)
  refine ⟨fun a => cut_off cut ((acc _ e).mp a).isMay, fun q => (ref _ e).mpr (cut_bad cut ?_)⟩
  rw [au, pa]
  exact q.imp (·.imp id fun ⟨r, hr, q⟩ => ⟨r, ruled_old hr, q⟩) fun all m hm => have ⟨r, k, hr, q⟩ := all m hm; ⟨r, k, ruled_old hr, q⟩
theorem RIGHTS_32 : Ecrdt.RIGHTS_32 library := fun steps you me r hr e => mem_give (h := now you [] steps).mpr
  ⟨(live_ruled.mpr hr).1, by show (r.doc == home && (holdsIn _ me r.part || r.who == me)) = true; rw [e, beq_iff_eq.mpr hr.2]; simp⟩

/-! ### Joining and returning -/

/-- Whoever holds a right in a part is given all its acts and rules, and nothing that is not there. -/
theorem give_part {h : List Fact} {w p k} (a : Allowed h w p k none) : (∀ x, x.part = p → (Said h x ↔ Said (library.give h w) x)) ∧
    (∀ x, Said (library.give h w) x → Said h x) ∧ ∀ r, r.part = p → (Ruled h r ↔ Ruled (library.give h w) r) := by
  have yes : holdsIn h w p = true := (holdsIn_iff h w p).mpr ⟨k, a⟩
  refine ⟨fun x px => and_congr_left fun d => ?_, fun x s => ⟨(mem_give.mp s.1).1, s.2⟩, fun r pr => and_congr_left fun d => ?_⟩ <;>
    rw [mem_give] <;> refine ⟨fun q => ⟨q, ?_⟩, And.left⟩
  · show (x.doc == home && holdsIn h w x.part) = true; rw [px, yes, beq_iff_eq.mpr d]; rfl
  · show (r.doc == home && (holdsIn h w r.part || _)) = true; rw [pr, yes, beq_iff_eq.mpr d]; rfl
theorem newer_part {h : List Fact} {p : Part} {e : Edit} : Fact.newer e ∈ onlyPart h p ↔ Fact.newer e ∈ h ∧ e.part = p := by
  unfold onlyPart; rw [List.mem_filter]; simp
theorem JOIN_2 : Ecrdt.JOIN_2 library := fun h w p k a one sep => by
  have m := give_part a
  dsimp only; as_here; exact page_of one sep m.1 m.2.1 m.2.2
theorem JOIN_3 : Ecrdt.JOIN_3 library := fun h w p k a _ sep e pe near => by
  have m := give_part a
  rw [on_give, acc, acc, ref, ref]
  have q := part_answer (fun y sy py => (sep y sy py).2) m.1 m.2.1 m.2.2 pe near
  exact ⟨q.1.symm, q.2.symm⟩
theorem GO_20 : Ecrdt.GO_20 library := fun h w p a one sep n home c => by
  have m := give_part a
  as_here
  rw [shown_iff, show shows (give h w) n c = shows h n c from shows_of one sep m.1 m.2.1 m.2.2 home (fun _ _ q => (mem_give.mp q).1) (fun c s x hc sx nx mkd g l pr => ?_) c]
  exact mem_give.mpr ⟨hc, released_content.mpr ⟨x, sx, nx, mkd, g, l, home x sx nx ▸ a, .inl pr⟩⟩
theorem JOIN_8 : Ecrdt.JOIN_8 library := by
  intro s p f m
  exact (has_iff _ _).mpr (List.mem_append.mpr (.inl ((has_iff _ _).mp m)))
theorem member_live {me w steps} : Member (now me [] steps) w ↔ Member (taken steps) w := by
  unfold Member; exact or_congr Iff.rfl (exists_congr fun _ => exists_congr fun _ => allowed_near fun _ _ => live_ruled)
theorem live_names (me w) : ∀ steps (s : List Fact), (now me s steps).filter (names w) = s.filter (names w) ++ (taken steps).filter (names w)
  | [], s => by simp [now, Library.live, taken]
  | .take p :: rest, s => by
    have := live_names me w rest (s ++ ours p.facts)
    have e : (ours p.facts).filter (names w) = p.facts.filter (names w) := by
      unfold ours; rw [List.filter_filter]; congr 1; funext f
      cases f <;> simp only [names, foreign, Bool.false_and, bne]
      cases (_ : Rule).doc == home <;> simp
    rw [List.filter_append, e, List.append_assoc, ← List.filter_append] at this; exact this
  | .forget :: rest, s => by
    have := live_names me w rest (forget me s)
    have e : (forget me s).filter (names w) = s.filter (names w) := by
      unfold forget; rw [List.filter_filter]
      congr 1; funext f; cases f <;> simp only [names, Bool.false_and]
      rename_i r; show (_ && !(r.doc != home)) = _; cases r.who == w <;> cases d : r.doc == home <;> simp [bne, d]
    rw [e] at this; exact this
theorem give_out {h : List Fact} {w} (out : ¬ Member h w) : give h w = (h.filter (names w)).eraseDups := by
  unfold give; congr 2; funext f
  cases f with
  | content n c s =>
    show released h w (.content n c s) = false
    rw [← Bool.not_eq_true]; intro r
    obtain ⟨x, _, _, _, _, _, ax, _⟩ := released_content.mp r
    exact out (.inr ⟨_, _, ax⟩)
  | rule r => show (_ && (holdsIn h w r.part || r.who == w)) = (r.who == w && _); rw [no_part out, Bool.false_or, Bool.and_comm]
  | said x => show (_ && holdsIn h w x.part) = false; rw [no_part out, Bool.and_false]
  | newer x => show (_ && holdsIn h w x.part) = false; rw [no_part out, Bool.and_false]
  | _ => rfl
theorem SECRET_19 : Ecrdt.SECRET_19 library := by
  refine ⟨told_only, fun a b me you w na nb e => ?_⟩
  have x := (give_out (h := now me [] a) (fun m => na (member_live.mp m))).trans (congrArg List.eraseDups (live_names me w a []))
  have y := (give_out (h := now you [] b) (fun m => nb (member_live.mp m))).trans (congrArg List.eraseDups (live_names you w b []))
  exact x.trans ((congrArg (fun l => ([] ++ l).eraseDups) e).trans y.symm)
theorem JOIN_10 : Ecrdt.JOIN_10 library := by
  intro steps you me there
  refine ⟨fun f m => live_fewer you steps f (mem_give (h := now you [] steps).mp m).1, fun p k a f m sf => ?_⟩
  have part : holdsIn (now you [] steps) me p = true := (holdsIn_iff _ _ _).mpr ⟨k, (allowed_near fun r _ => live_ruled).mpr a⟩
  refine mem_give (h := now you [] steps).mpr ⟨(live_shared you steps f sf).mpr (List.mem_filter.mp m).1, ?_⟩
  have m := (List.mem_filter.mp m).2; have d := shared_home sf
  cases f with
  | said x => simp only [foreign, bne_eq_false_iff_eq] at d; show (x.doc == home && holdsIn _ me x.part) = true; rw [beq_iff_eq.mpr d, beq_iff_eq.mp m]; exact part
  | newer x => simp only [foreign, bne_eq_false_iff_eq] at d; show (x.doc == home && holdsIn _ me x.part) = true; rw [beq_iff_eq.mpr d, beq_iff_eq.mp m]; exact part
  | rule x =>
    simp only [foreign, bne_eq_false_iff_eq] at d
    show (x.doc == home && (holdsIn _ me x.part || _)) = true; rw [beq_iff_eq.mpr d, beq_iff_eq.mp m, part]; rfl
  | _ => cases sf
theorem JOIN_12 : Ecrdt.JOIN_12 library := by
  intro h w x c s sx mkd ax p m l may
  unfold Readable at p
  as_here at p ⊢
  exact mem_give.mpr ⟨m, released_content.mpr ⟨x, sx, rfl, mkd, (acc h x).mp ax, l, may, p⟩⟩
theorem _root_.Ecrdt.AlikeFor.symm {me : Who} {s t : List Fact} (a : AlikeFor library me s t) : AlikeFor library me t s :=
  { verdict := fun e => (a.verdict e).symm, cell := fun n => (a.cell n).symm, shows := fun n c => (a.shows n c).symm, page := fun p => (a.page p).symm,
    credits := fun n w => (a.credits n w).symm, final := fun e => (a.final e).symm, gap := fun n => (a.gap n).symm, clashes := fun w => (a.clashes w).symm,
    puzzled := fun p => (a.puzzled p).symm, sealedTo := fun p w => (a.sealedTo p w).symm, give := fun w f => (a.give w f).symm,
    digest := fun v w f => (a.digest v w f).symm, mine := fun e c => (a.mine e c).symm }
theorem _root_.Ecrdt.AlikeFor.trans {me : Who} {s t u : List Fact} (a : AlikeFor library me s t) (b : AlikeFor library me t u) : AlikeFor library me s u :=
  { verdict := fun e => (a.verdict e).trans (b.verdict e), cell := fun n => (a.cell n).trans (b.cell n), shows := fun n c => (a.shows n c).trans (b.shows n c),
    page := fun p => (a.page p).trans (b.page p), credits := fun n w => (a.credits n w).trans (b.credits n w),
    final := fun e => (a.final e).trans (b.final e), gap := fun n => (a.gap n).trans (b.gap n), clashes := fun w => (a.clashes w).trans (b.clashes w),
    puzzled := fun p => (a.puzzled p).trans (b.puzzled p), sealedTo := fun p w => (a.sealedTo p w).trans (b.sealedTo p w),
    give := fun w f => (a.give w f).trans (b.give w f),
    digest := fun v w f => (a.digest v w f).trans (b.digest v w f), mine := fun e c => (a.mine e c).trans (b.mine e c) }
theorem on_match (me) (h : List Fact) : Match me (library.on h) h := by rw [on_eq]; exact ours_match me h
/-- Two states that match the same evidence answer alike. -/
theorem Match.both {me : Who} {s t h : List Fact} (a : Match me s h) (b : Match me t h) (one : OneName h) : AlikeFor library me s t :=
  (a.alikeFor (.inl one)).trans (b.alikeFor (.inl one)).symm
theorem Match.goOn {me : Who} {s h : List Fact} (m : Match me s h) (later : List Parcel) (one : OneName (h ++ unpack later)) :
    Match me (library.goOn s later) (h ++ unpack later) := by rw [goOn_eq]; exact m.append one (ours_match me _)
theorem Match.take {me : Who} {s h : List Fact} (m : Match me s h) (p : Parcel) (one : OneName (h ++ p.facts)) :
    Match me (library.take s p) (h ++ p.facts) := m.append one (ours_match me _)
/-- What was made for another document is not in what is taken out of a device. -/
theorem Match.ours {me : Who} {s h : List Fact} (m : Match me s h) : Match me (ours s) h where
  acts x := said_ours.trans (m.acts x)
  rules r := ruled_ours.trans (m.rules r)
  newer e := newer_ours.trans (m.newer e)
  fewer f q := m.fewer f (mem_ours.mp q).1
  content n c k q := (m.content n c k q).imp content_ours.mpr id
  draft e c q := by
    rcases m.draft e c q with q | q
    · exact ((ours_match me s).draft e c q).imp id fun k => kept_same m.acts me ▸ k
    · exact .inr q
/-- A device's own stored copy matches what it went through. -/
theorem pack_match (me : Who) (steps : List Step) (one : OneName (taken steps)) : Match me (library.pack (library.live me library.start steps)).facts (taken steps) := by
  have m := live_from me steps one
  have same : ∀ f, f ∈ (now me [] steps).eraseDups ↔ f ∈ now me [] steps := fun f => List.mem_eraseDups
  exact ⟨fun x => (and_congr_left fun _ => same _).trans (m.acts x), fun r => (and_congr_left fun _ => same _).trans (m.rules r),
    fun e => (and_congr_left fun _ => same _).trans (m.newer e), fun f q => m.fewer f ((same f).mp q),
    fun n c k q => (m.content n c k q).imp (same _).mpr id, fun e c q => (m.draft e c q).imp (same _).mpr id⟩
theorem taken_pack (me : Who) (steps : List Step) (one : OneName (taken steps)) :
    Match me (library.take library.start (library.pack (library.live me library.start steps))) (taken steps) := (pack_match me steps one).ours
theorem JOIN_13 : Ecrdt.JOIN_13 library := fun steps me one => (taken_pack me steps one).both (on_match me _) one

/-! ### Forgetting -/

theorem fewer_left {a b : List Fact} (one : OneName (a ++ b)) : OneName a := one.fewer fun _ q => List.mem_append.mpr (.inl q)
theorem fewer_right {a b : List Fact} (one : OneName (a ++ b)) : OneName b := one.fewer fun _ q => List.mem_append.mpr (.inr q)
theorem FORGET_2 : Ecrdt.FORGET_2 library := fun h me later one => ((on_match me h).forget.goOn later one).both ((on_match me h).goOn later one) one
theorem FORGET_1 : Ecrdt.FORGET_1 library := fun h me later e one => .inl ((FORGET_2 h me later one).verdict e)
theorem MERGE_11 : Ecrdt.MERGE_11 library := fun steps me later one =>
  ((taken_pack me steps (fewer_left one)).goOn later one).both ((on_match me _).goOn later one) one
theorem FORGET_3 : Ecrdt.FORGET_3 library := by
  intro h me f one hf
  have same : Same (h ++ [f]) h := fun g => by
    simp only [List.mem_append, List.mem_singleton]; exact ⟨fun q => q.elim id fun e => e ▸ hf, .inl⟩
  have one' : OneName (h ++ [f]) := one.fewer fun g => (same g).mp
  exact (((on_match me h).forget.take { facts := [f] } one').alikeFor (.inl one')).trans ((Same.alikeFor same me).trans (on_alike me h).symm)
theorem FORGET_4 : Ecrdt.FORGET_4 library := fun h me e one => ((on_match me h).forget.take { facts := [.said e] } one).both (on_match me _) one
theorem has_iff_kept {me : Who} {s h : List Fact} (m : Match me s h) (f : Fact) : library.holds (library.forget me s) f = true ↔ f ∈ h ∧ kept h me f = true := by
  refine (has_iff (forget me s) f).trans (mem_forget.trans ?_)
  rw [kept_same m.acts me]
  refine ⟨fun ⟨a, b⟩ => ⟨m.fewer _ a, b⟩, fun ⟨a, b⟩ => ⟨?_, b⟩⟩
  have home_ : ∀ {b : Bool}, (!b) = true → b = false := fun q => by simpa using q
  cases f with
  | said x => exact ((m.acts x).mpr ⟨a, by simpa [kept, foreign] using b⟩).1
  | rule x => exact ((m.rules x).mpr ⟨a, by simpa [kept, foreign] using b⟩).1
  | newer x => exact ((m.newer x).mpr ⟨a, by simpa [kept, foreign] using b⟩).1
  | content n c k => exact (m.content n c k a).resolve_right fun l => by rw [b] at l; cases l
  | draft e c => exact (m.draft e c a).resolve_right fun l => by rw [b] at l; cases l
  | junk k => cases b
theorem FORGET_5 : Ecrdt.FORGET_5 library := fun steps me one =>
  have m := live_from me steps one
  ⟨m.both (on_match me _) one, same_writing (fun x => (m.acts x).trans ((on_match me _).acts x).symm) (fun r => (m.rules r).trans ((on_match me _).rules r).symm) me,
    fun f => Bool.eq_iff_iff.mpr ((has_iff_kept m f).trans (has_iff_kept (on_match me _) f).symm)⟩
theorem FORGET_6 : Ecrdt.FORGET_6 library := fun a b me one =>
  ((live_from me a (fewer_left one)).append one (pack_match me b (fewer_right one)).ours).both (on_match me _) one
theorem said_forget {me h x} : Said (forget me h) x ↔ Said h x := (Match.refl me h).forget.acts x
theorem ruled_forget {me h r} : Ruled (forget me h) r ↔ Ruled h r := (Match.refl me h).forget.rules r
theorem FORGET_8 : Ecrdt.FORGET_8 library := fun h me _ x s _ =>
  (has_iff _ _).mpr (List.mem_append.mpr (.inl (((on_match me h).forget.acts x).mpr s).1))
theorem FORGET_10 : Ecrdt.FORGET_10 library := fun steps me r d hr hd c =>
  (clashes_iff (now me [] steps) _).mpr ⟨r, d, live_ruled.mpr hr, live_ruled.mpr hd, rfl, c⟩
theorem FORGET_11 : Ecrdt.FORGET_11 library := by
  intro h me n c s hc lost later one
  as_here
  refine gone_not_present one (gone_mono (fun x sx => said_append.mpr (.inl sx)) (lost_gone (me := me) (c := c) (k := s) ?_).1)
  rw [← Bool.not_eq_true]; intro k
  rw [(has_iff_kept (on_match me h) _).mpr ⟨hc, k⟩] at lost; cases lost
theorem FORGET_15 : Ecrdt.FORGET_15 library := by
  intro steps n c s x me silent _ e other _
  have said : ∀ y, Said (taken (.take { facts := silent.map .rule } :: steps)) y ↔ Said (taken steps) y := fun y => by simp [Said, taken]
  refine has_false (not_left (lost_content (gone_mono (fun y => (said y).mpr) (erases_gone e)) ?_))
  rw [ownWords_same said]; exact not_own e (.inr other)
theorem FORGET_16 : Ecrdt.FORGET_16 library := by
  intro steps n c s x _ _ e
  exact has_false (not_left (lost_content (erases_gone e) (not_own e (.inl e.2.2.1))))
theorem FORGET_21 : Ecrdt.FORGET_21 library := fun h me n w =>
  (credits_same (on_match me h).forget.acts (on_match me h).forget.rules n w).trans (on_credits h n w).symm

/-! ### On one's own device, and change over time -/

theorem LOCAL_1 : Ecrdt.LOCAL_1 library := by
  intro h w p c may
  let l := ((acts h).map (·.name)).foldr max 0 + latest h
  let e : Edit := { name := l + 1, author := w, part := p, permits := (current h w p .write fun _ => true).toList, makes := true, lock := c }
  obtain ⟨here, some_, _⟩ := current_spec h w p .write fun _ => true
  have fresh : ∀ x, Said h x → x.name < e.name := fun x s =>
    Nat.lt_succ_of_le (Nat.le_trans (le_top (List.mem_map_of_mem (mem_acts.mpr s))) (Nat.le_add_right _ _))
  have cited : ∀ m ∈ e.permits, m ≤ e.name := fun m hm => by
    obtain ⟨r, st, _, nr⟩ := here m hm
    exact nr ▸ Nat.le_trans (Nat.le_of_lt (le_latest st.1)) (Nat.succ_le_succ (Nat.le_add_left _ _))
  have wm : WellMade e := ⟨rfl, by simp [e, Edit.names, Edit.covers, Edit.lifts], cited, by simp [e], by simp [e], by simp [e]⟩
  let k := h ++ [Fact.said e, .content e.name c 0]
  have se : Said k e := ⟨List.mem_append.mpr (.inr (.head _)), rfl⟩
  have split : ∀ x, Said k x → Said h x ∨ x = e := fun x s => (said_append.mp s).imp id fun s =>
    ((said_cons.mp s).resolve_right fun q => by simp [Said] at q).1
  have rl : ∀ r, Ruled k r ↔ Ruled h r := fun r => by simp [k, Ruled]
  have g : Good k e := by
    refine .build wm (no_covers_straight wm rfl) ?_ (no_covers_back rfl) (by simp [e, Edit.covers, Edit.lifts]) (by simp [e])
    refine (allowed_near fun r _ => rl r).mpr (may.imp id fun ⟨s, st⟩ => ?_)
    obtain ⟨t, st, _, m⟩ := some_ s st rfl
    exact ⟨t, stands_cover st fun c hc => by cases hc; exact .inl m⟩
  -- Nobody can already have hidden or erased something that did not exist.
  have untouched : ∀ y, Said k y → Good k y → e.name ∉ y.covers := by
    intro y sy gy m
    rcases split y sy with s | rfl
    · exact absurd (Nat.lt_trans (gy.wellMade.backwards _ (covers_names m)) (fresh y s)) (Nat.lt_irrefl _)
    · simp [e, Edit.covers, Edit.lifts] at m
  refine ⟨e, 0, rfl, rfl, fun x s => Nat.ne_of_lt (fresh x s), ?_⟩
  as_here
  refine (shows_iff k e.name c).mpr ⟨cell_present.mpr ⟨made_iff.mpr ⟨e, se, rfl, rfl, (ok_iff k e).mpr g⟩, ?_, ?_⟩,
    e, 0, se, rfl, rfl, g, List.mem_append.mpr (.inr (by simp)), (Int.add_zero _).symm⟩
  · rw [← Bool.not_eq_true, erased_iff]; rintro ⟨y, sy, gy, m⟩
    exact untouched y sy gy (List.mem_append.mpr (.inr m))
  · rw [← Bool.not_eq_true, hidden_iff]; rintro ⟨y, sy, gy, m, _⟩
    exact untouched y sy gy (List.mem_append.mpr (.inl (List.mem_append.mpr (.inl m))))
theorem LOCAL_6 : Ecrdt.LOCAL_6 library := fun steps me e c one =>
  (mine_iff (h := now me [] steps)).trans ((live_from me steps one).own e c)
theorem LOCAL_7 : Ecrdt.LOCAL_7 library := by
  intro h e c
  rw [on_eq, on_eq, ours_append]
  have d : ∀ {f}, f ∈ ours [.draft e c] → f = .draft e c := fun m => List.mem_singleton.mp (mem_ours.mp m).1
  have no : ∀ {f}, f ≠ .draft e c → (f ∈ ours h ++ ours [.draft e c] ↔ f ∈ ours h) := fun ne => by
    rw [List.mem_append]; exact or_iff_left fun m => ne (d m)
  exact alike_of (fun _ => and_congr_left fun _ => no nofun) (fun _ => and_congr_left fun _ => no nofun) (fun _ => and_congr_left fun _ => no nofun) fun _ => no nofun
theorem LOCAL_8 : Ecrdt.LOCAL_8 library := fun h _ _ _ => by as_here; rfl
/-- Whatever a device holds was made for this document, and it holds the same as if nothing else had come. -/
theorem live_home (me) : ∀ steps (s : List Fact), (∀ f ∈ s, foreign f = false) →
    (∀ f ∈ now me s steps, foreign f = false) ∧ now me s (steps.map atHome) = now me s steps
  | [], _, all => ⟨all, rfl⟩
  | .take p :: rest, s, all => by
    have q := live_home me rest (s ++ ours p.facts) fun f m => (List.mem_append.mp m).elim (all f) fun m => (mem_ours.mp m).2
    refine ⟨q.1, ?_⟩
    show now me (s ++ ours (ours p.facts)) (rest.map atHome) = now me (s ++ ours p.facts) rest
    rw [show ours (ours p.facts) = ours p.facts by unfold ours; rw [List.filter_filter]; simp]; exact q.2
  | .forget :: rest, _, all => live_home me rest _ fun f m => all f (mem_forget.mp m).1
theorem LOCAL_13 : Ecrdt.LOCAL_13 library := by
  intro steps me s s'
  have q := live_home me steps [] fun _ m => by cases m
  have e : s' = s := q.2
  rw [e]
  refine ⟨fun f fo => ?_, rfl, fun _ => rfl, same_writing (fun _ => Iff.rfl) (fun _ => Iff.rfl) me⟩
  have no : f ∉ now me [] steps := fun m => by rw [q.1 f m] at fo; cases fo
  refine ⟨has_false no, fun m => no (List.mem_eraseDups.mp m), fun w => ⟨fun m => no (mem_give.mp m).1, ?_⟩⟩
  rw [← Bool.not_eq_true]; exact fun q => no (digest_iff.mp q).1
theorem EVOLVE_1 : Ecrdt.EVOLVE_1 library := by
  intro steps me w e u s
  have q : Newer (now me [] steps) e := live_newer.mpr u.1
  refine ⟨(has_iff _ _).mpr q.1, List.mem_eraseDups.mpr q.1, fun a => mem_give (h := now me [] steps).mpr ⟨q.1, ?_⟩⟩
  show (e.doc == home && _) = true
  rw [beq_iff_eq.mpr q.2, (holdsIn_iff _ w _).mpr ((holds_near fun r _ => live_ruled).mpr a)]; rfl
theorem EVOLVE_5 : Ecrdt.EVOLVE_5 library := by
  intro h p; as_here; exact puzzled_iff
end Ecrdt.Model
