import Change
/-! The model meets the specification: edits, agreement, honest answers, carrying on. -/
namespace Ecrdt.Model
open Library

/-! ### Edits -/

theorem caught_iff (h : List Fact) (w : Who) : caught h w = true ↔ ∃ r d, Ruled h r ∧ Ruled h d ∧ r.by_ = w ∧ Contradicts r d := by
  unfold caught
  rw [someRule_iff]
  simp only [Bool.and_eq_true, someRule_iff, beq_iff_eq, clash, bne_iff_ne, Contradicts, and_assoc]
  exact ⟨fun ⟨r, hr, b, d, hd, q⟩ => ⟨r, d, hr, hd, b, q⟩, fun ⟨r, d, hr, hd, b, q⟩ => ⟨r, hr, b, d, hd, q⟩⟩
theorem EDIT_1 : Ecrdt.EDIT_1 library := by
  intro ps p k w; rw [after_eq, after_eq]
  exact Same.alike fun f => by simp [unpack]
theorem EDIT_2 : Ecrdt.EDIT_2 library := by
  intro h a m b sa sb mkd aa ab ⟨x, sx, ax, ex⟩ free
  rw [on_eq]
  have ga := (acc h a).mp aa
  refine ⟨cell_erased.mpr ⟨made_iff.mpr ⟨a, sa, rfl, mkd, (ok_iff h a).mpr ga⟩, erased_iff.mpr ⟨x, sx, (acc h x).mp ax, ex⟩⟩,
    cell_present.mpr ⟨made_iff.mpr ⟨b, sb, rfl, mkd, (ok_iff h b).mpr ((acc h b).mp ab)⟩, ?_, ?_⟩⟩
  · rw [← Bool.not_eq_true, erased_iff]; rintro ⟨y, sy, _, q⟩; exact (free y sy).2 q
  · rw [← Bool.not_eq_true, hidden_iff]; rintro ⟨y, sy, _, q, _⟩; exact (free y sy).1 q
theorem EDIT_4 : Ecrdt.EDIT_4 library := by
  intro h n; rw [on_eq]
  refine ⟨fun c => ?_, fun c => ?_⟩
  · obtain ⟨x, sx, gx, hx, no⟩ := hidden_iff.mp (cell_hidden.mp c).2.2
    exact ⟨x, sx, (acc h x).mpr gx, hx, fun y sy ay => no y sy ((acc h y).mp ay)⟩
  · obtain ⟨x, sx, gx, hx⟩ := erased_iff.mp (cell_erased.mp c).2
    exact ⟨x, sx, (acc h x).mpr gx, hx⟩
theorem sealed_iff (h : List Fact) (p : Part) (w : Who) : library.sealedTo (library.on h) p w = true ↔ Allowed h w p .read none := by
  rw [on_eq]; exact stands_iff h w p .read none
theorem EDIT_7 : Ecrdt.EDIT_7 library := by
  refine ⟨fun h e d => (ref h e).mpr (.unmade e fun w => d w.here), fun h r d => ⟨fun e => ?_, fun w => ?_, fun p w => ?_⟩⟩
  · rw [acc, acc]; exact (rule_elsewhere fun y _ ab => d ab.2.1).1.symm
  · rw [on_eq, on_eq]
    show caught _ w = caught h w
    rw [Bool.eq_iff_iff, caught_iff, caught_iff]
    constructor
    · rintro ⟨a, b, ha, hb, au, c⟩
      exact ⟨a, b, (ruled_cons.mp ha).resolve_left fun e => d (e ▸ c.2.2.2.1), (ruled_cons.mp hb).resolve_left fun e => d (e ▸ c.2.2.2.2), au, c⟩
    · rintro ⟨a, b, ha, hb, q⟩; exact ⟨a, b, ruled_cons.mpr (.inr ha), ruled_cons.mpr (.inr hb), q⟩
  · rw [Bool.eq_iff_iff, sealed_iff, sealed_iff]; exact allowed_skip fun ab => d ab.2.1
theorem EDIT_8 : Ecrdt.EDIT_8 library := fun h e x sx un au => (ref h e).mpr (.crosses e fun s => au ((s x sx).2 un))
theorem EDIT_9 : Ecrdt.EDIT_9 library := by
  intro h n live
  unfold Live at live; rw [on_eq] at live; rw [on_eq]
  have m := live_iff.mp live
  refine ⟨?_, ?_⟩
  · refine cell_erased.trans ⟨fun q => ?_, fun ⟨x, sx, ax, ex⟩ => ⟨m, erased_iff.mpr ⟨x, sx, (acc h x).mp ax, ex⟩⟩⟩
    obtain ⟨x, sx, gx, ex⟩ := erased_iff.mp q.2; exact ⟨x, sx, (acc h x).mpr gx, ex⟩
  · refine cell_present.trans ⟨fun ⟨_, ne, nh⟩ x sx ax => ⟨fun ex => ?_, fun hx => ?_⟩, fun all => ⟨m, ?_, ?_⟩⟩
    · rw [erased_iff.mpr ⟨x, sx, (acc h x).mp ax, ex⟩] at ne; cases ne
    · apply Classical.byContradiction; intro no
      rw [hidden_iff.mpr ⟨x, sx, (acc h x).mp ax, hx, fun y sy gy ry => no ⟨y, sy, (acc h y).mpr gy, ry⟩⟩] at nh; cases nh
    · rw [← Bool.not_eq_true, erased_iff]; rintro ⟨x, sx, gx, ex⟩; exact (all x sx ((acc h x).mpr gx)).1 ex
    · rw [← Bool.not_eq_true, hidden_iff]; rintro ⟨x, sx, gx, hx, no⟩
      obtain ⟨y, sy, ay, ry⟩ := (all x sx ((acc h x).mpr gx)).2 hx
      exact no y sy ((acc h y).mp ay) ry
theorem EDIT_10 : Ecrdt.EDIT_10 library := by
  intro h n w; rw [on_eq]
  show credits h n w = true ↔ _
  unfold credits; rw [made_iff]
  refine exists_congr fun x => ?_
  rw [Bool.and_eq_true, ok_iff, beq_iff_eq, acc]
theorem TYPE_1 : Ecrdt.TYPE_1 library := by
  intro h p n; rw [on_eq]
  show n ∈ page h p ↔ cell h n = .present ∧ _
  unfold page
  rw [List.mem_filter, List.mem_range, Bool.and_eq_true, beq_iff_eq, made_iff]
  have e : (∃ x, Said h x ∧ x.name = n ∧ x.makes = true ∧ (x.part == p && ok h x) = true) ↔
      ∃ x, Said h x ∧ x.name = n ∧ x.makes = true ∧ Accepted library h x ∧ x.part = p := exists_congr fun x => by
    rw [Bool.and_eq_true, beq_iff_eq, ok_iff, acc, and_comm (a := x.part = p)]
  rw [e]
  refine ⟨fun q => q.2, fun q => ⟨?_, q⟩⟩
  obtain ⟨_, x, sx, nx, _⟩ := q
  exact nx ▸ Nat.lt_succ_of_le (le_top sx)
theorem UNDO_1 : Ecrdt.UNDO_1 library := fun h e x sx un a => (((acc h e).mp a).isStraight x sx).2 un
theorem UNDO_4 : Ecrdt.UNDO_4 library := by
  intro h x d r one sx c only noErase off rev ar
  rw [on_eq] at c ⊢
  have gr := (acc _ r).mp ar
  obtain ⟨y, sy, ny, mkd, oy⟩ := made_iff.mp (cell_hidden.mp c).1
  refine cell_present.mpr ⟨made_iff.mpr ⟨y, said_cons.mpr (.inr sy), ny, mkd, (ok_iff ..).mpr (good_after_act one ((ok_iff ..).mp oy))⟩, ?_, ?_⟩
  · rw [← Bool.not_eq_true, erased_iff]; rintro ⟨z, sz, _, ez⟩
    rcases said_cons.mp sz with rfl | sz
    · exact off (List.mem_append.mpr (.inr ez))
    · exact noErase z sz ez
  · rw [← Bool.not_eq_true, hidden_iff]; rintro ⟨z, sz, _, hz, no⟩
    rcases said_cons.mp sz with rfl | sz
    · exact off (List.mem_append.mpr (.inl (List.mem_append.mpr (.inl hz))))
    · exact no r (said_cons.mpr (.inl rfl)) gr (only z sz hz ▸ rev)

/-! ### Agreement -/

theorem MERGE_1 : Ecrdt.MERGE_1 library := by
  intro ps qs s e; rw [after_eq, after_eq]; exact (Same.alike s).verdict e
theorem MERGE_2 : Ecrdt.MERGE_2 library := by
  intro ps qs s; rw [after_eq, after_eq]
  exact ⟨(Same.alike s).page, fun n => ⟨(Same.alike s).cell n, (Same.alike s).shows n, (Same.alike s).credits n⟩⟩
theorem page_sorted (h p) : (page h p).Pairwise (· < ·) := List.pairwise_lt_range.filter _
theorem pair_in {l : List Nat} (s : l.Pairwise (· < ·)) {a b : Nat} (lt : a < b) (ma : a ∈ l) (mb : b ∈ l) : [a, b].Sublist l := by
  induction l with
  | nil => cases ma
  | cons x l ih =>
    rw [List.pairwise_cons] at s
    rcases List.mem_cons.mp ma with ea | ma
    · rcases List.mem_cons.mp mb with eb | mb
      · omega
      · rw [ea]; exact (List.singleton_sublist.mpr mb).cons_cons _
    · rcases List.mem_cons.mp mb with eb | mb
      · have := s.1 a ma; omega
      · exact (ih s.2 ma mb).cons _
theorem SEQ_1 : Ecrdt.SEQ_1 library := by
  refine ⟨fun h k p a b _ s ma mb => ?_, fun h p x n _ ax need mn mx => ?_⟩
  · have q := (page_sorted (library.on h) p).sublist s
    exact pair_in (page_sorted (library.on k) p) (by simpa using q) ma mb
  · exact pair_in (page_sorted (library.on h) p) (((acc h x).mp ax).wellMade.backwards _ (needs_names need)) mn mx
theorem MERGE_3 : Ecrdt.MERGE_3 library := by
  intro ps qs s rest me; rw [after_eq, after_eq, goOn_eq, goOn_eq]
  exact Same.alikeFor (fun f => by simp [s f]) me
theorem MERGE_4 : Ecrdt.MERGE_4 library := by
  refine ⟨fun ps p sub => ?_, fun h p => ?_⟩
  · rw [after_eq, after_eq]
    refine Same.alike fun f => ?_
    have : unpack (ps ++ [p]) = unpack ps ++ p.facts := by simp [unpack]
    rw [this, List.mem_append]; exact ⟨fun q => q.elim id (sub f), .inl⟩
  · rw [on_eq]; exact List.nodup_range.filter _
theorem MERGE_5 : Ecrdt.MERGE_5 library := by
  intro a b c; rw [after_eq, after_eq]
  refine Same.alike fun f => ?_
  simp only [unpack, List.flatMap_append, List.mem_append]
  constructor
  · rintro ((q | q) | q)
    · exact .inr q
    · exact .inl (.inr q)
    · exact .inl (.inl q)
  · rintro ((q | q) | q)
    · exact .inr q
    · exact .inl (.inr q)
    · exact .inl (.inl q)
theorem MERGE_6 : Ecrdt.MERGE_6 library := by
  intro ps w k; rw [after_eq, after_eq]
  have : unpack (ps.map fun p => { p with label := w, key := k }) = unpack ps := by simp [unpack, List.flatMap_map]
  rw [this]; exact Same.alike fun _ => Iff.rfl
theorem MERGE_7 : Ecrdt.MERGE_7 library := by
  intro ps qs same; rw [after_eq, after_eq]
  exact Same.alike fun f => by simp only [unpack, List.mem_flatMap, same]
theorem has_iff (h : List Fact) (f : Fact) : library.holds h f = true ↔ f ∈ h := List.contains_iff_mem
theorem digest_iff (h : List Fact) (f : Fact) : library.digest h f = true ↔ f ∈ h.filter shared := by
  show (shared f && h.contains f) = true ↔ _
  rw [Bool.and_eq_true, List.contains_iff_mem, List.mem_filter, and_comm]
theorem digest_live (me : Who) (steps : List Step) (f : Fact) :
    library.digest (library.live me library.start steps) f = true ↔ f ∈ (taken steps).filter shared := by
  refine (digest_iff (now me [] steps) f).trans ?_
  rw [List.mem_filter, List.mem_filter]
  exact ⟨fun ⟨a, b⟩ => ⟨(live_shared me steps f b).mp a, b⟩, fun ⟨a, b⟩ => ⟨(live_shared me steps f b).mpr a, b⟩⟩
theorem MERGE_8 : Ecrdt.MERGE_8 library := by
  intro a b me you
  refine forall_congr' fun f => ?_
  rw [Bool.eq_iff_iff, digest_live, digest_live]
theorem MERGE_9 : Ecrdt.MERGE_9 library := by
  intro h x one bad free n _ live
  unfold Live at live; rw [on_eq] at live; rw [on_eq, on_eq]
  exact cell_after_uncounted one (fun g => bad ((acc _ x).mpr g)) free n (live_iff.mp live)
theorem MERGE_10 : Ecrdt.MERGE_10 library := by
  intro h k r; rw [on_eq, on_eq]
  exact Same.alike fun f => by simp [or_left_comm]
theorem said_part {h : List Fact} {p : Part} {x : Edit} : Said (onlyPart h p) x ↔ Said h x ∧ x.part = p := by
  unfold Said onlyPart; rw [List.mem_filter]; simp
theorem ruled_part {h : List Fact} {p : Part} {r : Rule} : Ruled (onlyPart h p) r ↔ Ruled h r ∧ r.part = p := by
  unfold Ruled onlyPart; rw [List.mem_filter]; simp
theorem content_part {h : List Fact} {p : Part} {n c s} : Fact.content n c s ∈ onlyPart h p ↔ Fact.content n c s ∈ h ∧ ∃ x, Said h x ∧ x.name = n ∧ x.part = p := by
  unfold onlyPart; rw [List.mem_filter]
  refine and_congr Iff.rfl ?_
  show (h.any _) = true ↔ _
  rw [List.any_eq_true]
  constructor
  · rintro ⟨f, hf, pf⟩; cases f <;> simp at pf; exact ⟨_, hf, pf⟩
  · rintro ⟨x, hx, px⟩; exact ⟨.said x, hx, by simpa using px⟩
/-- For acts in a separate part, only the acts and rules of that part matter. -/
theorem part_answer {h k : List Fact} {p : Part} (sep : ∀ y, Said h y → y.part = p → ∀ z, Said h z → z.name ∈ y.names → z.part = p)
    (acts : ∀ x, x.part = p → (Said h x ↔ Said k x)) (back : ∀ x, Said k x → Said h x) (rules : ∀ r, r.part = p → (Ruled h r ↔ Ruled k r))
    {e : Edit} (pe : e.part = p) (ne : ∀ z, Said h z → z.name ∈ e.names → z.part = p) : (Good h e ↔ Good k e) ∧ (Bad h e ↔ Bad k e) := by
  refine local_answer (fun y => y.part = p ∧ ∀ z, Said h z → z.name ∈ y.names → z.part = p)
    (fun y u x m => ⟨fun s => (acts x (u.2 x s m)).mp s, back x⟩)
    (fun y u x m s => ⟨u.2 x s (needs_names m), sep x s (u.2 x s (needs_names m))⟩) (fun y u => ?_) (fun y u => ?_) e ⟨pe, ne⟩
  · rw [u.1]; unfold Barred
    exact exists_congr fun r => ⟨fun ⟨a, b, c⟩ => ⟨(rules r b.2.2.2.1).mp a, b, c⟩, fun ⟨a, b, c⟩ => ⟨(rules r b.2.2.2.1).mpr a, b, c⟩⟩
  · unfold MayWrite; rw [u.1]; unfold Allowed
    refine or_congr Iff.rfl (exists_congr fun r => ⟨?_, ?_⟩)
    · rintro ⟨a, b, c, v, d⟩; exact ⟨(rules r b.2.2.2.1).mp a, b, c, v, fun d' hd ab => d d' ((rules d' ab.2.2.2.1).mpr hd) ab⟩
    · rintro ⟨a, b, c, v, d⟩; exact ⟨(rules r b.2.2.2.1).mpr a, b, c, v, fun d' hd ab => d d' ((rules d' ab.2.2.2.1).mp hd) ab⟩
theorem range_cut (P : Nat → Bool) (a b : Nat) (none : ∀ n, a ≤ n → P n = false) : (List.range (a + b)).filter P = (List.range a).filter P := by
  induction b with
  | zero => rfl
  | succ b ih => rw [← Nat.add_assoc, List.range_succ, List.filter_append, ih]; simp [none (a + b) (Nat.le_add_right _ _)]
/-- A part looks the same to whoever has all its acts and rules, and nothing that is not in the whole. -/
theorem page_of {h k : List Fact} {p : Part} (one : OneName h) (sep : Separate h p) (acts : ∀ x, x.part = p → (Said h x ↔ Said k x))
    (back : ∀ x, Said k x → Said h x) (rules : ∀ r, r.part = p → (Ruled h r ↔ Ruled k r)) :
    page k p = page h p ∧ ∀ n, Within h n p → cell k n = cell h n := by
  have ans : ∀ {e}, Said h e → e.part = p → (Good h e ↔ Good k e) ∧ (Bad h e ↔ Bad k e) := fun {e} se pe =>
    part_answer (fun y sy py => (sep y sy py).2) acts back rules pe (sep e se pe).2
  -- Whatever covers something in this part, and counts, is in this part itself.
  have near : ∀ {l : List Fact} {y x : Edit}, Said l x → x.part = p → Good l y → x.name ∈ y.covers → y.part = p := fun {l y x} sx px gy m =>
    ((gy.isStraight x sx).1 m).symm.trans px
  have cells : ∀ n, Within h n p → cell k n = cell h n := by
    intro n home
    have made_ : ∀ f g : Edit → Bool, (∀ x, Said h x → x.part = p → f x = g x) → made k n f = made h n g := by
      intro f g eq
      rw [Bool.eq_iff_iff, made_iff, made_iff]
      exact exists_congr fun x => ⟨fun ⟨s, nx, mkd, fx⟩ => ⟨back x s, nx, mkd, eq x (back x s) (home x (back x s) nx) ▸ fx⟩,
        fun ⟨s, nx, mkd, gx⟩ => ⟨(acts x (home x s nx)).mp s, nx, mkd, (eq x s (home x s nx)).symm ▸ gx⟩⟩
    have oks : ∀ x, Said h x → x.part = p → ok k x = ok h x := fun x s q => by
      rw [Bool.eq_iff_iff, ok_iff, ok_iff]; exact (ans s q).1.symm
    have refs : ∀ x, Said h x → x.part = p → (verdict k x).isRefused = (verdict h x).isRefused := fun x s q => by
      rw [Bool.eq_iff_iff, refused_iff, refused_iff]; exact (ans s q).2.symm
    by_cases any : ∃ x, Said h x ∧ x.name = n
    · obtain ⟨x, sx, nx⟩ := any
      have px := home x sx nx
      have sk := (acts x px).mp sx
      have to_ : ∀ {y}, Said k y → Good k y → n ∈ y.covers → Said h y ∧ Good h y ∧ y.part = p := fun {y} s g m => by
        have py := near sk px g (nx ▸ m); exact ⟨back y s, (ans (back y s) py).1.mpr g, py⟩
      have from_ : ∀ {y}, Said h y → Good h y → n ∈ y.covers → Said k y ∧ Good k y ∧ y.part = p := fun {y} s g m => by
        have py := near sx px g (nx ▸ m); exact ⟨(acts y py).mp s, (ans s py).1.mp g, py⟩
      have er : erased k n = erased h n := by
        rw [Bool.eq_iff_iff, erased_iff, erased_iff]
        refine exists_congr fun y => ⟨fun ⟨s, g, m⟩ => ?_, fun ⟨s, g, m⟩ => ?_⟩
        · have := to_ s g (List.mem_append.mpr (.inr m)); exact ⟨this.1, this.2.1, m⟩
        · have := from_ s g (List.mem_append.mpr (.inr m)); exact ⟨this.1, this.2.1, m⟩
      have hi : hidden k n = hidden h n := by
        rw [Bool.eq_iff_iff, hidden_iff, hidden_iff]
        refine exists_congr fun y => ⟨fun ⟨s, g, m, no⟩ => ?_, fun ⟨s, g, m, no⟩ => ?_⟩
        · have q := to_ s g (List.mem_append.mpr (.inl (List.mem_append.mpr (.inl m))))
          refine ⟨q.1, q.2.1, m, fun z sz gz rz => ?_⟩
          have pz := near q.1 q.2.2 gz (List.mem_append.mpr (.inl (List.mem_append.mpr (.inr rz))))
          exact no z ((acts z pz).mp sz) ((ans sz pz).1.mp gz) rz
        · have q := from_ s g (List.mem_append.mpr (.inl (List.mem_append.mpr (.inl m))))
          refine ⟨q.1, q.2.1, m, fun z sz gz rz => ?_⟩
          have pz := near q.1 q.2.2 gz (List.mem_append.mpr (.inl (List.mem_append.mpr (.inr rz))))
          exact no z (back z sz) ((ans (back z sz) pz).1.mpr gz) rz
      unfold cell
      rw [made_ _ _ oks, made_ _ _ refs, made_ _ _ (fun _ _ _ => rfl), er, hi]
    · have none : ∀ f, made h n f = false := fun f => by
        rw [← Bool.not_eq_true, made_iff]; rintro ⟨x, s, nx, _⟩; exact any ⟨x, s, nx⟩
      have none' : ∀ f, made k n f = false := fun f => by
        rw [← Bool.not_eq_true, made_iff]; rintro ⟨x, s, nx, _⟩; exact any ⟨x, back x s, nx⟩
      unfold cell; simp only [none, none']; rfl
  refine ⟨?_, cells⟩
  -- The same items are listed, and both lists go by name.
  let P (k : List Fact) (n : Nat) : Bool := cell k n == .present && made k n fun x => x.part == p && ok k x
  have same : P k = P h := by
    funext n
    by_cases home : Within h n p
    · show (cell _ n == _ && _) = (cell h n == _ && _)
      rw [cells n home]; congr 1
      rw [Bool.eq_iff_iff, made_iff, made_iff]
      refine exists_congr fun x => ?_
      simp only [Bool.and_eq_true, beq_iff_eq, ok_iff]
      constructor
      · rintro ⟨s, nx, mkd, px, g⟩; exact ⟨back x s, nx, mkd, px, (ans (back x s) px).1.mpr g⟩
      · rintro ⟨s, nx, mkd, px, g⟩; exact ⟨(acts x px).mp s, nx, mkd, px, (ans s px).1.mp g⟩
    · -- Something else has this name, so nothing in this part does.
      have no : ∀ x, Said h x → x.name = n → x.part ≠ p := fun x sx nx px => home fun y sy ny => one.said sy sx (ny.trans nx.symm) ▸ px
      have none : ∀ l : List Fact, (∀ x, Said l x → Said h x) → P l n = false := fun l sub => by
        show (_ && _) = false
        rw [Bool.and_eq_false_iff]; right
        rw [← Bool.not_eq_true, made_iff]; rintro ⟨x, s, nx, _, q⟩
        rw [Bool.and_eq_true, beq_iff_eq] at q; exact no x (sub x s) nx q.1
      rw [none k back, none h fun _ => id]
  have far : ∀ n, topName k + 1 ≤ n → P k n = false := fun n le => by
    show (_ && _) = false
    rw [Bool.and_eq_false_iff]; right
    rw [← Bool.not_eq_true, made_iff]; rintro ⟨x, s, nx, _⟩
    have := le_top s; rw [nx] at this; exact absurd (Nat.lt_of_succ_le le) (Nat.not_lt.mpr this)
  have le : topName k + 1 ≤ topName h + 1 := Nat.succ_le_succ (top_le fun x s => le_top (back x s))
  show (List.range (topName k + 1)).filter (P k) = (List.range (topName h + 1)).filter (P h)
  rw [← same, ← range_cut _ _ (topName h + 1 - (topName k + 1)) far, Nat.add_sub_of_le le]
theorem page_part {h : List Fact} {p : Part} (one : OneName h) (sep : Separate h p) :
    page (onlyPart h p) p = page h p ∧
    ∀ n, Within h n p → cell (onlyPart h p) n = cell h n ∧ ∀ c, shows (onlyPart h p) n c = shows h n c := by
  have acts : ∀ x, x.part = p → (Said h x ↔ Said (onlyPart h p) x) := fun x px => ⟨fun s => said_part.mpr ⟨s, px⟩, fun s => (said_part.mp s).1⟩
  have back : ∀ x, Said (onlyPart h p) x → Said h x := fun x s => (said_part.mp s).1
  have rules : ∀ r, r.part = p → (Ruled h r ↔ Ruled (onlyPart h p) r) := fun r pr => ⟨fun s => ruled_part.mpr ⟨s, pr⟩, fun s => (ruled_part.mp s).1⟩
  have ans : ∀ {e}, Said h e → e.part = p → (Good h e ↔ Good (onlyPart h p) e) := fun {e} se pe =>
    (part_answer (fun y sy py => (sep y sy py).2) acts back rules pe (sep e se pe).2).1
  have q := page_of one sep acts back rules
  refine ⟨q.1, fun n home => ⟨q.2 n home, fun c => ?_⟩⟩
  unfold shows; rw [q.2 n home]; congr 1
  rw [Bool.eq_iff_iff, holds_iff, holds_iff]
  refine exists_congr fun k => ⟨fun ⟨m, x, s, nx, mkd, l, g⟩ => ?_, fun ⟨m, x, s, nx, mkd, l, g⟩ => ?_⟩
  · have s' := said_part.mp s; exact ⟨(content_part.mp m).1, x, s'.1, nx, mkd, l, (ans s'.1 s'.2).mpr g⟩
  · have px := home x s nx; exact ⟨content_part.mpr ⟨m, x, s, nx, px⟩, x, said_part.mpr ⟨s, px⟩, nx, mkd, l, (ans s px).mp g⟩
theorem MERGE_12 : Ecrdt.MERGE_12 library := by
  intro h p one sep
  have q := page_part one sep
  refine ⟨fun e se pe => ?_, ?_⟩
  · rw [acc, acc]
    have g : (Said (onlyPart h p) e ∧ Good (onlyPart h p) e) ↔ Good h e := by
      have := part_answer (h := h) (k := onlyPart h p) (e := e) (p := p) (fun y sy py => (sep y sy py).2)
        (fun x px => ⟨fun s => said_part.mpr ⟨s, px⟩, fun s => (said_part.mp s).1⟩)
        (fun x s => (said_part.mp s).1) (fun r pr => ⟨fun s => ruled_part.mpr ⟨s, pr⟩, fun s => (ruled_part.mp s).1⟩) pe (sep e se pe).2
      exact ⟨fun x => this.1.mpr x.2, fun x => ⟨said_part.mpr ⟨se, pe⟩, this.1.mp x⟩⟩
    exact ⟨fun x => g.mp ⟨said_part.mpr ⟨se, pe⟩, x⟩, fun x => (g.mpr x).2⟩
  · rw [on_eq, on_eq]; exact q
theorem MERGE_13 : Ecrdt.MERGE_13 library := by
  intro h e; rw [on_eq, on_eq]
  exact verdict_same (fun x => by simp [Said, notContent]) (fun r => by simp [Ruled, notContent]) e
theorem MERGE_14 : Ecrdt.MERGE_14 library := fun h e => ⟨acc h e, ref h e⟩

/-! ### Honest answers -/

theorem KNOW_1 : Ecrdt.KNOW_1 library := by
  intro h e n hn none a
  have g := (acc h e).mp a
  rcases List.mem_append.mp hn with q | q
  · obtain ⟨x, sx, nx, _⟩ := g.isMet n q; exact none ⟨x, sx, nx⟩
  · exact none (g.isCovered n q)
theorem KNOW_2 : Ecrdt.KNOW_2 library := fun h e => (ref h e).mp
theorem KNOW_3 : Ecrdt.KNOW_3 library := by
  intro ps qs k; rw [after_eq, after_eq]
  have e : ∀ f, (∀ j, f ≠ .junk j) → (f ∈ unpack (ps ++ { facts := [.junk k] } :: qs) ↔ f ∈ unpack (ps ++ qs)) := fun f no => by
    have : unpack (ps ++ { facts := [.junk k] } :: qs) = unpack ps ++ (Fact.junk k :: unpack qs) := by simp [unpack]
    rw [this]
    have : unpack (ps ++ qs) = unpack ps ++ unpack qs := by simp [unpack]
    rw [this, List.mem_append, List.mem_append, List.mem_cons]
    exact or_congr Iff.rfl ⟨fun q => q.resolve_left (no k), .inr⟩
  exact alike_of (fun x => e _ (by simp)) (fun r => e _ (by simp)) (fun j => e _ (by simp)) fun _ => e _ (by simp)
theorem waits_iff (h : List Fact) (e : Edit) : (verdict h e).isWaiting = true ↔ ¬ Good h e ∧ ¬ Bad h e := by
  rw [← accepted_iff, ← refused_iff]
  cases verdict h e <;> simp [Verdict.isWaiting, Verdict.isRefused]
theorem no_covers_straight {h : List Fact} {e : Edit} (wm : WellMade e) (nc : e.covers = []) : Straight h e := by
  intro x _
  refine ⟨fun q => (by rw [nc] at q; cases q), fun q => ?_⟩
  have := undone_covered wm q; rw [nc] at this; cases this
theorem KNOW_4 : Ecrdt.KNOW_4 library := by
  intro h e n one wm nc may ne
  have st : Straight h e := no_covers_straight wm nc
  have rest_bad : Bad h e → ∃ x, Said h x ∧ x.name = n ∧ Bad h x := by
    intro b
    cases b with
    | unmade _ f => exact absurd wm f
    | crosses _ f => exact absurd st f
    | denied _ _ f => exact absurd may f
    | rests _ x need said bad _ => exact ⟨x, said, by simpa [ne] using need, bad⟩
  refine ⟨fun none => ?_, fun c => ?_, fun c => ?_⟩
  · unfold Waits; rw [on_eq]
    refine (waits_iff h e).mpr ⟨fun g => ?_, fun b => ?_⟩
    · obtain ⟨x, sx, nx, _⟩ := g.isMet n (by simp [ne]); exact none ⟨x, sx, nx⟩
    · obtain ⟨x, sx, nx, _⟩ := rest_bad b; exact none ⟨x, sx, nx⟩
  · rw [on_eq] at c; rw [ref]
    obtain ⟨x, sx, nx, _, rx⟩ := made_iff.mp (cell_excluded.mp c).2
    have bx := (refused_iff h x).mp rx
    exact .rests e x (by simp [ne, nx]) sx bx fun y sy ny gy => not_both bx (one.said sy sx ny ▸ gy)
  · unfold Live at c; rw [on_eq] at c; rw [acc]
    obtain ⟨x, sx, nx, _, ox⟩ := made_iff.mp (live_iff.mp c)
    refine .build wm st may (fun m hm => by rw [nc] at hm; cases hm) fun m hm => ⟨x, sx, ?_, (ok_iff h x).mp ox⟩
    rw [ne] at hm; rw [nx]; exact (List.mem_singleton.mp hm).symm
theorem verdict_unfold (h : List Fact) (e : Edit) : verdict h e =
    if e.doc != home then .refused .elsewhere
    else if !wellMade e then .refused .malformed
    else if crosses h e then .refused .falseClaim
    else if barred h e.author e.part .write e.cited && !stands h e.author e.part .write e.cited then
      .refused .notAllowed
    else if e.needs.any fun n => someAct h (fun x => x.name == n && (judge e.name h x).isRefused) &&
        !someAct h fun x => x.name == n && judge e.name h x == .accepted then .refused .restsOnRefused
    else if !granted h e.author e.part .write e.cited then .waiting .noPermissionYet
    else if e.covers.all (known h) && e.needs.all fun n => someAct h fun x => x.name == n && judge e.name h x == .accepted then .accepted
    else .waiting .missing := rfl
theorem know_5 (h : List Fact) (e : Edit) (why : Why) : verdict h e = .refused why ∨ verdict h e = .waiting why → Holds h e why := by
  rw [verdict_unfold]
  by_cases d : (e.doc != home) = true
  · rw [ite_eq_left d]; rintro (q | q) <;> cases q; show e.doc ≠ home; simpa using d
  rw [ite_eq_right d]
  by_cases w : (!wellMade e) = true
  · rw [ite_eq_left w]; rintro (q | q) <;> cases q
    intro wm; have := (wellMade_iff e).mpr wm; rw [this.2] at w; cases w
  rw [ite_eq_right w]
  have wm : WellMade e := (wellMade_iff e).mp ⟨by simpa using d, by simpa using w⟩
  by_cases c : crosses h e = true
  · rw [ite_eq_left c]; rintro (q | q) <;> cases q
    intro s; have := (crosses_iff h e).mpr s; rw [this] at c; cases c
  rw [ite_eq_right c]
  split
  · rename_i b; rintro (q | q) <;> cases q
    rw [Bool.and_eq_true, Bool.not_eq_true', ← Bool.not_eq_true, barred_iff, stands_iff] at b; exact b
  split
  · rename_i b; rintro (q | q) <;> cases q
    obtain ⟨n, hn, b⟩ := List.any_eq_true.mp b
    rw [Bool.and_eq_true] at b
    obtain ⟨x, sx, px⟩ := (someAct_iff h _).mp b.1
    rw [Bool.and_eq_true, beq_iff_eq] at px
    have m : x.name ∈ e.needs := px.1.symm ▸ hn
    exact ⟨x, sx, m, (judge_spec h _ x (wm.backwards _ (needs_names m))).2.mp px.2⟩
  split
  · rename_i b; rintro (q | q) <;> cases q
    intro g; rw [(granted_iff ..).mpr g] at b; cases b
  split
  · rintro (q | q) <;> cases q
  · rename_i b; rintro (q | q) <;> cases q
    show (∃ n ∈ e.covers, ¬ Known h n) ∨ ∃ n ∈ e.needs, ∀ x, Said h x → x.name = n → ¬ Good h x
    apply Classical.byContradiction; intro no
    apply b
    rw [Bool.and_eq_true, List.all_eq_true, List.all_eq_true]
    refine ⟨fun n hn => (known_iff h n).mpr (Classical.byContradiction fun k => no (.inl ⟨n, hn, k⟩)), fun n hn => ?_⟩
    apply Classical.byContradiction; intro k
    refine no (.inr ⟨n, hn, fun x sx nx gx => k ((someAct_iff h _).mpr ⟨x, sx, ?_⟩)⟩)
    rw [Bool.and_eq_true, beq_iff_eq, beq_iff_eq]
    exact ⟨nx, (judge_spec h _ x (wm.backwards _ (nx ▸ needs_names hn))).1.mpr gx⟩
theorem KNOW_5 : Ecrdt.KNOW_5 library := by
  intro h e why
  refine ⟨?_, fun v => ?_⟩
  · rw [on_eq]; exact know_5 h e why
  · rw [on_eq] at v
    have v : verdict h e = _ := v
    rw [verdict_unfold] at v
    repeat' split at v
    all_goals first | (cases v; done) | (injection v with v; subst v; exact ⟨by decide, by decide⟩)
def latest (h : List Fact) : Nat := h.foldr (fun f t => match f with | .rule r => max r.turn t | _ => t) 0
theorem le_latest {h : List Fact} {r : Rule} (m : Ruled h r) : r.turn ≤ latest h := by
  induction h with
  | nil => cases m
  | cons f h ih =>
    rcases List.mem_cons.mp m with e | m
    · subst e; exact Nat.le_max_left _ _
    · have := ih m
      cases f <;> simp only [latest, List.foldr_cons] at * <;> first | exact this | exact Nat.le_trans this (Nat.le_max_right _ _)
theorem cut_off {h : List Fact} {e : Edit} {d : Rule} (c : CutOff h e d) : ¬ MayWrite h e := by
  obtain ⟨hd, al, ab, nk, nf, last⟩ := c
  rintro (f | ⟨r, hr, abr, alr, _, no⟩)
  · exact nf f
  · obtain ⟨m, hm, inn⟩ := no d hd ab al (last r hr abr alr)
    cases hm; exact nk inn
theorem KNOW_6 : Ecrdt.KNOW_6 library := by
  refine ⟨fun h e a au ne => ?_, fun h e a nf => ⟨?_, ?_⟩⟩
  · rw [on_eq]
    show final h e = true
    have g := (acc h e).mp a
    unfold final
    rw [Bool.or_eq_true]; right
    rw [Bool.and_eq_true, Bool.and_eq_true, beq_iff_eq, List.isEmpty_iff, List.all_eq_true]
    exact ⟨⟨au, ne⟩, fun n hn => (known_iff h n).mpr (g.isCovered n hn)⟩
  · rw [on_eq]
    show final h e = false
    have g := (acc h e).mp a
    have w := (wellMade_iff e).mpr g.wellMade
    unfold final
    rw [w.1, w.2, (crosses_iff h e).mpr g.isStraight, show (e.author == founder) = false by simpa using nf]; rfl
  · refine ⟨[.rule (no (latest h + 1) e.author e.part)], fun k => ?_⟩
    refine cut_off (d := no (latest h + 1) e.author e.part) ⟨ruled_append.mpr (.inr (by simp [Ruled])), rfl, ⟨rfl, rfl, rfl, rfl, rfl⟩, by simp [no], nf, ?_⟩
      ((acc _ e).mp k).isMay
    intro r hr _ al
    rcases ruled_append.mp hr with hr | hr
    · exact Nat.le_succ_of_le (le_latest hr)
    · have : r = no (latest h + 1) e.author e.part := by simpa [Ruled] using hr
      rw [this] at al; cases al
theorem KNOW_7 : Ecrdt.KNOW_7 library := by
  intro h e f later one
  rw [on_eq] at f; rw [on_eq, on_eq]
  show verdict (h ++ later) e = verdict h e
  have f : final h e = true := f
  unfold final at f
  by_cases d : (e.doc != home) = true
  · rw [verdict_unfold, verdict_unfold, d]; rfl
  by_cases w : wellMade e = false
  · rw [verdict_unfold, verdict_unfold]; simp [d, w]
  have w : wellMade e = true := by simpa using w
  by_cases c : crosses h e = true
  · have c' : crosses (h ++ later) e = true := by
      unfold crosses at c ⊢
      obtain ⟨x, sx, px⟩ := (someAct_iff ..).mp c
      exact (someAct_iff ..).mpr ⟨x, said_append.mpr (.inl sx), px⟩
    rw [verdict_unfold, verdict_unfold]; simp [d, w, c, c']
  · simp only [d, w, c, Bool.not_true, Bool.or_false, Bool.false_or, Bool.and_eq_true, beq_iff_eq, List.isEmpty_iff, List.all_eq_true, and_assoc] at f
    have wm := (wellMade_iff e).mp ⟨by simpa using d, w⟩
    have st : Straight h e := (crosses_iff h e).mp (by simpa using c)
    have kn : ∀ n ∈ e.covers, Known h n := fun n hn => (known_iff h n).mp (f.2.2 n hn)
    have nn : ∀ k, ∀ n ∈ e.needs, ∃ x, Said k x ∧ x.name = n ∧ Good k x := fun k n hn => by rw [f.2.1] at hn; cases hn
    have g : Good h e := .build wm st (.inl f.1) kn (nn h)
    have g' : Good (h ++ later) e := by
      refine .build wm (fun x sx => ?_) (.inl f.1) (fun n hn => known_append (kn n hn)) (nn _)
      have back : x.name ∈ e.covers → Said h x := fun m => by
        obtain ⟨y, sy, ny⟩ := kn _ m
        rw [one.said sx (said_append.mpr (.inl sy)) ny.symm]; exact sy
      exact ⟨fun q => (st x (back q)).1 q, fun q => (st x (back (undone_covered wm q))).2 q⟩
    rw [(accepted_iff _ _).mpr g, (accepted_iff _ _).mpr g']
theorem KNOW_8 : Ecrdt.KNOW_8 library := by
  intro h n made_
  rw [on_eq]
  refine ⟨?_, ?_, ?_⟩
  · refine cell_unknown.trans ?_
    rw [← Bool.not_eq_true, made_iff]
    exact ⟨fun q x ⟨sx, nx, mkd⟩ => q ⟨x, sx, nx, mkd, rfl⟩, fun q ⟨x, sx, nx, mkd, _⟩ => q x ⟨sx, nx, mkd⟩⟩
  · unfold Live; rw [on_eq]
    refine live_iff.trans (made_iff.trans (exists_congr fun x => ?_))
    rw [ok_iff, acc]; exact ⟨fun ⟨a, b, c, d⟩ => ⟨⟨a, b, c⟩, d⟩, fun ⟨⟨a, b, c⟩, d⟩ => ⟨a, b, c, d⟩⟩
  · refine cell_excluded.trans ?_
    rw [← Bool.not_eq_true, made_iff, made_iff]
    constructor
    · rintro ⟨no, x, a, b, c, d⟩
      exact ⟨⟨x, ⟨a, b, c⟩, (ref h x).mpr ((refused_iff h x).mp d)⟩, fun y ⟨a, b, c⟩ k => no ⟨y, a, b, c, (ok_iff h y).mpr ((acc h y).mp k)⟩⟩
    · rintro ⟨⟨x, ⟨a, b, c⟩, d⟩, no⟩
      exact ⟨fun ⟨y, a, b, c, k⟩ => no y ⟨a, b, c⟩ ((acc h y).mpr ((ok_iff h y).mp k)), x, a, b, c, (refused_iff h x).mpr ((ref h x).mp d)⟩
theorem KNOW_12 : Ecrdt.KNOW_12 library := by
  intro h n; rw [on_eq]
  refine ⟨?_, fun e => rfl⟩
  show gap h n = true ↔ _
  unfold gap
  rw [Bool.and_eq_true, Bool.not_eq_true', ← Bool.not_eq_true, known_iff, someAct_iff]
  simp only [Bool.or_eq_true, beq_iff_eq, List.contains_iff_mem]

/-! ### Carrying on -/

theorem ready_good {h : List Fact} {e : Edit} (r : Ready library h e) : Good h e := by
  refine .build r.1 r.2.1 r.2.2.1 r.2.2.2.1 fun n hn => ?_
  obtain ⟨x, sx, nx, ax⟩ := r.2.2.2.2 n hn; exact ⟨x, sx, nx, (acc h x).mp ax⟩
theorem GO_1 : Ecrdt.GO_1 library := by
  refine ⟨fun h e r => (acc h e).mpr (ready_good r), fun h e x off => ?_⟩
  rw [acc, acc, ref, ref]; exact ⟨(act_elsewhere off).1.symm, (act_elsewhere off).2.symm⟩
theorem GO_3 : Ecrdt.GO_3 library := by
  intro h e lost off
  rw [acc, acc]
  refine (acts_elsewhere (fun r => ?_) (fun x s => said_append.mpr (.inr s)) fun x s no => ?_).1.symm
  · simp [Ruled]
  · rcases said_append.mp s with s | s
    · obtain ⟨y, hy, e⟩ := List.mem_map.mp s; cases e; exact (off x hy).2
    · exact absurd s no
theorem GO_4 : Ecrdt.GO_4 library := fun h e _ _ _ r => (acc h e).mpr (ready_good r)
theorem GO_5 : Ecrdt.GO_5 library := fun h e x _ _ off => (GO_1.2 h e x off).1
theorem GO_6 : Ecrdt.GO_6 library := fun h e x off => (GO_1.2 h e x off).2.mp
theorem GO_13 : Ecrdt.GO_13 library := fun h _ e _ r => (acc h e).mpr (ready_good r)
theorem GO_14 : Ecrdt.GO_14 library := by
  intro h e wm st kn nn
  refine ⟨{ yes (latest h + 1) e.author e.part with known := [e.name] }, (acc _ e).mpr (.build wm (fun x s => st x (said_rule.mp s))
    (.inr ⟨_, ruled_cons.mpr (.inl rfl), ⟨rfl, rfl, rfl, rfl, rfl⟩, rfl, fun c hc => by cases hc; exact .inr (by simp), ?_⟩) (fun n hn => ?_) (fun n hn => by rw [nn] at hn; cases hn))⟩
  · intro d hd _ al le
    rcases ruled_cons.mp hd with rfl | hd
    · cases al
    · exact absurd (Nat.le_trans le (le_latest hd)) (Nat.not_succ_le_self _)
  · obtain ⟨x, sx, nx⟩ := kn n hn; exact ⟨x, said_rule.mpr sx, nx⟩
theorem GO_15 : Ecrdt.GO_15 library := by
  intro h r d hd; rw [on_eq]
  exact (digest_iff _ _).mpr (List.mem_filter.mpr ⟨List.mem_append.mpr (.inl hd), rfl⟩)
theorem GO_16 : Ecrdt.GO_16 library := by
  intro h k p oh ok_ sh sk eq
  have a := (MERGE_12 h p oh sh).2; have b := (MERGE_12 k p ok_ sk).2
  refine ⟨by rw [← a.1, ← b.1, eq], fun n hh hk => ⟨by rw [← (a.2 n hh).1, ← (b.2 n hk).1, eq], fun c => ?_⟩⟩
  rw [← (a.2 n hh).2 c, ← (b.2 n hk).2 c, eq]
theorem GO_18 : Ecrdt.GO_18 library := by
  intro h m n c ne; rw [on_eq, on_eq]
  show shows _ n c = shows h n c
  have acts : ∀ x, Said (h.filter (notContentOf m)) x ↔ Said h x := fun x => by simp [Said, notContentOf]
  have rules : ∀ x, Ruled (h.filter (notContentOf m)) x ↔ Ruled h x := fun x => by simp [Ruled, notContentOf]
  unfold shows
  rw [cell_same acts rules]
  congr 1
  rw [Bool.eq_iff_iff, holds_iff, holds_iff]
  simp only [acts, good_same acts rules, List.mem_filter, notContentOf, bne_iff_ne, ne_eq, ne, not_false_eq_true, and_true]
end Ecrdt.Model
