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
theorem CHEAT_4 : Ecrdt.CHEAT_4 library := fun a b me you ne =>
  Classical.byContradiction fun no => ne ((MERGE_8 a b me you).mp fun f => Classical.byContradiction fun d => no ⟨f, d⟩)
theorem CHEAT_5 : Ecrdt.CHEAT_5 library := by
  intro a b e one only g; rw [acc] at g ⊢; exact good_grows one only g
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
  refine ⟨fun h e a => ((acc h e).mp a).isMay, fun h y _ sy c => ?_⟩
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
  exact (rule_elsewhere fun y _ ab => by have := ab.2.2.2.2; rw [k] at this; cases this).1.symm
theorem RIGHTS_5 : Ecrdt.RIGHTS_5 library := by
  intro ps qs s p w; rw [after_eq, after_eq]
  exact stands_same (Same.ruled s) w p .read none
theorem RIGHTS_6 : Ecrdt.RIGHTS_6 library := fun h _ _ _ c k => cut_off c ((acc h _).mp k).isMay
theorem RIGHTS_7 : Ecrdt.RIGHTS_7 library := by
  intro h e d c; rw [ref]
  exact .denied e ⟨d, c.1, c.2.2.1, c.2.1, fun m hm => by cases hm; exact c.2.2.2.1⟩ (cut_off c)
theorem known_rule {h : List Fact} {r : Rule} {n : Name} : Known (.rule r :: h) n ↔ Known h n := by
  unfold Known; simp only [said_rule]
theorem listed_stays {h : List Fact} {e : Edit} {d : Rule} (al : d.allow = false) (a : Good h e)
    (listed : ∀ y, Under h e y → About d y.author y.part .write → y.name ∈ d.known) : Good (.rule d :: h) e := by
  refine (local_good (Under h e) (fun _ _ _ _ => said_rule.symm) (fun _ u _ m s => under_closed u m s) (fun y u => ?_) e (.inl rfl)).mp a
  unfold MayWrite Allowed
  refine or_congr Iff.rfl ⟨?_, ?_⟩
  · rintro ⟨r, hr, ab, alr, cv, no⟩
    refine ⟨r, ruled_cons.mpr (.inr hr), ab, alr, cv, fun d' hd abd ald le => ?_⟩
    rcases ruled_cons.mp hd with rfl | hd
    · exact ⟨_, rfl, listed y u abd⟩
    · exact no d' hd abd ald le
  · rintro ⟨r, hr, ab, alr, cv, no⟩
    refine ⟨r, (ruled_cons.mp hr).resolve_left (fun e => ?_), ab, alr, cv, fun d' hd => no d' (ruled_cons.mpr (.inr hd))⟩
    rw [e, al] at alr; cases alr
/-- Whatever something that counts rests on counts too. -/
theorem under_good {h : List Fact} (one : OneName h) {e y : Edit} (g : Good h e) (u : Under h e y) : Good h y := by
  rcases u with rfl | ⟨r, sy⟩
  · exact g
  · generalize hn : y.name = n at r
    induction r with
    | here e n need =>
      obtain ⟨z, sz, nz, gz⟩ := g.isMet n need
      exact one.said sz sy (nz.trans hn.symm) ▸ gz
    | there e x n need said _ ih =>
      obtain ⟨z, sz, nz, gz⟩ := g.isMet _ need
      exact ih (one.said sz said nz ▸ gz) hn
theorem mem_dismissed {h : List Fact} {w p t n} : n ∈ (dismiss h w p t).known ↔ ∃ x, Said h x ∧ x.name = n ∧ x.author = w ∧ x.part = p := by
  show n ∈ List.filterMap _ h ↔ _
  rw [List.mem_filterMap]
  constructor
  · rintro ⟨f, hf, pf⟩
    cases f with
    | said x =>
      simp only [Option.ite_none_right_eq_some, Bool.and_eq_true, beq_iff_eq, Option.some.injEq] at pf
      exact ⟨x, hf, pf.2, pf.1.1, pf.1.2⟩
    | _ => cases pf
  · rintro ⟨x, sx, nx, ax, px⟩
    refine ⟨_, sx, ?_⟩
    simp only [Option.ite_none_right_eq_some, Bool.and_eq_true, beq_iff_eq, Option.some.injEq]
    exact ⟨⟨ax, px⟩, nx⟩
theorem RIGHTS_8 : Ecrdt.RIGHTS_8 library := by
  refine ⟨fun h e d al a listed => by rw [acc] at a ⊢; exact listed_stays al a listed, fun steps me w p t => ?_⟩
  have acts : ∀ x, Said (now me [] steps) x ↔ Said (taken steps) x := fun x => live_shared me steps _ rfl
  refine ⟨⟨rfl, ⟨rfl, rfl, rfl, rfl, rfl⟩, rfl⟩, fun n m => ?_, fun later e a here => ?_⟩
  · obtain ⟨x, sx, nx, ax, px⟩ := mem_dismissed.mp m
    exact ⟨x, (acts x).mp sx, nx, ax, px⟩
  · rw [acc] at a ⊢
    refine listed_stays rfl a fun y u ab => ?_
    have sy := here y u ab.2.2.1.symm ab.2.2.2.1.symm
    exact mem_dismissed.mpr ⟨y, (acts y).mpr sy, rfl, ab.2.2.1.symm, ab.2.2.2.1.symm⟩
theorem RIGHTS_9 : Ecrdt.RIGHTS_9 library := fun h e d off => by
  rw [acc, acc]; exact (rule_elsewhere fun y u ab => off y u ab.2.2.1.symm).1.symm
theorem RIGHTS_10 : Ecrdt.RIGHTS_10 library := by
  refine ⟨fun h x n one bad _ => ?_, fun h d y n sy ay off => ?_⟩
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
    have g : Good (.rule d :: h) y := (rule_elsewhere fun z u ab => off z u ab.2.2.1.symm).1.mp ((acc h y).mp ay)
    refine ⟨fun m => ?_, fun m free => ?_⟩
    · have e := erased_iff.mpr ⟨y, said_rule.mpr sy, g, m⟩
      constructor <;> intro c
      · have := (cell_present.mp c).2.1; rw [e] at this; cases this
      · have := (cell_hidden.mp c).2.1; rw [e] at this; cases this
    · intro c
      have := (cell_present.mp c).2.2
      rw [hidden_iff.mpr ⟨y, said_rule.mpr sy, g, m, fun z sz _ => free z (said_rule.mp sz)⟩] at this; cases this
theorem RIGHTS_36 : Ecrdt.RIGHTS_36 library := by
  intro h a e al off
  rw [acc, acc, ref, ref]
  have q := local_answer (h := h) (k := .rule a :: h) (Under h e) (fun _ _ _ _ => said_rule.symm) (fun _ u _ m s => under_closed u m s) (fun y u => ?_) (fun y u => ?_) e (.inl rfl)
  · exact ⟨q.1.symm, q.2.symm⟩
  · exact ⟨fun ⟨d, hd, r⟩ => ⟨d, ruled_cons.mpr (.inr hd), r⟩, fun ⟨d, hd, ab, ald, r⟩ =>
      ⟨d, (ruled_cons.mp hd).resolve_left (fun e => by rw [e, al] at ald; cases ald), ab, ald, r⟩⟩
  · refine or_congr Iff.rfl (exists_congr fun r => ⟨fun ⟨hr, ab, alr, cv, no⟩ => ⟨ruled_cons.mpr (.inr hr), ab, alr, cv, fun d hd abd ald => ?_⟩,
      fun ⟨hr, ab, alr, cv, no⟩ => ⟨(ruled_cons.mp hr).resolve_left (fun e => off y u (e ▸ ab) (e ▸ cv)), ab, alr, cv, fun d hd => no d (ruled_cons.mpr (.inr hd))⟩⟩)
    exact no d ((ruled_cons.mp hd).resolve_left (fun e => by rw [e, al] at ald; cases ald)) abd ald
theorem untouched (h : List Fact) (d a : Rule) (e : Edit) (ala : a.allow = true) (ald : d.allow = false) (lt : d.turn < a.turn)
    (off : ∀ y, Under h e y → About d y.author y.part .write → About a y.author y.part .write ∧ Covers a y.cited) :
    Accepted library (.rule d :: .rule a :: h) e ↔ Accepted library (.rule a :: h) e := by
  rw [acc, acc]
  refine local_good (Under h e) (fun _ _ _ _ => said_rule) (fun _ u _ m s => under_closed u m (said_rule.mp (said_rule.mp s))) (fun y u => ?_) e (.inl rfl)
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
  refine ⟨fun e => by rw [acc, acc]; exact (rule_elsewhere fun y _ ab => nf ab.1).1.symm, fun p w => ?_⟩
  rw [Bool.eq_iff_iff, sealed_iff, sealed_iff]; exact allowed_skip fun ab => nf ab.1
theorem RIGHTS_17 : Ecrdt.RIGHTS_17 library := by
  intro w p q nf ne
  let a : Edit := { name := 1, author := w, part := p }
  have wm : WellMade a := ⟨rfl, by simp [a, Edit.names, Edit.covers], by simp [a], by simp [a]⟩
  refine ⟨[.rule (yes 1 w p)], a, rfl, rfl, (acc _ a).mpr (.build wm (no_covers_straight wm rfl) ?_ (by simp [a, Edit.covers]) (by simp [a])), fun k => ?_⟩
  · refine .inr ⟨yes 1 w p, by simp [Ruled], ⟨rfl, rfl, rfl, rfl, rfl⟩, rfl, fun c hc => by cases hc; exact .inl rfl, fun d hd _ al _ => ?_⟩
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
  exact (accepted_iff _ e).mpr ((rule_elsewhere fun y u ab => off y u ab.2.2.1.symm).1.mp ((acc h e).mp a))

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
  fun steps me => Nat.le_trans (live_length me steps []) (Nat.le_of_eq (Nat.zero_add _))⟩

theorem swap_content (n m : Name) (c c' : Content) (s : Int) :
    swap n c' (.content m c s) = if m = n then .content m c' (c + s - c') else .content m c s := rfl
theorem swap_draft (n : Name) (e : Edit) (c c' : Content) : swap n c' (.draft e c) = if e.name = n then .draft e c' else .draft e c := rfl
theorem swap_said (n c' x) (h : List Fact) : Said (h.map (swap n c')) x ↔ Said h x := by
  unfold Said; rw [List.mem_map]
  constructor
  · rintro ⟨f, hf, e⟩
    cases f with
    | said y => exact (show Fact.said y = Fact.said x from e) ▸ hf
    | content m c s => rw [swap_content] at e; split at e <;> cases e
    | draft y c => rw [swap_draft] at e; split at e <;> cases e
    | _ => cases e
  · intro s; exact ⟨_, s, rfl⟩
theorem swap_ruled (n c' x) (h : List Fact) : Ruled (h.map (swap n c')) x ↔ Ruled h x := by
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
theorem kept_swap (h : List Fact) (me n c' f) : kept h me (swap n c' f) = kept h me f := by
  cases f with
  | content m c s => rw [swap_content]; split <;> rfl
  | draft e c => rw [swap_draft]; split <;> rfl
  | _ => rfl
/-- So a device that had other content behind the lock, and did all the same, holds the same with that content in it. -/
theorem live_swap (me n c') (steps : List Step) : ∀ s : List Fact, now me (s.map (swap n c')) (steps.map (swapStep n c')) = (now me s steps).map (swap n c') := by
  induction steps with
  | nil => intro s; rfl
  | cons t rest ih =>
    intro s
    cases t with
    | take p =>
      show now me (s.map (swap n c') ++ p.facts.map (swap n c')) _ = _
      rw [← List.map_append]; exact ih _
    | forget =>
      show now me (forget me (s.map (swap n c'))) _ = _
      have : forget me (s.map (swap n c')) = (forget me s).map (swap n c') := by
        unfold forget
        rw [kept_same (fun x => swap_said n c' x s) me, List.filter_map]
        congr 2; funext f; exact kept_swap s me n c' f
      rw [this]; exact ih _
/-- Whether something is released depends on the lock, never on what is behind it. -/
theorem released_swap (h : List Fact) (w n c' f) : released h w (swap n c' f) = released h w f := by
  cases f with
  | content m c s =>
    rw [swap_content]
    split
    · have : lockOf c' (↑c + s - ↑c') = lockOf c s := by unfold lockOf; omega
      show made h m _ = made h m _; rw [this]
    · rfl
  | draft e c => rw [swap_draft]; split <;> rfl
  | _ => rfl
theorem give_swap {h : List Fact} {w n} (c') (none : ∀ c s, Fact.content n c s ∉ give h w) : give (h.map (swap n c')) w = give h w := by
  unfold give at none ⊢
  rw [funext (released_same (fun x => swap_said n c' x h) (fun r => swap_ruled n c' r h) w), List.filter_map]
  have same : (released h w ∘ swap n c') = released h w := funext (released_swap h w n c')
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
theorem pack_wire (steps me n c') : library.wire (library.pack (library.live me library.start (steps.map (swapStep n c')))) =
    library.wire (library.pack (library.live me library.start steps)) := by
  show listed { facts := now me ([].map (swap n c')) (steps.map (swapStep n c')) } = listed { facts := now me [] steps }
  rw [live_swap]; simp [listed]
theorem SECRET_2 : Ecrdt.SECRET_2 library := by
  refine ⟨fun p h k _ _ _ _ _ => SECRET_4.1 p h k _ _, pack_wire, fun steps me w => ⟨?_, fun n c' => ?_⟩⟩
  · exact Nat.le_trans (List.length_filter_le _ _) (Nat.le_trans (live_length me steps []) (by simp))
  · show listed { facts := give (now me ([].map (swap n c')) (steps.map (swapStep n c'))) w } = listed { facts := give (now me [] steps) w }
    rw [live_swap]
    have : (give ((now me [] steps).map (swap n c')) w).length = (give (now me [] steps) w).length := by
      unfold give
      rw [funext (released_same (fun x => swap_said n c' x _) (fun r => swap_ruled n c' r _) w), List.filter_map, List.length_map]
      congr 2; exact funext (released_swap _ w n c')
    simp only [listed, this]
theorem give_live {me w n} (c') (steps : List Step) (none : Denied library (library.live me library.start steps) w n) :
    library.give (library.live me library.start (steps.map (swapStep n c'))) w = library.give (library.live me library.start steps) w := by
  show give (now me ([].map (swap n c')) (steps.map (swapStep n c'))) w = give (now me [] steps) w
  rw [live_swap]; exact give_swap c' none
theorem SECRET_8 : Ecrdt.SECRET_8 library := by
  intro h w n c s none hc guess
  refine ⟨h.map (swap n guess), c + s - guess, ?_, by omega, fun x => swap_said .., fun r => swap_ruled .., ?_⟩
  · exact List.mem_map.mpr ⟨_, hc, by simp [swap]⟩
  · unfold Denied at none; rw [on_eq] at none; rw [on_eq, on_eq]; exact give_swap guess none
theorem SECRET_9 : Ecrdt.SECRET_9 library := fun steps me _ _ n c' none t =>
  ⟨give_live c' (steps t) (none t).1, give_live c' (steps t) (none t).2, pack_wire (steps t) me n c'⟩
theorem mem_give {h : List Fact} {w f} : f ∈ library.give h w ↔ f ∈ h ∧ released h w f = true := List.mem_filter
theorem released_content {h : List Fact} {w n c s} : released h w (.content n c s) = true ↔
    ∃ x, Said h x ∧ x.name = n ∧ x.makes = true ∧ Good h x ∧ x.lock = c + s ∧ Allowed h w x.part .read none ∧ Readable library h n x.part := by
  show made h n _ = true ↔ _
  rw [made_iff]
  refine exists_congr fun x => ?_
  rw [Bool.and_eq_true, Bool.and_eq_true, Bool.and_eq_true, Bool.or_eq_true, Bool.and_eq_true, ok_iff, beq_iff_eq, beq_iff_eq, beq_iff_eq, stands_iff, and_assoc, and_assoc]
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
  unfold give
  rw [funext (released_same (open_said h) (open_ruled h) w), List.filter_filter]
  congr 1; funext f; cases f <;> simp [released, open_]
theorem shut_out (h : List Fact) (d : Rule) (hd : Ruled h d) (al : d.allow = false) (kd : d.kind = .read) (by_ : d.by_ = founder) (doc : d.doc = home) (nf : d.who ≠ founder)
    (last : ∀ r, Ruled h r → About r d.who d.part .read → r.allow = true → r.turn ≤ d.turn) : library.sealedTo (library.on h) d.part d.who = false := by
  rw [← Bool.not_eq_true, sealed_iff]
  rintro (f | ⟨r, hr, ab, alr, _, no⟩)
  · exact nf f
  · obtain ⟨m, hm, _⟩ := no d hd ⟨by_, doc, rfl, rfl, kd⟩ al (last r hr ab alr)
    cases hm
theorem SECRET_17 : Ecrdt.SECRET_17 library := by
  refine ⟨shut_out, fun steps me w p t => ⟨⟨rfl, ⟨rfl, rfl, rfl, rfl, rfl⟩, rfl⟩, fun nf last => ?_⟩⟩
  refine shut_out _ (shut [] w p t) (ruled_cons.mpr (.inl rfl)) rfl rfl rfl rfl nf fun r hr ab al => ?_
  rcases ruled_cons.mp hr with rfl | hr
  · cases al
  · exact last r hr ab al
theorem no_part {h : List Fact} {w} (out : ¬ Member h w) (p) : holdsIn h w p = false := by
  rw [← Bool.not_eq_true, holdsIn_iff]; exact fun ⟨k, a⟩ => out (.inr ⟨p, k, a⟩)
theorem SECRET_35 : Ecrdt.SECRET_35 library := by
  refine fun h w => ⟨fun x m => ?_, fun r m => ?_⟩ <;> rw [on_eq] at m <;> have m := (mem_give.mp m).2
  · exact (holdsIn_iff h w x.part).mp m
  · have m : (holdsIn h w r.part || r.who == w) = true := m
    rw [Bool.or_eq_true, beq_iff_eq] at m
    exact m.elim (fun a => .inr ((holdsIn_iff h w r.part).mp a)) .inl
theorem told_only (h : List Fact) (w : Who) (out : ¬ Member h w) : ∀ f ∈ library.give (library.on h) w, ∃ r, f = .rule r ∧ r.who = w := by
  intro f m
  rw [on_eq] at m
  obtain ⟨_, r⟩ := mem_give.mp m
  have no : member h w = false := by rw [← Bool.not_eq_true, member_iff]; exact out
  cases f with
  | said x => rw [show released h w (.said x) = holdsIn h w x.part from rfl, no_part out] at r; cases r
  | newer x => rw [show released h w (.newer x) = member h w from rfl, no] at r; cases r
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
  refine ⟨fun c k => ⟨has_false (mc c k), mc c k, fun w q => mc c k (mem_give.mp q).1⟩, fun e' c ne => ⟨has_false (md e' c ne), md e' c ne⟩, fun c' => ?_⟩
  show forget me (now me ([].map (swap n c')) (steps.map (swapStep n c'))) = forget me (now me [] steps)
  rw [live_swap]
  have : forget me ((now me [] steps).map (swap n c')) = (forget me (now me [] steps)).map (swap n c') := by
    unfold forget
    rw [kept_same (fun x => swap_said n c' x _) me, List.filter_map]
    congr 2; funext f; exact kept_swap _ me n c' f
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

theorem dismiss_swap (h : List Fact) (n c' w p t) : dismiss (h.map (swap n c')) w p t = dismiss h w p t := by
  unfold dismiss
  rw [List.filterMap_map]
  congr 2; funext f
  cases f with
  | content m c k =>
    show (match swap n c' (.content m c k) with | .said x => _ | _ => none) = none
    rw [swap_content]; by_cases h : m = n
    · rw [ite_eq_left h]
    · rw [ite_eq_right h]
  | draft x c =>
    show (match swap n c' (.draft x c) with | .said x => _ | _ => none) = none
    rw [swap_draft]; by_cases h : x.name = n
    · rw [ite_eq_left h]
    · rw [ite_eq_right h]
  | _ => rfl
theorem dismiss_open (h : List Fact) (w p t) : dismiss (h.filter open_) w p t = dismiss h w p t := by
  unfold dismiss; congr 1
  rw [List.filterMap_filter]; congr 1; funext f
  cases f <;> simp [open_]
theorem mem_refusedOn {h : List Fact} {n m} : m ∈ refusedOn h n ↔ ∃ x, Said h x ∧ x.name = m ∧ n ∈ x.hides ∧ x.part = partOf h n ∧ Bad h x := by
  unfold refusedOn
  rw [List.mem_filterMap]
  constructor
  · rintro ⟨f, hf, pf⟩
    cases f with
    | said x =>
      simp only [Option.ite_none_right_eq_some, Bool.and_eq_true, beq_iff_eq, List.contains_iff_mem, refused_iff, Option.some.injEq] at pf
      exact ⟨x, hf, pf.2, pf.1.1.1, pf.1.1.2, pf.1.2⟩
    | _ => cases pf
  · rintro ⟨x, sx, nx, hx, px, bx⟩
    refine ⟨_, sx, ?_⟩
    simp only [Option.ite_none_right_eq_some, Bool.and_eq_true, beq_iff_eq, List.contains_iff_mem, refused_iff, Option.some.injEq]
    exact ⟨⟨⟨hx, px⟩, bx⟩, nx⟩
theorem partOf_eq {h : List Fact} (one : OneName h) {x : Edit} (sx : Said h x) : partOf h x.name = x.part := by
  unfold partOf
  cases q : h.findSome? fun | .said y => if y.name == x.name then some y.part else none | _ => none with
  | none =>
    have := List.findSome?_eq_none_iff.mp q _ sx
    simp at this
  | some p =>
    obtain ⟨f, hf, e⟩ := List.exists_of_findSome?_eq_some q
    cases f with
    | said y =>
      simp only [Option.ite_none_right_eq_some, beq_iff_eq, Option.some.injEq] at e
      rw [← one.said hf sx e.1]; exact e.2.symm
    | _ => cases e
theorem everyRule_same {a b : List Fact} (s : ∀ r, Ruled a r ↔ Ruled b r) (f : Rule → Bool) : everyRule a f = everyRule b f := by
  rw [Bool.eq_iff_iff, everyRule_iff, everyRule_iff]; simp only [s]
/-- What a list of facts says first about rules does not depend on content or drafts. -/
theorem standing_of {h k : List Fact} (rules : ∀ r, Ruled h r ↔ Ruled k r) (same : ∀ f : Rule → Option Nat,
    (h.findSome? fun | .rule r => f r | _ => none) = k.findSome? fun | .rule r => f r | _ => none) (w p) : standing h w p = standing k w p := by
  unfold standing; simp only [everyRule_same rules]
  exact congrArg (·.getD 0) (same fun r => if concerns r w p .write && r.allow && everyRule k (fun d => !(concerns d w p .write && !d.allow && decide (r.turn ≤ d.turn))) then some r.turn else none)
theorem standing_swap (h : List Fact) (m c' w p) : standing (h.map (swap m c')) w p = standing h w p :=
  standing_of (fun r => swap_ruled m c' r h) (fun f => by
    rw [List.findSome?_map]; congr 1; funext x
    cases x with
    | content k c s =>
      show (match swap m c' (.content k c s) with | .rule r => _ | _ => none) = none
      rw [swap_content]; by_cases q : k = m
      · rw [ite_eq_left q]
      · rw [ite_eq_right q]
    | draft x c =>
      show (match swap m c' (.draft x c) with | .rule r => _ | _ => none) = none
      rw [swap_draft]; by_cases q : x.name = m
      · rw [ite_eq_left q]
      · rw [ite_eq_right q]
    | _ => rfl) w p
theorem standing_open (h : List Fact) (w p) : standing (h.filter open_) w p = standing h w p :=
  standing_of (open_ruled h) (fun f => by
    induction h with
    | nil => rfl
    | cons x h ih =>
      cases x with
      | draft e c => exact ih
      | rule r => show List.findSome? _ (Fact.rule r :: h.filter open_) = _; rw [List.findSome?_cons, List.findSome?_cons, ih]
      | _ => exact ih) w p
/-- Whoever may write at all may write under the permission that `standing` picks. -/
theorem standing_allowed {h : List Fact} {w p} (a : Allowed h w p .write none) (x : Name) : Allowed h w p .write (some (x, standing h w p)) := by
  refine a.imp id fun ⟨r, hr, ab, al, _, no⟩ => ?_
  have hit : ∀ r, Ruled h r → About r w p .write → r.allow = true → (∀ d, Ruled h d → About d w p .write → d.allow = false → ¬ r.turn ≤ d.turn) →
      (concerns r w p .write && r.allow && everyRule h fun d => !(concerns d w p .write && !d.allow && decide (r.turn ≤ d.turn))) = true := by
    intro r _ ab al no
    rw [Bool.and_eq_true, Bool.and_eq_true, concerns_iff, everyRule_iff]
    refine ⟨⟨ab, al⟩, fun d hd => ?_⟩
    rw [Bool.not_eq_true', ← Bool.not_eq_true, Bool.and_eq_true, Bool.and_eq_true, concerns_iff, Bool.not_eq_true', decide_eq_true_eq]
    exact fun ⟨⟨a, b⟩, c⟩ => no d hd a b c
  have no' : ∀ d, Ruled h d → About d w p .write → d.allow = false → ¬ r.turn ≤ d.turn := fun d hd abd ald le => by obtain ⟨_, q, _⟩ := no d hd abd ald le; cases q
  unfold standing
  cases q : h.findSome? fun
      | .rule r => if concerns r w p .write && r.allow && everyRule h (fun d => !(concerns d w p .write && !d.allow && decide (r.turn ≤ d.turn))) then some r.turn else none
      | _ => none with
  | none => have := List.findSome?_eq_none_iff.mp q _ hr; simp only [hit r hr ab al no', ite_true] at this; cases this
  | some t =>
    obtain ⟨f, hf, e⟩ := List.exists_of_findSome?_eq_some q
    cases f with
    | rule s =>
      simp only [Option.ite_none_right_eq_some, Bool.and_eq_true, concerns_iff, everyRule_iff, Option.some.injEq] at e
      obtain ⟨⟨⟨abs, als⟩, all⟩, rfl⟩ := e
      refine ⟨s, hf, abs, als, fun c hc => by cases hc; exact .inl rfl, fun d hd abd ald le => ?_⟩
      have := all d hd
      simp [(concerns_iff d w p .write).mpr abd, ald, le] at this
    | _ => cases e
theorem write_swap (h : List Fact) (m c' me n new) : write me (h.map (swap m c')) n new = write me h n new := by
  have p : partOf (h.map (swap m c')) n = partOf h n := by
    unfold partOf; rw [List.findSome?_map]
    congr 2; funext f
    cases f with
    | content k c s =>
      show (match swap m c' (.content k c s) with | .said y => _ | _ => none) = none
      rw [swap_content]; by_cases q : k = m
      · rw [ite_eq_left q]
      · rw [ite_eq_right q]
    | draft x c =>
      show (match swap m c' (.draft x c) with | .said y => _ | _ => none) = none
      rw [swap_draft]; by_cases q : x.name = m
      · rw [ite_eq_left q]
      · rw [ite_eq_right q]
    | _ => rfl
  have r : refusedOn (h.map (swap m c')) n = refusedOn h n := by
    unfold refusedOn; rw [List.filterMap_map]
    congr 1; funext f
    cases f with
    | said x =>
      show (if _ then _ else _) = (if _ then _ else _)
      rw [p, verdict_same (fun x => swap_said m c' x _) (fun r => swap_ruled m c' r _)]
    | content k c s =>
      show (match swap m c' (.content k c s) with | .said y => _ | _ => none) = none
      rw [swap_content]; by_cases q : k = m
      · rw [ite_eq_left q]
      · rw [ite_eq_right q]
    | draft x c =>
      show (match swap m c' (.draft x c) with | .said y => _ | _ => none) = none
      rw [swap_draft]; by_cases q : x.name = m
      · rw [ite_eq_left q]
      · rw [ite_eq_right q]
    | _ => rfl
  unfold write; rw [p, r, standing_swap]
theorem partOf_open (h : List Fact) (n) : partOf (h.filter open_) n = partOf h n := by
  unfold partOf; congr 1
  induction h with
  | nil => rfl
  | cons f h ih =>
    cases f with
    | draft e c => exact ih
    | said x =>
      show List.findSome? _ (Fact.said x :: h.filter open_) = _
      rw [List.findSome?_cons, List.findSome?_cons, ih]
    | _ => exact ih
theorem refusedOn_open (h : List Fact) (n) : refusedOn (h.filter open_) n = refusedOn h n := by
  unfold refusedOn; rw [List.filterMap_filter, partOf_open]; congr 1; funext f
  cases f with
  | said x => simp only [open_, ite_true]; rw [verdict_same (open_said h) (open_ruled h)]
  | _ => simp [open_]
theorem SECRET_7 : Ecrdt.SECRET_7 library := by
  refine ⟨fun steps _ _ _ c' none t => give_live c' (steps t) (none t), fun steps me m c' => ?_⟩
  have e : (library.live me library.start (steps.map (swapStep m c')) : List Fact) = (now me [] steps).map (swap m c') := live_swap me m c' steps []
  refine ⟨fun n new => ?_, fun w p t => ?_, fun _ _ _ _ => rfl, fun _ _ _ => rfl⟩
  · exact (congrArg (write me · n new) e).trans (write_swap _ m c' me n new)
  · exact (congrArg (dismiss · w p t) e).trans (dismiss_swap _ m c' w p t)
theorem SECRET_15 : Ecrdt.SECRET_15 library := by
  refine ⟨fun h w e c => ?_, fun steps me => ?_⟩
  · rw [on_eq, on_eq]
    refine ⟨fun m => (by have := (mem_give.mp m).2; cases this), fun f => ?_⟩
    rw [Bool.eq_iff_iff, digest_iff, digest_iff]; simp [List.filter_append, shared]
  · have e : (library.live me library.start (steps.map noDrafts) : List Fact) = (now me [] steps).filter open_ := live_open me steps []
    refine ⟨fun w => (congrArg (give · w) e).trans (give_open _ w), fun n new => (congrArg (write me · n new) e).trans ?_,
      fun w p t => (congrArg (dismiss · w p t) e).trans (dismiss_open _ w p t), fun _ _ _ _ => rfl, fun _ _ _ => rfl⟩
    unfold write; rw [partOf_open, refusedOn_open, standing_open]; rfl
theorem EDIT_15 : Ecrdt.EDIT_15 library := by
  intro steps me n new h e one on_view
  have acts : ∀ x, Said (now me [] steps) x ↔ Said h x := fun x => live_shared me steps _ rfl
  have rules : ∀ x, Ruled (now me [] steps) x ↔ Ruled h x := fun x => live_shared me steps _ rfl
  refine ⟨rfl, rfl, rfl, fun x sx nx => ?_, rfl, rfl, rfl, rfl, fun m hm => ?_, fun m q => by cases q⟩
  · show partOf (now me [] steps) n = _
    rw [← nx]; exact partOf_eq (one.fewer (live_fewer me steps)) ((acts x).mpr sx)
  · obtain ⟨x, sx, nx, hx, _, bx⟩ := mem_refusedOn.mp hm
    refine ⟨x, (acts x).mp sx, nx, hx, (ref h x).mpr ?_⟩
    have bx : Bad (now me [] steps) x := bx
    rwa [← refused_iff, verdict_same acts rules, refused_iff] at bx
theorem RIGHTS_11 : Ecrdt.RIGHTS_11 library := by
  refine ⟨untouched, fun steps me n new => ?_⟩
  intro h e one fresh on_view may
  rw [on_eq] at on_view
  have acts : ∀ x, Said (now me [] steps) x ↔ Said h x := fun x => live_shared me steps _ rfl
  have rules : ∀ x, Ruled (now me [] steps) x ↔ Ruled h x := fun x => live_shared me steps _ rfl
  have one' : OneName (now me [] steps) := one.fewer (live_fewer me steps)
  have bad : ∀ x, Bad (now me [] steps) x ↔ Bad h x := fun x => by rw [← refused_iff, ← refused_iff, verdict_same acts rules]
  obtain ⟨m, sm, nm, _, om⟩ := made_iff.mp (cell_present.mp on_view).1
  have part : e.part = m.part := by
    show partOf (now me [] steps) n = _
    rw [← nm]; exact partOf_eq one' ((acts m).mpr sm)
  have revs : ∀ k, k ∈ e.reverses → ∃ x, Said h x ∧ x.name = k ∧ x.part = e.part := fun k hk => by
    obtain ⟨x, sx, nx, _, px, _⟩ := mem_refusedOn.mp hk; exact ⟨x, (acts x).mp sx, nx, px⟩
  have cov : ∀ k, k ∈ e.covers → k ∈ e.reverses := fun k hk => by
    have : k ∈ [] ++ e.reverses ++ [] := hk
    simpa using this
  have old : ∀ x, Said h x → x.name < e.name := fun x sx => fresh x (.inl sx)
  have wm : WellMade e := by
    refine ⟨rfl, fun k hk => ?_, fun _ q => (by cases q), fun q => absurd rfl q⟩
    rcases List.mem_append.mp hk with q | q
    · have q : k = n := List.mem_singleton.mp q
      rw [q, ← nm]; exact old m sm
    · obtain ⟨x, sx, nx, _⟩ := revs k (cov k q); rw [← nx]; exact old x sx
  refine ⟨?_, fun later => ?_⟩
  · rw [acc]
    refine .build wm (fun x sx => ⟨fun q => ?_, fun q => by cases q⟩) ?_ (fun k hk => ?_) (fun k hk => ?_)
    · obtain ⟨y, sy, ny, py⟩ := revs _ (cov _ q)
      rcases said_cons.mp sx with rfl | sx
      · exact absurd (old y sy) (by rw [ny]; exact Nat.lt_irrefl _)
      · rw [← one.said sy sx ny]; exact py
    · have a := may m sm nm
      rw [← part] at a
      have a := standing_allowed ((allowed_same rules ..).mpr a) new
      exact (allowed_same (a := .said e :: h) (b := now me [] steps) (fun r => ruled_said.trans (rules r).symm) ..).mpr a
    · obtain ⟨y, sy, ny, _⟩ := revs _ (cov _ hk); exact ⟨y, said_cons.mpr (.inr sy), ny⟩
    · have q : k = n := List.mem_singleton.mp hk
      have one2 : OneName (.said e :: h) := by
        intro a b sa sb q
        have split : ∀ z, Acted (.said e :: h) z → z = e ∨ Acted h z := by
          rintro z (s | ⟨c, s⟩)
          · exact (said_cons.mp s).imp id .inl
          · exact .inr (.inr ⟨c, (List.mem_cons.mp s).resolve_left (by simp)⟩)
        rcases split a sa with rfl | sa <;> rcases split b sb with rfl | sb
        · rfl
        · exact absurd (fresh b sb) (by rw [← q]; exact Nat.lt_irrefl _)
        · exact absurd (fresh a sa) (by rw [q]; exact Nat.lt_irrefl _)
        · exact one a b sa sb q
      exact ⟨m, said_cons.mpr (.inr sm), nm.trans q.symm, good_after_act one2 ((ok_iff h m).mp om)⟩
  · intro k ok_ ae hid
    rw [on_eq] at hid
    obtain ⟨y, sy, gy, hy, no⟩ := hidden_iff.mp (cell_hidden.mp hid).2.2
    refine ⟨y, sy, (acc k y).mpr gy, hy, fun ⟨shy, ry⟩ => ?_⟩
    have ek : Said k e := said_append.mpr (.inl (said_cons.mpr (.inl rfl)))
    have mk_ : Said k m := said_append.mpr (.inl (said_cons.mpr (.inr sm)))
    refine no e ek ((acc k e).mp ae) (mem_refusedOn.mpr ⟨y, (acts y).mpr shy, rfl, hy, ?_, (bad y).mpr ((ref h y).mp ry)⟩)
    have := (gy.isStraight m mk_).1 (by rw [nm]; exact List.mem_append.mpr (.inl (List.mem_append.mpr (.inl hy))))
    exact this.symm.trans part.symm
theorem RIGHTS_33 : Ecrdt.RIGHTS_33 library := by
  intro steps me w p t keep h d
  refine ⟨⟨rfl, ⟨rfl, rfl, rfl, rfl, rfl⟩, rfl, rfl⟩, fun nf last e au pa nk => ?_⟩
  refine RIGHTS_7 _ e d ⟨ruled_cons.mpr (.inl rfl), rfl, ⟨rfl, rfl, au.symm, pa.symm, rfl⟩, nk, au ▸ nf, fun r hr ab al => ?_⟩
  rcases ruled_cons.mp hr with rfl | hr
  · exact Nat.le_refl _
  · exact last r hr (by rw [← au, ← pa]; exact ab) al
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
theorem member_of_part {h : List Fact} {w p k} (a : Allowed h w p k none) : Member h w := .inr ⟨p, k, a⟩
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
  unfold Member; simp only [allowed_same (fun r => live_shared me steps (.rule r) rfl)]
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
theorem give_out {h : List Fact} {w} (out : ¬ Member h w) : give h w = h.filter (names w) := by
  have no : member h w = false := by rw [← Bool.not_eq_true, member_iff]; exact out
  unfold give; congr 1; funext f
  cases f with
  | content n c s =>
    show released h w (.content n c s) = false
    rw [← Bool.not_eq_true]; intro r
    obtain ⟨x, _, _, _, _, _, ax, _⟩ := released_content.mp r
    exact out (.inr ⟨_, _, ax⟩)
  | rule r => show (holdsIn h w r.part || r.who == w) = (r.who == w); rw [no_part out]; rfl
  | said x => exact no_part out x.part
  | newer x => exact no
  | _ => rfl
theorem SECRET_19 : Ecrdt.SECRET_19 library := by
  refine ⟨told_only, fun a b me you w na nb e => ?_⟩
  have x := (give_out (h := now me [] a) (fun m => na (member_live.mp m))).trans (live_names me w a [])
  have y := (give_out (h := now you [] b) (fun m => nb (member_live.mp m))).trans (live_names you w b [])
  exact x.trans ((congrArg ([] ++ ·) e).trans y.symm)
theorem JOIN_10 : Ecrdt.JOIN_10 library := by
  intro steps you me there
  refine ⟨fun f m => live_fewer you steps f (mem_give (h := now you [] steps).mp m).1, fun p k a f m sf => ?_⟩
  have mem : member (now you [] steps) me = true := (member_iff _ _).mpr (member_live.mpr (member_of_part a))
  have part : holdsIn (now you [] steps) me p = true := (holdsIn_iff _ _ _).mpr ⟨k, (allowed_same (fun r => live_shared you steps (.rule r) rfl) ..).mpr a⟩
  refine mem_give (h := now you [] steps).mpr ⟨(live_shared you steps f sf).mpr (List.mem_filter.mp m).1, ?_⟩
  cases f with
  | said x => show holdsIn _ me x.part = true; rw [(said_part.mp m).2]; exact part
  | newer x => exact mem
  | rule x => show (holdsIn _ me x.part || _) = true; rw [(ruled_part.mp m).2, part]; rfl
  | _ => cases sf
theorem JOIN_12 : Ecrdt.JOIN_12 library := by
  intro h w x c s sx mkd ax p m l may
  rw [on_eq] at p ⊢
  exact mem_give.mpr ⟨m, released_content.mpr ⟨x, sx, rfl, mkd, (acc h x).mp ax, l, may, p⟩⟩
theorem from_pack (w : Who) (steps : List Step) (later : List Parcel) :
    library.goOn (library.take library.start (library.pack (library.live w library.start steps))) later = [] ++ now w [] steps ++ unpack later := goOn_eq _ _
theorem JOIN_13 : Ecrdt.JOIN_13 library := by
  intro steps me one; rw [on_eq]
  have := (live_from me steps one).alikeFor (.inl one)
  exact this

/-! ### Forgetting -/

theorem AlikeFor.trans {me : Who} {s t u : List Fact} (a : AlikeFor library me s t) (b : AlikeFor library me t u) : AlikeFor library me s u :=
  { verdict := fun e => (a.verdict e).trans (b.verdict e), cell := fun n => (a.cell n).trans (b.cell n), shows := fun n c => (a.shows n c).trans (b.shows n c),
    page := fun p => (a.page p).trans (b.page p), credits := fun n w => (a.credits n w).trans (b.credits n w),
    final := fun e => (a.final e).trans (b.final e), gap := fun n => (a.gap n).trans (b.gap n), caught := fun w => (a.caught w).trans (b.caught w),
    puzzled := a.puzzled.trans b.puzzled, sealedTo := fun p w => (a.sealedTo p w).trans (b.sealedTo p w), give := fun w f => (a.give w f).trans (b.give w f),
    digest := fun f => (a.digest f).trans (b.digest f), mine := fun e c => (a.mine e c).trans (b.mine e c) }
theorem after_forget (me : Who) (h : List Fact) (later : List Parcel) :
    library.goOn (library.forget me h) later = forget me h ++ unpack later := goOn_eq _ _
theorem FORGET_2 : Ecrdt.FORGET_2 library := by
  intro h me later one; rw [on_eq, goOn_eq h, after_forget]
  exact (Match.append one (Match.refl me h).forget (.refl me (unpack later))).alikeFor (.inl one)
theorem FORGET_1 : Ecrdt.FORGET_1 library := fun h me later e one => .inl ((FORGET_2 h me later one).verdict e)
theorem MERGE_11 : Ecrdt.MERGE_11 library := by
  intro steps me later one; rw [on_eq, goOn_eq (taken steps), from_pack]
  exact (Match.append one (live_from me steps (one.fewer fun f q => List.mem_append.mpr (.inl q))) (.refl me (unpack later))).alikeFor (.inl one)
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
    (live_from me b (one.fewer fun f q => List.mem_append.mpr (.inr q)))).alikeFor (.inl one)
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
  let e : Edit := { name := topName h + 1, author := w, part := p, under := standing h w p, makes := true, lock := c }
  have fresh : ∀ x, Said h x → x.name < e.name := fun x s => Nat.lt_succ_of_le (le_top s)
  have wm : WellMade e := ⟨rfl, by simp [e, Edit.names, Edit.covers], by simp [e], by simp [e]⟩
  let k := h ++ [Fact.said e, .content e.name c 0]
  have split : ∀ x, Said k x → Said h x ∨ x = e := fun x s => by
    rcases said_append.mp s with s | s
    · exact .inl s
    · exact .inr (by simpa [Said] using s)
  have se : Said k e := said_append.mpr (.inr (by simp [Said]))
  have rl : ∀ r, Ruled k r ↔ Ruled h r := fun r => by simp [k, Ruled]
  have g : Good k e := by
    refine .build wm (no_covers_straight wm rfl) ?_ (by simp [e, Edit.covers]) (by simp [e])
    exact (allowed_same rl ..).mpr (standing_allowed may _)
  -- Nobody can already have hidden or erased something that did not exist.
  have untouched : ∀ y, Said k y → Good k y → e.name ∉ y.covers := by
    intro y sy gy m
    rcases split y sy with s | rfl
    · exact absurd (Nat.lt_trans (gy.wellMade.backwards _ (covers_names m)) (fresh y s)) (Nat.lt_irrefl _)
    · simp [e, Edit.covers] at m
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
  intro steps me w k m s
  have q : Fact.newer k ∈ now me [] steps := (live_shared me steps _ rfl).mpr m
  exact ⟨(has_iff _ _).mpr q, q, fun mem => mem_give (h := now me [] steps).mpr ⟨q, (member_iff _ w).mpr (member_live.mpr mem)⟩⟩
theorem EVOLVE_5 : Ecrdt.EVOLVE_5 library := by
  intro h; rw [on_eq]
  show puzzled h = true ↔ _
  unfold puzzled; rw [List.any_eq_true]
  constructor
  · rintro ⟨f, hf, pf⟩; cases f <;> simp at pf; exact ⟨_, hf⟩
  · rintro ⟨k, hk⟩; exact ⟨_, hk, rfl⟩
end Ecrdt.Model
