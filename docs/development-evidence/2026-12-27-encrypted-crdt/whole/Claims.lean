import Meets1
/-! Things that run out: whoever cheats, no more is taken than there is (CLAIM-3). -/
namespace Ecrdt.One
variable {K : Nat → Kind} {a : Deciding} {o : Placing}

theorem sum_split {A : Type} (f : A → Nat) (q : A → Bool) (l : List A) : (l.map f).sum = ((l.filter q).map f).sum + ((l.filter fun x => !q x).map f).sum := by
  induction l with
  | nil => rfl
  | cons x l ih => cases e : q x <;> simp [e, ih] <;> omega
/-- What is taken without asking stays within the shares. -/
theorem shares {S : Stage} {n : Name} : ∀ (sh : List (Who × Nat)) (T : List (Record × Nat)), (T.map (·.1)).Nodup → (∀ x ∈ T, ∀ y ∈ T, x.1.name = y.1.name → x.1 = y.1) →
    (∀ x ∈ T, S.there x.1 ∧ ¬ x.1.isWord ∧ S.once x.1 ∧ x.1.claims = some ⟨n, x.2⟩ ∧ ∃ much, (x.1.who, much) ∈ sh ∧
      ∀ l : List (Record × Nat), (l.map (·.1)).Nodup → (∀ y ∈ l, Ahead S x.1 y.1 ∧ y.1.claims = some ⟨n, y.2⟩) → (l.map (·.2)).sum + x.2 ≤ much) →
    (sh.map (·.1)).Nodup → (T.map (·.2)).sum ≤ (sh.map (·.2)).sum := by
  intro sh; induction sh with
  | nil =>
    intro T _ _ all _
    cases T with
    | nil => exact Nat.le_refl _
    | cons x T => obtain ⟨_, _, _, _, _, m, _⟩ := all x (.head _); cases m
  | cons p sh ih =>
    obtain ⟨w, m⟩ := p
    intro T nd own all ps
    have ps' := List.nodup_cons.mp (by simpa using ps : (w :: sh.map (·.1)).Nodup)
    rw [sum_split (·.2) (fun x : Record × Nat => decide (x.1.who = w)) T, List.map_cons, List.sum_cons]
    have sub1 := (List.filter_sublist (l := T) (p := fun x => decide (x.1.who = w))).map (·.1)
    have sub2 := (List.filter_sublist (l := T) (p := fun x => !decide (x.1.who = w))).map (·.1)
    refine Nat.add_le_add ?_ (ih _ (nd.sublist sub2) (fun x hx y hy => own x (List.mem_filter.mp hx).1 y (List.mem_filter.mp hy).1) (fun x hx => ?_) ps'.2)
    · generalize ht : T.filter (fun x => decide (x.1.who = w)) = T1 at sub1
      have mem : ∀ x ∈ T1, x ∈ T ∧ x.1.who = w := fun x hx => by rw [← ht] at hx; have := List.mem_filter.mp hx; exact ⟨this.1, of_decide_eq_true this.2⟩
      by_cases e : T1 = []
      · subst e; exact Nat.zero_le _
      have nd1 := nd.sublist sub1
      obtain ⟨r, mr, top⟩ := last_of (T1.map (·.1)) (by simpa using e) fun x hx y hy en => by
        obtain ⟨x', hx', rfl⟩ := List.mem_map.mp hx; obtain ⟨y', hy', rfl⟩ := List.mem_map.mp hy; exact own x' (mem x' hx').1 y' (mem y' hy').1 en
      obtain ⟨e0, he, rfl⟩ := List.mem_map.mp mr
      obtain ⟨_, _, _, _, much, mm, lim⟩ := all e0 (mem e0 he).1
      have much_m : much = m := by
        rw [(mem e0 he).2] at mm
        rcases List.mem_cons.mp mm with q | q
        · exact congrArg Prod.snd q
        · exact absurd (List.mem_map.mpr ⟨_, q, rfl⟩) ps'.1
      subst much_m
      have perm := List.perm_cons_erase he
      have ndc : ((e0 :: T1.erase e0).map (·.1)).Nodup := (perm.map _).nodup_iff.mp nd1
      have ndc' := List.nodup_cons.mp (by simpa using ndc : (e0.1 :: (T1.erase e0).map (·.1)).Nodup)
      have := lim (T1.erase e0) ndc'.2 fun y hy => by
        have hy1 := List.mem_of_mem_erase hy
        have ⟨t1, t2, t3, t4, _⟩ := all y (mem y hy1).1
        have ne : y.1 ≠ e0.1 := fun q => ndc'.1 (q ▸ List.mem_map_of_mem hy)
        exact ⟨⟨t1, t2, (mem y hy1).2.trans (mem e0 he).2.symm, t3, top y.1 (List.mem_map_of_mem hy1) ne⟩, t4⟩
      have s := (perm.map (·.2)).sum_nat
      rw [List.map_cons, List.sum_cons] at s; omega
    · have ⟨hx1, hx2⟩ := List.mem_filter.mp hx
      obtain ⟨t1, t2, t3, t4, much, mm, lim⟩ := all x hx1
      have ne : x.1.who ≠ w := by simpa using hx2
      refine ⟨t1, t2, t3, t4, much, (List.mem_cons.mp mm).resolve_left fun q => ne (congrArg Prod.fst q), lim⟩
theorem one_terms (law : a.Lawful) (me : Owner) (l : List Event) (p : Part) (t : Record) (g : Id) (ds : List Who) (need most : Nat) (sh : List (Who × Nat)) :
    let h := held a me l; let s := (asMeant K a o).run me l; let S := stage a h p; Calm l → OneName h → S.says t → t.body = .says (.terms g ds need most sh) →
    ∀ c : List (Record × Nat), (c.map (·.1)).Nodup →
      (∀ x ∈ c, S.there x.1 ∧ ¬ x.1.isWord ∧ Acc (asMeant K a o) s x.1 ∧ ¬ Listed S x.1 ∧ x.1.claims = some ⟨t.name, x.2⟩) → (c.map (·.2)).sum ≤ most := by
  intro h s S cl one ts tb c nd all
  classical
  have terms : ∀ {ds' need' left sh'}, Terms S t.name ds' need' left sh' → sh' = sh ∧ (sh.map (·.1)).Nodup ∧ left + (sh.map (·.2)).sum = most := by
    rintro ds' need' left sh' ⟨u, g', most', us, un, ub, _, nds, e⟩
    cases one u t (law.here us.1).1 (law.here ts.1).1 un
    rw [tb] at ub; cases ub; exact ⟨rfl, nds, e⟩
  have clear : ∀ x ∈ c, S.may x.1 .add ∧ ¬ x.1.isWord ∧ (Won S t.name x.1.name x.2 ∨ Shared S x.1 ⟨t.name, x.2⟩) ∧ ¬ Lost S ⟨t.name, x.2⟩ x.1.name := fun x hx => by
    obtain ⟨tx, act, ac, nl, cx⟩ := all x hx
    have good := (answer_yes act ((verdict_is me cl x.1).symm.trans ac)).1
    rw [show x.1.part = p from tx.2] at good
    cases good with
    | settled _ _ l => exact absurd l nl
    | fit _ made clr => exact ⟨clr.1 .add trivial, made.acts, clr.2.2 _ cx, fun lost => clr.2.1 .claim ⟨_, cx, lost⟩⟩
  have names : ∀ x ∈ c, ∀ y ∈ c, x.1.name = y.1.name → x.1 = y.1 := fun x hx y hy => one x.1 y.1 (all x hx).1.1 (all y hy).1.1
  rw [sum_split (·.2) (fun x : Record × Nat => decide (Won S t.name x.1.name x.2)) c]
  generalize hW : c.filter (fun x => decide (Won S t.name x.1.name x.2)) = W
  have memW : ∀ x ∈ W, x ∈ c ∧ Won S t.name x.1.name x.2 := fun x hx => by rw [← hW] at hx; have := List.mem_filter.mp hx; exact ⟨this.1, of_decide_eq_true this.2⟩
  have ndW : (W.map (·.1)).Nodup := hW ▸ nd.sublist (List.filter_sublist.map _)
  have rest : ((c.filter fun x => !decide (Won S t.name x.1.name x.2)).map (·.2)).sum ≤ (sh.map (·.2)).sum ∨ (c.filter fun x => !decide (Won S t.name x.1.name x.2)) = [] := by
    by_cases e : (c.filter fun x => !decide (Won S t.name x.1.name x.2)) = []
    · exact .inr e
    obtain ⟨x, hx⟩ := List.exists_mem_of_ne_nil _ e
    have memT : ∀ x ∈ c.filter (fun x => !decide (Won S t.name x.1.name x.2)), x ∈ c ∧ Shared S x.1 ⟨t.name, x.2⟩ := fun x hx => by
      have ⟨h1, h2⟩ := List.mem_filter.mp hx
      exact ⟨h1, (clear x h1).2.2.1.resolve_left (by simpa using h2)⟩
    have nds : (sh.map (·.1)).Nodup := by obtain ⟨_, _, _, _, _, tm, _⟩ := (memT x hx).2; exact (terms tm).2.1
    refine .inl (shares (S := S) (n := t.name) sh _ (nd.sublist (List.filter_sublist.map _)) (fun x hx y hy => names x (memT x hx).1 y (memT y hy).1) (fun x hx => ?_) nds)
    have ⟨h1, _, _, _, sh', much, tm, mm, lim⟩ := memT x hx
    cases (terms tm).1
    exact ⟨(all x h1).1, (clear x h1).2.1, ⟨(all x h1).1.2, .inr (clear x h1).1.2⟩, (all x h1).2.2.2.2, much, mm, lim⟩
  cases W with
  | nil =>
    simp only [List.map_nil, List.sum_nil, Nat.zero_add]
    -- Nobody was given anything, so all is within the shares, and these are within what there is.
    rcases rest with r | r
    · by_cases e : (c.filter fun x => !decide (Won S t.name x.1.name x.2)) = []
      · rw [e]; exact Nat.zero_le _
      · obtain ⟨x, hx⟩ := List.exists_mem_of_ne_nil _ e
        have ⟨h1, h2⟩ := List.mem_filter.mp hx
        obtain ⟨_, _, left, _, _, tm, _⟩ := (clear x h1).2.2.1.resolve_left (by simpa using h2)
        have := (terms tm).2.2; omega
    · rw [r]; exact Nat.zero_le _
  | cons x W =>
    obtain ⟨hx, wx⟩ := memW x (.head _)
    obtain ⟨ds', need', left, sh', tm, _⟩ := id wx
    have tot := (terms tm).2.2
    have ndx := List.nodup_cons.mp (by simpa using ndW : (x.1 :: W.map (·.1)).Nodup)
    have f1 : ((W.map fun y => (y.1.name, y.2)).map (·.1)).Nodup := by
      rw [List.map_map]
      exact List.pairwise_map.mpr ((List.pairwise_map.mp ndx.2).imp_of_mem fun {y z} hy hz ne e => ne (names y (memW y (.tail _ hy)).1 z (memW z (.tail _ hz)).1 e))
    have f2 : x.1.name ∉ (W.map fun y => (y.1.name, y.2)).map (·.1) := by
      rw [List.map_map]; intro m; obtain ⟨y, hy, e⟩ := List.mem_map.mp m
      exact ndx.1 (names y (memW y (.tail _ hy)).1 x hx e ▸ List.mem_map_of_mem hy)
    have f3 : ∀ y ∈ W.map fun y => (y.1.name, y.2), Won S t.name y.1 y.2 := fun y hy => by obtain ⟨z, hz, rfl⟩ := List.mem_map.mp hy; exact (memW z (.tail _ hz)).2
    have lim : ¬ left < x.2 + ((W.map fun y => (y.1.name, y.2)).map (·.2)).sum := fun lt => (clear x hx).2.2.2 (.inl ⟨ds', need', left, sh', tm, _, f1, f2, f3, lt⟩)
    have e2 : ((W.map fun y => (y.1.name, y.2)).map (·.2)).sum = (W.map (·.2)).sum := by rw [List.map_map]; rfl
    rw [e2] at lim
    simp only [List.map_cons, List.sum_cons]
    rcases rest with r | r
    · omega
    · rw [r]; simp only [List.map_nil, List.sum_nil]; omega
/-- And of two words about one thing at most one holds, so all claims that count were made under the same one. -/
theorem lines_CLAIM_3 (law : a.Lawful) : CLAIM_3 a (asMeant K a o) := by
  intro me l p g most h s S cl one bound c nd all
  cases c with
  | nil => exact Nat.zero_le _
  | cons x0 c' =>
    generalize hc : x0 :: c' = c at nd all ⊢
    have holds : ∀ x ∈ c, ∃ t ds need m sh, S.says t ∧ t.body = .says (.terms g ds need m sh) ∧ x.1.claims = some ⟨t.name, x.2⟩ ∧ Holds S t g := fun x hx => by
      obtain ⟨tx, act, ac, nl, t, ds, need, m, sh, ts, tb, cx⟩ := all x hx
      refine ⟨t, ds, need, m, sh, ts, tb, cx, ?_⟩
      have good := (answer_yes act ((verdict_is me cl x.1).symm.trans ac)).1
      rw [show x.1.part = p from tx.2] at good
      have tm : ∃ ds need left sh, Terms S t.name ds need left sh := by
        cases good with
        | settled _ _ l => exact absurd l nl
        | fit _ _ clr =>
          rcases clr.2.2 _ cx with ⟨a1, a2, a3, a4, tm, _⟩ | ⟨a1, a2, a3, a4, _, tm, _⟩ <;> exact ⟨a1, a2, a3, a4, tm⟩
      obtain ⟨_, _, _, _, u, g', _, us, un, ub, ho, _⟩ := tm
      cases one u t (law.here us.1).1 (law.here ts.1).1 un
      rw [tb] at ub; cases ub; exact ho
    obtain ⟨t, ds, need, m, sh, ts, tb, _, ho⟩ := holds x0 (hc ▸ .head _)
    refine Nat.le_trans (one_terms (K := K) (o := o) law me l p t g ds need m sh cl one ts tb c nd fun x hx => ?_) (bound t ds need m sh ts tb)
    obtain ⟨tx, act, ac, nl, _⟩ := all x hx
    obtain ⟨t', ds', need', m', sh', ts', tb', cx, ho'⟩ := holds x hx
    have : t'.name = t.name := by
      rcases ho t' ds' need' m' sh' ts' tb' with e | ⟨p1, p2⟩
      · exact e
      · rcases ho' t ds need m sh ts tb with e | ⟨q1, _⟩
        · exact e.symm
        · exact absurd q1 p2
    exact ⟨tx, act, ac, nl, this ▸ cx⟩
end Ecrdt.One
