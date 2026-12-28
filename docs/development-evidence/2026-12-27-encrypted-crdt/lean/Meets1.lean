import Change
/-! The model meets the specification: edits, agreement, honest answers, carrying on. -/
namespace Ecrdt.Model
open Library

/-! ### Edits -/

theorem clash_iff (r d : Rule) : clash r d = true ↔ Contradicts r d := by
  simp only [clash, Contradicts, Bool.and_eq_true, beq_iff_eq, bne_iff_ne, Bool.not_eq_true', ← Bool.not_eq_true, List.contains_iff_mem, and_assoc]
theorem clashes_iff (h : List Fact) (w : Who) : clashes h w = true ↔ ∃ r d, Ruled h r ∧ Ruled h d ∧ r.by_ = w ∧ Contradicts r d := by
  unfold clashes
  rw [someRule_iff]
  simp only [Bool.and_eq_true, someRule_iff, beq_iff_eq, clash_iff]
  exact ⟨fun ⟨r, hr, b, d, hd, q⟩ => ⟨r, d, hr, hd, b, q⟩, fun ⟨r, d, hr, hd, b, q⟩ => ⟨r, hr, b, d, hd, q⟩⟩
theorem EDIT_1 : Ecrdt.EDIT_1 library := by
  intro ps p k w
  exact after_alike fun f => by simp [unpack]
theorem EDIT_2 : Ecrdt.EDIT_2 library := by
  intro h a m b sa sb mkd aa ab ⟨x, sx, ax, ex⟩ free
  as_here
  have ga := (acc h a).mp aa
  refine ⟨cell_erased.mpr ⟨made_iff.mpr ⟨a, sa, rfl, mkd, (ok_iff h a).mpr ga⟩, erased_iff.mpr ⟨x, sx, (acc h x).mp ax, ex⟩⟩,
    cell_present.mpr ⟨made_iff.mpr ⟨b, sb, rfl, mkd, (ok_iff h b).mpr ((acc h b).mp ab)⟩, ?_, ?_⟩⟩
  · rw [← Bool.not_eq_true, erased_iff]; rintro ⟨y, sy, _, q⟩; exact (free y sy).2 q
  · rw [← Bool.not_eq_true, hidden_iff]; rintro ⟨y, sy, _, q, _⟩; exact (free y sy).1 q
theorem EDIT_4 : Ecrdt.EDIT_4 library := by
  intro h n; as_here
  refine ⟨fun c => ?_, fun c => ?_⟩
  · obtain ⟨x, sx, gx, hx, no⟩ := hidden_iff.mp (cell_hidden.mp c).2.2
    exact ⟨x, sx, (acc h x).mpr gx, hx, fun l => no (lifted_iff.mp l)⟩
  · obtain ⟨x, sx, gx, hx⟩ := erased_iff.mp (cell_erased.mp c).2
    exact ⟨x, sx, (acc h x).mpr gx, hx⟩
theorem sealed_iff (h : List Fact) (p : Part) (w : Who) : library.sealedTo (library.on h) p w = true ↔ Allowed h w p .read none := by
  as_here; exact stands_iff h w p .read none
theorem EDIT_7 : Ecrdt.EDIT_7 library := by
  refine ⟨fun h e d => (ref h e).mpr (.unmade e fun w => d w.here), fun h k f me d => ?_⟩
  rw [on_eq, on_eq]; refine Same.alikeFor (fun g => ?_) me
  simp only [mem_ours, List.mem_append, List.mem_cons]
  refine and_congr_left fun q => or_congr Iff.rfl (or_iff_right fun e => ?_)
  rw [e, d] at q; cases q
theorem EDIT_8 : Ecrdt.EDIT_8 library := fun h e x sx un au => (ref h e).mpr (.crosses e fun s => au ((s x sx).2 un))
theorem EDIT_9 : Ecrdt.EDIT_9 library := by
  intro h n live
  unfold Live at live; as_here at live; as_here
  have m := live_iff.mp live
  refine ⟨?_, ?_⟩
  · refine cell_erased.trans ⟨fun q => ?_, fun ⟨x, sx, ax, ex⟩ => ⟨m, erased_iff.mpr ⟨x, sx, (acc h x).mp ax, ex⟩⟩⟩
    obtain ⟨x, sx, gx, ex⟩ := erased_iff.mp q.2; exact ⟨x, sx, (acc h x).mpr gx, ex⟩
  · refine cell_present.trans ⟨fun ⟨_, ne, nh⟩ x sx ax => ⟨fun ex => ?_, fun hx => ?_⟩, fun all => ⟨m, ?_, ?_⟩⟩
    · rw [erased_iff.mpr ⟨x, sx, (acc h x).mp ax, ex⟩] at ne; cases ne
    · apply Classical.byContradiction; intro no
      rw [hidden_iff.mpr ⟨x, sx, (acc h x).mp ax, hx, fun l => no (lifted_iff.mpr l)⟩] at nh; cases nh
    · rw [← Bool.not_eq_true, erased_iff]; rintro ⟨x, sx, gx, ex⟩; exact (all x sx ((acc h x).mpr gx)).1 ex
    · rw [← Bool.not_eq_true, hidden_iff]; rintro ⟨x, sx, gx, hx, no⟩
      exact no (lifted_iff.mp ((all x sx ((acc h x).mpr gx)).2 hx))
theorem EDIT_10 : Ecrdt.EDIT_10 library := by
  intro h n w; as_here
  show credits h n w = true ↔ _
  unfold credits; rw [made_iff]
  refine exists_congr fun x => ?_
  rw [Bool.and_eq_true, ok_iff, beq_iff_eq, acc]
theorem TYPE_1 : Ecrdt.TYPE_1 library := by
  intro h p n; as_here
  rw [mem_page]; simp only [acc, and_comm (a := _ = p)]
theorem UNDO_1 : Ecrdt.UNDO_1 library := fun h e x sx un a => (((acc h e).mp a).isStraight x sx).2 un
theorem UNDO_4 : Ecrdt.UNDO_4 library := by
  intro h x d r one sx c only noErase off rev ar
  as_here at c ⊢
  have gr := (acc _ r).mp ar
  obtain ⟨y, sy, ny, mkd, oy⟩ := made_iff.mp (cell_hidden.mp c).1
  refine cell_present.mpr ⟨made_iff.mpr ⟨y, said_cons.mpr (.inr sy), ny, mkd, (ok_iff ..).mpr (good_after_act one ((ok_iff ..).mp oy))⟩, ?_, ?_⟩
  · rw [← Bool.not_eq_true, erased_iff]; rintro ⟨z, sz, _, ez⟩
    rcases said_cons.mp sz with ⟨rfl, _⟩ | sz
    · exact off (List.mem_append.mpr (.inr ez))
    · exact noErase z sz ez
  · rw [← Bool.not_eq_true, hidden_iff]; rintro ⟨z, sz, _, hz, no⟩
    rcases said_cons.mp sz with ⟨rfl, _⟩ | sz
    · exact off (List.mem_append.mpr (.inl (List.mem_append.mpr (.inl hz))))
    · exact no ⟨r, said_cons.mpr (.inl ⟨rfl, gr.wellMade.here⟩), gr, .inl (only z sz hz ▸ rev)⟩

/-- With the same acts and at least the same refusals for want of a right, whatever was refused still is. -/
theorem bad_moves {a b : List Fact} (one : OneName a) (acts : ∀ x, Said a x ↔ Said b x) (den : ∀ x, Said a x → WellMade x → Out a x .write → Out b x .write)
    {e : Edit} (q : Bad a e) : Said a e → Bad b e := by
  induction q with
  | unmade e f => exact fun _ => .unmade e f
  | crosses e f => exact fun _ => .crosses e fun s => f fun x sx => s x ((acts x).mp sx)
  | denied e o => exact fun se => (Classical.em (WellMade e)).elim (fun wm => .denied e (den e se wm o)) (.unmade e)
  | rests e x need said _ _ ih => exact fun _ => .rests e x need ((acts x).mp said) (ih said) fun y sy ny gy => not_both (ih said) (one.said ((acts y).mpr sy) said ny ▸ gy)
theorem by_cons {z y : Edit} {h : List Fact} : heardBy z (.said y :: h) = .said y :: heardBy z h := rfl
theorem UNDO_7 : Ecrdt.UNDO_7 library := by
  intro h x y n one off sx ax hx no nl never
  as_here; intro p
  rw [lifted_iff] at no
  have fresh : ∀ {l : List Fact} {z}, (∀ v, Said l v → Said h v) → Said h z → ¬ Mentions l z y.name := fun sub sz ⟨v, u, m⟩ =>
    off v (u.elim (fun e => e ▸ sz) fun q => sub v q.2) m
  have hid := (cell_present.mp p).2.2
  rw [hidden_iff.mpr ⟨x, said_cons.mpr (.inr sx), good_after_act one ((acc h x).mp ax), hx, ?_⟩] at hid; · cases hid
  rintro ⟨z, sz, gz, q⟩
  have old : ∀ {z}, NoHole (.said y :: h) z ↔ NoHole h z := hole_near fun _ _ => ruled_said
  have was : ∀ {z}, Bad (heardBy z (.said y :: h)) x → Bad (heardBy z h) x := fun {z} bad =>
    (act_elsewhere (h := heardBy z h) (fresh (fun _ => said_by.mp) sx)).2.mpr (by_cons ▸ bad)
  have may : ∀ {z : Edit}, Allowed (heardBy z (.said y :: h)) z.author z.part .read none → Allowed (heardBy z h) z.author z.part .read none := fun reads =>
    (allowed_near fun r _ => ruled_said).mp (by_cons ▸ reads)
  rcases said_cons.mp sz with ⟨rfl, _⟩ | sz
  · rcases q with q | ⟨_, pa, hole, bad, reads⟩
    · exact nl (List.mem_map_of_mem (f := (·.1)) q)
    -- What it says that its author had heard of is a state that a device could have been in.
    have there : ∀ r : Rule, Ruled h r → r.On x.part → r.name ∈ z.told → Ruled (heardBy z h) r := fun r hr o m => ruled_by.mpr ⟨hr, m, o.2.1.trans pa.symm⟩
    refine never (heardBy z h) ⟨fun _ => said_by, fun r hr => have q := ruled_by.mp hr; ⟨q.1, q.2.2.trans pa, fun o n hn ⟨s, hs, os, ns⟩ => ?_⟩⟩
      (fun m hm ⟨s, hs, os, ns⟩ => ⟨s, there s hs os (List.mem_append.mpr (.inl (ns ▸ hm))), os, ns⟩) (pa ▸ may reads) ((ref _ x).mpr (was bad))
    exact ⟨s, there s hs os (ns ▸ old.mp hole r q.1 (pa ▸ o) q.2.1 n hn (pa ▸ ⟨s, hs, os, ns⟩)), os, ns⟩
  · exact no ⟨z, sz, (act_elsewhere (fresh (fun _ => id) sz)).1.mpr gz, q.imp id fun ⟨a, b, hole, bad, reads⟩ => ⟨a, b, old.mp hole, was bad, may reads⟩⟩

/-! ### Agreement -/

theorem MERGE_1 : Ecrdt.MERGE_1 library := by
  intro ps qs s e; exact (after_alike s).verdict e
theorem MERGE_2 : Ecrdt.MERGE_2 library := by
  intro ps qs s
  exact ⟨(after_alike s).page, fun n => ⟨(after_alike s).cell n, (after_alike s).shows n, (after_alike s).credits n⟩⟩
theorem page_sorted (h p) : (page h p).Pairwise (· < ·) := inOrder_sorted _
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

/-! ### What the library writes depends only on which acts and rules it has -/

theorem partOf_same {a b : List Fact} (acts : ∀ x, Said a x ↔ Said b x) (n) : partOf a n = partOf b n := by
  unfold partOf; rw [highest_same fun p => ?_]; simp only [names_of, mem_acts, acts]
theorem news_same {a b : List Fact} (rules : ∀ r, r.by_ = founder → (Ruled a r ↔ Ruled b r)) (p) : news a p = news b p := inOrder_same fun n => by
  simp only [names_of, mem_rules, on_iff]
  exact exists_congr fun r => and_congr_left fun _ => and_congr_left fun o => rules r o.1
theorem current_iff {h : List Fact} {w p k} {also : Rule → Bool} {n : Name} :
    n ∈ (((rules h).filter fun r => concerns r w p k && r.allow && lasts h w p k none r && also r).map (·.name)) ↔
      ∃ r, Stands h w p k none r ∧ also r = true ∧ r.name = n := by
  simp only [names_of, mem_rules, Bool.and_eq_true, concerns_iff, lasts_iff, Stands]
  exact exists_congr fun r => ⟨fun ⟨⟨a, ⟨⟨b, c⟩, d⟩, e⟩, f⟩ => ⟨⟨a, b, c, (fun _ q => by cases q), d⟩, e, f⟩,
    fun ⟨⟨a, b, c, _, d⟩, e, f⟩ => ⟨⟨a, ⟨⟨b, c⟩, d⟩, e⟩, f⟩⟩
theorem current_same {a b : List Fact} (rules : ∀ r, r.by_ = founder → (Ruled a r ↔ Ruled b r)) (w p k also) : current a w p k also = current b w p k also :=
  highest_same fun _ => current_iff.trans <| (exists_congr fun r => and_congr (stands_near (fun r ab => rules r ab.1.1) r) Iff.rfl).trans current_iff.symm
theorem last_same {a b : List Fact} (acts : ∀ x, Said a x ↔ Said b x) (rules : ∀ r, Ruled a r ↔ Ruled b r) (p) : last a p = last b p := highest_same fun n => by
  simp only [names_of, mem_acts, acts, ok_same acts rules]
theorem mem_honoured {h : List Fact} {w p k n} : n ∈ honoured h w p k ↔ Due h w p k n := by
  have mem : ∀ {c}, c ∈ (rules h).filter (ending h w p k) ↔ Ending h w p k c := by intro c; rw [List.mem_filter, mem_rules, ending_iff]
  unfold honoured Due
  rw [mem_inOrder, List.mem_append]
  refine or_congr ?_ ?_
  · simp only [names_of, mem_acts, Bool.and_eq_true, beq_iff_eq, Bool.not_eq_true', ← Bool.not_eq_true, out_iff]
    exact exists_congr fun x => ⟨fun ⟨⟨a, ⟨b, c⟩, d⟩, e⟩ => ⟨a, e, b, c, d⟩, fun ⟨a, e, b, c, d⟩ => ⟨⟨a, ⟨b, c⟩, d⟩, e⟩⟩
  · rw [List.mem_filter, List.mem_flatMap, List.all_eq_true]; simp only [mem, List.contains_iff_mem]
    exact ⟨fun ⟨⟨c, e, _⟩, all⟩ => ⟨⟨c, e⟩, all⟩, fun ⟨⟨c, e⟩, all⟩ => ⟨⟨c, e, all c e⟩, all⟩⟩
theorem out_same {a b : List Fact} (rules : ∀ r, r.by_ = founder → (Ruled a r ↔ Ruled b r)) (e : Edit) (k) : Out a e k ↔ Out b e k := by
  cases k
  · exact and_congr (barred_near fun r _ ab => rules r ab.1.1) (not_congr (recall_near fun r ab => rules r ab.1.1))
  · exact and_congr (barred_near fun r _ ab => rules r ab.1.1) (not_congr (allowed_near fun r ab => rules r ab.1.1))
theorem honoured_same {a b : List Fact} {w p k} (acts : ∀ x, x.author = w → (Said a x ↔ Said b x)) (rules : ∀ r, r.by_ = founder → (Ruled a r ↔ Ruled b r)) :
    honoured a w p k = honoured b w p k := by
  have same : ∀ n, n ∈ honoured a w p k ↔ n ∈ honoured b w p k := fun n => by
    rw [mem_honoured, mem_honoured]
    have en : ∀ c, Ending a w p k c ↔ Ending b w p k c := ending_near fun r ab => rules r ab.1.1
    unfold Due; simp only [en, out_same rules]
    refine or_congr (exists_congr fun x => ?_) Iff.rfl
    exact ⟨fun ⟨s, q, au, r⟩ => ⟨(acts x au).mp s, q, au, r⟩, fun ⟨s, q, au, r⟩ => ⟨(acts x au).mpr s, q, au, r⟩⟩
  unfold honoured at *; exact inOrder_same fun n => by have := same n; rwa [mem_inOrder, mem_inOrder] at this
theorem same_writing {s t : List Fact} (acts : ∀ x, Said s x ↔ Said t x) (rules : ∀ r, Ruled s r ↔ Ruled t r) (me) : SameWriting library me s t := by
  have rl := fun r (_ : r.by_ = founder) => rules r
  have ct : ∀ n new, act me s n new = act me t n new := fun n new => by
    unfold act; dsimp only; rw [partOf_same acts, current_same rl, news_same rl]
  have ru : ∀ w p k al new l, rule s w p k al new l = rule t w p k al new l := fun w p k al new l => by unfold rule; rw [news_same rl]
  have ho : ∀ w p k, honoured s w p k = honoured t w p k := fun w p k => honoured_same (fun x _ => acts x) rl
  refine ⟨fun n new => ⟨?_, ?_, ?_, ?_⟩, fun w p new => ⟨?_, ?_, fun list => ⟨ru .., fun k past => ?_⟩⟩⟩
  · show write me s n new = write me t n new
    unfold write; rw [ct, partOf_same acts, last_same acts rules]
  · show remove me s n new = remove me t n new
    unfold remove; rw [ct]
  · show bringBack me s n new = bringBack me t n new
    have : inOrder (((Model.acts s).filter (hides s n)).map (·.name)) = inOrder (((Model.acts t).filter (hides t n)).map (·.name)) := inOrder_same fun m => by
      simp only [names_of, mem_acts, acts, hides_same acts rules]
    unfold bringBack; dsimp only; rw [ct, this, current_same rl]
  · show erase me s n new = erase me t n new
    unfold erase; rw [ct]
  · show rule s w p .write false new _ = rule t w p .write false new _; rw [ru, ho]
  · show rule s w p .read false new _ = rule t w p .read false new _; rw [ru, ho]
  · show { rule s w p k true new list with past } = { rule t w p k true new list with past }; rw [ru]
theorem MERGE_3 : Ecrdt.MERGE_3 library := by
  intro ps qs s rest me; rw [after_eq, after_eq, goOn_eq, goOn_eq]
  have all : Same (ours (unpack ps) ++ ours (unpack rest)) (ours (unpack qs) ++ ours (unpack rest)) := fun f => by simp [mem_ours, s f]
  exact ⟨Same.alikeFor all me, same_writing (Same.said all) (Same.ruled all) me⟩
/-- A list without its repeats has none, and what makes no two things alike can be done before or after. -/
theorem once_nodup {α} [BEq α] [LawfulBEq α] (l : List α) : l.eraseDups.Nodup := by
  induction h : l.length using Nat.strongRecOn generalizing l with
  | ind k ih =>
    cases l with
    | nil => simp
    | cons a l =>
      rw [List.eraseDups_cons, List.nodup_cons]
      exact ⟨fun m => by simp at m, ih _ (by rw [← h]; exact Nat.lt_succ_of_le (List.length_filter_le _ _)) _ rfl⟩
theorem once_map {g : Fact → Fact} (inj : ∀ a b, g a = g b → a = b) (l : List Fact) : (l.map g).eraseDups = l.eraseDups.map g := by
  induction h : l.length using Nat.strongRecOn generalizing l with
  | ind k ih =>
    cases l with
    | nil => rfl
    | cons a l =>
      rw [List.map_cons, List.eraseDups_cons, List.eraseDups_cons, List.map_cons, List.filter_map]
      have : ((fun b => !b == g a) ∘ g) = fun b => !b == a := by
        funext b; show (!(g b == g a)) = !(b == a)
        congr 1; rw [Bool.eq_iff_iff, beq_iff_eq, beq_iff_eq]; exact ⟨inj b a, congrArg g⟩
      rw [this, ih _ (by rw [← h]; exact Nat.lt_succ_of_le (List.length_filter_le _ _)) _ rfl]
theorem once_length (l : List Fact) : l.eraseDups.length ≤ l.length := by
  induction h : l.length using Nat.strongRecOn generalizing l with
  | ind k ih =>
    cases l with
    | nil => exact Nat.zero_le _
    | cons a l =>
      rw [← h, List.eraseDups_cons, List.length_cons, List.length_cons]
      have := List.length_filter_le (fun b => !b == a) l
      exact Nat.succ_le_succ (Nat.le_trans (ih _ (by rw [← h]; exact Nat.lt_succ_of_le this) _ rfl) this)
theorem MERGE_4 : Ecrdt.MERGE_4 library := by
  refine ⟨fun ps p sub => ?_, fun h p => ?_, fun _ _ => ⟨once_nodup _, fun _ => once_nodup _⟩⟩
  · refine after_alike fun f => ?_
    have : unpack (ps ++ [p]) = unpack ps ++ p.facts := by simp [unpack]
    rw [this, List.mem_append]; exact ⟨fun q => q.elim id (sub f), .inl⟩
  · as_here; exact inOrder_nodup _
theorem MERGE_5 : Ecrdt.MERGE_5 library := by
  intro a b c
  refine after_alike fun f => ?_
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
  intro ps w k
  have : unpack (ps.map fun p => { p with label := w, key := k }) = unpack ps := by simp [unpack, List.flatMap_map]
  exact after_alike fun _ => by rw [this]
theorem MERGE_7 : Ecrdt.MERGE_7 library := by
  intro ps qs same
  exact after_alike fun f => by simp only [unpack, List.mem_flatMap, same]
theorem has_iff (h : List Fact) (f : Fact) : library.holds h f = true ↔ f ∈ h := List.contains_iff_mem
theorem holds_near {a b : List Fact} {w p} (s : ∀ r, r.part = p → (Ruled a r ↔ Ruled b r)) : Holds_in a w p ↔ Holds_in b w p :=
  exists_congr fun _ => allowed_near fun r ab => s r ab.1.2.1
theorem digest_live (me you : Who) (steps : List Step) (f : Fact) :
    library.digest me (library.live me library.start steps) you f = true ↔ f ∈ taken steps ∧ ∃ p, place f = some p ∧ Both (taken steps) me you p := by
  have rl : ∀ {w p}, Holds_in (now me [] steps) w p ↔ Holds_in (taken steps) w p := holds_near fun r _ => live_ruled
  refine (digest_iff (h := now me [] steps)).trans ?_
  unfold Both; simp only [rl]
  exact and_congr_left fun ⟨p, e, _⟩ => live_shared me steps f (by unfold shared; rw [e]; rfl)
/-- Whoever finds no difference shares the right as well, because the rules that give it are compared too. -/
theorem both_told {h k : List Fact} {me you : Who} (same : ∀ f, (f ∈ h ∧ ∃ p, place f = some p ∧ Both h me you p) ↔ (f ∈ k ∧ ∃ p, place f = some p ∧ Both k me you p))
    {p : Part} (b : Both h me you p) : ∀ f, place f = some p → (f ∈ h ↔ f ∈ k) := by
  have to : ∀ f, place f = some p → f ∈ h → f ∈ k ∧ Both k me you p := fun f e m => by
    obtain ⟨a, q, e', c⟩ := (same f).mp ⟨m, p, e, b⟩
    rw [e] at e'; cases e'; exact ⟨a, c⟩
  have bk : Both k me you p := by
    obtain ⟨⟨_, a⟩, ⟨_, c⟩⟩ := b
    rcases a with a | ⟨r, hr, ab, _⟩
    · rcases c with c | ⟨r, hr, ab, _⟩
      · exact ⟨⟨.read, .inl a⟩, ⟨.read, .inl c⟩⟩
      · exact (to _ ((place_rule hr.2).trans (congrArg some ab.1.2.1)) hr.1).2
    · exact (to _ ((place_rule hr.2).trans (congrArg some ab.1.2.1)) hr.1).2
  refine fun f e => ⟨fun m => (to f e m).1, fun m => ((same f).mpr ⟨m, p, e, bk⟩).1⟩
theorem MERGE_8 : Ecrdt.MERGE_8 library := by
  intro a b me you h k
  have turn : ∀ {l : List Fact} {p}, Both l you me p ↔ Both l me you p := and_comm
  have told : ∀ f, library.digest me (library.live me library.start a) you f = library.digest you (library.live you library.start b) me f ↔
      ((f ∈ h ∧ ∃ p, place f = some p ∧ Both h me you p) ↔ (f ∈ k ∧ ∃ p, place f = some p ∧ Both k me you p)) := fun f => by
    rw [Bool.eq_iff_iff, digest_live, digest_live]; simp only [turn]; rfl
  simp only [told]
  refine ⟨fun same p b => b.elim (both_told same) fun b f e => (both_told (fun f => (same f).symm) b f e).symm, fun all f => ?_⟩
  have go : ∀ p, place f = some p → (Both h me you p ∨ Both k me you p) → (Both h me you p ↔ Both k me you p) := fun p _ b => by
    have : ∀ r : Rule, r.part = p → (Ruled h r ↔ Ruled k r) := fun r pr => and_congr_left fun d =>
      all p b (.rule r) ((place_rule d).trans (congrArg some pr))
    exact and_congr (holds_near this) (holds_near this)
  exact ⟨fun ⟨m, p, e, b⟩ => ⟨(all p (.inl b) f e).mp m, p, e, (go p e (.inl b)).mp b⟩, fun ⟨m, p, e, b⟩ => ⟨(all p (.inr b) f e).mpr m, p, e, (go p e (.inr b)).mpr b⟩⟩
theorem MERGE_9 : Ecrdt.MERGE_9 library := by
  intro h x one bad free n _ live
  unfold Live at live; as_here at live; as_here
  exact cell_after_uncounted one (fun g => bad ((acc _ x).mpr g)) free n (live_iff.mp live)
theorem MERGE_10 : Ecrdt.MERGE_10 library := by
  intro h k r; rw [on_eq, on_eq]
  exact Same.alike fun f => by simp [mem_ours, or_left_comm]
theorem said_part {h : List Fact} {p : Part} {x : Edit} : Said (onlyPart h p) x ↔ Said h x ∧ x.part = p := by
  unfold Said onlyPart; rw [List.mem_filter]; simp [and_right_comm]
theorem ruled_part {h : List Fact} {p : Part} {r : Rule} : Ruled (onlyPart h p) r ↔ Ruled h r ∧ r.part = p := by
  unfold Ruled onlyPart; rw [List.mem_filter]; simp [and_right_comm]
theorem content_part {h : List Fact} {p : Part} {n c s} : Fact.content n c s ∈ onlyPart h p ↔ Fact.content n c s ∈ h ∧ ∃ x, Said h x ∧ x.name = n ∧ x.part = p := by
  unfold onlyPart; rw [List.mem_filter]
  refine and_congr Iff.rfl ?_
  show (h.any _) = true ↔ _
  rw [List.any_eq_true]
  constructor
  · rintro ⟨f, hf, pf⟩; cases f <;> simp at pf; exact ⟨_, ⟨hf, pf.2⟩, pf.1⟩
  · rintro ⟨x, hx, px⟩; exact ⟨.said x, hx.1, by simpa [hx.2] using px⟩
/-- For acts in a separate part, only the acts and rules of that part matter. -/
theorem part_answer {h k : List Fact} {p : Part} (sep : ∀ y, Said h y → y.part = p → ∀ z, Said h z → z.name ∈ y.names → z.part = p)
    (acts : ∀ x, x.part = p → (Said h x ↔ Said k x)) (back : ∀ x, Said k x → Said h x) (rules : ∀ r, r.part = p → (Ruled h r ↔ Ruled k r))
    {e : Edit} (pe : e.part = p) (ne : ∀ z, Said h z → z.name ∈ e.names → z.part = p) : (Good h e ↔ Good k e) ∧ (Bad h e ↔ Bad k e) := by
  refine local_answer (fun y => y.part = p ∧ ∀ z, Said h z → z.name ∈ y.names → z.part = p)
    (fun y u x m => ⟨fun s => (acts x (u.2 x s m)).mp s, back x⟩)
    (fun y u x m s => ⟨u.2 x s (needs_names m), sep x s (u.2 x s (needs_names m))⟩)
    (fun y u _ => barred_near fun r _ ab => rules r (ab.1.2.1.trans u.1)) (fun y u _ => allowed_near fun r ab => rules r (ab.1.2.1.trans u.1))
    (fun y u _ _ => recall_near fun r ab => rules r (ab.1.2.1.trans u.1)) e ⟨pe, ne⟩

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
        -- Going on past a deletion is a matter of this part too.
        have lift : ∀ y, Said h y → y.part = p → (Raised k y n ↔ Raised h y n) := fun y sy py => by
          have past : ∀ z, z.part = p → (WentPast Bad k z y n ↔ WentPast Bad h z y n) := fun z pz => by
            refine and_congr Iff.rfl (and_congr Iff.rfl (and_congr ?_ (and_congr ?_ ?_)))
            · exact hole_near fun r o => (rules r (o.2.1.trans pz)).symm
            · exact (part_answer (h := heardBy z h) (k := heardBy z k) (fun v sv pv w sw => (sep v (said_by.mp sv) pv).2 w (said_by.mp sw))
                (fun v pv => by rw [said_by, said_by]; exact acts v pv) (fun v sv => said_by.mpr (back v (said_by.mp sv)))
                (fun v pv => by rw [ruled_by, ruled_by, rules v pv]) py fun w sw => (sep y sy py).2 w (said_by.mp sw)).2.symm
            · exact allowed_near fun v ab => by rw [ruled_by, ruled_by, rules v (ab.1.2.1.trans pz)]
          unfold Raised
          have way : ∀ {l : List Fact} {z}, Said l y → Good l z → ((y.name, n) ∈ z.reverses ∨ WentPast Bad l z y n) → z.part = p := fun s g q =>
            q.elim (fun m => near s py g (lifts_covers (List.mem_map_of_mem (f := (·.1)) m))) fun q => q.2.1.trans py
          exact exists_congr fun z => ⟨fun ⟨s, g, q⟩ => have pz := way ((acts y py).mp sy) g q
              ⟨back z s, (ans (back z s) pz).1.mpr g, q.imp id (past z pz).mp⟩,
            fun ⟨s, g, q⟩ => have pz := way sy g q; ⟨(acts z pz).mp s, (ans s pz).1.mp g, q.imp id (past z pz).mpr⟩⟩
        refine exists_congr fun y => ⟨fun ⟨s, g, m, no⟩ => ?_, fun ⟨s, g, m, no⟩ => ?_⟩
        · have q := to_ s g (List.mem_append.mpr (.inl (List.mem_append.mpr (.inl m))))
          exact ⟨q.1, q.2.1, m, fun l => no ((lift y q.1 q.2.2).mpr l)⟩
        · have q := from_ s g (List.mem_append.mpr (.inl (List.mem_append.mpr (.inl m))))
          exact ⟨q.1, q.2.1, m, fun l => no ((lift y s q.2.2).mp l)⟩
      unfold cell
      rw [made_ _ _ oks, made_ _ _ refs, made_ _ _ (fun _ _ _ => rfl), er, hi]
    · have none : ∀ f, made h n f = false := fun f => by
        rw [← Bool.not_eq_true, made_iff]; rintro ⟨x, s, nx, _⟩; exact any ⟨x, s, nx⟩
      have none' : ∀ f, made k n f = false := fun f => by
        rw [← Bool.not_eq_true, made_iff]; rintro ⟨x, s, nx, _⟩; exact any ⟨x, back x s, nx⟩
      unfold cell; simp only [none, none']; rfl
  refine ⟨inOrder_same fun n => ?_, cells⟩
  -- The same items are listed, and both lists go by name.
  have a := mem_page (h := k) (p := p) (n := n); have b := mem_page (h := h) (p := p) (n := n)
  unfold page at a b; rw [mem_inOrder] at a b; rw [a, b]
  have home : ∀ {x}, Said h x → x.name = n → x.part = p → Within h n p := fun sx nx px y sy ny => one.said sy sx (ny.trans nx.symm) ▸ px
  constructor
  · rintro ⟨c, x, s, nx, mkd, px, g⟩
    have sx := back x s; exact ⟨(cells n (home sx nx px)).symm.trans c, x, sx, nx, mkd, px, (ans sx px).1.mpr g⟩
  · rintro ⟨c, x, s, nx, mkd, px, g⟩
    exact ⟨(cells n (home s nx px)).trans c, x, (acts x px).mp s, nx, mkd, px, (ans s px).1.mp g⟩
/-- And so does the content of an item, to whoever has that of what is on view. -/
theorem shows_of {h k : List Fact} {p : Part} (one : OneName h) (sep : Separate h p) (acts : ∀ x, x.part = p → (Said h x ↔ Said k x))
    (back : ∀ x, Said k x → Said h x) (rules : ∀ r, r.part = p → (Ruled h r ↔ Ruled k r)) {n : Name} (home : Within h n p)
    (fewer : ∀ c s, Fact.content n c s ∈ k → Fact.content n c s ∈ h)
    (has : ∀ c s x, Fact.content n c s ∈ h → Said h x → x.name = n → x.makes = true → Good h x → x.lock = c + s → cell h n = .present → Fact.content n c s ∈ k) (c) :
    shows k n c = shows h n c := by
  have ans : ∀ {e}, Said h e → e.part = p → (Good h e ↔ Good k e) := fun {e} se pe =>
    (part_answer (fun y sy py => (sep y sy py).2) acts back rules pe (sep e se pe).2).1
  unfold shows; rw [(page_of one sep acts back rules).2 n home]
  by_cases pr : cell h n = .present
  · congr 1
    rw [Bool.eq_iff_iff, holds_iff, holds_iff]
    refine exists_congr fun s => ⟨fun ⟨m, x, sx, nx, mkd, l, g⟩ => ?_, fun ⟨m, x, sx, nx, mkd, l, g⟩ => ?_⟩
    · have sx' := back x sx; exact ⟨fewer _ _ m, x, sx', nx, mkd, l, (ans sx' (home x sx' nx)).mpr g⟩
    · have px := home x sx nx; exact ⟨has _ _ x m sx nx mkd g l pr, x, (acts x px).mp sx, nx, mkd, l, (ans sx px).mp g⟩
  · rw [show (cell h n == Cell.present) = false by simpa using pr]; rfl
theorem page_part {h : List Fact} {p : Part} (one : OneName h) (sep : Separate h p) :
    page (onlyPart h p) p = page h p ∧
    ∀ n, Within h n p → cell (onlyPart h p) n = cell h n ∧ ∀ c, shows (onlyPart h p) n c = shows h n c := by
  have acts : ∀ x, x.part = p → (Said h x ↔ Said (onlyPart h p) x) := fun x px => ⟨fun s => said_part.mpr ⟨s, px⟩, fun s => (said_part.mp s).1⟩
  have back : ∀ x, Said (onlyPart h p) x → Said h x := fun x s => (said_part.mp s).1
  have rules : ∀ r, r.part = p → (Ruled h r ↔ Ruled (onlyPart h p) r) := fun r pr => ⟨fun s => ruled_part.mpr ⟨s, pr⟩, fun s => (ruled_part.mp s).1⟩
  have q := page_of one sep acts back rules
  exact ⟨q.1, fun n home => ⟨q.2 n home, shows_of one sep acts back rules home (fun _ _ m => (content_part.mp m).1)
    fun _ _ x m sx nx _ _ _ _ => content_part.mpr ⟨m, x, sx, nx, home x sx nx⟩⟩⟩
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
  · as_here; exact q
theorem MERGE_13 : Ecrdt.MERGE_13 library := by
  intro h e; as_here
  exact verdict_same (fun x => by simp [Said, notContent]) (fun r => by simp [Ruled, notContent]) e
theorem MERGE_14 : Ecrdt.MERGE_14 library := fun h e => ⟨acc h e, ref h e⟩

/-! ### Honest answers -/

theorem KNOW_1 : Ecrdt.KNOW_1 library := by
  intro h e n hn none a
  have g := (acc h e).mp a
  rcases List.mem_append.mp hn with q | q
  · obtain ⟨x, sx, nx, _⟩ := g.isMet n q; exact none ⟨x, sx, nx⟩
  · exact none (g.isCovered n q)
theorem KNOW_3 : Ecrdt.KNOW_3 library := by
  intro ps qs k
  have e : ∀ f, (∀ j, f ≠ .junk j) → (f ∈ unpack (ps ++ { facts := [.junk k] } :: qs) ↔ f ∈ unpack (ps ++ qs)) := fun f no => by
    have : unpack (ps ++ { facts := [.junk k] } :: qs) = unpack ps ++ (Fact.junk k :: unpack qs) := by simp [unpack]
    rw [this]
    have : unpack (ps ++ qs) = unpack ps ++ unpack qs := by simp [unpack]
    rw [this, List.mem_append, List.mem_append, List.mem_cons]
    exact or_congr Iff.rfl ⟨fun q => q.resolve_left (no k), .inr⟩
  have e : ∀ f, (∀ j, f ≠ .junk j) → (f ∈ ours (unpack (ps ++ { facts := [.junk k] } :: qs)) ↔ f ∈ ours (unpack (ps ++ qs))) := fun f no => by
    rw [mem_ours, mem_ours, e f no]
  rw [after_eq, after_eq]
  exact alike_of (fun x => and_congr_left fun _ => e (.said x) (by simp)) (fun r => and_congr_left fun _ => e (.rule r) (by simp))
    (fun x => and_congr_left fun _ => e (.newer x) (by simp)) fun {n c s} _ => e (.content n c s) (by simp)
theorem waits_iff (h : List Fact) (e : Edit) : (verdict h e).isWaiting = true ↔ ¬ Good h e ∧ ¬ Bad h e := by
  rw [← accepted_iff, ← refused_iff]
  cases verdict h e <;> simp [Verdict.isWaiting, Verdict.isRefused]
theorem no_covers_straight {h : List Fact} {e : Edit} (wm : WellMade e) (nc : e.covers = []) : Straight h e := by
  intro x _
  refine ⟨fun q => (by rw [nc] at q; cases q), fun q => ?_⟩
  have := undone_covered wm q; rw [nc] at this; cases this
theorem KNOW_2 : Ecrdt.KNOW_2 library := by
  refine ⟨fun h e => (ref h e).mp, fun h e wm st nn lacks => ?_⟩
  unfold Waits; as_here
  refine (waits_iff h e).mpr ⟨fun g => ?_, fun b => ?_⟩
  · rcases lacks with ⟨ng, _⟩ | ⟨_, nb⟩
    · exact ng (g.isMay.imp id fun ⟨r, hr, ab, al, cv, _⟩ => ⟨r, hr, ab, al, cv⟩)
    · exact nb g.isBack
  · cases b with
    | unmade _ f => exact f wm
    | crosses _ f => exact f st
    | denied _ o =>
      rcases lacks with ⟨ng, m, mm, na⟩ | ⟨may, _⟩
      · exact o.1.2.elim ng fun all => na (all _ rfl m mm)
      · exact o.2 may
    | rests _ x need => rw [nn] at need; cases need
theorem no_covers_back {h : List Fact} {e : Edit} (nc : e.covers = []) : MayReverse h e := fun ⟨x, _, m, _⟩ => by
  have := lifts_covers m; rw [nc] at this; cases this
theorem KNOW_4 : Ecrdt.KNOW_4 library := by
  intro h e n one wm nc may ne
  have st : Straight h e := no_covers_straight wm nc
  have rest_bad : Bad h e → ∃ x, Said h x ∧ x.name = n ∧ Bad h x := by
    intro b
    cases b with
    | unmade _ f => exact absurd wm f
    | crosses _ f => exact absurd st f
    | denied _ o => exact absurd may o.2
    | rests _ x need said bad _ => exact ⟨x, said, by simpa [ne] using need, bad⟩
  refine ⟨fun none => ?_, fun c => ?_, fun c => ?_⟩
  · unfold Waits; as_here
    refine (waits_iff h e).mpr ⟨fun g => ?_, fun b => ?_⟩
    · obtain ⟨x, sx, nx, _⟩ := g.isMet n (by simp [ne]); exact none ⟨x, sx, nx⟩
    · obtain ⟨x, sx, nx, _⟩ := rest_bad b; exact none ⟨x, sx, nx⟩
  · as_here at c; rw [ref]
    obtain ⟨x, sx, nx, _, rx⟩ := made_iff.mp (cell_excluded.mp c).2
    have bx := (refused_iff h x).mp rx
    exact .rests e x (by simp [ne, nx]) sx bx fun y sy ny gy => not_both bx (one.said sy sx ny ▸ gy)
  · unfold Live at c; as_here at c; rw [acc]
    obtain ⟨x, sx, nx, _, ox⟩ := made_iff.mp (live_iff.mp c)
    refine .build wm st may (no_covers_back nc) (fun m hm => by rw [nc] at hm; cases hm) fun m hm => ⟨x, sx, ?_, (ok_iff h x).mp ox⟩
    rw [ne] at hm; rw [nx]; exact (List.mem_singleton.mp hm).symm
theorem verdict_unfold (h : List Fact) (e : Edit) : verdict h e =
    if e.doc != home then .refused .elsewhere
    else if !wellMade e then .refused .malformed
    else if crosses h e then .refused .falseClaim
    else if out h e .write then .refused .notAllowed
    else if e.needs.any fun n => someAct h (fun x => x.name == n && (judge e.name h x).isRefused) &&
        !someAct h fun x => x.name == n && judge e.name h x == .accepted then .refused .restsOnRefused
    else if !granted h e.author e.part .write e.cited || peeks h e then .waiting .noPermissionYet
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
    exact (out_iff ..).mp b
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
    rw [Bool.or_eq_true] at b
    refine b.imp (fun b g => ?_) fun b g => ?_
    · rw [(granted_iff ..).mpr g] at b; cases b
    · rw [(peeks_iff h e).mpr g] at b; cases b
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
  · as_here; exact know_5 h e why
  · as_here at v
    rw [verdict_unfold] at v
    repeat' split at v
    all_goals first | (cases v; done) | (injection v with v; subst v; exact ⟨by decide, by decide⟩)
/-- The highest name of a rule. -/
def latest (h : List Fact) : Name := ((rules h).map (·.name)).foldr max 0
theorem le_latest {h : List Fact} {r : Rule} (m : Ruled h r) : r.name < latest h + 1 := Nat.lt_succ_of_le (le_top (List.mem_map_of_mem (mem_rules.mpr m)))
/-- Nobody has heard of a rule before it exists. -/
theorem unheard {h : List Fact} {new : Name} (fresh : ∀ r, Ruled h r → r.name < new) {r p} (hr : Ruled h r) (o : r.On p) : new ∉ r.heard :=
  fun m => Nat.lt_irrefl _ (Nat.lt_trans (o.2.2 _ m) (fresh r hr))
theorem cut_off {h : List Fact} {e : Edit} (c : CutOff h e) : ¬ MayWrite h e := by
  obtain ⟨nf, _, un⟩ := c
  rintro (f | ⟨r, hr, ab, al, cv, no⟩)
  · exact nf f
  · obtain ⟨d, ⟨en, nk⟩, nh⟩ := un r hr ab al cv
    exact (no d en).elim nh fun ⟨c, hc, m⟩ => by cases hc; exact nk m
/-- An ending under a new name is one, and nobody who gave a permission here had heard of it. -/
theorem new_ending {h : List Fact} {d : Rule} {w p k} (doc : d.doc = home) (ab : About d w p k) (al : d.allow = false) (fresh : ∀ r, Ruled h r → r.name < d.name) :
    Ending (.rule d :: h) w p k d := ⟨ruled_new doc, ab, al, fun _ hc abc _ m => (ruled_cases hc).elim
      (fun e => Nat.lt_irrefl _ (ab.1.2.2 _ (e ▸ m))) fun hc => unheard fresh hc abc.1 m⟩
theorem new_cut {h : List Fact} {e : Edit} {d : Rule} (doc : d.doc = home) (ab : About d e.author e.part .write) (al : d.allow = false)
    (fresh : ∀ r, Ruled h r → r.name < d.name) (nk : e.name ∉ d.known) (nf : e.author ≠ founder) : CutOff (.rule d :: h) e :=
  have ag : Against (.rule d :: h) e d := ⟨new_ending doc ab al fresh, nk⟩
  ⟨nf, ⟨d, ag⟩, fun r hr abr alr _ => ⟨d, ag, fun m => (ruled_cases hr).elim (fun e => by rw [e, al] at alr; cases alr) fun hr => unheard fresh hr abr.1 m⟩⟩
theorem KNOW_6 : Ecrdt.KNOW_6 library := by
  refine ⟨fun h e a au ne => ?_, fun h e a nf => ⟨?_, ?_⟩⟩
  · as_here
    show final h e = true
    have g := (acc h e).mp a
    unfold final
    rw [Bool.or_eq_true]; right
    rw [Bool.and_eq_true, Bool.and_eq_true, beq_iff_eq, List.isEmpty_iff, List.all_eq_true]
    exact ⟨⟨au, ne⟩, fun n hn => (known_iff h n).mpr (g.isCovered n hn)⟩
  · as_here
    show final h e = false
    have g := (acc h e).mp a
    have w := (wellMade_iff e).mpr g.wellMade
    unfold final
    rw [w.1, w.2, (crosses_iff h e).mpr g.isStraight, show (e.author == founder) = false by simpa using nf]; rfl
  · let d := no (latest h + 1) e.author e.part
    refine ⟨[.rule d], fun k => ?_⟩
    have q := same_cons h (.rule d)
    have g := (good_same (Same.said q) (Same.ruled q) e).mpr ((acc _ e).mp k)
    exact cut_off (new_cut (d := d) rfl ⟨⟨rfl, rfl, fun _ m => by cases m⟩, rfl, rfl⟩ rfl (fun _ => le_latest) (fun m => by cases m) nf) g.isMay
theorem KNOW_7 : Ecrdt.KNOW_7 library := by
  intro h e f later one
  as_here at f; as_here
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
    have bk : ∀ k, MayReverse k e := fun _ _ => .inl f.1
    have g : Good h e := .build wm st (.inl f.1) (bk h) kn (nn h)
    have g' : Good (h ++ later) e := by
      refine .build wm (fun x sx => ?_) (.inl f.1) (bk _) (fun n hn => known_append (kn n hn)) (nn _)
      have back : x.name ∈ e.covers → Said h x := fun m => by
        obtain ⟨y, sy, ny⟩ := kn _ m
        rw [one.said sx (said_append.mpr (.inl sy)) ny.symm]; exact sy
      exact ⟨fun q => (st x (back q)).1 q, fun q => (st x (back (undone_covered wm q))).2 q⟩
    rw [(accepted_iff _ _).mpr g, (accepted_iff _ _).mpr g']
theorem KNOW_8 : Ecrdt.KNOW_8 library := by
  intro h n made_
  as_here
  refine ⟨?_, ?_, ?_⟩
  · refine cell_unknown.trans ?_
    rw [← Bool.not_eq_true, made_iff]
    exact ⟨fun q x ⟨sx, nx, mkd⟩ => q ⟨x, sx, nx, mkd, rfl⟩, fun q ⟨x, sx, nx, mkd, _⟩ => q x ⟨sx, nx, mkd⟩⟩
  · unfold Live; as_here
    refine live_iff.trans (made_iff.trans (exists_congr fun x => ?_))
    rw [ok_iff, acc]; exact ⟨fun ⟨a, b, c, d⟩ => ⟨⟨a, b, c⟩, d⟩, fun ⟨⟨a, b, c⟩, d⟩ => ⟨a, b, c, d⟩⟩
  · refine cell_excluded.trans ?_
    rw [← Bool.not_eq_true, made_iff, made_iff]
    constructor
    · rintro ⟨no, x, a, b, c, d⟩
      exact ⟨⟨x, ⟨a, b, c⟩, (ref h x).mpr ((refused_iff h x).mp d)⟩, fun y ⟨a, b, c⟩ k => no ⟨y, a, b, c, (ok_iff h y).mpr ((acc h y).mp k)⟩⟩
    · rintro ⟨⟨x, ⟨a, b, c⟩, d⟩, no⟩
      exact ⟨fun ⟨y, a, b, c, k⟩ => no y ⟨a, b, c⟩ ((acc h y).mpr ((ok_iff h y).mp k)), x, a, b, c, (refused_iff h x).mpr ((ref h x).mp d)⟩
theorem last_iff {h : List Fact} {p : Part} {m : Name} : m ∈ ((acts h).filter fun x => x.part == p && ok h x).map (·.name) ↔
    ∃ x, Said h x ∧ x.name = m ∧ x.part = p ∧ Accepted library h x := by
  simp only [names_of, mem_acts, Bool.and_eq_true, beq_iff_eq, ok_iff, acc]
  exact exists_congr fun x => ⟨fun ⟨⟨a, b, c⟩, d⟩ => ⟨a, d, b, c⟩, fun ⟨a, d, b, c⟩ => ⟨⟨a, b, c⟩, d⟩⟩
theorem KNOW_12 : Ecrdt.KNOW_12 library := by
  refine ⟨fun h n => ?_, fun h n e => by as_here; rfl, ?_⟩; rotate_left
  intro steps me n new x h e one back sx px ax; rotate_left
  · as_here; unfold gap
    rw [Bool.or_eq_true, someAct_iff, someRule_iff]
    refine or_congr (exists_congr fun x => ?_) (exists_congr fun r => ?_)
    · simp only [Bool.and_eq_true, Bool.or_eq_true, Bool.not_eq_true', ← Bool.not_eq_true, stands_iff, refused_iff, ref, known_iff, heard_iff, beq_iff_eq,
        List.contains_iff_mem, MayWrite, and_assoc, and_comm (a := ¬ Known h n), and_comm (a := ¬ Heard h x.part n)]
    · simp only [Bool.and_eq_true, on_iff, Bool.not_eq_true', ← Bool.not_eq_true, heard_iff, List.contains_iff_mem]
      exact ⟨fun ⟨a, ⟨b, c⟩, d⟩ => ⟨r.part, a, b, d, c⟩, fun ⟨p, a, b, d, c⟩ => ⟨a, ⟨b.2.1 ▸ b, b.2.1 ▸ c⟩, d⟩⟩
  · have here : ∀ m, e.after = some m ↔ (last h e.part) = some m := fun m => by
      show last (now me [] steps) e.part = some m ↔ _; rw [last_same (fun _ => live_said) (fun _ => live_ruled)]
    obtain ⟨m, q⟩ := some_highest (last_iff.mpr ⟨x, sx, rfl, px, ax⟩)
    obtain ⟨mm, top⟩ := highest.mp q
    refine ⟨m, (here m).mpr q, last_iff.mp mm, fun y sy py ay => ?_⟩
    have le := top _ (last_iff.mpr ⟨y, sy, rfl, py, ay⟩)
    exact ⟨fun f => Nat.lt_irrefl _ (Nat.lt_of_lt_of_le (back y sy _ f) le),
      fun f => Nat.lt_irrefl _ (Nat.lt_of_lt_of_le (((acc _ y).mp ay).wellMade.backwards _ f) le)⟩

/-! ### Carrying on -/

theorem ready_good {h : List Fact} {e : Edit} (r : Ready library h e) : Good h e := by
  refine .build r.1 r.2.1 r.2.2.1.1 r.2.2.1.2 r.2.2.2.1 fun n hn => ?_
  obtain ⟨x, sx, nx, ax⟩ := r.2.2.2.2 n hn; exact ⟨x, sx, nx, (acc h x).mp ax⟩
theorem GO_1 : Ecrdt.GO_1 library := by
  refine ⟨fun h e r => (acc h e).mpr (ready_good r), fun h e x off => ?_⟩
  rw [acc, acc, ref, ref]; exact ⟨(act_elsewhere off).1.symm, (act_elsewhere off).2.symm⟩
theorem GO_3 : Ecrdt.GO_3 library := by
  intro h e lost off
  rw [acc, acc]
  refine (acts_elsewhere (fun r _ => ?_) (fun x s => said_append.mpr (.inr s)) fun x s no => ?_).1.symm
  · simp [Ruled]
  · rcases said_append.mp s with s | s
    · obtain ⟨y, hy, e⟩ := List.mem_map.mp s.1; cases e; exact (off x hy).2
    · exact absurd s no
theorem GO_4 : Ecrdt.GO_4 library := fun h e _ _ _ r => (acc h e).mpr (ready_good r)
theorem GO_5 : Ecrdt.GO_5 library := fun h e x _ _ off => (GO_1.2 h e x off).1
theorem GO_6 : Ecrdt.GO_6 library := fun h e x off => (GO_1.2 h e x off).2.mp
theorem GO_13 : Ecrdt.GO_13 library := fun h _ e _ r => (acc h e).mpr (ready_good r)
/-- A permission that has heard of every rule holds, for whatever it covers. -/
theorem told_stands {h : List Fact} {w p k n} {r : Rule} (hr : Ruled h r) (ab : About r w p k) (al : r.allow = true) (cv : Covers r n)
    (all : ∀ d, Ruled h d → d.allow = false → d.On p → d.name ∈ r.heard) : Stands h w p k n r :=
  ⟨hr, ab, al, cv, fun d e => .inl (all d e.1 e.2.2.1 e.2.1.1)⟩
theorem GO_14 : Ecrdt.GO_14 library := by
  intro h e wm st kn nn
  let l := (rules h).map (·.name)
  have low : ∀ n ∈ l, n < latest h + 1 := fun n m => by obtain ⟨r, hr, e⟩ := List.mem_map.mp m; exact e ▸ le_latest (mem_rules.mp hr)
  let a : Rule := { yes (latest h + 1) e.author e.part .write l with known := [e.name] }
  let b : Rule := { yes (latest h + 1) e.author e.part .read l with past := true, known := [e.name] }
  have all : ∀ {p : Part}, ∀ d, Ruled ([Fact.rule a, .rule b] ++ h) d → d.allow = false → d.On p → d.name ∈ l := fun d hd al _ => by
    rcases ruled_append.mp hd with hd | hd
    · rcases ruled_cases hd with rfl | hd
      · cases al
      · rcases ruled_cases hd with rfl | hd
        · cases al
        · cases hd.1
    · exact List.mem_map_of_mem (mem_rules.mpr hd)
  have cv : ∀ r : Rule, r.known = [e.name] → Covers r e.cited := fun r k c hc => by cases hc; exact .inr (by rw [k]; exact .head _)
  refine ⟨[a, b], (acc _ e).mpr (.build wm (fun x s => st x (by simpa [Said] using s))
    (.inr ⟨a, told_stands (ruled_new rfl) ⟨⟨rfl, rfl, low⟩, rfl, rfl⟩ rfl (cv a rfl) all⟩)
    (fun _ => .inr ⟨b, told_stands (ruled_old (ruled_new rfl)) ⟨⟨rfl, rfl, low⟩, rfl, rfl⟩ rfl (cv b rfl) all, rfl⟩) (fun n hn => ?_)
      (fun n hn => by rw [nn] at hn; cases hn))⟩
  obtain ⟨x, sx, nx⟩ := kn n hn; exact ⟨x, by simpa [Said] using sx, nx⟩
theorem GO_15 : Ecrdt.GO_15 library := by
  intro h r d hd; rw [on_eq]
  exact (has_iff _ _).mpr (List.mem_append.mpr (.inl (ruled_ours.mpr hd).1))
theorem GO_16 : Ecrdt.GO_16 library := by
  intro h k p oh ok_ sh sk eq
  have a := (MERGE_12 h p oh sh).2; have b := (MERGE_12 k p ok_ sk).2
  refine ⟨by rw [← a.1, ← b.1, eq], fun n hh hk => ⟨by rw [← (a.2 n hh).1, ← (b.2 n hk).1, eq], fun c => ?_⟩⟩
  rw [← (a.2 n hh).2 c, ← (b.2 n hk).2 c, eq]
theorem GO_18 : Ecrdt.GO_18 library := by
  intro h m n c ne; as_here
  have acts : ∀ x, Said (h.filter (notContentOf m)) x ↔ Said h x := fun x => by simp [Said, notContentOf]
  have rules : ∀ x, Ruled (h.filter (notContentOf m)) x ↔ Ruled h x := fun x => by simp [Ruled, notContentOf]
  unfold shows
  rw [cell_same acts rules]
  congr 1
  rw [Bool.eq_iff_iff, holds_iff, holds_iff]
  simp only [acts, good_same acts rules, List.mem_filter, notContentOf, bne_iff_ne, ne_eq, ne, not_false_eq_true, and_true]
end Ecrdt.Model
