import Meets1
/-! The model meets the specification: contradictions, permission, secrecy, joining, forgetting, one's own device. -/
namespace Ecrdt.Model
open Library

/-! ### Contradictions -/

theorem CHEAT_1 : Ecrdt.CHEAT_1 library := by
  intro h r d hr hd c; as_here
  exact (clashes_iff h _).mpr ⟨r, d, hr, hd, rfl, c⟩
theorem CHEAT_2 : Ecrdt.CHEAT_2 library := fun h w c => by as_here at c; exact (clashes_iff h w).mp c
theorem CHEAT_4 : Ecrdt.CHEAT_4 library := fun a b me you p f both e ne => Classical.byContradiction fun no =>
  ne ((MERGE_8 a b me you).mp (fun g => Classical.byContradiction fun d => no ⟨g, d⟩) p both f e)
theorem CHEAT_5 : Ecrdt.CHEAT_5 library := by
  intro a b e one only quiet g; rw [acc] at g ⊢
  refine good_grows one (fun d c al => Classical.byContradiction fun no => quiet ⟨d, ?_, al, no, c⟩) g
  exact (ruled_append.mp c.here).resolve_right fun hd => by rw [only d hd] at al; cases al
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
/-- One permission more takes nothing away, unless a refusal comes to count. -/
theorem allowing {h : List Fact} {a : Rule} (al : a.allow = true) (quiet : ¬ Wakes h (.rule a :: h)) : ∀ {e}, Good h e → Good (.rule a :: h) e := by
  intro e g
  have still : ∀ d, Counts (.rule a :: h) d → d.allow = false → Counts h d := fun d c ald => Classical.byContradiction fun no =>
    quiet ⟨d, (ruled_cases c.here).resolve_left fun e => (by rw [e, al] at ald; cases ald), ald, no, c⟩
  have up := grows (fun _ => ruled_old) still
  have st : ∀ {w p k n r}, Stands h w p k n r → Stands (.rule a :: h) w p k n r := stands_grows (fun q _ _ => up q) fun d _ _ => still d
  exact good_on (fun _ => True) (fun _ => said_rule.symm) (fun _ _ _ _ _ => trivial) (fun _ _ g => g.isMay.imp id fun ⟨r, s⟩ => ⟨r, st s⟩)
    (fun _ _ g re => (g.isBack re).imp id fun ⟨r, s, pa⟩ => ⟨r, st s, pa⟩) g trivial
theorem CHEAT_8 : Ecrdt.CHEAT_8 library := by
  refine ⟨fun h a b _ _ _ ra rb => ⟨(acc h a).mpr (ready_good ra), (acc h b).mpr (ready_good rb)⟩, fun h a b same => ⟨fun w => ?_, fun ala e q => ?_⟩⟩
  · as_here; rw [← Bool.not_eq_true, clashes_iff]
    rintro ⟨r, d, hr, hd, _, c⟩
    have yes : ∀ s, Ruled [.rule a, .rule b] s → s.allow = b.allow := fun s hs => (ruled_cases hs).elim (fun e => e ▸ same) fun hs =>
      (ruled_cases hs).elim (fun e => e ▸ rfl) fun hs => (by cases hs.1)
    exact c.2.2.2.2.1 ((yes d hd).trans (yes r hr).symm)
  · simp only [acc] at q ⊢
    refine q.elim (fun ⟨g, quiet⟩ => ?_) fun ⟨g, quiet⟩ => allowing ala quiet g
    have s : Same (.rule b :: .rule a :: h) (.rule a :: .rule b :: h) := fun f => by simp [or_left_comm]
    exact (good_same (Same.said s) (Same.ruled s) e).mp (allowing (same ▸ ala) (fun ⟨d, q, al, no, c⟩ => quiet ⟨d, q, al, no, (counts_same (Same.ruled s) d).mp c⟩) g)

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
  .inl (a.imp id fun ⟨r, hr, ab, al, _⟩ => ⟨r, hr, ab, al, fun _ c => (by cases c)⟩)
theorem RIGHTS_2 : Ecrdt.RIGHTS_2 library := fun h e _ ng a => ng (allowed_granted ((acc h e).mp a).isMay)
/-- A rule about anything but managing changes nothing about which other rules count. -/
theorem but_one {a b : List Fact} {r : Rule} (k : r.kind ≠ .manage) (rules : ∀ q, q ≠ r → (Ruled a q ↔ Ruled b q)) : ∀ q, q ≠ r → (Counts a q ↔ Counts b q) := by
  refine byLevel fun q ih ne => ?_
  rw [_root_.Ecrdt.counts_iff, _root_.Ecrdt.counts_iff, rules q ne]
  refine and_congr_right fun _ => or_congr Iff.rfl (exists_congr fun a => and_congr_left fun wi => ?_)
  have near : ∀ s : Rule, s.level < a.seat → About s q.by_ q.part .manage → _ := fun s lt ab => ih s (Nat.lt_of_lt_of_le lt wi.1) fun e => k (e ▸ ab.2.2)
  exact ⟨stands_near near, stands_near fun s lt ab => (near s lt ab).symm⟩
theorem others_count {h : List Fact} {r : Rule} (k : r.kind ≠ .manage) : ∀ q, q ≠ r → (Counts (.rule r :: h) q ↔ Counts h q) := but_one k fun _ ne => ruled_more ne
/-- If it is new, it wakes none. -/
theorem wakes_none {h : List Fact} {r : Rule} (k : r.kind ≠ .manage) : ¬ Wakes h (.rule r :: h) := fun ⟨d, hd, _, no, c⟩ => by
  by_cases e : d = r
  · subst e; exact no ((counts_same (fun q => ⟨fun m => (ruled_cases m).elim (fun e => e ▸ hd) id, ruled_old⟩) d).mp c)
  · exact no ((others_count k d e).mp c)
/-- To change a part or to read there is taken only by an act. -/
theorem uses_act {h k : List Fact} {e : Edit} {w p j c} (u : Uses h k e w p j c) (ne : j ≠ .manage) :
    ∃ y, Under h e y ∧ y.author = w ∧ y.part = p ∧ y.cited = some c ∧ (j = .write ∨ j = .read ∧ Recalls h y) := by
  cases u with
  | first _ _ _ _ is => exact is
  | rule => exact absurd rfl ne
theorem RIGHTS_3 : Ecrdt.RIGHTS_3 library := by
  intro h e r k; rw [acc, acc]
  refine ⟨fun g => (allowed_near fun q ab => others_count (by rw [k]; nofun) q fun e => ?_).mp g.isMay, fun none => touches_only fun c u => ?_⟩
  · have := ab.2.2; rw [e, k] at this; cases this
  · obtain ⟨y, uy, _, _, _, q⟩ := uses_act u (by rw [k]; nofun)
    exact q.elim (fun q => by rw [k] at q; cases q) fun q => none y uy q.2
/-- If the same rules count, the same acts do. -/
theorem good_counts {h : List Fact} {r : Rule} (cn : ∀ q, Counts (.rule r :: h) q ↔ Counts h q) (e : Edit) : Good (.rule r :: h) e ↔ Good h e :=
  local_good (fun _ => True) (fun _ _ _ _ => said_rule) (fun _ _ _ _ _ => trivial) (fun _ _ _ => by unfold MayWrite; rw [allowed_eq cn])
    (fun _ _ _ _ => by rw [recall_eq cn]) e trivial
/-- One that is no rule at all changes nothing either. -/
theorem CHEAT_3 : Ecrdt.CHEAT_3 library := fun h e r off => by
  rw [acc, acc]
  exact (Classical.em (r.On r.part)).elim (fun o => touches_only (off o)) fun no => good_counts (idle fun c => no c.is) e
theorem RIGHTS_4 : Ecrdt.RIGHTS_4 library := by
  intro h p group nf shut r e gr pr
  rw [acc, acc]; refine good_counts (idle fun c => ?_) e
  -- Whoever let one of them manage is one of them, and so on up to the founder.
  have none_ : ∀ q : Rule, group q.by_ → q.part = p → ¬ Counts (.rule r :: h) q := byLevel fun q ih gq pq c =>
    (_root_.Ecrdt.counts_iff.mp c).2.elim (fun f => nf (f ▸ gq)) fun ⟨a, st, wi⟩ => by
      have ab := st.2.1; have pa := ab.1.1.trans pq
      refine ih a (Nat.lt_of_lt_of_le (lower ab.1 st.2.2.1) wi.1) ?_ pa st.1
      exact (ruled_cases st.1.here).elim (fun e => e ▸ gr) fun ha => shut a ha pa ab.2.2 st.2.2.1 (ab.2.1 ▸ gq)
  exact none_ r gr pr c
theorem RIGHTS_5 : Ecrdt.RIGHTS_5 library := fun _ _ s p w => (after_alike s).sealedTo p w
theorem RIGHTS_6 : Ecrdt.RIGHTS_6 library := fun h e a l c k => cut_off (e := { e with after := a, heard := l }) c ((acc h _).mp k).isMay
theorem cut_bad {h : List Fact} {e : Edit} (c : CutOff h e)
    (here : Granted h e.author e.part .write e.cited ∨ ∀ m ∈ e.permits, Arrived h e.author e.part m) : Bad h e :=
  .denied e ⟨c.2.1.elim (fun ⟨d, en, nk⟩ => here.elim (·.imp (fun g => ⟨⟨d, en, fun m hm => by cases hm; exact nk⟩, .inl g⟩) id)
    fun all => .inl ⟨⟨d, en, fun m hm => by cases hm; exact nk⟩, .inr fun m hm => by cases hm; exact all⟩) .inr, cut_off c⟩
theorem RIGHTS_7 : Ecrdt.RIGHTS_7 library := fun h e c here => (ref h e).mpr (cut_bad c here)
/-! ### What a device writes about rights -/

theorem news_low {h : List Fact} {p new} (fresh : ∀ r, Ruled h r → r.name < new) : ∀ n ∈ news h p, n < new := fun n m => by
  obtain ⟨r, c, _, e⟩ := mem_news.mp m; exact e ▸ fresh r c.here
/-- What holds from now on holds for whatever is made under it. -/
theorem stands_cited {h : List Fact} {w p k n r} (st : Stands h w p k none r) (c : CitedBy r n) : Stands h w p k n r := by
  obtain ⟨hr, ab, al, _, b, tb, all⟩ := st
  exact ⟨hr, ab, al, fun x hx => .inl (c x hx), b, tb.imp id fun q => ⟨c, q.2⟩, fun d en re => have ⟨_, q, _⟩ := all d en re; (by cases q)⟩
/-- A rule that a device writes for `me`, with whatever place it gives, is one if they manage there, and it has all the force that they can give it. -/
theorem written {h : List Fact} {me w p k al past new l s} (fresh : ∀ r, Ruled h r → r.name < new) :
    let r : Rule := { rule me h w p k al past new l with seat := s }
    (∀ m, From h me p m past → (al = true → m < s) → r.On p) ∧ Full h me r := by
  intro r
  have hr : Ruled (.rule r :: h) r := ruled_new rfl
  have main : ∀ m, From h me p m past → (al = true → m < s) → r.On p ∧ Counts (.rule r :: h) r ∧ r.level ≤ m := by
    intro m fr lt
    by_cases f : me = founder
    · have e : r = { name := new, by_ := me, who := w, part := p, kind := k, allow := al, seat := s, past, known := l, heard := news h p } := by
        show { rule me h w p k al past new l with seat := s } = _; unfold rule; rw [ite_eq_left (beq_iff_eq.mpr f)]; rfl
      have o : r.On p := by rw [e]; exact ⟨rfl, news_low fresh, fun _ => rfl, fun x => Nat.lt_of_le_of_lt (Nat.zero_le _) (lt x)⟩
      exact ⟨o, founders_count hr o f, by rw [e]; exact Nat.zero_le _⟩
    · obtain ⟨a₀, st₀, rfl, pa₀⟩ := fr.resolve_left fun q => f q.1
      have cs := current_spec h me p .manage fun a => !past || a.past
      have also : (!past || a₀.past) = true := by cases past <;> simp_all
      cases c : currentRule h me p .manage fun a => !past || a.past with
      | none => rw [cs.2 c a₀ st₀] at also; cases also
      | some a =>
        obtain ⟨st, pa, best⟩ := cs.1 a c
        have le : a.seat ≤ a₀.seat := (best a₀ st₀ also).elim Nat.le_of_lt fun q => Nat.le_of_eq q.1
        have e : r =
            { name := new, by_ := me, permits := [a.name], level := a.seat, who := w, part := p, kind := k, allow := al, seat := s, past, known := l, heard := news h p } := by
          show { rule me h w p k al past new l with seat := s } = _; unfold rule; rw [ite_eq_right (by simpa using f), c]; rfl
        have o : r.On p := by
          rw [e]; exact ⟨rfl, fun n m => (List.mem_append.mp m).elim (fun m => List.mem_singleton.mp m ▸ fresh a st.1.here) (news_low fresh n), fun q => absurd q f,
            fun x => Nat.lt_of_le_of_lt le (lt x)⟩
        refine ⟨o, _root_.Ecrdt.counts_iff.mpr ⟨⟨hr, by rw [e] at o ⊢; exact o⟩, .inr ⟨a, (above_stands (by rw [e]; exact Nat.le_refl _)).mpr ?_, ?_⟩⟩, by rw [e]; exact le⟩
        · rw [e]; exact stands_cited st fun c hc => by cases hc; exact .head _
        · rw [e]; exact ⟨Nat.le_refl _, fun x => by cases past <;> simp_all⟩
  exact ⟨fun m fr lt => (main m fr lt).1, fun m fr lt => (main m fr lt).2⟩
/-- An ending that is made from above every place that somebody has reaches whatever they have after it. -/
theorem reaches_all {h : List Fact} {d : Rule} {me w p k} (t : Tops h me w p k) (full : ∀ m, From h me p m false → d.level ≤ m) :
    ∀ r, Counts (.rule d :: h) r → About r w p k → r.allow = true → d.allow = false → d.level < r.seat := fun r c ab al ald => by
  obtain ⟨_, m, fr, all⟩ := t
  have hi := lower ab.1 al
  by_cases le : r.level ≤ d.level
  · exact Nat.lt_of_le_of_lt (full m fr) (all r ((above_stays r (fun e => by rw [e, ald] at al; cases al) le).mp c) ab al)
  · exact Nat.lt_trans (Nat.lt_of_not_le le) hi
theorem put_out {h : List Fact} {me w p k new l} (t : Tops h me w p k) (fresh : ∀ r, Ruled h r → r.name < new) :
    ¬ Allowed (.rule (rule me h w p k false false new l) :: h) w p k none := by
  obtain ⟨m, fr, _⟩ := t.2
  have q := written (h := h) (me := me) (w := w) (p := p) (k := k) (al := false) (past := false) (new := new) (l := l) (s := 1) fresh
  have full := fun m fr => q.2 m fr nofun
  rintro (f | ⟨r, hr, ab, al, _, b, _, no⟩)
  · exact t.1 f
  · obtain ⟨_, c, _⟩ := no _ (new_ending (full m fr).1 ⟨q.1 m fr nofun, rfl, rfl⟩ rfl fresh)
      (new_reaches rfl fresh hr.here ab.1 al (reaches_all t (fun m fr => (full m fr).2) r hr ab al rfl))
    cases c
section
variable {h : List Fact} {me w : Who} {p : Part} {k : Kind} {new : Name}
/-- The removal that this library writes. -/
abbrev removal (me : Who) (h : List Fact) (w : Who) (p : Part) (k : Kind) (new : Name) : Rule := rule me h w p k false false new (honoured h w p k)
theorem not_new (fresh : ∀ r, Ruled h r → r.name < new) {q : Rule} (hq : Ruled h q) : q ≠ removal me h w p k new := fun e =>
  Nat.lt_irrefl new (by have := fresh q hq; rw [e] at this; exact this)
/-- No rule begins to count by it, and none stops. -/
theorem dismissed (fresh : ∀ r, Ruled h r → r.name < new) (one : k = .manage → OneRule h) :
    ∀ q, q ≠ removal me h w p k new → (Counts (.rule (removal me h w p k new) :: h) q ↔ Counts h q) := by
  let d := removal me h w p k new
  by_cases kd : k ≠ .manage
  · exact others_count kd
  have kd : k = .manage := Classical.not_not.mp kd
  by_cases cd : Counts (.rule d :: h) d
  case neg => exact fun q _ => idle cd q
  have alone : ∀ {q : Rule}, Ruled h q → q ≠ d := not_new fresh
  have allows : ∀ {q : Rule}, q.allow = true → q ≠ d := fun al e => by rw [e] at al; cases al
  refine byLevel fun q ih ne => ?_
  rw [_root_.Ecrdt.counts_iff, _root_.Ecrdt.counts_iff, ruled_more ne]
  refine and_congr_right fun here => ?_
  by_cases f : q.by_ = founder
  · exact iff_of_true (.inl f) (.inl f)
  refine or_congr Iff.rfl ?_
  by_cases ab : About d q.by_ q.part .manage
  case neg =>
    refine exists_congr fun a => and_congr_left fun wi => ?_
    have near : ∀ s : Rule, s.level < a.seat → About s q.by_ q.part .manage → (Counts (.rule d :: h) s ↔ Counts h s) := fun s lt x =>
      ih s (Nat.lt_of_lt_of_le lt wi.1) fun (e : s = d) => ab (e ▸ x)
    exact ⟨stands_near near, stands_near fun s lt ab => (near s lt ab).symm⟩
  obtain ⟨o, wq, _⟩ := ab
  have pq : p = q.part := o.1
  have wq : w = q.by_ := wq
  constructor
  · rintro ⟨a, ⟨ha, aba, al, cv, b, tb, all⟩, wi⟩
    refine Classical.byContradiction fun no => ?_
    have nq : ¬ Counts h q := fun c => no ((_root_.Ecrdt.counts_iff.mp c).2.resolve_left f)
    have below : ∀ {s : Rule}, s.level < a.seat → s.level < q.level := fun lt => Nat.lt_of_lt_of_le lt wi.1
    refine no ⟨a, ⟨(ih a (below (lower aba.1 al)) (allows al)).mp ha, aba, al, cv, b, tb.imp id fun ⟨c, hb, g⟩ =>
      ⟨c, (ih b (below (goesOn_lower g)) (allows g.2.2.1)).mp hb, g⟩, fun c en re => ?_⟩, wi⟩
    have hc := (ih c (below re.1) (alone en.1.here)).mpr en.1
    by_cases x : ∃ c', Counts (.rule d :: h) c' ∧ About c' q.by_ q.part .manage ∧ c'.allow = false ∧ Over c' c
    case neg => exact all c ⟨hc, en.2.1, en.2.2.1, fun c' hc' abc alc ov => x ⟨c', hc', abc, alc, ov⟩⟩ re
    obtain ⟨c', hc', abc, alc, ov⟩ := x
    have e : c' = d := Classical.byContradiction fun ne => en.2.2.2 c' ((ih c' (Nat.lt_of_le_of_lt ov.2.1 (below re.1)) ne).mp hc') abc alc ov
    subst e
    -- It has taken the place of `c`, and lists what counted or what all the endings before it honoured.
    obtain ⟨y, hy, m⟩ := all d (new_ending hc' abc rfl fresh) (new_reaches rfl fresh ha.here aba.1 al (Nat.lt_of_le_of_lt ov.2.1 re.1))
    cases hy
    rcases mem_honoured.mp m with ⟨n, _⟩ | ⟨_, r, hr, nr, _⟩ | ow
    · exact absurd kd n
    · exact absurd (one kd r q hr.here here.1 nr ▸ hr) nq
    · exact ⟨_, rfl, ow.2 c (by rw [wq, pq, kd]; exact en)⟩
  · rintro ⟨a, st, wi⟩
    have cq : Counts h q := _root_.Ecrdt.counts_iff.mpr ⟨here, .inr ⟨a, st, wi⟩⟩
    obtain ⟨ha, aba, al, cv, b, tb, all⟩ := st
    have below : ∀ {s : Rule}, s.level < a.seat → s.level < q.level := fun lt => Nat.lt_of_lt_of_le lt wi.1
    refine ⟨a, ⟨(ih a (below (lower aba.1 al)) (allows al)).mpr ha, aba, al, cv, b, tb.imp id fun ⟨c, hb, g⟩ =>
      ⟨c, (ih b (below (goesOn_lower g)) (allows g.2.2.1)).mpr hb, g⟩, fun c en re => ?_⟩, wi⟩
    by_cases e : c = d
    · subst e; exact ⟨_, rfl, mem_honoured.mpr (.inr (.inl ⟨kd, q, cq, rfl, wq.symm, pq.symm⟩))⟩
    · exact all c ⟨(ih c (below re.1) e).mp en.1, en.2.1, en.2.2.1, fun c' hc' abc alc ov =>
        en.2.2.2 c' ((ih c' (Nat.lt_of_le_of_lt ov.2.1 (below re.1)) (alone hc'.here)).mpr hc') abc alc ov⟩ re
/-- With an ending added, what could once be made is the same, but for that ending. -/
theorem backed_ending {h k : List Fact} {d : Rule} (al : d.allow = false) (rules : ∀ r, r ≠ d → (Ruled k r ↔ Ruled h r)) : ∀ r, r ≠ d → (Backed k r ↔ Backed h r) := by
  have half : ∀ {h k : List Fact}, (∀ r, r ≠ d → (Ruled k r ↔ Ruled h r)) → ∀ {r}, Backed k r → r ≠ d → Backed h r := by
    intro h k rules r b; induction b with
    | first r hr is f => exact fun ne => .first r ((rules r ne).mp hr) is f
    | under r a hr is g wi _ ih => exact fun ne => .under r a ((rules r ne).mp hr) is g wi (ih fun e => by have := g.2.1; rw [e, al] at this; cases this)
  exact fun r ne => ⟨fun b => half rules b ne, fun b => half (fun r ne => (rules r ne).symm) b ne⟩
/-- What a removal that this library writes does to an act that is here, or arrives later without any rule. Here `l` holds the rules of `h`. -/
structure Late (h l : List Fact) (new : Name) (k : Kind) : Prop where
  one : OneName l
  more : ∀ x, Said h x → Said l x
  same : ∀ r, Ruled l r ↔ Ruled h r
  fresh : ∀ r, Ruled h r → r.name < new
  rules : k = .manage → OneRule h
theorem Late.counts {l} (t : Late h l new k) : ∀ q, q ≠ removal me h w p k new → (Counts (.rule (removal me h w p k new) :: l) q ↔ Counts l q) := fun q ne =>
  (counts_same (fun r => by unfold Ruled; rw [List.mem_cons, List.mem_cons, or_and_right, or_and_right]; exact or_congr Iff.rfl (t.same r)) q).trans
    ((dismissed t.fresh t.rules q ne).trans (counts_same t.same q).symm)
theorem Late.alone {l} (t : Late h l new k) {q : Rule} (hq : Ruled l q) : q ≠ removal me h w p k new := not_new t.fresh ((t.same q).mp hq)
/-- Whatever the removal lets stand was not shut out before. -/
theorem let_stand {l} (t : Late h l new k) {e : Edit} (se : Said l e) {j r} (nm : j ≠ .manage)
    (st : Stands (.rule (removal me h w p k new) :: l) e.author e.part j e.cited r) :
    Stands l e.author e.part j e.cited r ∨ (Barred l e.author e.part j e.cited ∧ ¬ Out l e j) := by
  let d := removal me h w p k new
  have cn := t.counts (me := me) (w := w) (p := p)
  have ⟨hr, abr, al, cv, b, tb, all⟩ := st
  have nr : r ≠ d := fun e => by rw [e] at al; cases al
  have hr' : Counts l r := (cn r nr).mp hr
  by_cases ba : Barred l e.author e.part j e.cited
  case neg => exact .inl (stands_or_barred hr' abr al cv ba)
  by_cases ab : About d e.author e.part j ∧ d.level < r.seat ∧ Counts (.rule d :: l) d
  · obtain ⟨ab, lt, cd⟩ := ab
    have fresh : ∀ r, Ruled l r → r.name < new := fun r hr => t.fresh r ((t.same r).mp hr)
    obtain ⟨c, hc, m⟩ := all d (new_ending cd ab rfl fresh) (new_reaches rfl fresh hr.here abr.1 al lt)
    cases hc
    obtain ⟨⟨pe, _⟩, we, je⟩ := ab
    have pe : p = e.part := pe; have we : w = e.author := we; have je : k = j := je
    subst je
    rcases mem_honoured.mp m with ⟨_, x, sx, nx, _, _, no⟩ | ⟨km, _⟩ | ow
    · have q := t.one.said (t.more x sx) se nx; subst q
      exact .inr ⟨ba, fun o => no ((out_same (counts_same t.same) (backed_same t.same) x k).mp o)⟩
    · exact absurd km nm
    · exact .inl ⟨hr', abr, al, cv, r, .inl rfl, fun c en _ => ⟨_, rfl, ow.2 c (by rw [we, pe]; exact (ending_near (fun r _ => counts_same t.same r) c).mp en)⟩⟩
  · -- It does not reach this permission, so whatever does, did.
    refine .inl ((stands_near (a := r) (fun q lt x => ?_) st))
    by_cases e : q = d
    · subst e; exact iff_of_false (fun c => ab ⟨x, lt, c⟩) fun c => t.alone c.here rfl
    · exact cn q e
/-- So it makes nothing count that did not count before. -/
theorem nothing_back {l} (t : Late h l new k) : ∀ {e}, Good (.rule (removal me h w p k new) :: l) e → Said l e → Good l e := by
  intro e g
  induction g with
  | mk e made straight may back covered found here rest ih =>
    intro se
    have key := fun {j r} => let_stand (me := me) (w := w) (p := p) t se (j := j) (r := r)
    refine .build made (fun x sx => straight x (said_rule.mpr sx)) ?_ (fun ⟨x, sx, q⟩ => ?_) (fun n hn => (covered n hn).imp fun x q => ⟨said_rule.mp q.1, q.2⟩)
      fun n hn => ⟨found n, said_rule.mp (here n hn).1, (here n hn).2, ih n hn (said_rule.mp (here n hn).1)⟩
    · refine may.elim .inl fun ⟨r, st⟩ => (key (j := .write) nofun st).elim (fun st => .inr ⟨r, st⟩) fun ⟨b, no⟩ => Classical.byContradiction fun m => no ⟨b, m⟩
    · refine (back ⟨x, said_rule.mpr sx, q⟩).elim .inl fun ⟨r, st, pa⟩ => (key (j := .read) nofun st).elim (fun st => .inr ⟨r, st, pa⟩) fun ⟨b, no⟩ =>
        Classical.byContradiction fun m => no ⟨b, m⟩
/-- And what is here and was not shut out goes on as it was. -/
theorem let_go (t : Late h h new k) {e : Edit} (se : Said h e) {j r} (nm : j ≠ .manage) (no : ¬ Out h e j) (st : Stands h e.author e.part j e.cited r) :
    Stands (.rule (removal me h w p k new) :: h) e.author e.part j e.cited r := by
  let d := removal me h w p k new
  have cn := t.counts (me := me) (w := w) (p := p)
  obtain ⟨hr, abr, al, cv, b, tb, all⟩ := st
  refine ⟨(cn r (t.alone hr.here)).mpr hr, abr, al, cv, b, tb.imp id fun ⟨c, hb, g⟩ => ⟨c, (cn b (t.alone hb.here)).mpr hb, g⟩, fun c en re => ?_⟩
  by_cases e : c = d
  · subst e
    obtain ⟨⟨pe, _⟩, we, je⟩ := en.2.1
    exact ⟨_, rfl, mem_honoured.mpr (.inl ⟨fun x => nm (Eq.trans (Eq.symm je) x), e, se, rfl, Eq.symm we, Eq.symm pe, (show k = j from je) ▸ no⟩)⟩
  · exact all c ⟨(cn c e).mp en.1, en.2.1, en.2.2.1, fun c' hc' abc alc ov => en.2.2.2 c' ((cn c' (t.alone hc'.here)).mpr hc') abc alc ov⟩ re
theorem not_out {e : Edit} (g : Good h e) : ¬ Out h e .write ∧ (Recalls h e → ¬ Out h e .read) := ⟨fun o => o.2 g.isMay, fun re o => o.2 (g.isBack re)⟩
theorem stays_good (t : Late h h new k) {e} (g : Good h e) (se : Said h e) : Good (.rule (removal me h w p k new) :: h) e :=
  good_on (Said h) (fun _ => said_rule.symm) (fun _ _ _ _ s => s) (fun _ se g => g.isMay.imp id fun ⟨r, st⟩ => ⟨r, let_go t se nofun (not_out g).1 st⟩)
    (fun _ se g re => (g.isBack re).imp id fun ⟨r, st, pa⟩ => ⟨r, let_go t se nofun ((not_out g).2 re) st, pa⟩) g se
/-- And whatever is here is shut out by it exactly if it was before. -/
theorem out_after (t : Late h h new k) (low : ∀ x, Said h x → x.name < new) {e : Edit} (se : Said h e) (wm : WellMade e) :
    Out (.rule (removal me h w p k new) :: h) e .write ↔ Out h e .write := by
  let d := removal me h w p k new
  have cn := t.counts (me := me) (w := w) (p := p)
  have bk : ∀ r, r ≠ d → (Backed (.rule d :: h) r ↔ Backed h r) := backed_ending rfl fun r ne => ruled_more ne
  have allows : ∀ {q : Rule}, q.allow = true → q ≠ d := fun al e => by rw [e] at al; cases al
  have fell : Fallen (.rule d :: h) e.author e.part .write e.cited ↔ Fallen h e.author e.part .write e.cited := exists_congr fun r =>
    ⟨fun ⟨b, c, ab, al, cv⟩ => ⟨(bk r (allows al)).mp b, fun x => c ((cn r (allows al)).mpr x), ab, al, cv⟩,
      fun ⟨b, c, ab, al, cv⟩ => ⟨(bk r (allows al)).mpr b, fun x => c ((cn r (allows al)).mp x), ab, al, cv⟩⟩
  have gr : GrantedBy (Counts (.rule d :: h)) e.author e.part .write e.cited ↔ GrantedBy (Counts h) e.author e.part .write e.cited := or_congr Iff.rfl (exists_congr fun r =>
    ⟨fun ⟨c, ab, al, cv⟩ => ⟨(cn r (allows al)).mp c, ab, al, cv⟩, fun ⟨c, ab, al, cv⟩ => ⟨(cn r (allows al)).mpr c, ab, al, cv⟩⟩)
  have ar : ∀ m ∈ e.permits, (Arrived (.rule d :: h) e.author e.part m ↔ Arrived h e.author e.part m) := fun m hm => exists_congr fun r => exists_congr fun j =>
    and_congr_left fun ⟨_, nr⟩ => bk r fun e' => Nat.lt_irrefl new (by
      have := Nat.lt_of_le_of_lt (wm.cites m hm) (low e se); rw [← nr, e'] at this; exact this)
  have here : (GrantedBy (Counts (.rule d :: h)) e.author e.part .write e.cited ∨ ∀ c, e.cited = some c → ∀ m ∈ c.permits, Arrived (.rule d :: h) e.author e.part m) ↔
      (GrantedBy (Counts h) e.author e.part .write e.cited ∨ ∀ c, e.cited = some c → ∀ m ∈ c.permits, Arrived h e.author e.part m) :=
    or_congr gr (forall_congr' fun c => forall_congr' fun hc => by cases hc; exact forall_congr' fun m => forall_congr' (ar m))
  constructor
  · rintro ⟨ba, may⟩
    refine Classical.byContradiction fun no => ?_
    have still : ¬ Allowed h e.author e.part .write e.cited := fun a => may (a.imp id fun ⟨r, st⟩ => ⟨r, let_go t se nofun no st⟩)
    rcases ba with ⟨⟨c, en, nk⟩, x⟩ | f
    case inr => exact no ⟨.inr (fell.mp f), still⟩
    refine no ⟨.inl ⟨⟨c, ?_, nk⟩, here.mp x⟩, still⟩
    have ne : c ≠ d := fun e' => by
      subst e'; obtain ⟨⟨pe, _⟩, we, je⟩ := en.2.1
      have je : k = .write := je
      exact nk _ rfl (mem_honoured.mpr (.inl ⟨by rw [je]; nofun, e, se, rfl, Eq.symm we, Eq.symm pe, je ▸ no⟩))
    exact ⟨(cn c ne).mp en.1, en.2.1, en.2.2.1, fun c' hc' abc alc ov => en.2.2.2 c' ((cn c' (t.alone hc'.here)).mpr hc') abc alc ov⟩
  · rintro ⟨ba, may⟩
    refine ⟨?_, fun a => ?_⟩
    · rcases ba with ⟨⟨c, en, nk⟩, x⟩ | f
      case inr => exact .inr (fell.mpr f)
      refine .inl ⟨?_, here.mpr x⟩
      have was := x
      by_cases x : ∃ c', Counts (.rule d :: h) c' ∧ About c' e.author e.part .write ∧ c'.allow = false ∧ Over c' c
      case neg => exact ⟨c, ⟨(cn c (t.alone en.1.here)).mpr en.1, en.2.1, en.2.2.1, fun c' hc' abc alc ov => x ⟨c', hc', abc, alc, ov⟩⟩, nk⟩
      obtain ⟨c', hc', abc, alc, ov⟩ := x
      have e' : c' = d := Classical.byContradiction fun ne => en.2.2.2 c' ((cn c' ne).mp hc') abc alc ov
      subst e'
      refine ⟨d, new_ending hc' abc rfl t.fresh, fun y hy m => ?_⟩
      cases hy
      have pe : p = e.part := abc.1.1; have we : w = e.author := abc.2.1; have je : k = .write := abc.2.2
      subst je
      rcases mem_honoured.mp (show e.name ∈ honoured h w p .write from m) with ⟨_, x', sx, nx, _, _, no⟩ | ⟨km, _⟩ | ow
      · exact no (t.one.said sx se nx ▸ ⟨.inl ⟨⟨c, en, nk⟩, was⟩, may⟩)
      · cases km
      · exact nk _ rfl (ow.2 c (by rw [we, pe]; exact en))
    · rcases a with f | ⟨r, st⟩
      · exact may (.inl f)
      · exact (let_stand t se (j := .write) nofun st).elim (fun st => may (.inr ⟨r, st⟩)) fun q => q.2 ⟨ba, may⟩
/-- What somebody had heard of who does not name the ending `d` is the same with it as without: `d` could be there only where it does not count. -/
theorem beside {d : Rule} {y : Edit} (al : d.allow = false) (nt : d.name ∉ y.told) : (∀ r, Counts (heardBy y (.rule d :: h)) r ↔ Counts (heardBy y h) r) ∧
    (∀ r, r ≠ d → (Ruled (heardBy y (.rule d :: h)) r ↔ Ruled (heardBy y h) r)) ∧ ∀ r, r ≠ d → (Backed (heardBy y (.rule d :: h)) r ↔ Backed (heardBy y h) r) := by
  have nm : ∀ r, Ruled (named y (.rule d :: h)) r ↔ Ruled (named y h) r := fun r => by
    rw [ruled_named, ruled_named]; exact and_congr_left fun x => ruled_more fun e => nt (e ▸ x.1)
  have rl : ∀ r, r ≠ d → (Ruled (heardBy y (.rule d :: h)) r ↔ Ruled (heardBy y h) r) := fun r ne => by
    have : ∀ q, Ruled (.rule r :: named y (.rule d :: h)) q ↔ Ruled (.rule r :: named y h) q := fun q => by
      have nm := nm q; unfold Ruled at nm ⊢; rw [List.mem_cons, List.mem_cons, or_and_right, or_and_right, nm]
    rw [ruled_by, ruled_by, counts_same this, ruled_more ne]
  exact ⟨fun r => by rw [counts_heard, counts_heard, counts_same nm], rl, backed_ending al rl⟩
/-- And so are the answers there, about an act of which nothing cites it. -/
theorem beside_bad {d : Rule} {y x : Edit} (al : d.allow = false) (nt : d.name ∉ y.told)
    (cites : ∀ v, Under h x v → WellMade v → v.author = d.who → d.name ∉ v.permits) : Bad (heardBy y (.rule d :: h)) x ↔ Bad (heardBy y h) x := by
  obtain ⟨cn, _, bk⟩ := beside (h := h) al nt
  have cn' := fun r => (cn r).symm
  refine (local_answer (Under (heardBy y h) x) (fun _ _ _ _ => by rw [said_by, said_by, said_rule]) (fun _ u _ m s => under_closed u m s) (fun v u wm => ?_)
    (fun _ _ _ => by unfold MayWrite; rw [allowed_eq cn']) (fun _ _ _ _ => by rw [recall_eq cn']) x (.inl rfl)).2.symm
  have uv : Under h x v := under_mono (fun _ => said_by.mp) u
  have allows : ∀ {q : Rule}, q.allow = true → q ≠ d := fun al' e => by rw [e, al] at al'; cases al'
  unfold Barred
  refine or_congr (and_congr (exists_congr fun c => and_congr (ending_near (fun r _ => cn' r) c) Iff.rfl) (or_congr (granted_near fun r _ => cn' r) ?_)) ?_
  · refine forall_congr' fun c => forall_congr' fun hc => forall_congr' fun m => forall_congr' fun mm => exists_congr fun r => exists_congr fun j => and_congr_left
        fun ⟨ab, nr⟩ => ?_
    cases hc
    exact (bk r fun e => cites v uv wm (e ▸ ab.2.1.symm) (e ▸ nr ▸ mm)).symm
  · exact exists_congr fun r => ⟨fun ⟨b, c, ab, al, cv⟩ => ⟨(bk r (allows al)).mpr b, fun x => c ((cn r).mp x), ab, al, cv⟩,
      fun ⟨b, c, ab, al, cv⟩ => ⟨(bk r (allows al)).mp b, fun x => c ((cn r).mpr x), ab, al, cv⟩⟩
/-- And there is no hole that was not there before. -/
theorem beside_hole {d : Rule} {y : Edit} (al : d.allow = false) (nt : d.name ∉ y.told) (q : NoHole (.rule d :: h) y) : NoHole h y := fun r s c hs o m => by
  obtain ⟨cn, rl, _⟩ := beside (h := h) al nt
  have hs' := q r s ((cn r).mpr c) (ruled_old hs) o m
  by_cases e : s = d
  · subst e
    have nm : ∀ q, Ruled (.rule s :: named y (.rule s :: h)) q ↔ Ruled (.rule s :: named y h) q := fun q => by
      by_cases e : q = s
      · subst e; exact iff_of_true (ruled_new hs.2) (ruled_new hs.2)
      · rw [ruled_more e, ruled_more e, ruled_named, ruled_named, ruled_more e]
    have := ruled_by.mp hs'; rw [counts_same nm] at this; exact ruled_by.mpr ⟨hs, this.2⟩
  · exact (rl s e).mp hs'
/-- So the page of whoever makes it stays as it was. -/
theorem same_page (t : Late h h new k) (low : ∀ x, Said h x → x.name < new) (n : Name) : cell (.rule (removal me h w p k new) :: h) n = cell h n := by
  let d := removal me h w p k new
  have good : ∀ x, Said h x → (Good (.rule d :: h) x ↔ Good h x) := fun x sx => ⟨fun g => nothing_back t g sx, fun g => stays_good t g sx⟩
  have one' : OneName (.rule d :: h) := fun a b sa sb => t.one a b (by simpa [Acted, Said] using sa) (by simpa [Acted, Said] using sb)
  refine cell_by (fun _ => said_rule) good (fun x sx => ⟨fun b => ?_, fun b => ?_⟩) (fun x sx n => exists_congr fun y => ?_) n
  · exact bad_moves one' (fun _ => said_rule) (fun y sy wm => (out_after t low (said_rule.mp sy) wm).mp) b (said_rule.mpr sx)
  · exact bad_moves t.one (fun _ => said_rule.symm) (fun y sy wm => (out_after t low sy wm).mpr) b sx
  · -- Nobody who wrote before it had heard of it.
    rw [said_rule]
    refine and_congr_right fun sy => (and_congr (good y sy) Iff.rfl).trans (and_congr_right fun gy => or_congr Iff.rfl (and_congr Iff.rfl (and_congr Iff.rfl ?_)))
    have nt : d.name ∉ y.told := fun m => Nat.lt_irrefl new (Nat.lt_of_le_of_lt ((List.mem_append.mp m).elim (gy.wellMade.cites _) (gy.wellMade.hears _)) (low y sy))
    obtain ⟨cn, rl, _⟩ := beside (h := h) (d := d) rfl nt
    refine and_congr ⟨beside_hole rfl nt, fun q r s c hs o m => ?_⟩ (and_congr (beside_bad rfl nt fun v u wm _ m => ?_) (by rw [allowed_eq cn]))
    · have hr := (ruled_by.mp (Counts.here ((cn r).mp c))).1
      have ne : s ≠ d := fun (e : s = d) => unheard t.fresh hr (((cn r).mp c).is) (e ▸ m : d.name ∈ r.heard)
      exact (rl s ne).mpr (q r s ((cn r).mp c) ((ruled_more ne).mp hs) o m)
    · exact Nat.lt_irrefl new (Nat.lt_of_le_of_lt (wm.cites _ m) (low v (u.elim (fun e => e ▸ sx) (·.2))))
end
theorem live_writes (me : Who) (steps : List Step) : SameWriting library me (library.live me library.start steps) (taken steps) :=
  same_writing (fun _ => live_said) (fun _ => live_ruled) me
theorem RIGHTS_8 : Ecrdt.RIGHTS_8 library := by
  refine ⟨fun h e d al quiet a lists => ?_, fun steps me w p k new => ?_⟩
  · rw [acc] at a ⊢
    exact listed_stays al (fun q => (Classical.em (d.kind = .manage)).elim (fun k => quiet k q) fun k => wakes_none k q) a lists
  · dsimp only; rw [((live_writes me steps).2 w p k new).1]
    show removal me (taken steps) w p k new = _ ∧ _
    generalize taken steps = h
    refine ⟨rfl, inOrder_nodup _, fun n => mem_honoured, fun fresh => ⟨(written (s := 1) fresh.2).2, fun t => put_out t fresh.2, fun one r hr => ?_⟩⟩
    exact dismissed fresh.2 one r (not_new fresh.2 hr)
theorem apart_uses {h : List Fact} {e : Edit} {r : Rule} (a : Apart h e r) (c) : ¬ Uses h (.rule r :: h) e r.who r.part r.kind c := fun u => by
  by_cases k : r.kind = .manage
  · exact a.2 k c (by rw [k] at u; exact u)
  · obtain ⟨y, uy, au, _⟩ := uses_act u k; exact a.1 y uy au
theorem RIGHTS_9 : Ecrdt.RIGHTS_9 library := fun h e d off => by rw [acc, acc]; exact touches_only (apart_uses off)
theorem RIGHTS_10 : Ecrdt.RIGHTS_10 library := by
  refine ⟨fun h x n one bad _ => ?_, fun h d y n al sy ay off => ?_, fun steps me w p k new one rules fresh n => ?_⟩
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
    have g : Good (.rule d :: h) y := (touches_only (apart_uses off)).mpr ((acc h y).mp ay)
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
      refine ⟨z, sz, (acc h z).mp counts, q.imp id fun ⟨a, b, hole, bad, may⟩ => ⟨a, b, ?_⟩⟩
      by_cases nt : d.name ∈ z.told
      case neg =>
        exact ⟨beside_hole al nt hole, (beside_bad al nt fun v u _ e _ => off.1 v u e).mp bad, by rw [← allowed_eq (beside al nt).1]; exact may⟩
      -- It is about somebody else, and ends no right to manage. So it changes only what that person may do.
      have ne : z.author ≠ d.who := fun e => unheard_ (.inl e) nt
      have kd : d.kind ≠ .manage := fun e => unheard_ (.inr e) nt
      by_cases hd : Ruled h d
      · have rl : ∀ r, Ruled (.rule d :: h) r ↔ Ruled h r := fun r => ⟨fun m => (ruled_cases m).elim (fun e => e ▸ hd) id, ruled_old⟩
        have ⟨x, hx⟩ := heard_alike (y := z) fun r _ => rl r
        exact ⟨hx.mp hole, (refused_iff ..).mp ((verdict_same (fun _ => by rw [said_by, said_by, said_rule]) x y).symm ▸ (refused_iff ..).mpr bad),
          (allowed_near fun r _ => counts_same x r).mp may⟩
      have nm : ∀ r, r ≠ d → (Ruled (named z (.rule d :: h)) r ↔ Ruled (named z h) r) := fun r ne => by rw [ruled_named, ruled_named, ruled_more ne]
      have cn : ∀ r, r ≠ d → (Counts (heardBy z (.rule d :: h)) r ↔ Counts (heardBy z h) r) := fun r ne => by rw [counts_heard, counts_heard]; exact but_one kd nm r ne
      have rl : ∀ r, r ≠ d → (Ruled (heardBy z (.rule d :: h)) r ↔ Ruled (heardBy z h) r) := fun r ne => by
        have : ∀ q, q ≠ d → (Ruled (.rule r :: named z (.rule d :: h)) q ↔ Ruled (.rule r :: named z h) q) := fun q nq => by
          have nm := nm q nq; unfold Ruled at nm ⊢; rw [List.mem_cons, List.mem_cons, or_and_right, or_and_right, nm]
        rw [ruled_by, ruled_by, but_one kd this r ne, ruled_more ne]
      have old : ∀ {r}, Ruled h r → r ≠ d := fun hr e => hd (e ▸ hr)
      refine ⟨fun r s c hs o m => (rl s (old hs)).mp (hole r s ((cn r (old (ruled_by.mp c.here).1)).mpr c) (ruled_old hs) o m), ?_, ?_⟩
      · have bk := backed_ending al rl
        have not_ : ∀ v, Under (heardBy z h) y v → ∀ {r p j}, About r v.author p j → r ≠ d := fun v u r p j ab e =>
          off.1 v (under_mono (fun _ => said_by.mp) u) (e ▸ ab.2.1.symm)
        exact (local_answer (Under (heardBy z h) y) (fun _ _ _ _ => by rw [said_by, said_by, said_rule]) (fun _ u _ m s => under_closed u m s)
          (fun v u _ => barred_near (fun r _ ab => (cn r (not_ v u ab)).symm) fun r _ ab => (bk r (not_ v u ab)).symm)
          (fun v u _ => allowed_near fun r ab => (cn r (not_ v u ab)).symm) (fun v u _ _ => recall_near fun r ab => (cn r (not_ v u ab)).symm) y (.inl rfl)).2.mpr bad
      · exact (allowed_near fun r ab => cn r fun e => ne (e ▸ ab.2.1.symm)).mp may
  · have lw := ((live_writes me steps).2 w p k new).1
    as_here; rw [lw]
    exact same_page ⟨one, fun _ => id, fun _ => Iff.rfl, fresh.2, rules⟩ (fun x sx => fresh.1 x (.inl sx)) n
/-! ### A permission that turns up -/

/-- A permission that turns up changes nothing for what stands by another one, `x`, unless `x` goes on from it and would not do without. -/
theorem newcomer {ok ok' : Rule → Prop} {w p k n} {a x : Rule} (al : a.allow = true) (s : ∀ q : Rule, q.level < x.seat → About q w p k → q ≠ a → (ok q ↔ ok' q))
    (ne : x ≠ a) (free : x.GoesOn a → ∀ d : Rule, ok d → d.name ∈ x.heard → Over x d) (st : StandsBy ok w p k n x) : StandsBy ok' w p k n x := by
  obtain ⟨hx, ab, alx, cv, b, tb, all⟩ := st
  have ends : ∀ d, d.level < x.seat → EndingBy ok' w p k d → EndingBy ok w p k d := fun d lt ⟨hd, abd, ald, last⟩ =>
    have no : ∀ {q : Rule}, q.allow = false → q ≠ a := fun f e => by rw [e, al] at f; cases f
    ⟨(s d lt abd (no ald)).mpr hd, abd, ald, fun c hc abc alc ov => last c ((s c (Nat.lt_of_le_of_lt ov.2.1 lt) abc (no alc)).mp hc) abc alc ov⟩
  have start : ThroughBy ok x n b → ∃ b', ThroughBy ok' x n b' ∧ ∀ d, ok d → Reaches d x b' → Reaches d x b
    | .inl e => ⟨x, .inl rfl, fun _ _ => e ▸ id⟩
    | .inr ⟨c, hb, g⟩ => by
      by_cases e : b = a
      · subst e; exact ⟨x, .inl rfl, fun d hd re => ⟨re.1, fun ⟨m, _⟩ => re.2 ⟨m, .inl (free g d hd m)⟩⟩⟩
      · exact ⟨b, .inr ⟨c, (s b (goesOn_lower g) (ab.of g.2.1) e).mp hb, g⟩, fun _ _ => id⟩
  obtain ⟨b', tb', same⟩ := start tb
  exact ⟨(s x (lower ab.1 alx) ab ne).mp hx, ab, alx, cv, b', tb', fun d en re => have e := ends d re.1 en; all d e (same d e.1 re)⟩
/-- What was refused stays refused if what counts is the same and nobody gets back a right that they lacked. -/
theorem bad_on {h k : List Fact} (P : Edit → Prop) (acts : ∀ x, Said h x ↔ Said k x) (closed : ∀ y, P y → ∀ x, x.name ∈ y.needs → Said h x → P x)
    (good : ∀ y, P y → (Good h y ↔ Good k y)) (out : ∀ y, P y → WellMade y → Out h y .write → Out k y .write) {y : Edit} (b : Bad h y) : P y → Bad k y := by
  induction b with
  | unmade y f => exact fun _ => .unmade y f
  | crosses y f => exact fun _ => .crosses y fun s => f fun x sx => s x ((acts x).mp sx)
  | denied y o => exact fun py => (Classical.em (WellMade y)).elim (fun wm => .denied y (out y py wm o)) (.unmade y)
  | rests y x need said _ only ih => exact fun py => .rests y x need ((acts x).mp said) (ih (closed y py x need said)) fun z sz nz gz =>
      have sz := (acts z).mpr sz; only z sz nz ((good z (closed y py z (nz ▸ need) sz)).mpr gz)
theorem ending_but {ok ok' : Rule → Prop} {w p k} {a d : Rule} (al : a.allow = true) (s : ∀ q : Rule, About q w p k → q ≠ a → (ok q ↔ ok' q)) :
    EndingBy ok w p k d ↔ EndingBy ok' w p k d := by
  have no : ∀ {q : Rule}, q.allow = false → q ≠ a := fun f e => by rw [e, al] at f; cases f
  exact ⟨fun ⟨hd, ab, ald, last⟩ => ⟨(s d ab (no ald)).mp hd, ab, ald, fun c hc abc alc => last c ((s c abc (no alc)).mpr hc) abc alc⟩,
    fun ⟨hd, ab, ald, last⟩ => ⟨(s d ab (no ald)).mpr hd, ab, ald, fun c hc abc alc => last c ((s c abc (no alc)).mp hc) abc alc⟩⟩
/-- A permission changes nothing about the rules from above the place that it gives. -/
theorem below_same {h : List Fact} {a : Rule} (al : a.allow = true) : ∀ q, q ≠ a → q.level < a.seat → (Counts (.rule a :: h) q ↔ Counts h q) := by
  refine byLevel fun q ih ne lt => ?_
  rw [_root_.Ecrdt.counts_iff, _root_.Ecrdt.counts_iff, ruled_more ne]
  refine and_congr_right fun _ => or_congr Iff.rfl (exists_congr fun x => and_congr_left fun wi => ?_)
  have near : ∀ s : Rule, s.level < x.seat → About s q.by_ q.part .manage → s ≠ a → _ := fun s ls _ ns => ih s (Nat.lt_of_lt_of_le ls wi.1) ns (by have := wi.1; omega)
  have nx : x ≠ a := fun e => by have := wi.1; rw [e] at this; omega
  have free : x.GoesOn a → False := fun g => by have := g.2.2.2.1; have := wi.1; omega
  exact ⟨newcomer al near nx fun g => (free g).elim, newcomer al (fun s l ab ns => (near s l ab ns).symm) nx fun g => (free g).elim⟩
theorem RIGHTS_36 : Ecrdt.RIGHTS_36 library := by
  refine ⟨?_, fun steps me w p k new => ⟨fun fresh rules later one quiet e se a => ?_, fun seat past take => ?_⟩⟩
  · intro h a e al uf after off
    rw [acc, acc, ref, ref]
    -- Whatever `e` uses, `a` does not cover it.
    have uncited : ∀ {c : Cite}, Uses h after e a.who a.part a.kind c → (∀ m ∈ c.permits, m ≤ c.act) → a.name ∉ c.permits ∧ ¬ Covers a (some c) := fun {c} u low => by
      have q := off c u
      have no : a.name ∉ c.permits := q.1.elim (fun lt m => absurd lt (Nat.not_lt.mpr (low _ m))) id
      exact ⟨no, fun cv => (cv c rfl).elim no q.2⟩
    have free : ∀ {x : Rule} {p}, Counts h x → x.On p → x.GoesOn a → ∀ d : Rule, (Counts h d ∨ Counts after d) → d.name ∈ x.heard → Over x d := fun hx o g d hd m =>
      hd.elim (fun c => founder_over c o (uf _ hx g) m) fun c => founder_over c o (uf _ hx g) m
    have line : ∀ q, q ≠ a → (∃ c, Uses h after e q.who q.part q.kind c) → (Counts after q ↔ Counts h q) := by
      refine byLevel fun q ih ne ⟨c, t⟩ => ?_
      refine (Classical.em (Counts h q ∨ Counts after q)).elim (fun either => ?_) fun x => iff_of_false (fun c => x (.inr c)) fun c => x (.inl c)
      have t' : Uses h after e q.by_ q.part .manage ⟨q.name, q.permits⟩ := .rule q c t either
      have on_ : q.On q.part := either.elim Counts.is Counts.is
      rw [_root_.Ecrdt.counts_iff, _root_.Ecrdt.counts_iff, ruled_more ne]
      refine and_congr_right fun _ => or_congr Iff.rfl (exists_congr fun x => and_congr_left fun wi => ?_)
      have near : ∀ s : Rule, s.level < x.seat → About s q.by_ q.part .manage → s ≠ a → (Counts after s ↔ Counts h s) := fun s ls ab ns =>
        ih s (Nat.lt_of_lt_of_le ls wi.1) ns ⟨_, by rw [ab.2.1, ab.1.1, ab.2.2]; exact t'⟩
      have nx : ∀ {ok}, StandsBy ok q.by_ q.part .manage q.cited x → x ≠ a := fun st e' => by
        subst e'
        refine (uncited (c := ⟨q.name, q.permits⟩) (by rw [st.2.1.2.1, st.2.1.1.1, st.2.1.2.2]; exact t') fun m hm => ?_).2 st.2.2.2.1
        exact Nat.le_of_lt (on_.2.1 m (List.mem_append.mpr (.inl hm)))
      constructor <;> intro st
      · exact newcomer al near (nx st) (fun g d hd => free ((near x (lower st.2.1.1 st.2.2.1) st.2.1 (nx st)).mp st.1) st.2.1.1 g d (.inr hd)) st
      · exact newcomer al (fun s l ab ns => (near s l ab ns).symm) (nx st) (fun g d hd => free st.1 st.2.1.1 g d (.inl hd)) st
    have near : ∀ {y : Edit} {j}, Uses h after e y.author y.part j ⟨y.name, y.permits⟩ → ∀ q, About q y.author y.part j → q ≠ a → (Counts h q ↔ Counts after q) :=
      fun u q ab ne => (line q ne ⟨_, by rw [ab.2.1, ab.1.1, ab.2.2]; exact u⟩).symm
    have cover : ∀ {y : Edit} {j r}, Uses h after e y.author y.part j ⟨y.name, y.permits⟩ → WellMade y → About r y.author y.part j →
        (CitedBy r y.cited ∨ Covers r y.cited) → r ≠ a := fun {y j r} u wm ab cv e' => by
      subst e'
      have q := uncited (c := ⟨y.name, y.permits⟩) (by rw [ab.2.1, ab.1.1, ab.2.2]; exact u) wm.cites
      exact cv.elim (fun c => q.1 (c _ rfl)) q.2
    have stand : ∀ {y : Edit} {j}, Uses h after e y.author y.part j ⟨y.name, y.permits⟩ → WellMade y → ∀ r,
        Stands h y.author y.part j y.cited r ↔ Stands after y.author y.part j y.cited r :=
      fun {y j} u wm r => by
        have ne : ∀ {ok}, StandsBy ok y.author y.part j y.cited r → r ≠ a := fun st => cover u wm st.2.1 (.inr st.2.2.2.1)
        constructor <;> intro st
        · exact newcomer al (fun q _ => near u q) (ne st) (fun g d hd => free st.1 st.2.1.1 g d (.inl hd)) st
        · exact newcomer al (fun q _ ab ns => (near u q ab ns).symm) (ne st) (fun g d hd => free ((near u r st.2.1 (ne st)).mpr st.1) st.2.1.1 g d (.inr hd)) st
    have good := local_good (h := h) (k := after) (Under h e) (fun _ _ _ _ => said_rule.symm) (fun _ u _ m s => under_closed u m s)
      (fun y u wm => or_congr Iff.rfl (exists_congr (stand (uses_first u).1 wm)))
      (fun y u wm re => or_congr Iff.rfl (exists_congr fun r => and_congr (stand ((uses_first u).2 re) wm r) Iff.rfl))
    have write_ : ∀ y, Under h e y → WellMade y → (MayWrite h y ↔ MayWrite after y) := fun y u wm => or_congr Iff.rfl (exists_congr (stand (uses_first u).1 wm))
    have granted : ∀ y, Under h e y → WellMade y → (GrantedBy (Counts h) y.author y.part .write y.cited ↔ GrantedBy (Counts after) y.author y.part .write y.cited) :=
      fun y u wm => or_congr Iff.rfl (exists_congr fun r => ⟨fun ⟨c, ab, q⟩ => ⟨(near (uses_first u).1 r ab (cover (uses_first u).1 wm ab (.inr q.2))).mp c, ab, q⟩,
        fun ⟨c, ab, q⟩ => ⟨(near (uses_first u).1 r ab (cover (uses_first u).1 wm ab (.inr q.2))).mpr c, ab, q⟩⟩)
    have ends : ∀ y, Under h e y → ∀ d, Ending h y.author y.part .write d ↔ Ending after y.author y.part .write d := fun y u d => ending_but al (near (uses_first u).1)
    refine ⟨(good e (.inl rfl)).symm, fun b => ?_, fun kd names b => ?_⟩
    · refine bad_on (Under h e) (fun _ => said_rule.symm) (fun _ u _ m s => under_closed u m s) good (fun y u wm ⟨ba, no⟩ => ⟨?_, fun m =>
          no ((write_ y u wm).mpr m)⟩) b (.inl rfl)
      refine ba.imp (fun ⟨⟨d, en, nk⟩, here⟩ => ⟨⟨d, (ends y u d).mp en, nk⟩, here.imp (granted y u wm).mp fun all c hc m hm => ?_⟩) fun ⟨r, b, c, ab, alr, cv⟩ => ?_
      · obtain ⟨r, j, b, q⟩ := all c hc m hm; exact ⟨r, j, backed_mono (fun _ => ruled_old) b, q⟩
      · exact ⟨r, backed_mono (fun _ => ruled_old) b, fun x => c ((near (uses_first u).1 r ab (cover (uses_first u).1 wm ab (.inl cv))).mpr x), ab, alr, cv⟩
    · -- A permission to read or to change a part is behind no other rule.
      have bk : ∀ {r}, Backed after r → r ≠ a → Backed h r := by
        intro r b; induction b with
        | first r hr is f => exact fun ne => .first r ((ruled_more ne).mp hr) is f
        | under r x hr is g wi _ ih => exact fun ne => .under r x ((ruled_more ne).mp hr) is g wi (ih fun e => kd (e ▸ g.1.2.2))
      have acts : ∀ x, Said after x ↔ Said h x := fun _ => said_rule
      refine bad_on (Under h e) acts (fun _ u _ m s => under_closed u m ((acts _).mp s)) (fun y u => (good y u).symm) (fun y u wm ⟨ba, no⟩ => ⟨?_, fun m =>
          no ((write_ y u wm).mp m)⟩) b (.inl rfl)
      refine ba.imp (fun ⟨⟨d, en, nk⟩, here⟩ => ⟨⟨d, (ends y u d).mpr en, nk⟩, here.imp (granted y u wm).mpr fun all c hc m hm => ?_⟩) fun ⟨r, b, c, ab, alr, cv⟩ => ?_
      · obtain ⟨r, j, b, ab, nr⟩ := all c hc m hm
        cases hc
        refine ⟨r, j, bk b fun e' => ?_, ab, nr⟩
        subst e'; have hm : r.name ∈ y.permits := nr ▸ hm
        exact (names y u).elim (fun lt => absurd lt (Nat.not_lt.mpr (wm.cites _ hm))) fun no => no hm
      · have ne := cover (uses_first u).1 wm ab (.inl cv)
        exact ⟨r, bk b ne, fun x => c ((near (uses_first u).1 r ab ne).mp x), ab, alr, cv⟩
  · rw [((live_writes me steps).2 w p k new).1, acc] at a; rw [acc]
    exact nothing_back ⟨one, fun _ s => said_append.mpr (.inl s), fun r => ⟨fun s => (ruled_append.mp s).resolve_right (quiet r), fun s => ruled_append.mpr (.inl s)⟩,
      fresh.2, rules⟩ a se
  · dsimp only; rw [(((live_writes me steps).2 w p k new).2 take).2 seat past]
    generalize taken steps = h
    show { rule me h w p k true past new take with seat } = _ ∧ _
    let a : Rule := { rule me h w p k true past new take with seat }
    refine ⟨rfl, fun fresh => ?_⟩
    have q := written (h := h) (me := me) (w := w) (p := p) (k := k) (al := true) (past := past) (new := new) (l := take) (s := seat) fresh.2
    refine ⟨q.2, fun ⟨l, b, fr, lt, tb, all⟩ => ?_⟩
    have o : About a w p k := ⟨q.1 l fr fun _ => lt, rfl, rfl⟩
    obtain ⟨ca, le⟩ := q.2 l fr fun _ => lt
    have na : ∀ {r}, Ruled h r → r ≠ a := fun hr e => Nat.lt_irrefl new (by have := fresh.2 _ hr; rw [e] at this; exact this)
    have same : ∀ q, q ≠ a → q.level < seat → (Counts (.rule a :: h) q ↔ Counts h q) := below_same rfl
    refine ⟨ca, o, rfl, nofun, b, tb.imp id fun ⟨hb, g⟩ => ⟨nofun, (same b (na hb.here) (goesOn_lower g)).mpr hb, g⟩, fun d en re => ?_⟩
    have nd : d ≠ a := fun e => by have := en.2.2.1; rw [e] at this; cases this
    have hd := (same d nd re.1).mp en.1
    have m : d.name ∈ a.heard := mem_news.mpr ⟨d, hd, en.2.1.1.1, rfl⟩
    refine absurd ⟨m, ?_⟩ re.2
    refine (all d ⟨hd, en.2.1, en.2.2.1, fun c hc abc alc ov => en.2.2.2 c ((same c (na hc.here) (Nat.lt_of_le_of_lt ov.2.1 re.1)).mpr hc) abc alc ov⟩ re.1).imp (fun q => ?_) id
    exact ⟨m, Nat.le_trans le q.1, q.2.imp id fun lt => Nat.lt_of_le_of_lt le lt⟩
theorem untouched (h : List Fact) (d a : Rule) (e : Edit) (ald : d.allow = false) (kd : d.kind = .write)
    (off : ∀ y, Under h e y → About d y.author y.part .write → Stands h y.author y.part .write y.cited a ∧ (Over a d ∨ a.seat ≤ d.level)) :
    Accepted library (.rule d :: h) e ↔ Accepted library h e := by
  rw [acc, acc]
  have cn := others_count (h := h) (r := d) (by rw [kd]; nofun)
  refine (local_good (Under h e) (fun _ _ _ _ => said_rule.symm) (fun _ u _ m s => under_closed u m s) (fun y u _ => ?_)
    (fun y u _ _ => recall_near fun q ab => (cn q fun e => by have := ab.2.2; rw [e, kd] at this; cases this).symm) e (.inl rfl)).symm
  by_cases same : About d y.author y.part .write
  case neg => exact allowed_near fun q ab => (cn q fun (e : q = d) => same (e ▸ ab)).symm
  have ⟨st, past⟩ := off y u same
  refine iff_of_true (.inr ⟨a, st⟩) (.inr ⟨a, ?_⟩)
  obtain ⟨ha, ab, al, cv, b, tb, all⟩ := st
  have no : ∀ {q : Rule}, q.allow = true → q ≠ d := fun al e => by rw [e, ald] at al; cases al
  refine ⟨(cn a (no al)).mpr ha, ab, al, cv, b, tb.imp id fun ⟨c, hb, g⟩ => ⟨c, (cn b (no g.2.2.1)).mpr hb, g⟩, fun c en re => ?_⟩
  by_cases e : c = d
  · subst e; exact absurd re (past.elim (fun o re => re.2 ⟨o.1, .inl o⟩) fun le re => Nat.not_lt.mpr le re.1)
  refine all c ⟨(cn c e).mp en.1, en.2.1, en.2.2.1, fun c' hc' abc alc ov => ?_⟩ re
  by_cases e' : c' = d
  · subst e'; exact en.2.2.2 c' ((counts_same (fun r => ⟨fun m => (ruled_cases m).elim (fun e => e ▸ hc'.here) id, ruled_old⟩) c').mpr hc') abc alc ov
  · exact en.2.2.2 c' ((cn c' e').mpr hc') abc alc ov
theorem RIGHTS_12 : Ecrdt.RIGHTS_12 library := by
  intro h a d e c ag al ab reach uf k
  have cn := others_count (h := h) (r := a) (by rw [ab.2.2]; nofun)
  have still : ∀ {d}, Against h e d → Against (.rule a :: h) e d := fun ag => ⟨(ending_but al fun q _ ne => (cn q ne).symm).mp ag.1, ag.2⟩
  refine cut_off (h := .rule a :: h) ⟨c.1, .inl ⟨d, still ag⟩, fun r b hr abr alr cv tb => ?_⟩ ((acc _ e).mp k).isMay
  by_cases ra : r = a
  · subst ra
    refine ⟨d, still ag, reach b (tb.imp id fun ⟨ci, hb, g⟩ => ⟨ci, (cn b fun e => ?_).mp hb, g⟩)⟩
    exact Nat.lt_irrefl _ (ab.1.2.1 _ (List.mem_append.mpr (.inr (e ▸ g.1))))
  have hh := (cn r ra).mp hr
  by_cases ba : b = a
  · subst ba
    obtain ⟨d, ag, re⟩ := c.2.2 r r hh abr alr cv (.inl rfl)
    refine ⟨d, still ag, re.1, fun ⟨m, _⟩ => re.2 ⟨m, .inl ?_⟩⟩
    exact founder_over ag.1.1 abr.1 (tb.elim (fun e => absurd e.symm ra) fun ⟨_, _, g⟩ => uf r hh g) m
  · obtain ⟨d, ag, re⟩ := c.2.2 r b hh abr alr cv (tb.imp id fun ⟨ci, hb, g⟩ => ⟨ci, (cn b ba).mp hb, g⟩); exact ⟨d, still ag, re⟩
/-- An ending goes on keeping somebody out whatever one rule more says, by anybody else from no higher up. -/
theorem stays_out {h : List Fact} {w p k d r n} (s : StaysOut h w p k d) (le : d.level ≤ r.level) (ne : r.by_ ≠ d.by_) (nk : ∀ c, n = some c → c.act ∉ d.known) :
    ¬ Allowed (.rule r :: h) w p k n := by
  obtain ⟨nf, en, all⟩ := s
  have same : ∀ q : Rule, q.level ≤ d.level → q.by_ = d.by_ ∨ q.level < d.level → (Counts (.rule r :: h) q ↔ Counts h q) := fun q lq b =>
    above_stays q (fun e => by subst e; exact b.elim ne fun lt => Nat.not_lt.mpr le lt) (Nat.le_trans lq le)
  have over : ∀ {b}, Counts (.rule r :: h) b → About b w p k → b.allow = true → ¬ Over b d := fun cb ab al o => (all _ ((same _ o.2.1 o.2.2).mp cb) ab al).2 o
  rintro (f | ⟨a, ca, ab, al, _, b, tb, listed⟩)
  · exact nf f
  have lt : d.level < a.seat := by
    by_cases x : a.level ≤ d.level ∧ a ≠ r
    · exact (all a ((above_stays a x.2 (Nat.le_trans x.1 le)).mp ca) ab al).1
    · refine Nat.lt_of_le_of_lt ?_ (lower ab.1 al)
      by_cases e : a = r
      · exact e ▸ le
      · exact Nat.le_of_lt (Nat.lt_of_not_le fun l => x ⟨l, e⟩)
  obtain ⟨c, hc, m⟩ := listed d ⟨(same d (Nat.le_refl _) (.inl rfl)).mpr en.1, en.2.1, en.2.2.1, fun c hc abc alc ov => en.2.2.2 c ((same c ov.2.1 ov.2.2).mp hc) abc alc ov⟩
    ⟨lt, fun ⟨_, o⟩ => o.elim (over ca ab al) (tb.elim (fun e => e ▸ over ca ab al) fun ⟨_, cb, g⟩ => over cb (ab.of g.2.1) g.2.2.1)⟩
  exact nk c hc m
theorem RIGHTS_13 : Ecrdt.RIGHTS_13 library := by
  refine ⟨fun h d r le ne => ⟨fun e s nk a => stays_out s le ne (fun c hc => by cases hc; exact nk) ((acc _ e).mp a).isMay, fun w p s => ?_⟩, fun h e r high a => ?_⟩
  · rw [← Bool.not_eq_true, sealed_iff]; exact stays_out s le ne nofun
  rw [acc] at a ⊢
  exact good_on (Under h e) (fun _ => said_rule.symm) (fun _ u _ m s => under_closed u m s)
    (fun y u _ => (high y u).imp id fun ⟨⟨a, st, le⟩, _⟩ => ⟨a, (above_stands le).mpr st⟩)
    (fun y u _ re => (high y u).imp id fun ⟨_, q⟩ => have ⟨a, st, pa, le⟩ := q re; ⟨a, (above_stands le).mpr st, pa⟩) a (.inl rfl)
theorem RIGHTS_16 : Ecrdt.RIGHTS_16 library := by
  intro h r nf no
  have cn := no_right nf no
  refine ⟨fun e => by rw [acc, acc]; exact good_counts cn e, fun p w => ?_⟩
  rw [Bool.eq_iff_iff, sealed_iff, sealed_iff, allowed_eq cn]
theorem RIGHTS_17 : Ecrdt.RIGHTS_17 library := by
  intro w p q nf ne
  let a : Edit := { name := 1, author := w, part := p, permits := [1] }
  have wm : WellMade a := ⟨rfl, by simp [a, Edit.names, Edit.covers, Edit.lifts], by simp [a], by simp [a], by simp [a], by simp [a]⟩
  have only : ∀ {r}, Ruled [.rule (yes 1 w p)] r → r = yes 1 w p := fun hr => (ruled_cases hr).resolve_right fun q => by cases q.1
  refine ⟨[.rule (yes 1 w p)], a, rfl, rfl, (acc _ a).mpr (.build wm (no_covers_straight wm rfl) (.inr ⟨yes 1 w p, ?_⟩) (no_covers_back rfl)
    (by simp [a, Edit.covers, Edit.lifts]) (by simp [a])), fun k => ?_⟩
  · exact told_stands (ruled_new rfl) rfl ⟨⟨rfl, fun _ m => (by cases m), fun _ => rfl, fun _ => Nat.zero_lt_one⟩, rfl, rfl⟩ rfl
      (fun c hc => by cases hc; exact .inl (.head _)) fun d hd al => by rw [only hd] at al; cases al
  · rcases ((acc _ _).mp k).isMay with f | ⟨r, hr, ab, _⟩
    · exact nf f
    · rw [only hr.here] at ab; exact ne ab.1.1
theorem RIGHTS_20 : Ecrdt.RIGHTS_20 library := fun h p w s => ((sealed_iff h p w).mp s).imp id fun ⟨r, hr, ab, al, _⟩ => ⟨r, hr, ab, al⟩
theorem RIGHTS_24 : Ecrdt.RIGHTS_24 library := by
  intro h e r k off a
  have s : Same (unpack [{ facts := [.rule r] }, { facts := h, key := k }]) (unpack [{ facts := .rule r :: h }]) := fun f => by simp [unpack]
  exact ((after_alike s).verdict e).trans ((acc (.rule r :: h) e).mpr ((touches_only (apart_uses off)).mpr ((acc h e).mp a)))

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
  refine ⟨fun h w p nf un => ?_, fun steps me w p new t fresh => ?_⟩ <;> rw [← Bool.not_eq_true, sealed_iff]
  · rintro (f | ⟨r, hr, ab, al, _, b, tb, no⟩)
    · exact nf f
    · obtain ⟨d, en, re⟩ := un r b hr ab al tb
      obtain ⟨_, hc, _⟩ := no d en re; cases hc
  · rw [((live_writes me steps).2 w p .read new).1]; exact put_out t fresh.2
theorem no_part {h : List Fact} {w} (out : ¬ Member h w) (p) : holdsIn h w p = false := by
  rw [← Bool.not_eq_true, holdsIn_iff]; exact fun ⟨k, a⟩ => out (.inr ⟨p, k, a⟩)
theorem released_place {h : List Fact} {w f p} (e : place f = some p) (own : ∀ r, f = .rule r → ¬ Concerns h w r) : released h w f = holdsIn h w p := by
  have d := place_home e
  cases f <;> simp only [foreign, bne_eq_false_iff_eq] at d
  case said x => rw [place_said d] at e; cases e; exact Bool.and_eq_right_iff_imp.mpr fun _ => beq_iff_eq.mpr d
  case newer x => rw [place_newer d] at e; cases e; exact Bool.and_eq_right_iff_imp.mpr fun _ => beq_iff_eq.mpr d
  case rule r =>
    rw [place_rule d] at e; cases e
    show (r.doc == home && (holdsIn h w r.part || about h w r)) = _
    rw [beq_iff_eq.mpr d, show about h w r = false from Bool.eq_false_iff.mpr fun a => own r rfl (about_iff.mp a), Bool.true_and, Bool.or_false]
  all_goals cases e
/-- A fact that does not concern somebody makes no other rule concern them. -/
theorem concerns_old {h : List Fact} {f : Fact} {w} (own : ∀ r, f = .rule r → ¬ Concerns h w r) {q} (c : Concerns (f :: h) w q) : Concerns h w q := by
  induction c with
  | about r e => exact .about r e
  | decides r s e pt k hs _ ih => exact .decides r s e pt k ⟨(List.mem_cons.mp hs.1).resolve_left fun x => own s x.symm ih, hs.2⟩ ih
theorem SECRET_35 : Ecrdt.SECRET_35 library := by
  refine ⟨fun h w => ⟨fun x m => ?_, fun r m => ?_⟩, fun h f p me w pf no no' => ?_⟩ <;> try as_here at m
  · have q : ∀ {b}, (b && holdsIn h w x.part) = true → Holds_in h w x.part := fun q => (holdsIn_iff h w x.part).mp (Bool.and_eq_true_iff.mp q).2
    exact m.elim (fun m => q (mem_give.mp m).2) fun m => q (mem_give.mp m).2
  · have m : (r.doc == home && (holdsIn h w r.part || about h w r)) = true := (mem_give.mp m).2
    rw [Bool.and_eq_true, Bool.or_eq_true, beq_iff_eq, about_iff] at m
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
      rw [released_place pf fun r e c => own r e (concerns_old own c), holds_, ← Bool.not_eq_true, holdsIn_iff]; exact no
    unfold give; rw [List.filter_cons_of_neg (by rw [away]; exact Bool.false_ne_true)]
    congr 1; refine List.filter_congr fun g _ => ?_
    cases g with
    | said x => exact congrArg (x.doc == home && ·) (holds_ _)
    | newer x => exact congrArg (x.doc == home && ·) (holds_ _)
    | rule r =>
      have ab : about (f :: h) w r = about h w r := by
        rw [Bool.eq_iff_iff, about_iff, about_iff]; exact ⟨concerns_old own, concerns_mono fun _ hr => ⟨List.mem_cons_of_mem _ hr.1, hr.2⟩⟩
      show (_ && (holdsIn (f :: h) w r.part || _)) = _; rw [holds_, ab]; rfl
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
          recall_near fun r ab => counts_part (rule_ ne) r ab.1.1, (allowed_near fun r ab => counts_part (rule_ ne) r ab.1.1).mp ax⟩
      rw [Bool.eq_iff_iff, released_content, released_content]
      refine exists_congr fun x => ⟨fun ⟨sx, nx, mkd, g, l, ax, rd⟩ => ?_, fun ⟨sx, nx, mkd, g, l, ax, rd⟩ => ?_⟩
      · obtain ⟨sx', gg, ce, rc, ax'⟩ := item sx nx ax
        exact ⟨sx', nx, mkd, gg.mp g, l, ax', rd.imp (ce.trans ·) fun q => ⟨ce.trans q.1, rc.mp q.2⟩⟩
      · have ne : x.part ≠ p := fun e => no ⟨_, e ▸ ax⟩
        obtain ⟨_, gg, ce, rc, _⟩ := item ⟨List.mem_cons_of_mem _ sx.1, sx.2⟩ nx ((allowed_near fun r ab => counts_part (rule_ ne) r ab.1.1).mpr ax)
        exact ⟨⟨List.mem_cons_of_mem _ sx.1, sx.2⟩, nx, mkd, gg.mpr g, l, (allowed_near fun r ab => counts_part (rule_ ne) r ab.1.1).mpr ax,
          rd.imp (ce.symm.trans ·) fun q => ⟨ce.symm.trans q.1, rc.mpr q.2⟩⟩
    | _ => rfl
theorem told_only (h : List Fact) (w : Who) (out : ¬ Member h w) : ∀ f ∈ library.give (library.on h) w, ∃ r, f = .rule r ∧ Concerns h w r := by
  intro f m
  as_here at m
  obtain ⟨_, r⟩ := mem_give.mp m
  cases f with
  | said x => rw [show released h w (.said x) = (_ && holdsIn h w x.part) from rfl, no_part out, Bool.and_false] at r; cases r
  | newer x => rw [show released h w (.newer x) = (_ && holdsIn h w x.part) from rfl, no_part out, Bool.and_false] at r; cases r
  | rule x =>
    rw [show released h w (.rule x) = (_ && (holdsIn h w x.part || about h w x)) from rfl, no_part out, Bool.false_or, Bool.and_eq_true] at r
    exact ⟨x, rfl, about_iff.mp r.2⟩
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
def Twin (m : Name) (c d : Rule) : Prop :=
  ∃ l, d = { c with heard := l } ∧ (∀ p, c.On p ↔ ({ c with heard := l } : Rule).On p) ∧ ∀ n, n ≠ m → (n ∈ c.heard ↔ n ∈ l)
/-- Two histories that differ only in such claims, and nobody has `m`. -/
structure Twins (m : Name) (a b : List Fact) : Prop where
  there : ∀ c, Ruled a c → ∃ d, Ruled b d ∧ Twin m c d
  back : ∀ d, Ruled b d → ∃ c, Ruled a c ∧ Twin m c d
  old : ∀ c, Ruled a c → c.name ≠ m
theorem Twin.symm {m} {c d : Rule} : Twin m c d → Twin m d c := fun ⟨_, e, o, h⟩ => ⟨c.heard, by subst e; rfl, fun p => by subst e; exact (o p).symm, fun n ne => by subst e; exact (h n ne).symm⟩
theorem Twin.over {m} {c d c' d' : Rule} (x : Twin m c c') (y : Twin m d d') (ne : d.name ≠ m) : Over c d ↔ Over c' d' := by
  obtain ⟨l, rfl, _, h⟩ := x; obtain ⟨l', rfl, _, _⟩ := y; exact and_congr (h _ ne) Iff.rfl
theorem Twin.about {m} {c d : Rule} {w p k} : Twin m c d → (About c w p k ↔ About d w p k) := by rintro ⟨l, rfl, o, _⟩; exact and_congr (o p) Iff.rfl
section
variable {m : Name}
theorem Twins.swap {a b : List Fact} (t : Twins m a b) : Twins m b a :=
  ⟨fun c hc => have ⟨d, hd, q⟩ := t.back c hc; ⟨d, hd, q.symm⟩, fun c hc => have ⟨d, hd, q⟩ := t.there c hc; ⟨d, hd, q.symm⟩,
    fun c hc => by obtain ⟨d, hd, l, rfl, _⟩ := t.back c hc; exact t.old d hd⟩
/-- What holds in one holds in the other, by the same permission or its twin. -/
theorem Twins.stands_ {a b : List Fact} (t : Twins m a b) {w p k n x}
    (same : ∀ c d, c.level < x.seat → Twin m c d → Ruled a c → Ruled b d → (Counts a c ↔ Counts b d)) (st : Stands a w p k n x) :
    ∃ y, Twin m x y ∧ Stands b w p k n y := by
  obtain ⟨hx, ab, al, cv, z, tz, all⟩ := st
  obtain ⟨x', hx', q⟩ := t.there x hx.here
  have cx := (same x x' (lower ab.1 al) q hx.here hx').mp hx
  have : ∃ z', Twin m z z' ∧ Through b x' n z' := by
    rcases tz with rfl | ⟨ci, hz, g⟩
    · exact ⟨x', q, .inl rfl⟩
    · obtain ⟨z', hz', qz⟩ := t.there z hz.here
      refine ⟨z', qz, .inr ⟨?_, (same z z' (goesOn_lower g) qz hz.here hz').mp hz, ?_⟩⟩
      · obtain ⟨_, rfl, _⟩ := q; exact ci
      · have ne := t.old z hz.here
        have ab' := qz.about.mp g.2.1
        obtain ⟨_, rfl, _, h⟩ := q; obtain ⟨_, rfl, _⟩ := qz
        exact ⟨(h _ ne).mp g.1, ab', g.2.2⟩
  obtain ⟨z', qz, tz'⟩ := this
  refine ⟨x', q, cx, q.about.mp ab, by obtain ⟨_, rfl, _⟩ := q; exact al, by obtain ⟨_, rfl, _⟩ := q; exact cv, z', tz', fun d en re => ?_⟩
  obtain ⟨c, hc, qd⟩ := t.back d en.1.here
  have ne := t.old c hc
  have lv : c.level < x.seat := by obtain ⟨_, rfl, _⟩ := qd; obtain ⟨_, rfl, _⟩ := q; exact re.1
  have last : ∀ e, Counts a e → About e w p k → e.allow = false → ¬ Over e c := fun e he abe ale ov => by
    obtain ⟨e', he', qe⟩ := t.there e he.here
    exact en.2.2.2 e' ((same e e' (Nat.lt_of_le_of_lt ov.2.1 lv) qe he.here he').mp he) (qe.about.mp abe) (by obtain ⟨_, rfl, _⟩ := qe; exact ale) ((qe.over qd ne).mp ov)
  have still : Reaches c x z := ⟨lv, fun ⟨i, o⟩ => re.2 ⟨by obtain ⟨_, rfl, _⟩ := qd; obtain ⟨_, rfl, _, h⟩ := q; exact (h _ ne).mp i,
    o.imp (q.over qd ne).mp (qz.over qd ne).mp⟩⟩
  obtain ⟨y, hy, i⟩ := all c ⟨(same c d lv qd hc en.1.here).mpr en.1, qd.about.mpr en.2.1, by obtain ⟨_, rfl, _⟩ := qd; exact en.2.2.1, last⟩ still
  exact ⟨y, hy, by obtain ⟨_, rfl, _⟩ := qd; exact i⟩
theorem Twins.counts {a b : List Fact} (t : Twins m a b) {c d} (q : Twin m c d) (hc : Ruled a c) (hd : Ruled b d) : Counts a c ↔ Counts b d := by
  have half : ∀ l {a b : List Fact}, Twins m a b → ∀ c d, c.level < l → Twin m c d → Ruled a c → Ruled b d → Counts a c → Counts b d := by
    intro l; induction l with
    | zero => exact fun _ _ _ lt => absurd lt (Nat.not_lt_zero _)
    | succ l ih =>
      intro a b t c d lt q hc hd cc
      rw [_root_.Ecrdt.counts_iff] at cc ⊢
      have o : d.On d.part := by obtain ⟨_, rfl, o, _⟩ := q; exact (o _).mp cc.1.2
      refine ⟨⟨hd, o⟩, cc.2.imp (fun f => by obtain ⟨_, rfl, _⟩ := q; exact f) fun ⟨x, st, wi⟩ => ?_⟩
      have low : ∀ {s : Rule}, s.level < x.seat → s.level < l := fun ls => by have := wi.1; omega
      obtain ⟨y, qx, st⟩ := t.stands_ (fun c d ls q hc hd => ⟨ih t c d (low ls) q hc hd, ih t.swap d c (by obtain ⟨_, rfl, _⟩ := q; exact low ls) q.symm hd hc⟩) st
      obtain ⟨_, rfl, _⟩ := q; obtain ⟨_, rfl, _⟩ := qx; exact ⟨_, st, wi⟩
  exact ⟨half _ t c d (Nat.lt_succ_self _) q hc hd, half _ t.swap d c (Nat.lt_succ_self _) q.symm hd hc⟩
theorem Twins.stands {a b : List Fact} (t : Twins m a b) {w p k n x} (st : Stands a w p k n x) : ∃ y, Stands b w p k n y ∧ y.past = x.past := by
  obtain ⟨y, q, st⟩ := t.stands_ (fun _ _ _ q hc hd => t.counts q hc hd) st
  exact ⟨y, st, by obtain ⟨_, rfl, _⟩ := q; rfl⟩
theorem Twins.allowed {a b : List Fact} (t : Twins m a b) {w p k n} (q : Allowed a w p k n) : Allowed b w p k n := q.imp id fun ⟨_, st⟩ => have ⟨s, st, _⟩ := t.stands st; ⟨s, st⟩
theorem Twins.recall {a b : List Fact} (t : Twins m a b) {w p n} (q : MayRecall a w p n) : MayRecall b w p n :=
  q.imp id fun ⟨_, st, pa⟩ => have ⟨s, st, e⟩ := t.stands st; ⟨s, st, e.trans pa⟩
theorem Twins.granted {a b : List Fact} (t : Twins m a b) {w p k n} (q : GrantedBy (Counts a) w p k n) : GrantedBy (Counts b) w p k n := q.imp id fun ⟨r, hr, ab, al, cv⟩ => by
  obtain ⟨s, hs, q⟩ := t.there r hr.here
  have c := (t.counts q hr.here hs).mp hr; have ab := q.about.mp ab
  obtain ⟨_, rfl, _⟩ := q; exact ⟨_, c, ab, al, cv⟩
theorem Twins.backed {a b : List Fact} (t : Twins m a b) {c} (x : Backed a c) : ∀ d, Twin m c d → Ruled b d → Backed b d := by
  induction x with
  | first r _ is f => intro d q hd; obtain ⟨_, rfl, o, _⟩ := q; exact .first _ hd ((o _).mp is) f
  | under r x _ is g wi rest ih =>
    intro d q hd
    obtain ⟨y, hy, qx⟩ := t.there x rest.here
    have by_ := ih y qx hy; have ab := qx.about.mp g.1
    obtain ⟨_, rfl, o, _⟩ := q; obtain ⟨_, rfl, _⟩ := qx
    exact .under _ _ hd ((o _).mp is) ⟨ab, g.2⟩ wi by_
theorem Twins.barred {a b : List Fact} (t : Twins m a b) {w p k n} (q : Barred a w p k n) : Barred b w p k n := by
  rcases q with ⟨⟨d, en, nk⟩, here⟩ | ⟨r, x, no, ab, al, cv⟩
  · obtain ⟨c, hc, q⟩ := t.there d en.1.here
    refine .inl ⟨⟨c, ⟨(t.counts q en.1.here hc).mp en.1, q.about.mp en.2.1, by obtain ⟨_, rfl, _⟩ := q; exact en.2.2.1, fun e he abe ale ov => ?_⟩,
      by obtain ⟨_, rfl, _⟩ := q; exact nk⟩, here.imp t.granted fun all x hx i hi => ?_⟩
    · obtain ⟨e', he', qe⟩ := t.back e he.here
      exact en.2.2.2 e' ((t.counts qe he' he.here).mpr he) (qe.about.mpr abe) (by obtain ⟨_, rfl, _⟩ := qe; exact ale) ((qe.over q (t.old d en.1.here)).mpr ov)
    · obtain ⟨r, k, br, ab, nr⟩ := all x hx i hi
      obtain ⟨s, hs, q⟩ := t.there r br.here
      exact ⟨s, k, t.backed br s q hs, q.about.mp ab, by obtain ⟨_, rfl, _⟩ := q; exact nr⟩
  · obtain ⟨s, hs, q⟩ := t.there r x.here
    exact .inr ⟨s, t.backed x s q hs, fun c => no ((t.counts q x.here hs).mpr c), q.about.mp ab, by obtain ⟨_, rfl, _⟩ := q; exact al, by obtain ⟨_, rfl, _⟩ := q; exact cv⟩
theorem Twins.verdict {a b : List Fact} (t : Twins m a b) (acts : ∀ x, Said a x ↔ Said b x) (e : Edit) : verdict a e = verdict b e :=
  judge_by acts (fun _ _ _ _ => ⟨t.granted, t.swap.granted⟩) (fun _ _ _ _ => ⟨t.allowed, t.swap.allowed⟩) (fun _ _ _ => ⟨t.recall, t.swap.recall⟩)
    (fun _ _ _ _ => ⟨t.barred, t.swap.barred⟩) _ _
/-- And so is what somebody had heard of, going by their list. -/
theorem Twins.keeps {a b : List Fact} (t : Twins m a b) {y : Edit} {c d} (q : Twin m c d) (hc : Ruled a c) (hd : Ruled b d) :
    Ruled (heardBy y a) c ↔ Ruled (heardBy y b) d := by
  have some : ∀ {a b : List Fact}, Twins m a b → ∀ {c d : Rule}, Twin m c d → Ruled a c → Ruled b d → ∀ s, Ruled (.rule c :: named y a) s →
      ∃ s', Ruled (.rule d :: named y b) s' ∧ Twin m s s' := by
    intro a b t c d q hc hd s hs
    rcases ruled_cases hs with rfl | hs
    · exact ⟨d, ruled_new hd.2, q⟩
    have ⟨hs, n, pt⟩ := ruled_named.mp hs
    obtain ⟨s', hs', qs⟩ := t.there s hs
    exact ⟨s', ruled_old (ruled_named.mpr ⟨hs', by obtain ⟨_, rfl, _⟩ := qs; exact n, by obtain ⟨_, rfl, _⟩ := qs; exact pt⟩), qs⟩
  have t' : Twins m (.rule c :: named y a) (.rule d :: named y b) := ⟨some t q hc hd, fun s hs => have ⟨s', x, qs⟩ := some t.swap q.symm hd hc s hs; ⟨s', x, qs.symm⟩,
    fun s hs => (ruled_cases hs).elim (fun e => e ▸ t.old c hc) fun hs => t.old s (ruled_named.mp hs).1⟩
  have same := t'.counts q (ruled_new hc.2) (ruled_new hd.2)
  rw [ruled_by, ruled_by]
  refine and_congr (iff_of_true hc hd) ?_
  rw [same]; obtain ⟨_, rfl, _⟩ := q; exact Iff.rfl
theorem Twins.heard {a b : List Fact} (t : Twins m a b) (y : Edit) : Twins m (heardBy y a) (heardBy y b) where
  there c hc := have h := (ruled_by.mp hc).1; have ⟨d, hd, q⟩ := t.there c h; ⟨d, (t.keeps q h hd).mp hc, q⟩
  back d hd := have h := (ruled_by.mp hd).1; have ⟨c, hc, q⟩ := t.back d h; ⟨c, (t.keeps q hc h).mpr hd, q⟩
  old c hc := t.old c (ruled_by.mp hc).1
theorem Twins.hole {a b : List Fact} (t : Twins m a b) {y : Edit} (q : NoHole a y) : NoHole b y := fun r s c hs o i => by
  obtain ⟨r', hr, qr⟩ := (t.heard y).back r c.here; obtain ⟨s', hs', qs⟩ := t.back s hs
  have ne := t.old s' hs'
  refine (t.keeps qs hs' hs).mp (q r' s' (((t.heard y).counts qr hr c.here).mpr c) hs' ?_ ?_)
  · obtain ⟨_, rfl, o', _⟩ := qs; exact (o' _).mpr o
  · obtain ⟨_, rfl, _⟩ := qs; obtain ⟨_, rfl, _, h⟩ := qr; exact (h _ ne).mpr i
theorem Twins.cell {a b : List Fact} (t : Twins m a b) (acts : ∀ x, Said a x ↔ Said b x) (n : Name) : cell a n = cell b n := by
  have good : ∀ x, Good a x ↔ Good b x := fun x => by rw [← accepted_iff, ← accepted_iff, t.verdict acts]
  refine cell_by acts (fun x _ => good x) (fun x _ => by rw [← refused_iff, ← refused_iff, t.verdict acts]) (fun x _ n => exists_congr fun y =>
    and_congr (acts y) (and_congr (good y) (or_congr Iff.rfl (and_congr Iff.rfl (and_congr Iff.rfl (and_congr ⟨t.hole, t.swap.hole⟩ (and_congr ?_ ?_))))))) n
  · rw [← refused_iff, ← refused_iff, (t.heard y).verdict fun _ => by rw [said_by, said_by, acts]]
  · exact ⟨(t.heard y).allowed, (t.heard y).swap.allowed⟩
end
/-- A rule that claims to have heard of one that nobody has. -/
theorem made_up {h : List Fact} {r : Rule} {m : Name} (lt : m < r.name) (none_ : ∀ d, Ruled h d → d.name ≠ m) :
    Twins m (.rule { r with heard := m :: r.heard } :: h) (.rule r :: h) := by
  let r' : Rule := { r with heard := m :: r.heard }
  have on_ : ∀ p, r'.On p ↔ r.On p := fun p => and_congr Iff.rfl (and_congr_left fun _ => ⟨fun q n hn => q n ((List.mem_append.mp hn).elim
    (fun x => List.mem_append.mpr (.inl x)) fun x => List.mem_append.mpr (.inr (.tail _ x))), fun q n hn => (List.mem_append.mp hn).elim
      (fun x => q n (List.mem_append.mpr (.inl x))) fun x => (List.mem_cons.mp x).elim (fun e => e ▸ lt) fun x => q n (List.mem_append.mpr (.inr x))⟩)
  have self : ∀ c, Twin m c c := fun c => ⟨c.heard, rfl, fun _ => Iff.rfl, fun _ _ => Iff.rfl⟩
  have twin : Twin m r' r := ⟨r.heard, rfl, on_, fun n ne => List.mem_cons.trans (or_iff_right ne)⟩
  exact ⟨fun c hc => (ruled_cases hc).elim (fun e => ⟨r, ruled_new (by have := hc.2; rw [e] at this; exact this), e ▸ twin⟩) fun hc => ⟨c, ruled_old hc, self c⟩,
    fun c hc => (ruled_cases hc).elim (fun e => ⟨r', ruled_new (by have := hc.2; rw [e] at this; exact this), e ▸ twin⟩) fun hc => ⟨c, ruled_old hc, self c⟩,
    fun c hc => (ruled_cases hc).elim (fun e => by rw [e]; exact Nat.ne_of_gt lt) (none_ c)⟩
theorem RIGHTS_38 : Ecrdt.RIGHTS_38 library := by
  refine ⟨?_, fun h e l low => ?_, fun h r m lt none_ => ?_⟩
  · intro steps me new h s all
    have ok_ : ∀ p, all p (news h p) := fun p => ⟨inOrder_nodup _, fun _ => mem_news⟩
    have w := live_writes me steps
    refine ⟨fun n e m => ?_, fun w' p k seat past list r m => ?_⟩ <;> simp only [List.mem_cons, List.not_mem_nil, or_false] at m
    · obtain ⟨a, b, c, d⟩ := w.1 n new
      rcases m with rfl | rfl | rfl | rfl
      · rw [a]; exact ok_ _
      · rw [b]; exact ok_ _
      · rw [c]; exact ok_ _
      · rw [d]; exact ok_ _
    · obtain ⟨a, b⟩ := w.2 w' p k new
      rcases m with rfl | rfl | rfl
      · rw [a]; exact ok_ _
      · rw [(b list).1]; exact ok_ _
      · rw [(b list).2 seat past]; exact ok_ _
  · -- The list is asked for one thing only, that nothing on it is newer than the act.
    as_here
    have wm : wellMade { e with heard := l } = wellMade { e with heard := [] } := by
      have a : l.all (fun x => decide (x ≤ e.name)) = true := List.all_eq_true.mpr fun n hn => decide_eq_true (low n hn)
      show (_ && _ && l.all (fun x => decide (x ≤ e.name)) && _ && _) = (_ && _ && true && _ && _); rw [a]; rfl
    unfold verdict; rw [judge, judge]; dsimp only; rw [wm]; rfl
  · intro s t
    have q := made_up lt none_
    exact ⟨fun e => (on_verdict ..).trans ((q.verdict (fun _ => said_rule.trans said_rule.symm) e).trans (on_verdict ..).symm),
      fun n => (on_cell ..).trans ((q.cell (fun _ => said_rule.trans said_rule.symm) n).trans (on_cell ..).symm)⟩
/-- The permission that is cited, if any, holds now, and one that puts its holder as high as any is, if any holds. -/
theorem cited (h : List Fact) (w p k also) : (∀ m ∈ (current h w p k also).toList, ∃ r, Stands h w p k none r ∧ also r = true ∧ r.name = m) ∧
    (∀ r, Stands h w p k none r → also r = true → ∃ s, Stands h w p k none s ∧ also s = true ∧ s.name ∈ (current h w p k also).toList ∧ s.seat ≤ r.seat) ∧
    (current h w p k also).toList.length ≤ 1 := by
  have q := current_spec h w p k also
  unfold current
  cases e : currentRule h w p k also with
  | none => exact ⟨fun _ m => (by cases m), fun r st al => (by rw [q.2 e r st] at al; cases al), Nat.zero_le _⟩
  | some a =>
    have ⟨st, al, best⟩ := q.1 a e
    exact ⟨fun m hm => ⟨a, st, al, (List.mem_singleton.mp hm).symm⟩, fun r sr ar => ⟨a, st, al, .head _, (best r sr ar).elim Nat.le_of_lt fun q => Nat.le_of_eq q.1⟩,
        Nat.le_refl _⟩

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
  refine .build ⟨doc, fun k hk => ?_, cite, hears, fun _ q => (by rw [un] at q; cases q), er⟩ (fun x sx => ⟨fun q => ?_, fun q => by rw [un] at q; cases q⟩)
    ((allowed_near fun r _ => counts_act r).mpr may) (fun ⟨x, sx, m, no⟩ => (recall_near fun r _ => counts_act r).mpr (back ?_)) (fun k hk => ?_) (fun k hk => ?_)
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
    (∀ x, Said h x → x.name = n → e.part = x.part) ∧ e.permits.length ≤ 1 ∧ (∀ m ∈ e.permits, ∃ r k, Counts h r ∧ About r me e.part k ∧ r.allow = true ∧ r.name = m) ∧
    (∀ r, Stands h me e.part .write none r → ∃ r', Stands h me e.part .write none r' ∧ r'.name ∈ e.permits ∧ r'.seat ≤ r.seat) ∧
    ∀ k l, (∀ m ∈ e.permits, m ∈ l) → Allowed h me e.part .write none → Allowed h me e.part .write (some ⟨k, l⟩) := by
  intro e
  obtain ⟨a, b, c⟩ := cited h me e.part .write fun _ => true
  exact ⟨fun x sx nx => (congrArg (partOf h) nx.symm).trans (partOf_eq one sx), c, fun m hm => have ⟨r, st, _, nr⟩ := a m hm; ⟨r, _, st.1, st.2.1, st.2.2.1, nr⟩,
    fun r st => have ⟨s, st, _, m, le⟩ := b r st rfl; ⟨s, st, m, le⟩,
    fun k l sub q => q.imp id fun ⟨r, st⟩ => have ⟨s, st, _, m, _⟩ := b r st rfl; ⟨s, stands_cited st fun c hc => by cases hc; exact sub _ m⟩⟩
/-- Nothing that was there before an act mentions it. -/
theorem old_unmentioned {h : List Fact} {e : Edit} (one : OneName h) (fresh : ∀ x, Said h x → x.name < e.name) {y : Edit} (sy : Said h y) (g : Good h y) :
    ¬ Mentions h y e.name := fun ⟨z, u, m⟩ =>
  absurd (Nat.lt_trans ((under_good one g u).wellMade.backwards _ m) (fresh z (u.elim (fun q => q ▸ sy) (·.2)))) (Nat.lt_irrefl _)
theorem older {h : List Fact} {new : Name} {w p} {l : List Name} (fresh : Fresh h new)
    (q : ∀ m ∈ l, ∃ r k, Counts h r ∧ About r w p k ∧ r.allow = true ∧ r.name = m) : ∀ m ∈ l, m ≤ new := fun m hm => by
  obtain ⟨r, _, hr, _, _, e⟩ := q m hm; exact e ▸ Nat.le_of_lt (fresh.2 r hr.here)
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
  obtain ⟨r1, r2, r3⟩ := cited h me a.part .read (·.past)
  have more : ∀ m ∈ (current h me a.part .read (·.past)).toList, ∃ r k, Counts h r ∧ About r me a.part k ∧ r.allow = true ∧ r.name = m := fun m hm =>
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
      ⟨⟨rfl, part, fun _ => none_, few', cites, holding⟩, fun f => ?_⟩, ⟨rfl, part, fun _ => none_, ?_, fun m hm => ?_, fun r q => ?_⟩,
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
  · exact (holding r q).imp fun r q => ⟨q.1, List.mem_append.mpr (.inl q.2.1), q.2.2⟩
  · obtain ⟨y, sy, hy, rfl⟩ := (listed q).mp hq
    obtain ⟨a, g, l⟩ := hides_iff.mp hy
    exact ⟨rfl, y, sy, rfl, a, (acc h y).mpr g, fun r => l (lifted_iff.mp r)⟩
  · as_here; rw [acc]
    let e := bringBack me h n new
    have back : MayReverse h e := fun some => (b some).imp id fun ⟨r, st, pa⟩ => by
      obtain ⟨t, st, pa, mt, _⟩ := r2 r st pa
      exact ⟨t, stands_cited st fun c hc => by cases hc; exact List.mem_append.mpr (.inr mt), pa⟩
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
        refine ⟨z, said_cons.mpr (.inr sz), good_after_act one' gz, q.imp id fun ⟨a, b, hole, bad, r⟩ => ⟨a, b, (heard_alike fun _ _ => ruled_said).2.mpr hole, ?_, ?_⟩⟩
        · exact (act_elsewhere (h := heardBy z h) (x := e) (mentions_by (old_unmentioned one old sy gy))).2.mp bad
        · exact (allowed_near fun r _ => counts_act r).mpr r
      · exact ⟨e, said_cons.mpr (.inl ⟨rfl, rfl⟩), ge, .inl ((listed _).mpr ⟨y, sy, hides_iff.mpr ⟨hy, gy, l⟩, rfl⟩)⟩
theorem under_need {h : List Fact} {y x v : Edit} (need : x.name ∈ y.needs) (said : Said h x) (u : Under h x v) : Under h y v :=
  .inr (u.elim (fun q => ⟨.here _ _ (q ▸ need), q ▸ said⟩) fun ⟨r, s⟩ => ⟨.there _ _ _ need said r, s⟩)
/-- Whatever was refused still is in a history with the same acts as a later one, the same rules about that part counting as before, and none of them gone. -/
theorem still_bad {h k l : List Fact} {p : Part} (one : OneName k) (more : ∀ x, Said h x → Said k x) (acts : ∀ x, Said l x ↔ Said k x)
    (cn : ∀ r : Rule, r.part = p → (Counts h r ↔ Counts l r)) (bk : ∀ r : Rule, r.part = p → Backed h r → Backed l r) {y : Edit} (b : Bad h y) :
    Good k y → (∀ z, Under h y z → z.part = p) → Bad l y := by
  induction b with
  | unmade y f => exact fun g _ => absurd g.wellMade f
  | crosses y f => exact fun g _ => absurd (fun x sx => g.isStraight x (more x sx)) f
  | denied y o =>
    intro g near
    have here : ∀ {r : Rule} {j}, About r y.author y.part j → r.part = p := fun ab => ab.1.1.trans (near y (.inl rfl))
    refine .denied y ⟨o.1.imp (fun ⟨⟨d, en, nk⟩, q⟩ => ⟨⟨d, (ending_near (fun r ab => cn r (here ab)) d).mp en, nk⟩,
      q.imp (granted_near fun r ab => cn r (here ab)).mp fun all c hc m hm => ?_⟩) fun ⟨r, b, c, ab, q⟩ => ?_, fun m => o.2 ((allowed_near fun r ab => cn r (here ab)).mpr m)⟩
    · obtain ⟨r, j, b, ab, nr⟩ := all c hc m hm; exact ⟨r, j, bk r (here ab) b, ab, nr⟩
    · exact ⟨r, bk r (here ab) b, fun x => c ((cn r (here ab)).mpr x), ab, q⟩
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
    have named : ∀ {k also}, ∀ m ∈ (current h me (partOf h n) k also).toList, InForce h (partOf h n) m := fun {k also} m hm =>
      have ⟨r, st, _, nr⟩ := (cited h me (partOf h n) k also).1 m hm; ⟨r, st.1, st.2.1.1.1, nr⟩
    have ⟨au, at_, de, pe⟩ : e.author = me ∧ (n ∈ e.needs ∨ n ∈ e.returns) ∧ e.heard = news h e.part ∧ ∀ m ∈ e.permits, InForce h e.part m := by
      rcases is with rfl | ⟨rfl, c⟩
      · exact ⟨rfl, .inl (.head _), rfl, named⟩
      · as_here at c
        obtain ⟨x, sx, q⟩ := hidden_iff.mp (cell_hidden.mp c).2.2
        exact ⟨rfl, .inr (List.mem_map.mpr ⟨(x.name, n), List.mem_map.mpr ⟨x.name, mem_inOrder.mpr (names_of.mpr ⟨x, ⟨mem_acts.mpr sx,
          hides_iff.mpr ⟨q.2.1, q.1, q.2.2⟩⟩, rfl⟩), rfl⟩, rfl⟩), rfl,
          fun m hm => (List.mem_append.mp hm).elim (named m) (named m)⟩
    have listed : ∀ m, m ∈ e.told ↔ InForce h e.part m := fun m => List.mem_append.trans (by rw [de, mem_news]; exact ⟨(·.elim (pe m) id), .inr⟩)
    -- In what it names there are just the rules that counted then, and what else had been here is not lost.
    have cn : ∀ r : Rule, r.part = e.part → (Counts (Ecrdt.named e k) r ↔ Counts h r) := fun r pr => by
      have known : ∀ r : Rule, r.part = e.part → (Ruled (Ecrdt.named e k) r ↔ Ruled h r ∧ InForce h e.part r.name) := fun r pr => by
        rw [ruled_named, listed]
        exact ⟨fun ⟨hr, ⟨s, c, ps, ns⟩, _⟩ => ⟨rules_ s r (grow s c.here) hr ns ▸ c.here, s, c, ps, ns⟩, fun ⟨hr, i⟩ => ⟨grow r hr, i, pr⟩⟩
      have := between (h := onlyPart h e.part) (g := Ecrdt.named e k) (fun r m => have q := ruled_named.mp m; ruled_part.mpr ⟨((known r q.2.2).mp m).1, q.2.2⟩)
        (fun r c => have q := ruled_part.mp c.here; (known r q.2).mpr ⟨q.1, r, (counts_part (fun s ps => ⟨fun m => (ruled_part.mp m).1, fun m => ruled_part.mpr ⟨m,
            ps⟩⟩) r q.2).mp c, q.2, rfl⟩) r
      exact this.trans (counts_part (fun s ps => ⟨fun m => (ruled_part.mp m).1, fun m => ruled_part.mpr ⟨m, ps⟩⟩) r pr)
    have same : ∀ r : Rule, r.part = e.part → (Counts h r ↔ Counts (heardBy e k) r) := fun r pr => ((counts_heard r).trans (cn r pr)).symm
    have here : ∀ r : Rule, r.part = e.part → Ruled h r → Ruled (heardBy e k) r := by
      intro r pr hr
      refine ruled_by.mpr ⟨grow r hr, pr, Classical.or_iff_not_imp_left.mpr fun no c => no ((listed _).mpr ⟨r, ?_, pr, rfl⟩)⟩
      rw [_root_.Ecrdt.counts_iff] at c ⊢
      refine ⟨⟨hr, c.1.2⟩, c.2.imp id fun ⟨a, st, wi⟩ => ⟨a, stands_near (fun q lt ab => ?_) st, wi⟩⟩
      have lt := Nat.lt_of_lt_of_le lt wi.1
      exact (above_stays q (fun e => by subst e; exact Nat.lt_irrefl _ lt) (Nat.le_of_lt lt)).trans (cn q (ab.1.1.trans pr))
    refine ⟨e, said_append.mpr (.inl (said_cons.mpr (.inl ⟨rfl, ((acc k e).mp ae).wellMade.here⟩))), (acc k e).mp ae, .inr ⟨at_, (near y (.inl rfl)).symm,
      fun r s c hs o i => ?_, still_bad ok_ more (fun _ => said_by) same (fun r pr b => ?_) ((ref h y).mp ry) gy near, (allowed_near fun r ab =>
          same r ab.1.1).mp (au.symm ▸ reads)⟩⟩
    · have pr := (ruled_by.mp c.here).2.1
      obtain ⟨s', hs', _, ns⟩ := whole r ((same r pr).mpr c) pr _ i ⟨s, hs, o, rfl⟩
      exact here s o.1 (rules_ s' s (grow s' hs') hs ns ▸ hs')
    · induction b with
      | first r hr is f => exact .first r (here r pr hr) is f
      | under r a hr is g wi _ ih => exact .under r a (here r pr hr) is g wi (ih (g.1.1.1.trans pr))
  · rw [acc]; rintro rfl one fresh ⟨x, sx, nx, gx⟩ may
    obtain ⟨_, _, cites, _, mays⟩ := act_plain (me := me) (n := n) (new := new) one
    exact fresh_good (e := write me h n new) one fresh rfl rfl (fun q => absurd rfl q) (older fresh cites) (heard_older fresh) (mays new _ (fun _ => id) may)
      (no_covers_back rfl) (fun _ q => by cases q) fun k hk => ⟨x, sx, nx.trans (List.mem_singleton.mp hk).symm, gx⟩
theorem COST_23 : Ecrdt.COST_23 library := by
  intro steps me more n new h s s' alike strange one bad quiet known
  have w := live_writes me steps
  have w' : SameWriting library me s' (h ++ more) := same_writing
    (fun x => (said_append (a := now me [] steps) (b := ours more)).trans ((or_congr live_said said_ours).trans said_append.symm))
    (fun r => (ruled_append (a := now me [] steps) (b := ours more)).trans ((or_congr live_ruled ruled_ours).trans ruled_append.symm)) me
  have cn := counts_quiet quiet
  have pt : partOf (h ++ more) n = partOf h n := by
    obtain ⟨x, sx, rfl⟩ := known
    rw [partOf_eq one (said_append.mpr (.inl sx)), partOf_eq (one.fewer fun f q => List.mem_append.mpr (.inl q)) sx]
  have same : act me (h ++ more) n new = act me h n new := act_writes cn pt me new
  have eq : ∀ {a b}, a = b → alike a b := fun e => congrArg (fun a : Edit => { a with after := none }) e
  obtain ⟨a1, a2, a3, a4⟩ := w.1 n new; obtain ⟨b1, b2, b3, b4⟩ := w'.1 n new
  refine ⟨⟨?_, eq ?_, eq ?_⟩, fun free never => eq ?_, fun w1 p k others => ?_⟩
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
      · have q := (both x).mp ⟨sx, g⟩; exact ⟨q.1, hx, q.2, fun r => l ((raised_uncounted one bad' (fun r g hr s => never r hr g s) free q.1 q.2 n).mpr r)⟩
      · have q := (both x).mpr ⟨sx, g⟩; exact ⟨q.1, hx, q.2, fun r => l ((raised_uncounted one bad' (fun r g hr s => never r hr g s) free sx g n).mp r)⟩
    unfold bringBack; dsimp only; rw [same, this, current_name cn]
  · rw [((w'.2 w1 p k new).1 : library.dismiss me s' w1 p k new = _), ((w.2 w1 p k new).1 : library.dismiss me s w1 p k new = _)]
    show { rule me (h ++ more) w1 p k false false new (honoured (h ++ more) w1 p k) with known := honoured h w1 p k } = rule me h w1 p k false false new (honoured h w1 p k) ∧
      (∀ n ∈ honoured (h ++ more) w1 p k, n ∈ honoured h w1 p k) ∧ (_ → rule me (h ++ more) w1 p k false false new (honoured (h ++ more) w1 p k) = _)
    have acts : ∀ x, x.author = w1 → (Said (h ++ more) x ↔ Said h x) := fun x ax => ⟨fun sx => (said_append.mp sx).resolve_right fun sx => others x sx ax, fun sx =>
        said_append.mpr (.inl sx)⟩
    have en : ∀ c, Ending (h ++ more) w1 p k c ↔ Ending h w1 p k c := ending_near fun r _ => cn r
    refine ⟨(rule_same_ cn ..), fun n m => ?_, fun q => ?_⟩
    · rw [mem_honoured] at m ⊢; unfold Due at m ⊢; simp only [en, cn] at m
      refine m.imp (fun ⟨kd, x, sx, nx, ax, px, no⟩ => ⟨kd, x, (acts x ax).mp sx, nx, ax, px, fun o => no ?_⟩) id
      -- What was shut out without the new rules still is.
      have ba : ∀ {w p j n}, Barred h w p j n → Barred (h ++ more) w p j n := fun b => b.imp
        (fun ⟨⟨d, en, nk⟩, q⟩ => ⟨⟨d, (ending_near (fun r _ => cn r) d).mpr en, nk⟩, q.imp (granted_near fun r _ => cn r).mpr fun all c hc m hm =>
          have ⟨r, j, b, q⟩ := all c hc m hm; ⟨r, j, backed_mono (fun _ hr => ruled_append.mpr (.inl hr)) b, q⟩⟩)
        fun ⟨r, b, c, q⟩ => ⟨r, backed_mono (fun _ hr => ruled_append.mpr (.inl hr)) b, fun x => c ((cn r).mp x), q⟩
      have al : ∀ {w p j n}, Allowed (h ++ more) w p j n ↔ Allowed h w p j n := allowed_near fun r _ => cn r
      cases k with
      | read => exact ⟨ba o.1, fun a => o.2 ((recall_near fun r _ => cn r).mp a)⟩
      | write => exact ⟨ba o.1, fun a => o.2 (al.mp a)⟩
      | manage => exact absurd rfl kd
    · rw [rule_same_ cn]; congr 1
      refine honoured_by fun n => ?_
      rcases q with rfl | never
      · unfold Due; simp only [en, cn, ne_eq, not_true_eq_false, false_and, false_or]; exact Iff.rfl
      · exact due_same acts cn (backed_quiet fun r hr b => have ⟨g, s, c⟩ := backed_counts b; never r hr g s c)
theorem RIGHTS_33 : Ecrdt.RIGHTS_33 library := by
  intro steps me w p k new keep; dsimp only
  rw [(((live_writes me steps).2 w p k new).2 keep).1]
  generalize taken steps = h
  show rule me h w p k false false new keep = _ ∧ _
  let d := rule me h w p k false false new keep
  refine ⟨rfl, fun fresh => ?_⟩
  have q := written (h := h) (me := me) (w := w) (p := p) (k := k) (al := false) (past := false) (new := new) (l := keep) (s := 1) fresh.2
  refine ⟨q.2, fun t => ?_⟩
  have ⟨nf, m, fr, _⟩ := t
  have ab : About d w p k := ⟨q.1 m fr nofun, rfl, rfl⟩
  have cd : Counts (.rule d :: h) d := (q.2 m fr nofun).1
  have low := reaches_all (d := d) t fun m fr => (q.2 m fr nofun).2
  refine ⟨fun kd e au pa nk => ?_, fun kd r by_ pr nk c => ?_⟩
  · subst kd
    have cut : CutOff (.rule d :: h) e := new_cut cd (by rw [au, pa]; exact ab) rfl fresh.2 nk (au ▸ nf) fun r hr abr al => low r hr (by rw [au, pa] at abr; exact abr) al rfl
    refine ⟨fun a => cut_off cut ((acc _ e).mp a).isMay, fun g => (ref _ e).mpr ?_⟩
    have cn := others_count (h := h) (r := d) nofun
    have no : ∀ {r : Rule}, r.allow = true → r ≠ d := fun al e => by rw [e] at al; cases al
    have up : ∀ {r}, Backed h r → Backed (.rule d :: h) r := backed_mono fun _ => ruled_old
    refine cut_bad cut ?_
    rw [au, pa]
    refine g.imp (Or.imp (Or.imp id fun ⟨r, c, ab, al, cv⟩ => ⟨r, (cn r (no al)).mpr c, ab, al, cv⟩) fun ⟨r, b, c, ab, al, cv⟩ => ⟨r, up b, fun x =>
        c ((cn r (no al)).mp x), ab, al, cv⟩)
      fun all m hm => have ⟨r, k, b, q⟩ := all m hm; ⟨r, k, up b, q⟩
  · subst kd
    obtain ⟨a, st, _⟩ := (_root_.Ecrdt.counts_iff.mp c).2.resolve_left (by rw [by_]; exact nf)
    have aba := st.2.1; rw [by_, pr] at aba
    obtain ⟨_, _, _, _, b, _, all⟩ := st
    obtain ⟨y, hy, i⟩ := all d (new_ending cd (by rw [by_, pr]; exact ab) rfl fresh.2) (new_reaches rfl fresh.2 (by assumption : Counts _ a).here aba.1
        (by assumption) (low a (by assumption) aba (by assumption) rfl))
    cases hy; exact nk i
theorem RIGHTS_32 : Ecrdt.RIGHTS_32 library := fun steps you me r hr c => mem_give (h := now you [] steps).mpr
  ⟨(live_ruled.mpr hr).1, by
    show (r.doc == home && (holdsIn _ me r.part || about _ me r)) = true
    rw [about_iff.mpr (concerns_mono (fun _ => live_ruled.mpr) c), beq_iff_eq.mpr hr.2]; simp⟩

/-! ### Joining and returning -/

/-- Whoever holds a right in a part is given all its acts and rules, and nothing that is not there. -/
theorem give_part {h : List Fact} {w p k} (a : Allowed h w p k none) : (∀ x, x.part = p → (Said h x ↔ Said (library.give h w) x)) ∧
    (∀ x, Said (library.give h w) x → Said h x) ∧ ∀ r, r.part = p → (Ruled h r ↔ Ruled (library.give h w) r) := by
  have yes : holdsIn h w p = true := (holdsIn_iff h w p).mpr ⟨k, a⟩
  refine ⟨fun x px => and_congr_left fun d => ?_, fun x s => ⟨(mem_give.mp s.1).1, s.2⟩, fun r pr => and_congr_left fun d => ?_⟩ <;>
    rw [mem_give] <;> refine ⟨fun q => ⟨q, ?_⟩, And.left⟩
  · show (x.doc == home && holdsIn h w x.part) = true; rw [px, yes, beq_iff_eq.mpr d]; rfl
  · show (r.doc == home && (holdsIn h w r.part || _)) = true; rw [pr, yes, beq_iff_eq.mpr d]; rfl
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
  unfold Member; exact or_congr Iff.rfl (exists_congr fun _ => exists_congr fun _ => allowed_near fun r _ => counts_same (fun _ => live_ruled) r)
/-- Of the rules made for this document a device keeps each one that came, in the order in which they came. -/
theorem live_rules (me) {P : Fact → Bool} (only : ∀ f, P f = true → ∃ r, f = .rule r ∧ r.doc = home) :
    ∀ steps (s : List Fact), (now me s steps).filter P = s.filter P ++ (taken steps).filter P
  | [], s => by simp [now, Library.live, taken]
  | .take p :: rest, s => by
    have := live_rules me only rest (s ++ ours p.facts)
    have e : (ours p.facts).filter P = p.facts.filter P := by
      unfold ours; rw [List.filter_filter]; congr 1; funext f
      cases q : P f with
      | false => rfl
      | true => obtain ⟨r, rfl, d⟩ := only f q; simp [foreign, d]
    rw [List.filter_append, e, List.append_assoc, ← List.filter_append] at this; exact this
  | .forget :: rest, s => by
    have := live_rules me only rest (forget me s)
    have e : (forget me s).filter P = s.filter P := by
      unfold forget; rw [List.filter_filter]; congr 1; funext f
      cases q : P f with
      | false => rfl
      | true => obtain ⟨r, rfl, d⟩ := only f q; simp [kept, foreign, d]
    rw [e] at this; exact this
open Classical in
/-- Somebody without any right is given just the rules that concern them. -/
theorem give_out {me w steps} (out : ¬ Member (taken steps) w) : library.give (library.live me library.start steps) w = (concerning (taken steps) w).eraseDups := by
  have out' : ¬ Member (now me [] steps) w := fun m => out (member_live.mp m)
  let P : Fact → Bool := fun | .rule r => decide (r.doc = home ∧ Concerns (taken steps) w r) | _ => false
  have same : ∀ f, released (now me [] steps) w f = P f := fun f => by
    cases f with
    | content n c s =>
      show released _ w (.content n c s) = false
      rw [← Bool.not_eq_true]; intro r
      obtain ⟨x, _, _, _, _, _, ax, _⟩ := released_content.mp r
      exact out' (.inr ⟨_, _, ax⟩)
    | rule r =>
      show (_ && (holdsIn _ w r.part || about _ w r)) = decide _
      rw [no_part out', Bool.false_or, about_same (fun _ => live_ruled), Bool.eq_iff_iff, Bool.and_eq_true, beq_iff_eq, about_iff, decide_eq_true_eq]
    | said x => show (_ && holdsIn _ w x.part) = false; rw [no_part out', Bool.and_false]
    | newer x => show (_ && holdsIn _ w x.part) = false; rw [no_part out', Bool.and_false]
    | _ => rfl
  show ((now me [] steps).filter (released (now me [] steps) w)).eraseDups = _
  rw [funext same, live_rules me (fun f q => by cases f <;> simp only [P, decide_eq_true_eq, Bool.false_eq_true] at q; exact ⟨_, rfl, q.1⟩)]; rfl
theorem SECRET_19 : Ecrdt.SECRET_19 library := ⟨told_only, fun _ _ _ _ _ na nb e => by rw [give_out na, give_out nb, e]⟩
theorem JOIN_10 : Ecrdt.JOIN_10 library := by
  intro steps you me there
  refine ⟨fun f m => live_fewer you steps f (mem_give (h := now you [] steps).mp m).1, fun p k a f m sf => ?_⟩
  have part : holdsIn (now you [] steps) me p = true := (holdsIn_iff _ _ _).mpr ⟨k, (allowed_near fun r _ => counts_same (fun _ => live_ruled) r).mpr a⟩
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
  obtain ⟨here, some_, _⟩ := cited h w p .write fun _ => true
  have fresh : ∀ x, Said h x → x.name < e.name := fun x s =>
    Nat.lt_succ_of_le (Nat.le_trans (le_top (List.mem_map_of_mem (mem_acts.mpr s))) (Nat.le_add_right _ _))
  have cited : ∀ m ∈ e.permits, m ≤ e.name := fun m hm => by
    obtain ⟨r, st, _, nr⟩ := here m hm
    exact nr ▸ Nat.le_trans (Nat.le_of_lt (le_latest st.1.here)) (Nat.succ_le_succ (Nat.le_add_left _ _))
  have wm : WellMade e := ⟨rfl, by simp [e, Edit.names, Edit.covers, Edit.lifts], cited, by simp [e], by simp [e], by simp [e]⟩
  let k := h ++ [Fact.said e, .content e.name c 0]
  have se : Said k e := ⟨List.mem_append.mpr (.inr (.head _)), rfl⟩
  have split : ∀ x, Said k x → Said h x ∨ x = e := fun x s => (said_append.mp s).imp id fun s =>
    ((said_cons.mp s).resolve_right fun q => by simp [Said] at q).1
  have rl : ∀ r, Ruled k r ↔ Ruled h r := fun r => by simp [k, Ruled]
  have g : Good k e := by
    refine .build wm (no_covers_straight wm rfl) ?_ (no_covers_back rfl) (by simp [e, Edit.covers, Edit.lifts]) (by simp [e])
    refine (allowed_near fun r _ => counts_same rl r).mpr (may.imp id fun ⟨s, st⟩ => ?_)
    obtain ⟨t, st, _, m, _⟩ := some_ s st rfl
    exact ⟨t, stands_cited st fun c hc => by cases hc; exact m⟩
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
