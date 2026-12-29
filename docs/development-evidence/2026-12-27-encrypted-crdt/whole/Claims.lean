import Meets1
/-! Things that run out: whoever cheats, no more is taken than there is (CLAIM-3), and what is settled counts too. -/
namespace Ecrdt.One
variable {K : Nat → Kind} {a : Deciding} {o : Placing}

theorem sum_split {A : Type} (f : A → Nat) (q : A → Bool) (l : List A) : (l.map f).sum = ((l.filter q).map f).sum + ((l.filter fun x => !q x).map f).sum := by
  induction l with
  | nil => rfl
  | cons x l ih => cases e : q x <;> simp [e, ih] <;> omega
/-- Of several acts by one person the last one, if what is settled goes first. -/
theorem last_sooner {S : Stage} (l : List Record) (ne : l ≠ []) (own : ∀ x ∈ l, ∀ y ∈ l, x.name = y.name → x = y) (w : Who)
    (all : ∀ x ∈ l, S.there x ∧ ¬ x.isWord ∧ x.who = w ∧ (Listed S x ∨ S.once x)) : ∃ r ∈ l, ∀ x ∈ l, x ≠ r → Sooner S r x := by
  classical
  let u := l.filter fun x => ¬ Listed S x
  have mem : ∀ {x}, x ∈ u ↔ x ∈ l ∧ ¬ Listed S x := fun {x} => by simp [u]
  by_cases c : u = []
  · obtain ⟨r, m, top⟩ := last_of l ne own
    have li : ∀ x ∈ l, Listed S x := fun x m => Classical.byContradiction fun no => by have := mem.mpr ⟨m, no⟩; rw [c] at this; cases this
    exact ⟨r, m, fun x mx nx => have a := all x mx; ⟨a.1, a.2.1, a.2.2.1.trans (all r m).2.2.1.symm, .inr ⟨.inl (li x mx), top x mx nx⟩⟩⟩
  · obtain ⟨r, m, top⟩ := last_of u c fun x hx y hy => own x (mem.mp hx).1 y (mem.mp hy).1
    have ⟨m, nr⟩ := mem.mp m
    refine ⟨r, m, fun x mx nx => have a := all x mx; ⟨a.1, a.2.1, a.2.2.1.trans (all r m).2.2.1.symm, ?_⟩⟩
    by_cases lx : Listed S x
    · exact .inl ⟨lx, nr⟩
    · exact .inr ⟨.inr ⟨nr, a.2.2.2.resolve_left lx⟩, top x (mem.mpr ⟨mx, lx⟩) nx⟩
/-- What is taken without asking stays within the shares. -/
theorem shares {S : Stage} {n : Name} : ∀ (sh : List (Who × Nat)) (T : List (Record × Nat)), (T.map (·.1)).Nodup → (∀ x ∈ T, ∀ y ∈ T, x.1.name = y.1.name → x.1 = y.1) →
    (∀ x ∈ T, S.there x.1 ∧ ¬ x.1.isWord ∧ (Listed S x.1 ∨ S.once x.1) ∧ x.1.claims = some ⟨n, x.2⟩ ∧ ∃ much, (x.1.who, much) ∈ sh ∧
      ∀ l : List (Record × Nat), (l.map (·.1)).Nodup → (∀ y ∈ l, Sooner S x.1 y.1 ∧ y.1.claims = some ⟨n, y.2⟩) → (l.map (·.2)).sum + x.2 ≤ much) →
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
      obtain ⟨r, mr, top⟩ := last_sooner (S := S) (T1.map (·.1)) (by simpa using e) (fun x hx y hy en => by
        obtain ⟨x', hx', rfl⟩ := List.mem_map.mp hx; obtain ⟨y', hy', rfl⟩ := List.mem_map.mp hy; exact own x' (mem x' hx').1 y' (mem y' hy').1 en) w fun x hx => by
          obtain ⟨x', hx', rfl⟩ := List.mem_map.mp hx; have a := all x' (mem x' hx').1; exact ⟨a.1, a.2.1, (mem x' hx').2, a.2.2.1⟩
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
        have ne : y.1 ≠ e0.1 := fun q => ndc'.1 (q ▸ List.mem_map_of_mem hy)
        exact ⟨top y.1 (List.mem_map_of_mem hy1) ne, (all y (mem y hy1).1).2.2.2.1⟩
      have s := (perm.map (·.2)).sum_nat
      rw [List.map_cons, List.sum_cons] at s; omega
    · have ⟨hx1, hx2⟩ := List.mem_filter.mp hx
      obtain ⟨t1, t2, t3, t4, much, mm, lim⟩ := all x hx1
      have ne : x.1.who ≠ w := by simpa using hx2
      refine ⟨t1, t2, t3, t4, much, (List.mem_cons.mp mm).resolve_left fun q => ne (congrArg Prod.fst q), lim⟩
/-- The names of some of these claims, with what they ask for. -/
def asked (l : List (Record × Nat)) : List (Name × Nat) := l.map fun y => (y.1.name, y.2)
theorem asked_sum (l : List (Record × Nat)) : ((asked l).map (·.2)).sum = (l.map (·.2)).sum := by unfold asked; rw [List.map_map]; rfl
theorem asked_once {l : List (Record × Nat)} (nd : (l.map (·.1)).Nodup) (own : ∀ x ∈ l, ∀ y ∈ l, x.1.name = y.1.name → x.1 = y.1) : ((asked l).map (·.1)).Nodup := by
  unfold asked; rw [List.map_map]
  exact List.pairwise_map.mpr ((List.pairwise_map.mp nd).imp_of_mem fun {y z} hy hz ne e => ne (own y hy z hz e))
/-- **No more is taken than there is**, as long as one of these claims is not settled. -/
theorem not_past (law : a.Lawful) : ∀ me l p g most, let h := held a me l; let s := (asMeant K a o).run me l; let S := stage a h p; Calm l → OneName h →
    (∀ t ds need m sh, S.says t → t.part ≠ everywhere → t.body = .says (.terms g ds need m sh) → m ≤ most) → ∀ c : List (Record × Nat), (c.map (·.1)).Nodup →
    (∀ x ∈ c, S.there x.1 ∧ ¬ x.1.isWord ∧ Acc (asMeant K a o) s x.1 ∧ Asks S x.1 g x.2) → (c.map (·.2)).sum ≤ most ∨ ∀ x ∈ c, Listed S x.1 := by
  intro me l p g most h s S cl one bound c nd all
  refine Classical.or_iff_not_imp_right.mpr fun open_ => ?_
  classical
  obtain ⟨u, open_⟩ := Classical.not_forall.mp open_; have ⟨hu, lu⟩ := Classical.not_imp.mp open_
  have own : ∀ x ∈ c, ∀ y ∈ c, x.1.name = y.1.name → x.1 = y.1 := fun x hx y hy => one x.1 y.1 (all x hx).1.1 (all y hy).1.1
  have rec_ : ∀ {t}, S.there t ∨ S.says t → Here h t := fun x => x.elim (·.1) fun x => (law.here x.1).1
  -- What is known of a claim that is not settled.
  have clear : ∀ x ∈ c, ¬ Listed S x.1 → S.may x.1 .add ∧ ∀ d, x.1.claims = some d → (Won S d.terms x.1.name d.much ∨ Shared S x.1 d) ∧ ¬ Lost S x.1 d := fun x hx nl => by
    obtain ⟨tx, act, ac, _⟩ := all x hx
    have good := (answer_yes act ((verdict_is me cl x.1).symm.trans ac)).1
    rw [show x.1.part = p from tx.2] at good
    cases good with
    | settled _ _ l => exact absurd l nl
    | fit _ made clr => exact ⟨clr.1 .add trivial, fun d cx => ⟨clr.2.2 _ cx, fun lost => clr.2.1 .claim ⟨_, cx, lost⟩⟩⟩
  -- Its terms hold, and nobody else's about this thing do.
  obtain ⟨n, cu, ru⟩ := (all u hu).2.2.2
  have ⟨may_, cu'⟩ := clear u hu lu; have ⟨fits_, kept⟩ := cu' _ cu
  have tm : ∃ ds need left sh, Terms S n ds need left sh := by rcases fits_ with ⟨a1, a2, a3, a4, tm, _⟩ | ⟨a1, a2, a3, a4, _, tm, _⟩ <;> exact ⟨a1, a2, a3, a4, tm⟩
  obtain ⟨ds, need, left, sh, tm⟩ := tm
  obtain ⟨t, g', m, ⟨ts, tp⟩, tn, tb, ho, nds, sum_⟩ := id tm
  have gg : g' = g := by obtain ⟨t', _, _, _, _, ht, en, b⟩ := ru; cases one t t' (rec_ (.inr ts)) (rec_ ht) (tn.trans en.symm); rw [b] at tb; cases tb; rfl
  subst gg
  have only : ∀ {k ds' need' left' sh'}, Terms S k ds' need' left' sh' → Regarding S k g' → k = n ∧ left' = left ∧ sh' = sh := by
    rintro k ds' need' left' sh' ⟨v, g₁, m₁, ⟨vs, vp⟩, vn, vb, vo, nd', sum'⟩ ⟨t', _, _, _, _, ht, en, b⟩
    have e := one v t' (rec_ (.inr vs)) (rec_ ht) (vn.trans en.symm)
    rw [e] at vs vp vn vb vo; rw [b] at vb; cases vb
    have e : t'.name = t.name := by
      rcases ho t' _ _ _ _ vs vp b with e | ⟨p1, p2⟩
      · exact e
      · rcases vo t _ _ _ _ ts tp tb with e | ⟨q1, _⟩
        · exact e.symm
        · exact absurd q1 p2
    cases one t' t (rec_ (.inr vs)) (rec_ (.inr ts)) e; rw [tb] at b; cases b
    exact ⟨en.symm.trans tn, by omega, rfl⟩
  -- Some lie in their makers' own shares. The others were given what they ask for, or have it for good.
  let own_ (x : Record × Nat) : Prop := ∀ d, x.1.claims = some d → Shared S x.1 d
  have part : ∀ x ∈ c, own_ x → x.1.claims = some ⟨n, x.2⟩ ∧ ∃ much, (x.1.who, much) ∈ sh ∧
      ∀ l : List (Record × Nat), (l.map (·.1)).Nodup → (∀ y ∈ l, Sooner S x.1 y.1 ∧ y.1.claims = some ⟨n, y.2⟩) → (l.map (·.2)).sum + x.2 ≤ much := fun x hx ox => by
    obtain ⟨k, cx, rx⟩ := (all x hx).2.2.2
    obtain ⟨ds', need', left', sh', much, tm', mm, lim⟩ := ox _ cx
    obtain ⟨rfl, _, rfl⟩ := only tm' rx
    exact ⟨cx, much, mm, lim⟩
  have rest : ∀ x ∈ c, ¬ own_ x → (¬ Listed S x.1 → Won S n x.1.name x.2) ∧ (Listed S x.1 → Spent S n x.1.name x.2) := fun x hx ox => by
    obtain ⟨tx, act, _, k, cx, rx⟩ := all x hx
    have no : ¬ Shared S x.1 ⟨k, x.2⟩ := fun s => ox fun d e => by rw [cx] at e; cases e; exact s
    refine ⟨fun nl => ?_, fun l => ⟨x.1, k, g', tx, act, rfl, l, cx, rx, ru, no⟩⟩
    have w := (((clear x hx nl).2 _ cx).1).resolve_right no
    obtain ⟨_, _, _, _, tm', _⟩ := id w
    cases (only tm' rx).1; exact w
  rw [sum_split (·.2) (fun x : Record × Nat => decide (own_ x)) c]
  have inn : ((c.filter fun x => decide (own_ x)).map (·.2)).sum ≤ (sh.map (·.2)).sum := by
    have mem : ∀ x ∈ c.filter fun x => decide (own_ x), x ∈ c ∧ own_ x := fun x hx => by have := List.mem_filter.mp hx; exact ⟨this.1, of_decide_eq_true this.2⟩
    refine shares (S := S) (n := n) sh _ (nd.sublist (List.filter_sublist.map _)) (fun x hx y hy => own x (mem x hx).1 y (mem y hy).1) (fun x hx => ?_) nds
    have ⟨h1, h2⟩ := mem x hx; have ⟨cx, much, mm, lim⟩ := part x h1 h2; have a := all x h1
    exact ⟨a.1, a.2.1, Classical.or_iff_not_imp_left.mpr fun nl => ⟨a.1.2, .inr (clear x h1 nl).1.2⟩, cx, much, mm, lim⟩
  have out : ((c.filter fun x => !decide (own_ x)).map (·.2)).sum ≤ left := by
    generalize hR : (c.filter fun x => !decide (own_ x)) = R
    have mem : ∀ x ∈ R, x ∈ c ∧ ¬ own_ x := fun x hx => by rw [← hR] at hx; have := List.mem_filter.mp hx; exact ⟨this.1, by simpa using this.2⟩
    have ndR : (R.map (·.1)).Nodup := hR ▸ nd.sublist (List.filter_sublist.map _)
    refine Classical.byContradiction fun big => ?_
    by_cases some_ : ∃ x ∈ R, ¬ Listed S x.1
    · -- One of them is not settled. To that one all the others are what was given away.
      obtain ⟨x, hx, nl⟩ := some_
      have ⟨h1, h2⟩ := mem x hx
      obtain ⟨k, cx, rx⟩ := (all x h1).2.2.2
      have no : ¬ Shared S x.1 ⟨k, x.2⟩ := fun s => h2 fun d e => by rw [cx] at e; cases e; exact s
      have ⟨w, lost⟩ := (clear x h1 nl).2 _ cx
      obtain ⟨_, _, _, _, tm', _⟩ := id (w.resolve_right no)
      cases (only tm' rx).1
      have perm := List.perm_cons_erase hx
      have ndc := List.nodup_cons.mp (by simpa using (perm.map (·.1)).nodup_iff.mp ndR : (x.1 :: (R.erase x).map (·.1)).Nodup)
      have sub : ∀ y ∈ R.erase x, y ∈ R := fun y hy => List.mem_of_mem_erase hy
      refine lost (.inl ⟨ds, need, left, sh, tm, asked (R.erase x), asked_once ndc.2 fun y hy z hz => own y (mem y (sub y hy)).1 z (mem z (sub z hz)).1, fun m => ?_, .inl ⟨no, fun y hy => ?_, ?_⟩⟩)
      · unfold asked at m; rw [List.map_map] at m; obtain ⟨y, hy, e⟩ := List.mem_map.mp m
        exact ndc.1 (own y (mem y (sub y hy)).1 x h1 e ▸ List.mem_map_of_mem hy)
      · obtain ⟨z, hz, rfl⟩ := List.mem_map.mp hy
        have ⟨z1, z2⟩ := mem z (sub z hz)
        by_cases lz : Listed S z.1
        · exact .inr ((rest z z1 z2).2 lz)
        · exact .inl ((rest z z1 z2).1 lz)
      · rw [asked_sum]; have s := (perm.map (·.2)).sum_nat; rw [List.map_cons, List.sum_cons] at s; show left < x.2 + _; omega
    · -- All of them are settled. Then nobody gets anything more, and `u` would be lost.
      have li : ∀ x ∈ R, Listed S x.1 := fun x hx => Classical.byContradiction fun no => some_ ⟨x, hx, no⟩
      refine kept (.inl ⟨ds, need, left, sh, tm, asked R, asked_once ndR fun y hy z hz => own y (mem y hy).1 z (mem z hz).1, fun m => ?_, .inr ⟨fun y hy => ?_, by rw [asked_sum]; omega⟩⟩)
      · unfold asked at m; rw [List.map_map] at m; obtain ⟨y, hy, e⟩ := List.mem_map.mp m
        exact lu (own y (mem y hy).1 u hu e ▸ li y hy)
      · obtain ⟨z, hz, rfl⟩ := List.mem_map.mp hy; have ⟨z1, z2⟩ := mem z hz; exact (rest z z1 z2).2 (li z hz)
  have := bound t ds need m sh ts tp tb
  omega
theorem lines_CLAIM_3 (law : a.Lawful) : CLAIM_3 a (asMeant K a o) := by
  constructor
  · exact not_past law
  intro me l r c h S cl he act cr sh none_ stays e
  -- Nothing speaks against somebody's own share but that it was let go, or that more was settled than there is.
  obtain ⟨c', cr', l⟩ := (answer_ground (S := S) ⟨he, rfl⟩ act ((verdict_is (K := K) (o := o) me cl r).symm.trans e)).2; rw [cr] at cr'; cases cr'
  rcases l with ⟨ds, need, left, sh', _, l, _, _, ⟨no, _⟩ | ⟨all, lt⟩⟩ | ⟨_, _, _, _, _, pos, l, _, len, each⟩
  · exact no sh
  · cases l with
    | nil => exact absurd lt (Nat.not_lt_zero _)
    | cons x l => exact none_ _ _ (all x (.head _))
  · cases l with
    | nil => exact absurd len (Nat.not_le.mpr pos)
    | cons d l => obtain ⟨s, hs, _, b⟩ := (each d (.head _)).2.2; exact stays s hs b
end Ecrdt.One
