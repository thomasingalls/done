import Meets1
/-! The model meets the specification: contradictions, permission, secrecy, joining, forgetting, one's own device. -/
namespace Ecrdt.Model
open Library

/-! ### Contradictions -/

theorem CHEAT_1 : Ecrdt.CHEAT_1 library := by
  intro h r d hr hd c; rw [on_eq]
  exact (caught_iff h _).mpr ⟨r, d, hr, hd, rfl, c⟩
theorem CHEAT_2 : Ecrdt.CHEAT_2 library := fun h w c => by rw [on_eq] at c; exact (caught_iff h w).mp c
theorem CHEAT_3 : Ecrdt.CHEAT_3 library := fun h e r off => by rw [acc, acc]; exact (rule_elsewhere off).1.symm
theorem CHEAT_4 : Ecrdt.CHEAT_4 library := fun a b me you p f both e ne => Classical.byContradiction fun no =>
  ne ((MERGE_8 a b me you).mp (fun g => Classical.byContradiction fun d => no ⟨g, d⟩) p both f e)
theorem CHEAT_5 : Ecrdt.CHEAT_5 library := by
  intro a b e one only g; rw [acc] at g ⊢; exact good_grows one (fun r hr => .inl (only r hr)) g
theorem shows_iff (h : List Fact) (n : Name) (c : Content) : shows h n c = true ↔ cell h n = .present ∧
    ∃ x s, Said h x ∧ x.name = n ∧ x.makes = true ∧ Good h x ∧ Fact.content n c s ∈ h ∧ x.lock = c + s := by
  unfold shows
  rw [Bool.and_eq_true, beq_iff_eq, holds_iff]
  refine and_congr Iff.rfl ⟨fun ⟨s, m, x, a, b, c, d, e⟩ => ⟨x, s, a, b, c, e, m, d⟩, fun ⟨x, s, a, b, c, d, e, f⟩ => ⟨s, e, x, a, b, c, f, d⟩⟩
theorem CHEAT_7 : Ecrdt.CHEAT_7 library := by
  intro h n c
  have := shows_iff h n c
  simp only [← acc h] at this
  rw [on_eq]; exact this
theorem CHEAT_6 : Ecrdt.CHEAT_6 library := by
  intro h k n c c' one lock a b
  rw [on_eq] at a b
  obtain ⟨_, x, s, sx, nx, _, _, m, l⟩ := (shows_iff h n c).mp a
  obtain ⟨_, x', s', sx', nx', _, _, m', l'⟩ := (shows_iff k n c').mp b
  have : x = x' := one.said (said_append.mpr (.inl sx)) (said_append.mpr (.inr sx')) (nx.trans nx'.symm)
  subst this
  exact lock n c s c' s' (List.mem_append.mpr (.inl m)) (List.mem_append.mpr (.inr m')) (l.symm.trans l')
theorem CHEAT_8 : Ecrdt.CHEAT_8 library := fun h a b _ _ _ ra rb => ⟨(acc h a).mpr (ready_good ra), (acc h b).mpr (ready_good rb)⟩

/-! ### Permission -/

theorem RIGHTS_1 : Ecrdt.RIGHTS_1 library := by
  refine ⟨fun h e a => ⟨((acc h e).mp a).isMay, ((acc h e).mp a).isBack⟩, fun h y _ sy c => ?_⟩
  rw [on_eq] at c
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
  have no : ∀ w p, ¬ About r w p .write := fun w p ab => by have := ab.2.2.2.2; rw [k] at this; cases this
  exact ⟨fun g => (allowed_near (skip (no _ _))).mpr g.isMay, fun none => (rule_elsewhere fun y u t => t.elim (no _ _) fun q => none y u q.2).1.symm⟩
theorem RIGHTS_5 : Ecrdt.RIGHTS_5 library := by
  intro ps qs s p w; rw [after_eq, after_eq]
  exact stands_same (Same.ruled s) w p .read none
theorem RIGHTS_6 : Ecrdt.RIGHTS_6 library := fun h _ _ _ c k => cut_off c ((acc h _).mp k).isMay
theorem RIGHTS_7 : Ecrdt.RIGHTS_7 library := by
  intro h e d c le; rw [ref]
  exact .denied e ⟨d, c.1, c.2.2.1, c.2.1, fun m hm => by cases hm; exact c.2.2.2.1, le.imp id fun le m hm => by cases hm; exact le⟩ (cut_off c)
theorem listed_stays {h : List Fact} {e : Edit} {d : Rule} (al : d.allow = false) (a : Good h e)
    (listed : ∀ y, Under h e y → Touches h d y → y.name ∈ d.known) : Good (.rule d :: h) e := by
  have old : ∀ {r}, Ruled (.rule d :: h) r → r.allow = true → Ruled h r := fun hr t => (ruled_cons.mp hr).resolve_left fun e => by rw [e, al] at t; cases t
  have stand : ∀ {y : Edit} {k}, (About d y.author y.part k → y.name ∈ d.known) → ∀ r, Stands h y.author y.part k y.cited r ↔
      Stands (.rule d :: h) y.author y.part k y.cited r :=
    fun list r => ⟨fun ⟨hr, ab, alr, cv, no⟩ => ⟨ruled_cons.mpr (.inr hr), ab, alr, cv, fun d' hd abd ald le =>
        (ruled_cons.mp hd).elim (fun e => ⟨_, rfl, e ▸ list (e ▸ abd)⟩) fun hd => no d' hd abd ald le⟩,
      fun ⟨hr, ab, alr, cv, no⟩ => ⟨old hr alr, ab, alr, cv, fun d' hd => no d' (ruled_cons.mpr (.inr hd))⟩⟩
  exact (local_good (Under h e) (fun _ _ _ _ => said_rule.symm) (fun _ u _ m s => under_closed u m s)
    (fun y u _ => or_congr Iff.rfl (exists_congr (stand fun ab => listed y u (.inl ab))))
    (fun y u _ some => or_congr Iff.rfl (exists_congr fun r => and_congr (stand (fun ab => listed y u (.inr ⟨ab, some⟩)) r) Iff.rfl)) e (.inl rfl)).mp a
theorem mem_dismissed {h : List Fact} {w p new t n} : n ∈ (dismiss h w p new t).known ↔ ∃ x, Said h x ∧ x.name = n ∧ x.author = w ∧ x.part = p := by
  refine List.mem_eraseDups.trans ?_
  simp only [List.mem_map, List.mem_filter, mem_acts, Bool.and_eq_true, beq_iff_eq]
  exact exists_congr fun x => ⟨fun ⟨⟨a, b⟩, c⟩ => ⟨a, c, b⟩, fun ⟨a, c, b⟩ => ⟨⟨a, b⟩, c⟩⟩
theorem RIGHTS_8 : Ecrdt.RIGHTS_8 library := by
  refine ⟨fun h e d al a listed => by rw [acc] at a ⊢; exact listed_stays al a listed, fun steps me w p new t => ?_⟩
  have acts : ∀ x, Said (now me [] steps) x ↔ Said (taken steps) x := fun x => live_shared me steps _ rfl
  have both : ∀ k, let d := { dismiss (now me [] steps) w p new t with kind := k }
      (d.name = new ∧ d.turn = t ∧ About d w p k ∧ d.allow = false ∧ d.known.Nodup) ∧ (∀ n ∈ d.known, ∃ e, Said (taken steps) e ∧ e.name = n ∧ e.author = w ∧
          e.part = p) ∧
      ∀ later e, Accepted library (taken steps ++ later) e → (∀ y, Under (taken steps ++ later) e y → y.author = w → y.part = p → Said (taken steps) y) →
        Accepted library (.rule d :: (taken steps ++ later)) e := by
    refine fun k => ⟨⟨rfl, rfl, ⟨rfl, rfl, rfl, rfl, rfl⟩, rfl, once_nodup _⟩, fun n m => ?_, fun later e a here => ?_⟩
    · obtain ⟨x, sx, q⟩ := (mem_dismissed (new := new) (t := t)).mp m
      exact ⟨x, (acts x).mp sx, q⟩
    · rw [acc] at a ⊢
      refine listed_stays rfl a fun y u to => ?_
      have au : y.author = w := to.elim (·.2.2.1.symm) (·.1.2.2.1.symm)
      have pa : y.part = p := to.elim (·.2.2.2.1.symm) (·.1.2.2.2.1.symm)
      exact (mem_dismissed (new := new) (t := t)).mpr ⟨y, (acts y).mpr (here y u au pa), rfl, au, pa⟩
  intro h s d k m
  simp only [List.mem_cons, Prod.mk.injEq, List.not_mem_nil, or_false] at m
  rcases m with ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩
  · exact both .write
  · exact both .read
theorem RIGHTS_9 : Ecrdt.RIGHTS_9 library := fun h e d off => by
  rw [acc, acc]; exact (rule_elsewhere fun y u => not_theirs (off y u)).1.symm
theorem RIGHTS_10 : Ecrdt.RIGHTS_10 library := by
  refine ⟨fun h x n one bad _ => ?_, fun h d y n al sy ay off => ?_⟩
  · have bad : ¬ Good (.said x :: h) x := fun g => bad ((acc _ x).mpr g)
    rw [on_eq, on_eq]
    refine ⟨fun c free => ?_, fun c => ?_⟩
    · exact (cell_after_uncounted one bad free n (cell_hidden.mp c).1).trans c
    · obtain ⟨m, e⟩ := cell_erased.mp c
      obtain ⟨z, sz, nz, mz, oz⟩ := made_iff.mp m
      obtain ⟨y, sy, gy, my⟩ := erased_iff.mp e
      exact cell_erased.mpr ⟨made_iff.mpr ⟨z, said_cons.mpr (.inr sz), nz, mz, (ok_iff ..).mpr (good_after_act one ((ok_iff ..).mp oz))⟩,
        erased_iff.mpr ⟨y, said_cons.mpr (.inr sy), good_after_act one gy, my⟩⟩
  · rw [on_eq]
    have g : Good (.rule d :: h) y := (rule_elsewhere fun z u => not_theirs (off z u)).1.mp ((acc h y).mp ay)
    refine ⟨fun m => ?_, fun m free => ?_⟩
    · have e := erased_iff.mpr ⟨y, said_rule.mpr sy, g, m⟩
      constructor <;> intro c
      · have := (cell_present.mp c).2.1; rw [e] at this; cases this
      · have := (cell_hidden.mp c).2.1; rw [e] at this; cases this
    · intro c
      have := (cell_present.mp c).2.2
      rw [hidden_iff.mpr ⟨y, said_rule.mpr sy, g, m, fun l => free ?_⟩] at this
      · cases this
      -- With one refusal more, nobody has lifted what was not lifted before.
      obtain ⟨z, sz, gz, q⟩ := lifted_iff.mp l
      refine lifted_iff.mpr ⟨z, said_rule.mp sz, good_shrinks al gz, q.imp id fun ⟨a, b, s, t, bad, may⟩ =>
          ⟨a, b, s, t, ?_, allowed_shrinks (fun r hr => ?_) (fun r hr t => ?_) may⟩⟩
      · have near : ∀ {k v}, Under (upTo s h) y v → ∀ r, About r v.author v.part k → (Ruled (upTo s h) r ↔ Ruled (upTo s (.rule d :: h)) r) := fun u r ab => by
          have : r ≠ d := fun e => off _ (under_mono (fun _ => said_upTo.mp) u) (e ▸ ab.2.2.1.symm)
          simp only [ruled_upTo, ruled_cons, this, false_or]
        exact (local_answer (Under (upTo s h) y) (fun _ _ _ _ => by simp only [said_upTo, said_rule]) (fun _ u _ m s => under_closed u m s)
          (fun v u _ => barred_near (near u)) (fun v u _ => allowed_near (near u)) (fun v u _ _ => recall_near (near u)) y (.inl rfl)).2.mpr bad
      · rw [ruled_upTo] at hr ⊢; exact ⟨ruled_cons.mpr (.inr hr.1), hr.2⟩
      · rw [ruled_upTo] at hr ⊢; exact ⟨(ruled_cons.mp hr.1).resolve_left fun e => (by rw [e, al] at t; cases t), hr.2⟩
theorem RIGHTS_36 : Ecrdt.RIGHTS_36 library := by
  refine ⟨?_, fun _ _ _ _ _ _ _ _ _ => rfl⟩
  intro h a e al off
  rw [acc, acc, ref, ref]
  -- Whatever cites the permission says that it came after it.
  have free : ∀ {y : Edit} {k}, Under h e y → WellMade y → About a y.author y.part k → ¬ Covers a y.cited := fun {y k} u wm ab cv => by
    have q := off y u ⟨ab.1, ab.2.1, ab.2.2.1, ab.2.2.2.1, rfl⟩
    exact (cv _ rfl).elim (fun m => q.1.elim (fun lt => absurd lt (Nat.not_lt.mpr (wm.cites _ m))) fun no => no m) q.2
  have old : ∀ {d}, Ruled (.rule a :: h) d → d.allow = false → Ruled h d := fun hd ald => (ruled_cons.mp hd).resolve_left fun e => by rw [e, al] at ald; cases ald
  have stand : ∀ {y : Edit} {k}, Under h e y → WellMade y → ∀ r, Stands h y.author y.part k y.cited r ↔ Stands (.rule a :: h) y.author y.part k y.cited r :=
    fun u wm r => ⟨fun ⟨hr, ab, alr, cv, no⟩ => ⟨ruled_cons.mpr (.inr hr), ab, alr, cv, fun d hd abd ald => no d (old hd ald) abd ald⟩,
      fun ⟨hr, ab, alr, cv, no⟩ => ⟨(ruled_cons.mp hr).resolve_left (fun e => free u wm (e ▸ ab) (e ▸ cv)), ab, alr, cv, fun d hd => no d (ruled_cons.mpr (.inr hd))⟩⟩
  have grants : ∀ {y : Edit}, Under h e y → WellMade y → (Granted h y.author y.part .write y.cited ↔ Granted (.rule a :: h) y.author y.part .write y.cited) :=
    fun u wm => or_congr Iff.rfl (exists_congr fun r => ⟨fun ⟨hr, q⟩ => ⟨ruled_cons.mpr (.inr hr), q⟩,
      fun ⟨hr, ab, alr, cv⟩ => ⟨(ruled_cons.mp hr).resolve_left (fun e => free u wm (e ▸ ab) (e ▸ cv)), ab, alr, cv⟩⟩)
  have q := local_answer (h := h) (k := .rule a :: h) (Under h e) (fun _ _ _ _ => said_rule.symm) (fun _ u _ m s => under_closed u m s)
    (fun y u wm => ?_) (fun y u wm => or_congr Iff.rfl (exists_congr (stand u wm)))
    (fun y u wm _ => or_congr Iff.rfl (exists_congr fun r => and_congr (stand u wm r) Iff.rfl)) e (.inl rfl)
  · exact ⟨q.1.symm, q.2.symm⟩
  · unfold Barred; rw [grants u wm]
    exact ⟨fun ⟨d, hd, r⟩ => ⟨d, ruled_cons.mpr (.inr hd), r⟩, fun ⟨d, hd, ab, ald, r⟩ => ⟨d, old hd ald, ab, ald, r⟩⟩
theorem untouched (h : List Fact) (d a : Rule) (e : Edit) (ala : a.allow = true) (ald : d.allow = false) (kd : d.kind = .write) (lt : d.turn < a.turn)
    (off : ∀ y, Under h e y → About d y.author y.part .write → About a y.author y.part .write ∧ Covers a y.cited) :
    Accepted library (.rule d :: .rule a :: h) e ↔ Accepted library (.rule a :: h) e := by
  rw [acc, acc]
  refine local_good (Under h e) (fun _ _ _ _ => said_rule) (fun _ u _ m s => under_closed u m (said_rule.mp (said_rule.mp s))) (fun y u _ => ?_)
    (fun y u _ _ => (recall_near (skip fun ab => by have := ab.2.2.2.2; rw [kd] at this; cases this)).symm) e (.inl rfl)
  unfold MayWrite Allowed
  refine or_congr Iff.rfl ⟨?_, ?_⟩
  · rintro ⟨r, hr, abr, alr, cv, no⟩
    refine ⟨r, (ruled_cons.mp hr).resolve_left (fun e => ?_), abr, alr, cv, fun d' hd => no d' (ruled_cons.mpr (.inr hd))⟩
    rw [e, ald] at alr; cases alr
  · rintro ⟨r, hr, abr, alr, cv, no⟩
    by_cases same : About d y.author y.part .write
    · -- `a` itself is the newest permission; anything that refuses after it also refused after `r`.
      obtain ⟨aby, cva⟩ := off y u same
      by_cases le : r.turn ≤ a.turn
      · refine ⟨a, ruled_cons.mpr (.inr (ruled_cons.mpr (.inl rfl))), aby, ala, cva, fun d' hd abd ald' le' => ?_⟩
        rcases ruled_cons.mp hd with rfl | hd
        · exact absurd (Nat.lt_of_lt_of_le lt le') (Nat.lt_irrefl _)
        · exact no d' hd abd ald' (Nat.le_trans le le')
      · refine ⟨r, ruled_cons.mpr (.inr hr), abr, alr, cv, fun d' hd abd ald' le' => ?_⟩
        rcases ruled_cons.mp hd with rfl | hd
        · exact absurd (Nat.lt_of_lt_of_le (Nat.lt_trans lt (Nat.lt_of_not_le le)) le') (Nat.lt_irrefl _)
        · exact no d' hd abd ald' le'
    · refine ⟨r, ruled_cons.mpr (.inr hr), abr, alr, cv, fun d' hd abd => ?_⟩
      exact no d' ((ruled_cons.mp hd).resolve_left (fun e => same (e ▸ abd))) abd
theorem RIGHTS_12 : Ecrdt.RIGHTS_12 library := by
  intro h a d e c le ab k
  obtain ⟨hd, al, abd, nk, nf, last⟩ := c
  refine cut_off (h := .rule a :: h) (d := d) ⟨ruled_cons.mpr (.inr hd), al, abd, nk, nf, fun r hr abr alr => ?_⟩ ((acc _ e).mp k).isMay
  rcases ruled_cons.mp hr with rfl | hr
  · exact le
  · exact last r hr abr alr
theorem RIGHTS_16 : Ecrdt.RIGHTS_16 library := by
  intro h r nf
  refine ⟨fun e => by rw [acc, acc]; exact (rule_elsewhere fun y _ t => nf (t.elim (·.1) (·.1.1))).1.symm, fun p w => ?_⟩
  rw [Bool.eq_iff_iff, sealed_iff, sealed_iff]; exact (allowed_near (skip fun ab => nf ab.1)).symm
theorem RIGHTS_17 : Ecrdt.RIGHTS_17 library := by
  intro w p q nf ne
  let a : Edit := { name := 1, author := w, part := p, permits := [1], under := 1 }
  have wm : WellMade a := ⟨rfl, by simp [a, Edit.names, Edit.covers, Edit.lifts], by simp [a], by simp [a], by simp [a]⟩
  refine ⟨[.rule (yes 1 w p)], a, rfl, rfl, (acc _ a).mpr (.build wm (no_covers_straight wm rfl) ?_ (no_covers_back rfl)
    (by simp [a, Edit.covers, Edit.lifts]) (by simp [a])), fun k => ?_⟩
  · refine .inr ⟨yes 1 w p, by simp [Ruled], ⟨rfl, rfl, rfl, rfl, rfl⟩, rfl, fun c hc => by cases hc; exact .inl (.head _), fun d hd _ al _ => ?_⟩
    have : d = yes 1 w p := by simpa [Ruled] using hd
    rw [this] at al; cases al
  · rcases allowed_granted ((acc _ _).mp k).isMay with f | ⟨r, hr, ab, _⟩
    · exact nf f
    · have : r = yes 1 w p := by simpa [Ruled] using hr
      rw [this] at ab; exact ne ab.2.2.2.1
theorem RIGHTS_20 : Ecrdt.RIGHTS_20 library := fun h p w s => ((sealed_iff h p w).mp s).imp id fun ⟨r, hr, ab, al, _⟩ => ⟨r, hr, ab, al⟩
theorem RIGHTS_24 : Ecrdt.RIGHTS_24 library := by
  intro h e r k off a
  rw [after_eq]
  have : unpack [{ facts := [.rule r] }, { facts := h, key := k }] = .rule r :: h := by simp [unpack]
  rw [this]
  exact (accepted_iff _ e).mpr ((rule_elsewhere fun y u => not_theirs (off y u)).1.mp ((acc h e).mp a))

/-! ### Secrecy -/

theorem SECRET_1 : Ecrdt.SECRET_1 library := fun _ _ e => e
theorem SECRET_4 : Ecrdt.SECRET_4 library := by
  refine ⟨fun p h k f g => ?_, fun p e d c s => ?_⟩ <;> show listed _ = listed _ <;>
    simp only [listed, List.length_append, List.length_cons, List.length_nil]
theorem live_length (me) : ∀ steps (s : List Fact), (now me s steps).length ≤ s.length + (taken steps).length
  | [], _ => Nat.le_refl _
  | .take p :: rest, s => by
    have := live_length me rest (s ++ p.facts)
    rw [List.length_append, Nat.add_assoc, ← List.length_append] at this; exact this
  | .forget :: rest, s => Nat.le_trans (live_length me rest (forget me s)) (Nat.add_le_add_right (List.length_filter_le _ _) _)
theorem SECRET_3 : Ecrdt.SECRET_3 library := ⟨fun p h k _ _ => SECRET_4.1 p h k _ _, fun _ _ _ => ⟨rfl, rfl⟩,
  fun steps me => Nat.le_trans (once_length _) <| Nat.le_trans (live_length me steps []) (Nat.le_of_eq (Nat.zero_add _))⟩

theorem swap_content (n m : Name) (g : Content → Content) (c : Content) (s : Int) :
    swap n g (.content m c s) = if m = n then .content m (g c) (c + s - g c) else .content m c s := rfl
theorem swap_draft (n : Name) (e : Edit) (g : Content → Content) (c : Content) : swap n g (.draft e c) = if e.name = n then .draft e (g c) else .draft e c := rfl
theorem swap_said (n g x) (h : List Fact) : Said (h.map (swap n g)) x ↔ Said h x := by
  unfold Said; rw [List.mem_map]
  constructor
  · rintro ⟨f, hf, e⟩
    cases f with
    | said y => exact (show Fact.said y = Fact.said x from e) ▸ hf
    | content m c s => rw [swap_content] at e; split at e <;> cases e
    | draft y c => rw [swap_draft] at e; split at e <;> cases e
    | _ => cases e
  · intro s; exact ⟨_, s, rfl⟩
theorem swap_ruled (n g x) (h : List Fact) : Ruled (h.map (swap n g)) x ↔ Ruled h x := by
  unfold Ruled; rw [List.mem_map]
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
/-- So a device that had other content behind the lock, and did all the same, holds the same with that content in it. -/
theorem live_swap (me n g) (steps : List Step) : ∀ s : List Fact, now me (s.map (swap n g)) (steps.map (swapStep n g)) = (now me s steps).map (swap n g) := by
  induction steps with
  | nil => intro s; rfl
  | cons t rest ih =>
    intro s
    cases t with
    | take p =>
      show now me (s.map (swap n g) ++ p.facts.map (swap n g)) _ = _
      rw [← List.map_append]; exact ih _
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
  · unfold Denied at none; rw [on_eq] at none; rw [on_eq, on_eq]; exact give_swap _ none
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
  rw [on_eq] at m ⊢
  obtain ⟨m, r⟩ := mem_give.mp m
  obtain ⟨x, sx, nx, _, gx, lx, ax, p⟩ := released_content.mp r
  exact ⟨m, x, sx, nx, (acc h x).mpr gx, lx, ax, p⟩
def open_ : Fact → Bool | .draft .. => false | _ => true
theorem open_said (h : List Fact) (x) : Said (h.filter open_) x ↔ Said h x := by unfold Said; rw [List.mem_filter]; exact ⟨And.left, fun q => ⟨q, rfl⟩⟩
theorem open_ruled (h : List Fact) (x) : Ruled (h.filter open_) x ↔ Ruled h x := by unfold Ruled; rw [List.mem_filter]; exact ⟨And.left, fun q => ⟨q, rfl⟩⟩
theorem live_open (me) : ∀ steps (s : List Fact), now me (s.filter open_) (steps.map noDrafts) = (now me s steps).filter open_
  | [], _ => rfl
  | .take p :: rest, s => by
    have := live_open me rest (s ++ p.facts)
    rw [List.filter_append] at this; exact this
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
theorem shut_out (h : List Fact) (d : Rule) (hd : Ruled h d) (al : d.allow = false) (kd : d.kind = .read) (by_ : d.by_ = founder) (doc : d.doc = home)
    (nf : d.who ≠ founder)
    (last : ∀ r, Ruled h r → About r d.who d.part .read → r.allow = true → r.turn ≤ d.turn) : library.sealedTo (library.on h) d.part d.who = false := by
  rw [← Bool.not_eq_true, sealed_iff]
  rintro (f | ⟨r, hr, ab, alr, _, no⟩)
  · exact nf f
  · obtain ⟨m, hm, _⟩ := no d hd ⟨by_, doc, rfl, rfl, kd⟩ al (last r hr ab alr)
    cases hm
theorem SECRET_17 : Ecrdt.SECRET_17 library := by
  refine ⟨shut_out, fun steps me w p new t => ?_⟩
  intro h d nf last
  refine shut_out _ d (ruled_cons.mpr (.inl rfl)) rfl rfl rfl rfl nf fun r hr ab al => ?_
  rcases ruled_cons.mp hr with rfl | hr
  · cases al
  · exact last r hr ab al
theorem no_part {h : List Fact} {w} (out : ¬ Member h w) (p) : holdsIn h w p = false := by
  rw [← Bool.not_eq_true, holdsIn_iff]; exact fun ⟨k, a⟩ => out (.inr ⟨p, k, a⟩)
theorem SECRET_35 : Ecrdt.SECRET_35 library := by
  refine ⟨fun h w => ⟨fun x m => ?_, fun r m => ?_⟩, fun h f p me w g pf no no' => ?_⟩ <;> try rw [on_eq] at m
  · exact m.elim (fun m => (holdsIn_iff h w x.part).mp (mem_give.mp m).2) fun m => (holdsIn_iff h w x.part).mp (mem_give.mp m).2
  · have m : (holdsIn h w r.part || r.who == w) = true := (mem_give.mp m).2
    rw [Bool.or_eq_true, beq_iff_eq] at m
    exact m.elim (fun a => .inr ((holdsIn_iff h w r.part).mp a)) .inl
  · rw [on_eq, on_eq, Bool.eq_iff_iff, digest_iff, digest_iff]
    have near : ∀ {q v}, q ≠ p → (Holds_in (f :: h) v q ↔ Holds_in h v q) := fun ne => holds_near fun r pr => by
      unfold Ruled; rw [List.mem_cons]
      exact ⟨fun a => a.resolve_left fun e => ne (by rw [← e] at pf; exact pr.symm.trans (Option.some.inj pf)), .inr⟩
    constructor
    · rintro ⟨m, q, pg, a, b⟩
      by_cases e : q = p
      · exact absurd (e ▸ b) no'
      · exact ⟨(List.mem_cons.mp m).resolve_left fun i => e (by rw [i, pf] at pg; exact (Option.some.inj pg).symm), q, pg, (near e).mp a, (near e).mp b⟩
    · rintro ⟨m, q, pg, a, b⟩
      by_cases e : q = p
      · exact absurd (e ▸ b) no
      · exact ⟨List.mem_cons.mpr (.inr m), q, pg, (near e).mpr a, (near e).mpr b⟩
theorem told_only (h : List Fact) (w : Who) (out : ¬ Member h w) : ∀ f ∈ library.give (library.on h) w, ∃ r, f = .rule r ∧ r.who = w := by
  intro f m
  rw [on_eq] at m
  obtain ⟨_, r⟩ := mem_give.mp m
  cases f with
  | said x => rw [show released h w (.said x) = holdsIn h w x.part from rfl, no_part out] at r; cases r
  | newer x => rw [show released h w (.newer x) = holdsIn h w x.part from rfl, no_part out] at r; cases r
  | rule x =>
    rw [show released h w (.rule x) = (holdsIn h w x.part || x.who == w) from rfl, no_part out, Bool.false_or, beq_iff_eq] at r
    exact ⟨x, rfl, r⟩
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
  · exact no x e.1 a e.2.2.2.2.2
  · exact a y sy ny ay
theorem has_false {h : List Fact} {f : Fact} (m : f ∉ h) : library.holds h f = false := by
  rw [← Bool.not_eq_true, has_iff]; exact m
/-- What an erasure drops from the whole history, no device of `me` still holds once it has tidied. -/
theorem not_left {me : Who} {steps : List Step} {f : Fact} (l : kept (taken steps) me f = false) : f ∉ forget me (now me [] steps) := by
  intro m
  have := (mem_forget.mp m).2
  rw [kept_same (fun x => live_shared me steps _ rfl) me, l] at this; cases this
theorem lost_content {h : List Fact} {me n c k} (g : goneForGood h n = true) (o : ownWords h me n = false) : kept h me (.content n c k) = false := by
  show (!_ || _) = false; rw [g, o]; rfl
theorem SECRET_30 : Ecrdt.SECRET_30 library := by
  intro steps n x me h s one e other
  have g := erases_gone e
  have o := not_own e other
  have lc : ∀ c k, kept h me (.content n c k) = false := fun c k => lost_content g o
  have ld : ∀ e' c, Acted h e' → e'.name = n → kept h me (.draft e' c) = false := by
    intro e' c he ne
    show (!_ || (_ && !_)) = false
    rw [ne, g, Bool.not_true, Bool.false_or, Bool.and_eq_false_iff, Bool.not_eq_false']
    rcases other with a | a
    · exact .inr (erasedBy_iff.mpr ⟨x, e.1, a, e.2.2.2.2.2⟩)
    · obtain ⟨y, sy, ny⟩ := gone_known g
      have : e' = y := one e' y he (.inl sy) (ne.trans ny.symm)
      exact .inl (by simpa [this] using a y sy ny)
  have mc : ∀ c k, Fact.content n c k ∉ forget me (now me [] steps) := fun c k => not_left (lc c k)
  have md : ∀ e' c, e'.name = n → Fact.draft e' c ∉ forget me (now me [] steps) := fun e' c ne m =>
    not_left (ld e' c (.inr ⟨c, live_fewer me steps _ (mem_forget.mp m).1⟩) ne) m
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

theorem acts_append (a b : List Fact) : acts (a ++ b) = acts a ++ acts b := List.filterMap_append ..
theorem rules_append (a b : List Fact) : rules (a ++ b) = rules a ++ rules b := List.filterMap_append ..
theorem acts_swap (n g) (h : List Fact) : acts (h.map (swap n g)) = acts h := by
  unfold acts; rw [List.filterMap_map]; congr 1; funext f
  cases f <;> simp only [Function.comp, swap] <;> split <;> rename_i q <;> first | rfl | (split at q <;> cases q)
theorem rules_swap (n g) (h : List Fact) : rules (h.map (swap n g)) = rules h := by
  unfold rules; rw [List.filterMap_map]; congr 1; funext f
  cases f <;> simp only [Function.comp, swap] <;> split <;> rename_i q <;> first | rfl | (split at q <;> cases q)
theorem acts_open (h : List Fact) : acts (h.filter open_) = acts h := by
  unfold acts; rw [List.filterMap_filter]; congr 1; funext f; cases f <;> rfl
theorem rules_open (h : List Fact) : rules (h.filter open_) = rules h := by
  unfold rules; rw [List.filterMap_filter]; congr 1; funext f; cases f <;> rfl
/-- What a device writes depends only on the acts and the rules it has. -/
theorem same_writing {s t : List Fact} (a : acts s = acts t) (r : rules s = rules t) (me) : SameWriting library me s t := by
  have ac : ∀ x, Said s x ↔ Said t x := fun x => by rw [← mem_acts, a, mem_acts]
  have rl : ∀ x, Ruled s x ↔ Ruled t x := fun x => by rw [← mem_rules, r, mem_rules]
  have hd : ∀ n, hides s n = hides t n := fun n => funext fun x => hides_same ac rl n x
  have pt : ∀ n, partOf s n = partOf t n := fun n => by unfold partOf; rw [a]
  have nw : newest s = newest t := by unfold newest; rw [r]
  have hi : highest s = highest t := by unfold highest; rw [nw]
  have la : last s = last t := by unfold last; rw [a, funext (ok_same ac rl)]
  have ct : ∀ n new, act me s n new = act me t n new := fun n new => by unfold act; rw [pt, nw]
  have di : ∀ w p new i, dismiss s w p new i = dismiss t w p new i := fun w p new i => by unfold dismiss; rw [a]
  refine ⟨fun n new => ⟨?_, ?_, ?_, ?_⟩, fun w p new i => ⟨di .., congrArg (fun d : Rule => { d with kind := .read }) (di w p new i), fun _ => ⟨rfl, fun _ _ => rfl⟩⟩⟩
  · show write me s n new = write me t n new
    unfold write; rw [ct, pt, hi, la]
  · show remove me s n new = remove me t n new
    unfold remove; rw [ct]
  · show bringBack me s n new = bringBack me t n new
    unfold bringBack; rw [ct, a, hd, nw, hi]
  · show erase me s n new = erase me t n new
    unfold erase; rw [ct]
theorem SECRET_7 : Ecrdt.SECRET_7 library := by
  refine ⟨fun steps _ _ _ g none t => give_live g (steps t) (none t), fun steps me m g => ?_⟩
  have e : library.live me library.start (steps.map (swapStep m g)) = (now me [] steps).map (swap m g) := live_swap me m g steps []
  rw [e]; exact same_writing (acts_swap ..) (rules_swap ..) me
theorem SECRET_15 : Ecrdt.SECRET_15 library := by
  refine ⟨fun h w e c => ?_, fun steps me => ?_⟩
  · rw [on_eq, on_eq]
    refine ⟨fun m => (by have := (mem_give.mp m).2; cases this), fun me f => ?_⟩
    have near : ∀ {v p}, Holds_in (h ++ [.draft e c]) v p ↔ Holds_in h v p := holds_near fun r _ => by simp [Ruled]
    rw [Bool.eq_iff_iff, digest_iff, digest_iff]; unfold Both; simp only [near]
    refine and_congr_left fun ⟨p, pf, _⟩ => ?_
    rw [List.mem_append]; exact ⟨fun q => q.resolve_right fun q => (by rw [List.mem_singleton.mp q] at pf; cases pf), .inl⟩
  · have e : library.live me library.start (steps.map noDrafts) = (now me [] steps).filter open_ := live_open me steps []
    dsimp only; rw [e]
    exact ⟨fun w => give_open _ w, same_writing (acts_open _) (rules_open _) me⟩

theorem partOf_eq {h : List Fact} (one : OneName h) {x : Edit} (sx : Said h x) : partOf h x.name = x.part := by
  unfold partOf
  cases q : (acts h).find? (·.name == x.name) with
  | none => exact absurd (List.find?_eq_none.mp q x (mem_acts.mpr sx)) (by simp)
  | some y =>
    have e : y.name = x.name := by simpa using List.find?_some q
    rw [← one.said (mem_acts.mp (List.mem_of_find?_eq_some q)) sx e]; rfl
/-- Whoever has a right at all has it under the newest permission of that kind that they were given. -/
theorem newest_stands {h : List Fact} {w p k r} {f : Rule → Bool} (is : ∀ s, f s = true → About s w p k ∧ s.allow = true) (st : Stands h w p k none r)
    (fr : f r = true) : ∃ s, newest h f = some s ∧ f s = true ∧ ∀ n, Covers s n → Stands h w p k n s := by
  obtain ⟨s, e, le⟩ := (newest_spec h f).2 r st.1 fr
  have m := (newest_spec h f).1 s e
  refine ⟨s, e, m.2, fun n cv => ⟨m.1, (is s m.2).1, (is s m.2).2, cv, fun d hd ab al l => ?_⟩⟩
  obtain ⟨_, q, _⟩ := st.2.2.2.2 d hd ab al (Nat.le_trans le l); cases q
theorem may_iff {w p k} (r : Rule) : (concerns r w p k && r.allow) = true ↔ About r w p k ∧ r.allow = true := by rw [Bool.and_eq_true, concerns_iff]
theorem highest_spec (h : List Fact) (p : Part) : (∀ t, highest h p = some t → ∃ r, Ruled h r ∧ r.part = p ∧ r.turn = t) ∧
    ∀ r, Ruled h r → r.by_ = founder → r.doc = home → r.part = p → ∃ t, highest h p = some t ∧ r.turn ≤ t := by
  have q := newest_spec h fun r => r.by_ == founder && r.doc == home && r.part == p
  refine ⟨fun t e => ?_, fun r hr a b c => ?_⟩
  · obtain ⟨r, m, e⟩ := Option.map_eq_some_iff.mp e
    have := q.1 r m; simp only [Bool.and_eq_true, beq_iff_eq] at this; exact ⟨r, this.1, this.2.2, e⟩
  · obtain ⟨s, e, le⟩ := q.2 r hr (by simp [a, b, c]); exact ⟨s.turn, congrArg (Option.map Rule.turn) e, le⟩

theorem one_more {h : List Fact} {e : Edit} (one : OneName h) (fresh : Fresh h e.name) : OneName (.said e :: h) := by
  intro a b sa sb q
  have split : ∀ z, Acted (.said e :: h) z → z = e ∨ Acted h z := by
    rintro z (s | ⟨c, s⟩)
    · exact (said_cons.mp s).imp id .inl
    · exact .inr (.inr ⟨c, (List.mem_cons.mp s).resolve_left (by simp)⟩)
  rcases split a sa with ea | ha <;> rcases split b sb with eb | hb
  · rw [ea, eb]
  · exact absurd (fresh.1 b hb) (by rw [← q, ea]; exact Nat.lt_irrefl _)
  · exact absurd (fresh.1 a ha) (by rw [q, eb]; exact Nat.lt_irrefl _)
  · exact one a b ha hb q
/-- An act under a name that nobody has used counts as soon as its author has the rights, and what it needs counts and what it covers is there. -/
theorem fresh_good {h : List Fact} {e : Edit} (one : OneName h) (fresh : Fresh h e.name) (doc : e.doc = home) (un : e.undoes = none)
    (er : e.erases ≠ [] → e.author = founder) (cite : ∀ m ∈ e.permits, m ≤ e.name) (may : MayWrite h e) (back : MayReverse h e)
    (cov : ∀ m ∈ e.covers, ∃ x, Said h x ∧ x.name = m ∧ x.part = e.part) (need : ∀ m ∈ e.needs, ∃ x, Said h x ∧ x.name = m ∧ Good h x) : Good (.said e :: h) e := by
  have old : ∀ x, Said h x → x.name < e.name := fun x sx => fresh.1 x (.inl sx)
  have rl : ∀ r, Ruled (.said e :: h) r ↔ Ruled h r := fun r => ruled_said
  refine .build ⟨doc, fun k hk => ?_, cite, fun _ q => (by rw [un] at q; cases q), er⟩ (fun x sx => ⟨fun q => ?_, fun q => by rw [un] at q; cases q⟩)
    ((allowed_near fun r _ => rl r).mpr may) (fun ⟨x, sx, m, no⟩ => (recall_near fun r _ => rl r).mpr (back ?_)) (fun k hk => ?_) (fun k hk => ?_)
  · rcases List.mem_append.mp hk with q | q
    · obtain ⟨x, sx, nx, _⟩ := need k q; exact nx ▸ old x sx
    · obtain ⟨x, sx, nx, _⟩ := cov k q; exact nx ▸ old x sx
  · obtain ⟨y, sy, ny, py⟩ := cov _ q
    rcases said_cons.mp sx with rfl | sx
    · exact absurd (old y sy) (by rw [ny]; exact Nat.lt_irrefl _)
    · rw [← one.said sy sx ny]; exact py
  · exact ⟨x, (said_cons.mp sx).resolve_left fun q => no (by rw [q]), m, no⟩
  · obtain ⟨y, sy, ny, _⟩ := cov k hk; exact ⟨y, said_cons.mpr (.inr sy), ny⟩
  · obtain ⟨x, sx, nx, gx⟩ := need k hk
    exact ⟨x, said_cons.mpr (.inr sx), nx, good_after_act (one_more one fresh) gx⟩
/-- What is said of `act` by going through the rules and acts that are here. -/
theorem act_plain {me : Who} {steps : List Step} {n new : Name} (one : OneName (taken steps)) :
    let h := taken steps; let e := act me (now me [] steps) n new
    (∀ x, Said h x → x.name = n → e.part = x.part) ∧ e.permits.length ≤ 1 ∧ (∀ m ∈ e.permits, ∃ r k, Ruled h r ∧ About r me e.part k ∧ r.allow = true ∧ r.name = m) ∧
    ((e.under = 0 ∧ ∀ r, Ruled h r → About r me e.part .write → r.allow = false) ∨
      ∃ r, Ruled h r ∧ About r me e.part .write ∧ r.allow = true ∧ r.name ∈ e.permits ∧ e.under = r.turn ∧
        ∀ s, Ruled h s → About s me e.part .write → s.allow = true → s.turn ≤ r.turn) ∧
    ∀ k l, (∀ m ∈ e.permits, m ∈ l) → Allowed h me e.part .write none → Allowed h me e.part .write (some ⟨k, l, e.under⟩) := by
  intro h e
  have acts : ∀ x, Said (now me [] steps) x ↔ Said h x := fun x => live_shared me steps _ rfl
  have rl : ∀ x, Ruled (now me [] steps) x ↔ Ruled h x := fun x => live_shared me steps _ rfl
  let f : Rule → Bool := fun r => concerns r me e.part .write && r.allow
  have q := newest_spec (now me [] steps) f
  have pe : e.permits = ((newest (now me [] steps) f).map (·.name)).toList := rfl
  have ue : e.under = (newest (now me [] steps) f).elim 0 (·.turn) := rfl
  refine ⟨fun x sx nx => ?_, ?_, ?_, ?_, fun k l sub a => ?_⟩
  · show partOf (now me [] steps) n = _
    rw [← nx]; exact partOf_eq (one.fewer (live_fewer me steps)) ((acts x).mpr sx)
  all_goals cases c : newest (now me [] steps) f with
  | none =>
    rw [c] at pe ue
    first
    | (rw [pe]; first | exact Nat.zero_le _ | exact fun _ m => by cases m)
    | exact .inl ⟨ue, fun r hr ab => by
        rw [← Bool.not_eq_true]; intro al
        obtain ⟨_, e, _⟩ := q.2 r ((rl r).mpr hr) ((may_iff r).mpr ⟨ab, al⟩); rw [c] at e; cases e⟩
    | exact a.imp id fun ⟨r, st⟩ => by
        obtain ⟨_, e, _⟩ := q.2 r ((rl r).mpr st.1) ((may_iff r).mpr ⟨st.2.1, st.2.2.1⟩); rw [c] at e; cases e
  | some r =>
    rw [c] at pe ue
    have m := q.1 r c; have fr := (may_iff r).mp m.2
    first
    | (rw [pe]; first | exact Nat.le_refl _ | exact fun _ i => ⟨r, _, (rl r).mp m.1, fr.1, fr.2, (List.mem_singleton.mp i).symm⟩)
    | exact .inr ⟨r, (rl r).mp m.1, fr.1, fr.2, by rw [pe]; exact .head _, ue, fun s hs ab al => by
        obtain ⟨_, e, le⟩ := q.2 s ((rl s).mpr hs) ((may_iff s).mpr ⟨ab, al⟩); rw [c] at e; cases e; exact le⟩
    | exact a.imp id fun ⟨s, st⟩ => by
        obtain ⟨_, e, _, all⟩ := newest_stands (fun s => (may_iff s).mp) ((stands_near fun r _ => (rl r).symm) s |>.mp st) ((may_iff s).mpr ⟨st.2.1, st.2.2.1⟩)
        rw [c] at e; cases e
        exact ⟨r, ((stands_near fun r _ => rl r) r).mp (all _ fun c hc => by cases hc; exact .inl (sub _ (by rw [pe]; exact .head _)))⟩
/-- Nothing that was there before an act mentions it. -/
theorem old_unmentioned {h : List Fact} {e : Edit} (one : OneName h) (fresh : ∀ x, Said h x → x.name < e.name) {y : Edit} (sy : Said h y) (g : Good h y) :
    ¬ Mentions h y e.name := fun ⟨z, u, m⟩ =>
  absurd (Nat.lt_trans ((under_good one g u).wellMade.backwards _ m) (fresh z (u.elim (fun q => q ▸ sy) (·.2)))) (Nat.lt_irrefl _)
theorem older {h : List Fact} {new : Name} {w p} {l : List Name} (fresh : Fresh h new)
    (q : ∀ m ∈ l, ∃ r k, Ruled h r ∧ About r w p k ∧ r.allow = true ∧ r.name = m) : ∀ m ∈ l, m ≤ new := fun m hm => by
  obtain ⟨r, _, hr, _, _, e⟩ := q m hm; exact e ▸ fresh.2 r hr
theorem EDIT_15 : Ecrdt.EDIT_15 library := by
  intro steps me n new h s one fresh known
  obtain ⟨part, few, cites, newest_, may⟩ := act_plain (me := me) (n := n) (new := new) one
  have acts : ∀ x, Said s x ↔ Said h x := fun x => live_shared me steps _ rfl
  have rl : ∀ x, Ruled s x ↔ Ruled h x := fun x => live_shared me steps _ rfl
  let a := act me s n new
  let f : Rule → Bool := fun r => concerns r me a.part .read && r.allow && r.past
  have f_iff : ∀ r, f r = true ↔ (About r me a.part .read ∧ r.allow = true) ∧ r.past = true := fun r => by
    show (_ && _) = true ↔ _; rw [Bool.and_eq_true, may_iff]
  have old := fun l q => older (l := l) (p := a.part) (w := me) fresh q
  -- At most one more permission is cited: the one to read what was deleted.
  have more : (((newest s f).map (·.name)).toList.length ≤ 1) ∧ ∀ m ∈ ((newest s f).map (·.name)).toList, ∃ r k, Ruled h r ∧ About r me a.part k ∧ r.allow = true ∧
      r.name = m := by
    cases c : newest s f with
    | none => exact ⟨Nat.zero_le _, fun _ m => by cases m⟩
    | some r => have m := (newest_spec s f).1 r c; exact ⟨Nat.le_refl _, fun _ i => ⟨r, _, (rl r).mp m.1, ((f_iff r).mp m.2).1.1, ((f_iff r).mp m.2).1.2,
        (List.mem_singleton.mp i).symm⟩⟩
  have top : ∀ t, highest s a.part = some t → ∃ r, Ruled h r ∧ r.part = a.part ∧ r.turn = t := fun t e => by
    obtain ⟨r, hr, q⟩ := (highest_spec s a.part).1 t e; exact ⟨r, (rl r).mp hr, q⟩
  have final : ∀ m, (last s a.part).map (·.name) = some m → ∃ x, Said h x ∧ x.name = m ∧ x.part = a.part ∧ Accepted library h x := fun m e => by
    obtain ⟨x, e, nx⟩ := Option.map_eq_some_iff.mp e
    have m := List.mem_filter.mp (List.maxOn?_mem e)
    rw [Bool.and_eq_true, beq_iff_eq] at m; 
    exact ⟨x, (acts x).mp (mem_acts.mp m.1), nx, m.2.1, (acc h x).mpr ((ok_iff h x).mp ((ok_same acts rl x).symm.trans m.2.2))⟩
  have none_ : ∀ {α : Type} {m : α} {P : Prop}, (none : Option α) = some m → P := fun e => by cases e
  have few' : a.permits.length ≤ 2 := Nat.le_succ_of_le few
  obtain ⟨m, sm, nm⟩ := known
  have item : ∀ k ∈ [n], ∃ x, Said h x ∧ x.name = k ∧ x.part = a.part := fun k hk => ⟨m, sm, nm.trans (List.mem_singleton.mp hk).symm, (part m sm nm).symm⟩
  have hid : ∀ x, hides s n x = hides h n x := hides_same acts rl n
  have listed : ∀ q ∈ (bringBack me s n new).reverses, q.2 = n ∧ ∃ y, Said h y ∧ y.name = q.1 ∧ hides h n y = true := fun q hq => by
    obtain ⟨y, hy, e⟩ := List.mem_map.mp (List.mem_eraseDups.mp hq)
    obtain ⟨my, hy⟩ := List.mem_filter.mp hy
    exact ⟨by rw [← e], y, (acts y).mp (mem_acts.mp my), by rw [← e], (hid y).symm.trans hy⟩
  refine ⟨⟨rfl, part, final, top, few', cites, newest_⟩, ⟨⟨rfl, part, fun _ => none_, fun _ => none_, few', cites, newest_⟩, fun a => ?_⟩,
      ⟨⟨rfl, part, fun _ => none_, fun _ => none_, few', cites, newest_⟩, fun f => ?_⟩, ⟨rfl, part, fun _ => none_, top, ?_, fun m hm => ?_, ?_⟩,
      once_nodup _, fun q hq => ?_, fun a b => ?_⟩
  · rw [acc]
    exact fresh_good (e := remove me s n new) one fresh rfl rfl (fun q => absurd rfl q) (old _ cites) (may new _ (fun _ => id) a) (fun ⟨_, _, q, _⟩ => by cases q)
      (fun k hk => item k (by simpa [Edit.covers, Edit.lifts, remove, act] using hk)) (fun _ q => by cases q)
  · rw [acc]
    exact fresh_good (e := erase me s n new) one fresh rfl rfl (fun _ => f) (old _ cites) (.inl f) (fun ⟨_, _, q, _⟩ => by cases q)
      (fun k hk => item k (by simpa [Edit.covers, Edit.lifts, erase, act] using hk)) (fun _ q => by cases q)
  · show (a.permits ++ _).length ≤ 2
    rw [List.length_append]; exact Nat.add_le_add few more.1
  · exact (List.mem_append.mp hm).elim (cites m) (more.2 m)
  · exact newest_.imp id fun ⟨r, hr, ab, al, i, q⟩ => ⟨r, hr, ab, al, List.mem_append.mpr (.inl i), q⟩
  · obtain ⟨e, y, sy, ny, hy⟩ := listed q hq
    obtain ⟨a, g, l⟩ := hides_iff.mp hy
    exact ⟨e, y, sy, ny, a, (acc h y).mpr g, l⟩
  · rw [on_eq, on_eq, acc]
    let e := bringBack me s n new
    have back : MayReverse h e := fun some => (b some).imp id fun ⟨r, st, pa⟩ => by
      obtain ⟨t, et, ft, all⟩ := newest_stands (h := s) (f := f) (fun t ft => ((f_iff t).mp ft).1) ((stands_near fun r _ => (rl r).symm) r |>.mp st)
        ((f_iff r).mpr ⟨⟨st.2.1, st.2.2.1⟩, pa⟩)
      refine ⟨t, ((stands_near fun r _ => rl r) t).mp (all _ fun c hc => ?_), ((f_iff t).mp ft).2⟩
      cases hc; exact .inl (List.mem_append.mpr (.inr (by show _ ∈ ((newest s f).map (·.name)).toList; rw [et]; exact .head _)))
    have ge : Good (.said e :: h) e := fresh_good one fresh rfl rfl (fun q => absurd rfl q) (old _ fun m hm => (List.mem_append.mp hm).elim (cites m) (more.2 m))
      (may new _ (fun _ i => List.mem_append.mpr (.inl i)) a) back (fun k hk => by
      have hk : k ∈ e.lifts := by simpa [Edit.covers, e, bringBack, act] using hk
      obtain ⟨q, hq, rfl⟩ := List.mem_map.mp hk
      obtain ⟨_, y, sy, ny, hy⟩ := listed q hq
      obtain ⟨hn, g, _⟩ := hides_iff.mp hy
      have near := (g.isStraight m sm).1 (by rw [nm]; exact List.mem_append.mpr (.inl (List.mem_append.mpr (.inl hn))))
      exact ⟨y, sy, ny, near.symm.trans (part m sm nm).symm⟩) (fun _ q => by cases q)
    refine ⟨ge, fun c => ?_⟩
    have one' := one_more one fresh (e := e)
    have old : ∀ x, Said h x → x.name < e.name := fun x sx => fresh.1 x (.inl sx)
    -- Whatever was there before counts as it did.
    have before : ∀ {y}, Said h y → Good (.said e :: h) y → Good h y := fun {y} sy g => by
      refine (act_elsewhere (h := h) (x := e) ?_).1.mpr g
      rintro ⟨z, u, q⟩
      have gz := under_good one' g (under_mono (fun _ s => said_cons.mpr (.inr s)) u)
      exact absurd (Nat.lt_trans (gz.wellMade.backwards _ q) (old z (u.elim (fun q => q ▸ sy) (·.2)))) (Nat.lt_irrefl _)
    obtain ⟨mk, ne, _⟩ := cell_hidden.mp c
    obtain ⟨x, sx, nx, mx, ox⟩ := made_iff.mp mk
    refine cell_present.mpr ⟨made_iff.mpr ⟨x, said_cons.mpr (.inr sx), nx, mx, (ok_iff ..).mpr (good_after_act one' ((ok_iff ..).mp ox))⟩, ?_, ?_⟩
    · rw [← Bool.not_eq_true, erased_iff]; rintro ⟨y, sy, gy, ey⟩
      rcases said_cons.mp sy with rfl | sy
      · cases ey
      · rw [erased_iff.mpr ⟨y, sy, before sy gy, ey⟩] at ne; cases ne
    · rw [← Bool.not_eq_true, hidden_iff]; rintro ⟨y, sy, gy, hy, no⟩
      rcases said_cons.mp sy with rfl | sy
      · cases hy
      have gy := before sy gy
      refine no (lifted_iff.mpr ?_)
      by_cases l : Lifted library h y n
      · obtain ⟨z, sz, gz, q⟩ := lifted_iff.mp l
        refine ⟨z, said_cons.mpr (.inr sz), good_after_act one' gz, q.imp id fun ⟨a, b, i, t, bad, r⟩ => ⟨a, b, i, t, ?_, ?_⟩⟩
        · exact (act_elsewhere (h := upTo i h) (x := e) (mentions_upTo (old_unmentioned one old sy gy))).2.mp bad
        · exact (allowed_near fun _ _ => ruled_said).mpr r
      · refine ⟨e, said_cons.mpr (.inl rfl), ge, .inl ?_⟩
        exact List.mem_eraseDups.mpr (List.mem_map.mpr ⟨y, List.mem_filter.mpr ⟨mem_acts.mpr ((acts y).mpr sy), (hid y).trans (hides_iff.mpr ⟨hy, gy, l⟩)⟩, rfl⟩)
/-- What makes the whole refused at the root of it, going by the rules up to a number, makes it refused. -/
theorem bad_above {h k : List Fact} {i : Nat} (one : OneName k) (more : ∀ x, Said h x → Said k x) {y x : Edit} (g : Good k y) (need : x.name ∈ y.needs)
    (said : Said h x) :
    Good k x ∧ (Bad (upTo i k) x → Bad (upTo i k) y) := by
  obtain ⟨z, sz, nz, gz⟩ := g.isMet _ need
  refine ⟨one.said sz (more x said) nz ▸ gz, fun b => .rests y x need (said_upTo.mpr (more x said)) b fun v sv nv gv => ?_⟩
  exact not_both b (one.said (said_upTo.mp sv) (more x said) nv ▸ gv)
theorem under_need {h : List Fact} {y x v : Edit} (need : x.name ∈ y.needs) (said : Said h x) (u : Under h x v) : Under h y v :=
  .inr (u.elim (fun q => ⟨.here _ _ (q ▸ need), q ▸ said⟩) fun ⟨r, s⟩ => ⟨.there _ _ _ need said r, s⟩)
/-- Whatever was refused still is, going by the rules up to a number, if the later history has the same rules as before up to there. -/
theorem still_bad {h k : List Fact} {i : Nat} {p : Part} (one : OneName k) (more : ∀ x, Said h x → Said k x)
    (rl : ∀ {w j}, ∀ r, About r w p j → (Ruled h r ↔ Ruled (upTo i k) r)) {y : Edit} (b : Bad h y) : Good k y → (∀ z, Under h y z → z.part = p) → Bad (upTo i k) y := by
  induction b with
  | unmade y f => exact fun g _ => absurd g.wellMade f
  | crosses y f => exact fun g _ => absurd (fun x sx => g.isStraight x (more x sx)) f
  | denied y o no =>
    intro g near
    have pa := near y (.inl rfl)
    unfold MayWrite at no; rw [pa] at o no
    exact .denied y (pa.symm ▸ (barred_near rl).mp o) (by unfold MayWrite; rw [pa]; exact fun a => no ((allowed_near rl).mpr a))
  | rests y x need said _ _ ih =>
    intro g near
    have q := bad_above (i := i) one more g need said
    exact q.2 (ih q.1 fun v u => near v (under_need need said u))
/-- And whatever rules turn up later, it is refused going by the rules up to the refusal that did it. -/
theorem refused_then {h k : List Fact} {p : Part} (one : OneName k) (more : ∀ x, Said h x → Said k x) (grow : ∀ r, Ruled h r → Ruled k r) {y : Edit} (b : Bad h y) :
    Good k y → (∀ z, Under h y z → z.part = p) → ∃ d, Ruled h d ∧ d.allow = false ∧ d.by_ = founder ∧ d.doc = home ∧ d.part = p ∧ Bad (upTo d.turn k) y := by
  induction b with
  | unmade y f => exact fun g _ => absurd g.wellMade f
  | crosses y f => exact fun g _ => absurd (fun x sx => g.isStraight x (more x sx)) f
  | denied y o no =>
    intro _ near
    have done : ∀ d, Ruled h d → About d y.author y.part .write → d.allow = false → y.name ∉ d.known →
        (Granted (upTo d.turn k) y.author y.part .write y.cited ∨ ∀ c, y.cited = some c → c.under ≤ d.turn) →
        ∃ d, Ruled h d ∧ d.allow = false ∧ d.by_ = founder ∧ d.doc = home ∧ d.part = p ∧ Bad (upTo d.turn k) y := fun d hd ab al nk g => by
      have kd := ruled_upTo.mpr ⟨grow d hd, Nat.le_refl _⟩
      refine ⟨d, hd, al, ab.1, ab.2.1, ab.2.2.2.1.trans (near y (.inl rfl)), .denied y ⟨d, kd, ab, al, fun c hc => by cases hc; exact nk, g⟩ ?_⟩
      rintro (f | ⟨r, hr, _, _, _, no'⟩)
      · exact no (.inl f)
      · obtain ⟨c, hc, m⟩ := no' d kd ab al (ruled_upTo.mp hr).2; cases hc; exact nk m
    obtain ⟨d, hd, ab, al, nk, g | le⟩ := o
    · rcases g with f | ⟨r, hr, abr, alr, cv⟩
      · exact absurd (.inl f) no
      · -- Some refusal no older than that permission does not list the act.
        have ⟨d, hd, ab, al, le, nk⟩ : ∃ d, Ruled h d ∧ About d y.author y.part .write ∧ d.allow = false ∧ r.turn ≤ d.turn ∧ y.name ∉ d.known :=
          Classical.byContradiction fun q => no (.inr ⟨r, hr, abr, alr, cv, fun d hd ab al le => Classical.byContradiction fun m =>
              q ⟨d, hd, ab, al, le, fun i => m ⟨_, rfl, i⟩⟩⟩)
        exact done d hd ab al nk (.inl (.inr ⟨r, ruled_upTo.mpr ⟨grow r hr, le⟩, abr, alr, cv⟩))
    · exact done d hd ab al (nk _ rfl) (.inr le)
  | rests y x need said _ _ ih =>
    intro g near
    obtain ⟨d, a, b, c, e, f, bx⟩ := ih (bad_above (i := 0) one more g need said).1 fun v u => near v (under_need need said u)
    exact ⟨d, a, b, c, e, f, (bad_above one more g need said).2 bx⟩
theorem RIGHTS_11 : Ecrdt.RIGHTS_11 library := by
  refine ⟨untouched, fun steps me n new e => ?_⟩
  intro h s is
  refine ⟨?_, ?_⟩; rotate_left
  · intro reads later k ok_ ae hid had
    have rl : ∀ x, Ruled (now me [] steps) x ↔ Ruled h x := fun x => live_shared me steps _ rfl
    have ac : ∀ x, Said (now me [] steps) x ↔ Said h x := fun x => live_shared me steps _ rfl
    rw [on_eq] at hid
    obtain ⟨y, sy, gy, hy, no⟩ := hidden_iff.mp (cell_hidden.mp hid).2.2
    refine ⟨y, sy, (acc k y).mpr gy, hy, no, fun shy ry => Classical.byContradiction fun far => no (lifted_iff.mpr ?_)⟩
    have near : ∀ z, Under h y z → z.part = e.part := fun z u => Classical.byContradiction fun q => far ⟨z, u, q⟩
    have ek : Said k e := said_append.mpr (.inl (said_cons.mpr (.inl rfl)))
    have more : ∀ x, Said h x → Said k x := fun x sx => said_append.mpr (.inl (said_cons.mpr (.inr sx)))
    -- Both acts are by `me`, name the item, and state the highest number of a rule about this part.
    have ⟨au, at_, de⟩ : e.author = me ∧ (n ∈ e.needs ∨ n ∈ e.returns) ∧ e.despite = highest (now me [] steps) e.part := by
      rcases is with rfl | ⟨rfl, c⟩
      · exact ⟨rfl, .inl (.head _), rfl⟩
      · rw [on_eq] at c
        obtain ⟨x, sx, q⟩ := hidden_iff.mp (cell_hidden.mp c).2.2
        exact ⟨rfl, .inr (List.mem_map.mpr ⟨(x.name, n), List.mem_eraseDups.mpr (List.mem_map.mpr ⟨x, List.mem_filter.mpr ⟨mem_acts.mpr ((ac x).mpr sx),
          (hides_same ac rl n x).trans (hides_iff.mpr ⟨q.2.1, q.1, q.2.2⟩)⟩, rfl⟩), rfl⟩), rfl⟩
    have past : ∀ i t, highest (now me [] steps) e.part = some t → i ≤ t → Bad (upTo i k) y → Allowed (upTo i k) me e.part .read none → ∃ z, Said k z ∧ Good k z ∧
        ((y.name, n) ∈ z.reverses ∨ WentPast Bad k z y n) :=
      fun i t q le b a => ⟨e, ek, (acc k e).mp ae, .inr ⟨at_, (near y (.inl rfl)).symm, i, ⟨t, de.trans q, le⟩, b, au.symm ▸ a⟩⟩
    have top := (highest_spec (now me [] steps) e.part).2
    -- Whatever was refused was refused by some rule about this part.
    obtain ⟨d, hd, al, fo, ho, pa, b⟩ := refused_then ok_ more (fun r hr => ruled_append.mpr (.inl (ruled_said.mpr hr))) ((ref h y).mp ry) gy near
    obtain ⟨t, et, le⟩ := top d ((rl d).mpr hd) fo ho pa
    rcases had with had | had
    · -- Up to the number that the act states, the rules about this part are the ones that were here.
      have same : ∀ {w j}, ∀ r, About r w e.part j → (Ruled h r ↔ Ruled (upTo t k) r) := fun r ab => by
        rw [ruled_upTo, ruled_append, ruled_said]
        refine ⟨fun hr => ⟨.inl hr, ?_⟩, fun ⟨hr, le⟩ => hr.elim id fun hr => had r hr ab.2.2.2.1 ⟨t, de.trans et, le⟩⟩
        obtain ⟨_, e', le⟩ := top r ((rl r).mpr hr) ab.1 ab.2.1 ab.2.2.2.1; rw [et] at e'; cases e'; exact le
      exact past t t et (Nat.le_refl _) (still_bad ok_ more same ((ref h y).mp ry) gy near) ((allowed_near same).mp reads)
    · exact past _ t et le b (had d hd pa al)
  · rw [acc]; rintro rfl one fresh ⟨x, sx, nx, gx⟩ may
    obtain ⟨_, _, cites, _, mays⟩ := act_plain (me := me) (n := n) (new := new) one
    exact fresh_good (e := write me s n new) one fresh rfl rfl (fun q => absurd rfl q) (older fresh cites) (mays new _ (fun _ => id) may) (no_covers_back rfl)
      (fun _ q => by cases q) fun k hk => ⟨x, sx, nx.trans (List.mem_singleton.mp hk).symm, gx⟩
theorem COST_23 : Ecrdt.COST_23 library := by
  intro steps me more n new h s s' alike one bad quiet known
  have ac : ∀ x, Said s x ↔ Said h x := fun x => live_shared me steps _ rfl
  have rl : ∀ x, Ruled s x ↔ Ruled h x := fun x => live_shared me steps _ rfl
  have a : acts s' = acts s ++ acts more := acts_append s more
  have r : rules s' = rules s ++ rules more := rules_append s more
  have pt : partOf s' n = partOf s n := by
    obtain ⟨x, sx, nx⟩ := known
    unfold partOf; rw [a, List.find?_append]
    cases q : (acts s).find? (·.name == n) with
    | none => exact absurd (List.find?_eq_none.mp q x (mem_acts.mpr ((ac x).mpr sx))) (by simp [nx])
    | some y => rfl
  -- The founder's rules are the same.
  have new_ : ∀ {f : Rule → Bool}, (∀ d, Ruled more d → f d = false) → newest s' f = newest s f := fun {f} no => by
    have : (rules more).filter f = [] := by rw [List.filter_eq_nil_iff]; intro d hd; simp [no d (mem_rules.mp hd)]
    unfold newest; rw [r, List.filter_append, this, List.append_nil]
  have hi : highest s' = highest s := funext fun p => congrArg _ (new_ fun d hd => by simp [quiet d hd])
  have same : act me s' n new = act me s n new := by
    unfold act; rw [pt, new_ fun d hd => by simp [concerns, quiet d hd]]
  have eq : ∀ {a b}, a = b → alike a b := fun e => congrArg (fun a : Edit => { a with after := none }) e
  refine ⟨⟨?_, eq ?_, eq ?_⟩, fun free => eq ?_, fun w p t others => ?_⟩
  · show { write me s' n new with after := none } = { write me s n new with after := none }
    unfold write; rw [same, pt, hi]
  · show remove me s' n new = remove me s n new
    unfold remove; rw [same]
  · show erase me s' n new = erase me s n new
    unfold erase; rw [same]
  · show bringBack me s' n new = bringBack me s n new
    have ac' : ∀ x, Said s' x ↔ Said (h ++ more) x := fun x => by
      show Said (now me [] steps ++ more) x ↔ _; rw [said_append, said_append]; exact or_congr (ac x) Iff.rfl
    have rl' : ∀ x, Ruled s' x ↔ Ruled (h ++ more) x := fun x => by
      show Ruled (now me [] steps ++ more) x ↔ _; rw [ruled_append, ruled_append]; exact or_congr (rl x) Iff.rfl
    have bad' : ∀ x, Said more x → ¬ Good (h ++ more) x := fun x sx g => bad x sx ((acc _ x).mpr g)
    have none : (acts more).filter (hides s' n) = [] := by
      rw [List.filter_eq_nil_iff]; intro x hx q
      rw [hides_same ac' rl' n x] at q; exact bad' x (mem_acts.mp hx) (hides_iff.mp q).2.1
    have kept : (acts s).filter (hides s' n) = (acts s).filter (hides s n) := by
      refine List.filter_congr fun x hx => ?_
      have sx := (ac x).mp (mem_acts.mp hx)
      rw [hides_same ac' rl' n x, hides_same ac rl n x, Bool.eq_iff_iff, hides_iff, hides_iff]
      have both := uncounted one bad' quiet free x
      have both : Good (h ++ more) x ↔ Good h x := ⟨fun g => (both.mp ⟨said_append.mpr (.inl sx), g⟩).2, fun g => (both.mpr ⟨sx, g⟩).2⟩
      rw [both]; exact and_congr_right fun _ => and_congr_right fun g => not_congr (lifted_uncounted one bad' quiet free sx g n)
    unfold bringBack; rw [same, a, List.filter_append, none, List.append_nil, kept]
    dsimp only; rw [new_ fun d hd => by simp [concerns, quiet d hd], hi]
  · have none : (acts more).filter (fun x => x.author == w && x.part == p) = [] := by
      rw [List.filter_eq_nil_iff]; intro x hx; simp [others x (mem_acts.mp hx)]
    have d : dismiss s' w p new t = dismiss s w p new t := by unfold dismiss; rw [a, List.filter_append, none, List.append_nil]
    exact ⟨d, congrArg (fun r : Rule => { r with kind := .read }) d⟩
theorem RIGHTS_33 : Ecrdt.RIGHTS_33 library := by
  intro steps me w p new t keep h d
  refine ⟨⟨rfl, rfl, ⟨rfl, rfl, rfl, rfl, rfl⟩, rfl, rfl⟩, fun nf last e au pa nk => ?_⟩
  have cut : CutOff (.rule d :: h) e d := by
    refine ⟨ruled_cons.mpr (.inl rfl), rfl, ⟨rfl, rfl, au.symm, pa.symm, rfl⟩, nk, au ▸ nf, fun r hr ab al => ?_⟩
    rcases ruled_cons.mp hr with rfl | hr
    · exact Nat.le_refl _
    · exact last r hr (by rw [← au, ← pa]; exact ab) al
  refine ⟨fun a => cut_off cut ((acc _ e).mp a).isMay, fun q => RIGHTS_7 _ e d cut (q.imp (fun g => ?_) id)⟩
  rw [au, pa]; exact g.imp id fun ⟨r, hr, q⟩ => ⟨r, ruled_cons.mpr (.inr hr), q⟩
theorem RIGHTS_32 : Ecrdt.RIGHTS_32 library := fun steps you me r hr e =>
  mem_give (h := now you [] steps).mpr ⟨(live_shared you steps _ rfl).mpr hr, by show (holdsIn _ me r.part || r.who == me) = true; rw [e]; simp⟩

/-! ### Joining and returning -/

/-- Whoever holds a right in a part is given all its acts and rules, and nothing that is not there. -/
theorem give_part {h : List Fact} {w p k} (a : Allowed h w p k none) : (∀ x, x.part = p → (Said h x ↔ Said (library.give h w) x)) ∧
    (∀ x, Said (library.give h w) x → Said h x) ∧ ∀ r, r.part = p → (Ruled h r ↔ Ruled (library.give h w) r) := by
  have yes : holdsIn h w p = true := (holdsIn_iff h w p).mpr ⟨k, a⟩
  refine ⟨fun x px => ?_, fun x s => (mem_give.mp s).1, fun r pr => ?_⟩
  · unfold Said; rw [mem_give]; exact ⟨fun q => ⟨q, by show holdsIn h w x.part = true; rw [px]; exact yes⟩, fun q => q.1⟩
  · unfold Ruled; rw [mem_give]; exact ⟨fun q => ⟨q, by show (holdsIn h w r.part || _) = true; rw [pr, yes]; rfl⟩, fun q => q.1⟩
theorem newer_part {h : List Fact} {p : Part} {e : Edit} : Fact.newer e ∈ onlyPart h p ↔ Fact.newer e ∈ h ∧ e.part = p := by
  unfold onlyPart; rw [List.mem_filter]; simp
theorem JOIN_2 : Ecrdt.JOIN_2 library := fun h w p k a one sep => by
  have m := give_part a
  rw [on_eq, on_eq]; exact page_of one sep m.1 m.2.1 m.2.2
theorem JOIN_3 : Ecrdt.JOIN_3 library := fun h w p k a _ sep e pe near => by
  have m := give_part a
  rw [on_eq, acc, acc, ref, ref]
  have q := part_answer (fun y sy py => (sep y sy py).2) m.1 m.2.1 m.2.2 pe near
  exact ⟨q.1.symm, q.2.symm⟩
theorem JOIN_8 : Ecrdt.JOIN_8 library := by
  intro s p f m
  exact (has_iff _ _).mpr (List.mem_append.mpr (.inl ((has_iff _ _).mp m)))
theorem member_live {me w steps} : Member (now me [] steps) w ↔ Member (taken steps) w := by
  unfold Member; simp only [allowed_near fun r _ => live_shared me steps (.rule r) rfl]
theorem live_names (me w) : ∀ steps (s : List Fact), (now me s steps).filter (names w) = s.filter (names w) ++ (taken steps).filter (names w)
  | [], s => by simp [now, Library.live, taken]
  | .take p :: rest, s => by
    have := live_names me w rest (s ++ p.facts)
    rw [List.filter_append, List.append_assoc, ← List.filter_append] at this; exact this
  | .forget :: rest, s => by
    have := live_names me w rest (forget me s)
    have e : (forget me s).filter (names w) = s.filter (names w) := by
      unfold forget; rw [List.filter_filter]
      congr 1; funext f; cases f <;> simp [kept, names]
    rw [e] at this; exact this
theorem give_out {h : List Fact} {w} (out : ¬ Member h w) : give h w = (h.filter (names w)).eraseDups := by
  unfold give; congr 2; funext f
  cases f with
  | content n c s =>
    show released h w (.content n c s) = false
    rw [← Bool.not_eq_true]; intro r
    obtain ⟨x, _, _, _, _, _, ax, _⟩ := released_content.mp r
    exact out (.inr ⟨_, _, ax⟩)
  | rule r => show (holdsIn h w r.part || r.who == w) = (r.who == w); rw [no_part out]; rfl
  | said x => exact no_part out x.part
  | newer x => exact no_part out x.part
  | _ => rfl
theorem SECRET_19 : Ecrdt.SECRET_19 library := by
  refine ⟨told_only, fun a b me you w na nb e => ?_⟩
  have x := (give_out (h := now me [] a) (fun m => na (member_live.mp m))).trans (congrArg List.eraseDups (live_names me w a []))
  have y := (give_out (h := now you [] b) (fun m => nb (member_live.mp m))).trans (congrArg List.eraseDups (live_names you w b []))
  exact x.trans ((congrArg (fun l => ([] ++ l).eraseDups) e).trans y.symm)
theorem JOIN_10 : Ecrdt.JOIN_10 library := by
  intro steps you me there
  refine ⟨fun f m => live_fewer you steps f (mem_give (h := now you [] steps).mp m).1, fun p k a f m sf => ?_⟩
  have part : holdsIn (now you [] steps) me p = true := (holdsIn_iff _ _ _).mpr ⟨k, (allowed_near fun r _ => live_shared you steps (.rule r) rfl).mpr a⟩
  refine mem_give (h := now you [] steps).mpr ⟨(live_shared you steps f sf).mpr (List.mem_filter.mp m).1, ?_⟩
  cases f with
  | said x => show holdsIn _ me x.part = true; rw [(said_part.mp m).2]; exact part
  | newer x => show holdsIn _ me x.part = true; rw [(newer_part.mp m).2]; exact part
  | rule x => show (holdsIn _ me x.part || _) = true; rw [(ruled_part.mp m).2, part]; rfl
  | _ => cases sf
theorem JOIN_12 : Ecrdt.JOIN_12 library := by
  intro h w x c s sx mkd ax p m l may
  rw [on_eq] at p ⊢
  exact mem_give.mpr ⟨m, released_content.mpr ⟨x, sx, rfl, mkd, (acc h x).mp ax, l, may, p⟩⟩
/-- A device's own stored copy matches what it went through. -/
theorem pack_match (me : Who) (steps : List Step) (one : OneName (taken steps)) : Match me (library.pack (library.live me library.start steps)).facts (taken steps) := by
  have m := live_from me steps one
  have same : ∀ f, f ∈ (now me [] steps).eraseDups ↔ f ∈ now me [] steps := fun f => List.mem_eraseDups
  exact ⟨fun x => (same _).trans (m.acts x), fun r => (same _).trans (m.rules r), fun e => (same _).trans (m.newer e), fun f q => m.fewer f ((same f).mp q),
    fun n c k q => (m.content n c k q).imp (same _).mpr id, fun e c q => (m.draft e c q).imp (same _).mpr id⟩
theorem JOIN_13 : Ecrdt.JOIN_13 library := by
  intro steps me one; rw [on_eq]; exact (pack_match me steps one).alikeFor (.inl one)
/-! ### Forgetting -/

theorem AlikeFor.trans {me : Who} {s t u : List Fact} (a : AlikeFor library me s t) (b : AlikeFor library me t u) : AlikeFor library me s u :=
  { verdict := fun e => (a.verdict e).trans (b.verdict e), cell := fun n => (a.cell n).trans (b.cell n), shows := fun n c => (a.shows n c).trans (b.shows n c),
    page := fun p => (a.page p).trans (b.page p), credits := fun n w => (a.credits n w).trans (b.credits n w),
    final := fun e => (a.final e).trans (b.final e), gap := fun n => (a.gap n).trans (b.gap n), caught := fun w => (a.caught w).trans (b.caught w),
    puzzled := fun p => (a.puzzled p).trans (b.puzzled p), sealedTo := fun p w => (a.sealedTo p w).trans (b.sealedTo p w),
    give := fun w f => (a.give w f).trans (b.give w f),
    digest := fun v w f => (a.digest v w f).trans (b.digest v w f), mine := fun e c => (a.mine e c).trans (b.mine e c) }
theorem after_forget (me : Who) (h : List Fact) (later : List Parcel) :
    library.goOn (library.forget me h) later = forget me h ++ unpack later := goOn_eq _ _
theorem FORGET_2 : Ecrdt.FORGET_2 library := by
  intro h me later one; rw [on_eq, goOn_eq h, after_forget]
  exact (Match.append one (Match.refl me h).forget (.refl me (unpack later))).alikeFor (.inl one)
theorem FORGET_1 : Ecrdt.FORGET_1 library := fun h me later e one => .inl ((FORGET_2 h me later one).verdict e)
theorem MERGE_11 : Ecrdt.MERGE_11 library := by
  intro steps me later one; rw [on_eq, goOn_eq (taken steps)]
  have := (Match.append one (pack_match me steps (one.fewer fun f q => List.mem_append.mpr (.inl q))) (.refl me (unpack later))).alikeFor (.inl one)
  rwa [← goOn_eq] at this
theorem FORGET_3 : Ecrdt.FORGET_3 library := by
  intro h me f one hf; rw [on_eq]
  have same : Same (h ++ [f]) h := fun g => by
    simp only [List.mem_append, List.mem_singleton]; exact ⟨fun q => q.elim id fun e => e ▸ hf, .inl⟩
  have one' : OneName (h ++ [f]) := one.fewer fun g => (same g).mp
  exact AlikeFor.trans ((Match.append one' (Match.refl me h).forget (.refl me [f])).alikeFor (.inl one')) (Same.alikeFor same me)
theorem FORGET_4 : Ecrdt.FORGET_4 library := by
  intro h me e one; rw [on_eq, on_eq]
  exact (Match.append one (Match.refl me h).forget (.refl me [.said e])).alikeFor (.inl one)
theorem FORGET_5 : Ecrdt.FORGET_5 library := by
  intro steps me one; rw [on_eq]
  have m := live_from me steps one
  refine ⟨m.alikeFor (.inl one), fun f => ?_⟩
  show library.holds (forget me (now me [] steps)) f = library.holds (forget me (taken steps)) f
  rw [Bool.eq_iff_iff, has_iff, has_iff, mem_forget, mem_forget, kept_same (a := now me [] steps) m.acts me]
  refine ⟨fun ⟨a, b⟩ => ⟨m.fewer _ a, b⟩, fun ⟨a, b⟩ => ⟨?_, b⟩⟩
  cases f with
  | said x => exact (m.acts x).mpr a
  | rule x => exact (m.rules x).mpr a
  | newer x => exact (m.newer x).mpr a
  | content n c k => exact (m.content n c k a).resolve_right fun l => by rw [b] at l; cases l
  | draft e c => exact (m.draft e c a).resolve_right fun l => by rw [b] at l; cases l
  | junk k => cases b
theorem FORGET_6 : Ecrdt.FORGET_6 library := by
  intro a b me one; rw [on_eq]
  exact (Match.append one (live_from me a (one.fewer fun f q => List.mem_append.mpr (.inl q)))
    (pack_match me b (one.fewer fun f q => List.mem_append.mpr (.inr q)))).alikeFor (.inl one)
theorem said_forget {me h x} : Said (forget me h) x ↔ Said h x := (Match.refl me h).forget.acts x
theorem ruled_forget {me h r} : Ruled (forget me h) r ↔ Ruled h r := (Match.refl me h).forget.rules r
theorem FORGET_8 : Ecrdt.FORGET_8 library := by
  intro h me p x s _; rw [on_eq]
  exact (has_iff _ _).mpr (List.mem_append.mpr (.inl (said_forget.mpr s)))
theorem FORGET_10 : Ecrdt.FORGET_10 library := fun steps me r d hr hd c =>
  (caught_iff (now me [] steps) _).mpr ⟨r, d, (live_shared me steps _ rfl).mpr hr, (live_shared me steps _ rfl).mpr hd, rfl, c⟩
theorem FORGET_11 : Ecrdt.FORGET_11 library := by
  intro h me n c s hc lost later one
  rw [on_eq] at lost ⊢
  refine gone_not_present one (gone_mono (fun x sx => List.mem_append.mpr (.inl sx)) ?_)
  have lost : Fact.content n c s ∉ forget me h := fun m => by
    have := (has_iff (forget me h) _).mpr m
    rw [show library.holds (forget me h) _ = false from lost] at this; cases this
  refine (lost_gone (me := me) (c := c) (k := s) ?_).1
  rw [← Bool.not_eq_true]; exact fun k => lost (mem_forget.mpr ⟨hc, k⟩)
theorem FORGET_15 : Ecrdt.FORGET_15 library := by
  intro steps n c s x me silent _ e other _
  have said : ∀ y, Said (taken (.take { facts := silent.map .rule } :: steps)) y ↔ Said (taken steps) y := fun y => by simp [Said, taken]
  refine has_false (not_left (lost_content (gone_mono (fun y => (said y).mpr) (erases_gone e)) ?_))
  rw [ownWords_same said]; exact not_own e (.inr other)
theorem FORGET_16 : Ecrdt.FORGET_16 library := by
  intro steps n c s x _ _ e
  exact has_false (not_left (lost_content (erases_gone e) (not_own e (.inl e.2.2.1))))
theorem FORGET_21 : Ecrdt.FORGET_21 library := fun h me n w => by
  rw [on_eq]; exact credits_same (fun _ => said_forget) (fun _ => ruled_forget) n w

/-! ### On one's own device, and change over time -/

theorem LOCAL_1 : Ecrdt.LOCAL_1 library := by
  intro h w p c may
  let r := newest h fun r => concerns r w p .write && r.allow
  let e : Edit :=
    { name := topName h + 1 + r.elim 0 (·.name), author := w, part := p, permits := (r.map (·.name)).toList, under := r.elim 0 (·.turn), makes := true, lock := c }
  have fresh : ∀ x, Said h x → x.name < e.name := fun x s => Nat.lt_of_lt_of_le (Nat.lt_succ_of_le (le_top s)) (Nat.le_add_right _ _)
  have cited : ∀ r : Option Rule, ∀ m ∈ (r.map (·.name)).toList, m ≤ topName h + 1 + r.elim 0 (·.name)
    | none, _, hm => by cases hm
    | some r, _, hm => by rw [List.mem_singleton.mp hm]; exact Nat.le_add_left _ _
  have wm : WellMade e := ⟨rfl, by simp [e, Edit.names, Edit.covers, Edit.lifts], cited r, by simp [e], by simp [e]⟩
  let k := h ++ [Fact.said e, .content e.name c 0]
  have split : ∀ x, Said k x → Said h x ∨ x = e := fun x s => by
    rcases said_append.mp s with s | s
    · exact .inl s
    · exact .inr (by simpa [Said] using s)
  have se : Said k e := said_append.mpr (.inr (by simp [Said]))
  have rl : ∀ r, Ruled k r ↔ Ruled h r := fun r => by simp [k, Ruled]
  have g : Good k e := by
    refine .build wm (no_covers_straight wm rfl) ?_ (no_covers_back rfl) (by simp [e, Edit.covers, Edit.lifts]) (by simp [e])
    refine (allowed_near fun r _ => rl r).mpr (may.imp id fun ⟨s, st⟩ => ?_)
    obtain ⟨t, et, _, all⟩ := newest_stands (fun s => (may_iff s).mp) st ((may_iff s).mpr ⟨st.2.1, st.2.2.1⟩)
    refine ⟨t, all _ fun c hc => ?_⟩
    cases hc; exact .inl (by show _ ∈ (r.map (·.name)).toList; rw [show r = some t from et]; exact .head _)
  -- Nobody can already have hidden or erased something that did not exist.
  have untouched : ∀ y, Said k y → Good k y → e.name ∉ y.covers := by
    intro y sy gy m
    rcases split y sy with s | rfl
    · exact absurd (Nat.lt_trans (gy.wellMade.backwards _ (covers_names m)) (fresh y s)) (Nat.lt_irrefl _)
    · simp [e, Edit.covers, Edit.lifts] at m
  refine ⟨e, 0, rfl, rfl, fun x s => Nat.ne_of_lt (fresh x s), ?_⟩
  rw [on_eq]
  refine (shows_iff k e.name c).mpr ⟨cell_present.mpr ⟨made_iff.mpr ⟨e, se, rfl, rfl, (ok_iff k e).mpr g⟩, ?_, ?_⟩,
    e, 0, se, rfl, rfl, g, List.mem_append.mpr (.inr (by simp)), (Int.add_zero _).symm⟩
  · rw [← Bool.not_eq_true, erased_iff]; rintro ⟨y, sy, gy, m⟩
    exact untouched y sy gy (List.mem_append.mpr (.inr m))
  · rw [← Bool.not_eq_true, hidden_iff]; rintro ⟨y, sy, gy, m, _⟩
    exact untouched y sy gy (List.mem_append.mpr (.inl (List.mem_append.mpr (.inl m))))
theorem LOCAL_6 : Ecrdt.LOCAL_6 library := fun steps me e c one =>
  (mine_iff (h := now me [] steps)).trans ((live_from me steps one).own e c)
theorem LOCAL_7 : Ecrdt.LOCAL_7 library := by
  intro h e c; rw [on_eq, on_eq]
  exact alike_of (fun x => by simp [Said]) (fun r => by simp [Ruled]) (fun k => by simp) fun _ => by simp
theorem LOCAL_8 : Ecrdt.LOCAL_8 library := fun _ _ _ _ => rfl
theorem EVOLVE_1 : Ecrdt.EVOLVE_1 library := by
  intro steps me w e u s
  have q : Fact.newer e ∈ now me [] steps := (live_shared me steps _ rfl).mpr u.1
  exact ⟨(has_iff _ _).mpr q, List.mem_eraseDups.mpr q, fun a => mem_give (h := now me [] steps).mpr ⟨q, (holdsIn_iff _ w _).mpr
    ((holds_near fun r _ => live_shared me steps _ rfl).mpr a)⟩⟩
theorem EVOLVE_5 : Ecrdt.EVOLVE_5 library := by
  intro h p; rw [on_eq]; exact puzzled_iff
end Ecrdt.Model
