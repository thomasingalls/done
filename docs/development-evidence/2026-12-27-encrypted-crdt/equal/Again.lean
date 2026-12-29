import Talk
/-! Two readings side by side: the same people and the same later changes, after two different pasts. And one reading with more in it that can never matter. -/
namespace Ecrdt.Equal
variable {S : Type} {w : Signed S} {A F J : S → Prop}

/-- **It makes no difference any more that this was said**, and nobody waits for anything because of it. One was enough, or it has come about. -/
def Over (w : Signed S) (r : Roll S) (m : S) : Prop :=
  (w.takes ≤ 1 ∧ ∀ p, w.does m ≠ .hand p) ∨ (∃ p, w.does m = .in_ p ∧ r.has p) ∨ ∃ p, w.does m = .out p ∧ ¬ r.has p
/-- Nothing that somebody said still needs others. -/
def Quiet (w : Signed S) (r : Roll S) : Prop := ∀ m, r.said m → Over w r m
/-- The same, for something that whoever made `F` had heard of, while something is read. Whoever is there by it has all rights in `F`. -/
def Old (w : Signed S) (F : S → Prop) (asked : Who → Prop) (r : Roll S) (m : S) : Prop := (∀ f, F f → w.knows f m) ∧
  ((w.takes ≤ 1 ∧ ∀ p, w.does m ≠ .hand p) ∨ (∃ p, w.does m = .in_ p ∧ r.has p ∧ ∀ f, F f → w.by_ f = p → r.may f ∧ r.kept f) ∨
    ∃ p, w.does m = .out p ∧ ¬ r.has p ∧ ¬ asked p ∧ ∀ f, F f → w.by_ f = p → ¬ r.kept f)
/-- As far as anything in `F` can tell, the two are the same. -/
structure Like (w : Signed S) (F : S → Prop) (asked : Who → Prop) (r r' : Roll S) : Prop where
  has : r.has = r'.has
  owner : r.owner = r'.owner
  may : ∀ f, F f → (r.may f ↔ r'.may f)
  clear : ∀ f, F f → ∀ p, (r.clear p f ↔ r'.clear p f)
  kept : ∀ f, F f → (r.kept f ↔ r'.kept f)
  said : ∀ f, F f → (r.said f ↔ r'.said f)
  old : ∀ m, r.said m → ¬ F m → Old w F asked r m
  old' : ∀ m, r'.said m → ¬ F m → Old w F asked r' m
theorem Like.symm {asked : Who → Prop} {r r' : Roll S} (h : Like w F asked r r') : Like w F asked r' r :=
  ⟨h.has.symm, h.owner.symm, fun f ff => (h.may f ff).symm, fun f ff p => (h.clear f ff p).symm, fun f ff => (h.kept f ff).symm, fun f ff => (h.said f ff).symm, h.old', h.old⟩
/-- What is over stays over whatever people do who had heard of it. -/
theorem old_with {G : S → Prop} {asked : Who → Prop} {r : Roll S} {n m : S} (fn : F n) (h : Old w F asked r m) (s : (r.with_ w G asked n).said m) : Old w F asked (r.with_ w G asked n) m := by
  refine ⟨h.1, ?_⟩
  rcases h.2 with h2 | ⟨p, d, hp, ri⟩ | ⟨p, d, np, na, nk⟩
  · exact .inl h2
  · refine .inr (.inl ⟨p, d, ?_⟩)
    unfold Roll.with_ at s ⊢; split
    · exact ⟨.inr hp, fun f ff b => ⟨.inr (ri f ff b).1, .inr (ri f ff b).2⟩⟩
    · rename_i q dn; rw [dn] at s
      have ne : p ≠ q := fun e => (s.2.2 (.inl (e ▸ d))).1 (e ▸ hp)
      exact ⟨⟨ne, hp⟩, fun f ff b => ⟨⟨b ▸ ne, (ri f ff b).1⟩, (ri f ff b).2, fun e => absurd (b.symm.trans e) ne⟩⟩
    · rename_i l dn; rw [dn] at s
      have pl : p ∈ l := (s.2.2 p).1 (.inl d)
      exact ⟨pl, fun f ff b => ⟨⟨b ▸ pl, .inl (ri f ff b).1⟩, .inl (ri f ff b).2, .inl (b ▸ pl)⟩⟩
    · exact ⟨hp, ri⟩
    · exact ⟨hp, ri⟩
  · refine .inr (.inr ⟨p, d, ?_, na, ?_⟩) <;> (unfold Roll.with_ at s ⊢; split)
    · rename_i q dn; rw [dn] at s; rintro (e | hp)
      · subst e; exact np (s.2 d (h.1 n fn))
      · exact np hp
    · exact fun x => np x.2
    · rename_i l dn; rw [dn] at s; exact (s.2.2 p).2 d (h.1 n fn)
    · exact np
    · exact np
    · rename_i q dn; rw [dn] at s; rintro f ff b (⟨e, _⟩ | k)
      · exact np ((b.symm.trans e) ▸ s.2 ((b.symm.trans e) ▸ d) (h.1 n fn))
      · exact nk f ff b k
    · exact fun f ff b k => nk f ff b k.1
    · rename_i l dn; rw [dn] at s; have off := (s.2.2 p).2 d (h.1 n fn); exact fun f ff b k => k.1.elim (nk f ff b) fun x => off (b ▸ x.1)
    · exact nk
    · exact nk
/-- To say something throws out nothing that somebody did who is there. -/
theorem kept_says {r : Roll S} {n f : S} (h : r.has (w.by_ f)) : (r.says w n).kept f ↔ r.kept f := ⟨And.left, fun k => ⟨k, fun d => d.2.2.1 h⟩⟩
theorem all_says {r : Roll S} {n : S} {p : Who} (hp : r.has p) (h : ∀ f, F f → w.by_ f = p → r.may f ∧ r.kept f) : ∀ f, F f → w.by_ f = p → (r.says w n).may f ∧ (r.says w n).kept f :=
  fun f ff b => ⟨(h f ff b).1, (kept_says (b ▸ hp)).mpr (h f ff b).2⟩
section
variable {asked : Who → Prop} {r r' : Roll S} (h : Like w F asked r r') {n : S} (f : F n)
include h
theorem offered_like : Offered w r n ↔ Offered w r' n := by
  have one : ∀ {r r' : Roll S}, Like w F asked r r' → Offered w r n → Offered w r' n := by
    rintro r r' h ⟨m, a, b, c, d⟩
    by_cases fm : F m
    · exact ⟨m, (h.said m fm).mp a, h.owner ▸ b, c, d⟩
    · rcases (h.old m a fm).2 with x | ⟨p, x, _⟩ | ⟨p, x, _⟩
      · exact absurd c (x.2 _)
      · rw [c] at x; cases x
      · rw [c] at x; cases x
  exact ⟨one h, one h.symm⟩
include f
/-- What still counts of what somebody of `F` did goes in both or in neither: whoever else had said so is of no account, or that person had done nothing of it. -/
theorem gone_like {P P' : S → Prop} {m : S} (fm : F m) (d : w.does n = .out (w.by_ m)) (same : ∀ u, F u → (P u ↔ P' u)) (a : ∀ u, P u → u = n ∨ r.said u) (b : ∀ u, P' u → u = n ∨ r'.said u) (pn : P n ∧ w.by_ n ≠ w.by_ m ∨ w.does n = .out (w.by_ n)) (k : r.kept m) : Gone w r.has P r n m ↔ Gone w r'.has P' r' n m := by
  by_cases one : w.takes ≤ 1
  · rw [gone_one one pn, gone_one one (pn.imp (And.imp_left (same n f).mp) id)]
  refine gone_same h.has h.owner fun u du _ => ?_
  by_cases fu : F u
  · exact same u fu
  have no : ∀ {r r' : Roll S}, Like w F asked r r' → r.kept m → ¬ r.said u := fun h k s => by
    rcases (h.old u s fu).2 with x | ⟨q, x, _⟩ | ⟨q, x, _, _, nk⟩
    · exact one x.1
    · rw [du, d] at x; cases x
    · rw [du, d] at x; cases x; exact nk m fm rfl k
  exact ⟨fun x => ((a u x).elim (fun e => fu (e ▸ f)) (no h k)).elim, fun x => ((b u x).elim (fun e => fu (e ▸ f)) (no h.symm ((h.kept m fm).mp k))).elim⟩
theorem may_like : May w asked r n ↔ May w asked r' n := by
  unfold May; rw [h.may n f]; refine and_congr_right fun _ => ?_; split
  · exact h.clear n f _
  · rw [h.has, h.owner]
  · rw [offered_like h]
  · exact .rfl
theorem says_like : Like w F asked (r.says w n) (r'.says w n) := by
  have e : Stands w r n ↔ Stands w r' n := by
    unfold Stands; rw [h.may n f]; refine and_congr_right fun _ => ?_; split
    · exact h.clear n f _
    · rw [h.owner]
    · rw [h.owner, h.clear n f]
    · exact .rfl
  have old : ∀ {r r' : Roll S}, Like w F asked r r' → ∀ m, (r.says w n).said m → ¬ F m → Old w F asked (r.says w n) m := fun h m s fm => s.elim (fun s => absurd (s.1 ▸ f) fm) fun s =>
    have ⟨a, b⟩ := h.old m s.1 fm; ⟨a, b.imp id (Or.imp (fun ⟨p, d, hp, x⟩ => ⟨p, d, hp, all_says hp x⟩) fun ⟨p, d, np, na, nk⟩ => ⟨p, d, np, na, fun f ff b k => nk f ff b k.1⟩)⟩
  refine ⟨h.has, h.owner, h.may, h.clear, fun m fm => ?_, fun m fm => by unfold Roll.says; dsimp only; rw [e, h.said m fm, h.may n f], old h, old h.symm⟩
  show _ ∧ ¬ Drops w r n m ↔ _ ∧ ¬ Drops w r' n m
  by_cases k : r.kept m
  · refine and_congr (h.kept m fm) (not_congr ?_)
    unfold Drops; rw [h.may n f, h.has, h.clear n f]
    refine and_congr_right fun _ => and_congr_right fun d => and_congr_right fun _ => and_congr_right fun cl => ?_
    have := gone_like h f fm d (fun u fu => and_congr (or_congr .rfl (h.said u fu)) (h.clear u fu _)) (fun _ => And.left) (fun _ => And.left)
      ((Classical.em (w.by_ n = w.by_ m)).elim (fun e => .inr (e ▸ d)) fun e => .inl ⟨⟨.inl rfl, (h.clear n f _).mpr cl⟩, e⟩) k
    rw [h.has] at this; exact this
  · exact ⟨fun x => absurd x.1 k, fun x => absurd ((h.kept m fm).mpr x.1) k⟩
/-- Whether something is enough can only differ where the person is there already. -/
theorem enough_like (m : May w asked r n) : (Enough w r n ↔ Enough w r' n) ∨ ∃ p, w.does n = .in_ p ∧ r.has p ∧ ∀ f, F f → w.by_ f = p → r.may f ∧ r.kept f := by
  by_cases one : w.takes ≤ 1
  · exact .inl ⟨fun _ => enough_one one _ _, fun _ => enough_one one _ _⟩
  refine Classical.or_iff_not_imp_right.mpr fun no => ?_
  -- whoever says the same said it in `F`
  have key : ∀ {r r' : Roll S}, Like w F asked r r' → r.has = r'.has → May w asked r n → (¬ ∃ p, w.does n = .in_ p ∧ r.has p ∧ ∀ f, F f → w.by_ f = p → r.may f ∧ r.kept f) → Enough w r n → Enough w r' n := by
    rintro r r' h hs m no (o | en)
    · exact .inl (h.owner ▸ o)
    · refine .inr ?_; rw [← hs]; refine en.mono fun p x => x.imp id fun ⟨u, a, b, c, d⟩ => ⟨u, (h.said u ?_).mp a, b, c, d⟩
      refine Classical.byContradiction fun fu => ?_
      rcases (h.old u a fu).2 with x | ⟨q, x, y⟩ | ⟨q, x, nq, na, _⟩
      · exact one x.1
      · exact no ⟨q, c ▸ x, y⟩
      · unfold May at m; rw [← c, x] at m; exact m.2.1.elim nq na
  refine ⟨key h h.has m no, key h.symm h.has.symm ((may_like h f).mp m) fun ⟨p, a, b, c⟩ => no ⟨p, a, h.has ▸ b, fun f ff e => ?_⟩⟩
  have := c f ff e; exact ⟨(h.may f ff).mpr this.1, (h.kept f ff).mpr this.2⟩
end
theorem with_like {G : S → Prop} {asked : Who → Prop} {r r' : Roll S} (h : Like w F asked r r') {n : S} (f : F n) (pn : ∀ q, w.does n = .out q → r.said n ∧ w.by_ n ≠ q ∨ w.does n = .out (w.by_ n)) : Like w F asked (r.with_ w G asked n) (r'.with_ w G asked n) := by
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, fun m s fm => old_with f (h.old m ?_ fm) s, fun m s fm => old_with f (h.old' m ?_ fm) s⟩
  · unfold Roll.with_; split <;> simp only [h.has]
  · unfold Roll.with_; split <;> simp only [h.owner]
  · intro f ff; unfold Roll.with_; split <;> simp only [h.may f ff]
  · intro f ff p; unfold Roll.with_; split <;> simp only [h.clear f ff p]
  · intro m fm; unfold Roll.with_; split
    · dsimp only; rw [h.kept m fm]
    · rename_i q d
      by_cases k : r.kept m
      · refine and_congr (h.kept m fm) (forall_congr' fun e => not_congr ?_)
        exact gone_like h f fm (d.trans (congrArg _ e.symm)) h.said (fun _ => .inr) (fun _ => .inr) (e ▸ pn q d) k
      · exact ⟨fun x => absurd x.1 k, fun x => absurd ((h.kept m fm).mpr x.1) k⟩
    · dsimp only; rw [h.kept m fm, h.has, gone_same rfl h.owner fun _ _ _ => .rfl]
    · exact h.kept m fm
    · exact h.kept m fm
  · intro f ff; unfold Roll.with_; split <;> simp only [h.said f ff, h.has]
  · unfold Roll.with_ at s; split at s <;> first | exact s | exact s.1
  · unfold Roll.with_ at s; split at s <;> first | exact s | exact s.1
theorem works_like {G : S → Prop} {asked : Who → Prop} {r r' : Roll S} (h : Like w F asked r r') {n : S} (f : F n) :
    (Works w G asked r n ↔ Works w G asked r' n) ∨ ∃ p, w.does n = .in_ p ∧ r.has p ∧ ∀ f, F f → w.by_ f = p → r.may f ∧ r.kept f := by
  by_cases m : May w asked r n
  · refine (enough_like h f m).imp (fun e => ?_) id
    unfold Works; split
    · rw [may_like h f, e]
    · rw [may_like h f, e]
    · rw [voices_owner h.owner, h.owner]
    · exact may_like h f
    · exact .rfl
  · refine .inl ?_
    have m' := fun x => m ((may_like h f).mpr x)
    unfold Works; split
    · exact ⟨fun x => absurd x.1 m, fun x => absurd x.1 m'⟩
    · exact ⟨fun x => absurd x.1 m, fun x => absurd x.1 m'⟩
    · rw [voices_owner h.owner, h.owner]
    · exact may_like h f
    · exact .rfl
/-- Where somebody is there already, and has all rights in `F`, letting them in once more makes no difference. -/
theorem again_like {G : S → Prop} {asked : Who → Prop} {r r' : Roll S} (h : Like w F asked r r') {n : S} {p : Who} (d : w.does n = .in_ p) (hp : r.has p) (ri : ∀ f, F f → w.by_ f = p → r.may f ∧ r.kept f) :
    Like w F asked (r.with_ w G asked n) r' := by
  have a : (r.with_ w G asked n).has = r.has := by unfold Roll.with_; rw [d]; exact funext fun q => propext ⟨fun x => x.elim (fun e => e ▸ hp) id, .inr⟩
  have b : (r.with_ w G asked n).said = r.said := by unfold Roll.with_; rw [d]; exact funext fun q => propext ⟨And.left, fun x => ⟨x, fun _ _ => hp⟩⟩
  have c : ∀ f, F f → ((r.with_ w G asked n).may f ↔ r.may f) := fun f ff => by unfold Roll.with_; rw [d]; exact ⟨fun x => x.elim (fun x => (ri f ff x.1).1) id, .inr⟩
  have k : ∀ f, F f → ((r.with_ w G asked n).kept f ↔ r.kept f) := fun f ff => by unfold Roll.with_; rw [d]; exact ⟨fun x => x.elim (fun x => (ri f ff x.1).2) id, .inr⟩
  have o : (r.with_ w G asked n).owner = r.owner := by unfold Roll.with_; rw [d]
  have cl : (r.with_ w G asked n).clear = r.clear := by unfold Roll.with_; rw [d]
  refine ⟨a.trans h.has, o.trans h.owner, fun f ff => (c f ff).trans (h.may f ff), fun f ff p => by rw [cl]; exact h.clear f ff p, fun f ff => (k f ff).trans (h.kept f ff), fun f ff => by rw [b]; exact h.said f ff,
    fun m s fm => ?_, h.old'⟩
  rw [b] at s
  have ⟨x, y⟩ := h.old m s fm
  refine ⟨x, y.imp id (Or.imp (fun ⟨q, d, hq, z⟩ => ⟨q, d, a ▸ hq, fun f ff b => ?_⟩) fun ⟨q, d, nq, z, nk⟩ => ⟨q, d, a ▸ nq, z, fun f ff b x => nk f ff b ((k f ff).mp x)⟩)⟩
  exact ⟨(c f ff).mpr (z f ff b).1, (k f ff).mpr (z f ff b).2⟩
theorem then_like {G : S → Prop} {asked : Who → Prop} {r r' : Roll S} (h : Like w F asked r r') {n : S} (f : F n) : Like w F asked (r.then_ w G asked n) (r'.then_ w G asked n) := by
  have s := says_like h f
  rcases works_like (G := G) h f with e | ⟨p, d, hp, ri⟩
  · by_cases x : Works w G asked r n
    · rw [then_works x, then_works (e.mp x)]; exact with_like s f fun _ => works_asked x
    · rw [then_not x, then_not fun y => x (e.mpr y)]; exact s
  · have ri' : ∀ f, F f → w.by_ f = p → r'.may f ∧ r'.kept f := fun f ff b => ⟨(h.may f ff).mp (ri f ff b).1, (h.kept f ff).mp (ri f ff b).2⟩
    have hp' : r'.has p := h.has ▸ hp
    by_cases x : Works w G asked r n <;> by_cases y : Works w G asked r' n
    · rw [then_works x, then_works y]; exact with_like s f fun _ => works_asked x
    · rw [then_works x, then_not y]; exact again_like s d hp (all_says hp ri)
    · rw [then_not x, then_works y]; exact (again_like s.symm d hp' (all_says hp' ri')).symm
    · rw [then_not x, then_not y]; exact s
theorem read_like {G : S → Prop} {asked : Who → Prop} {o : List S} (sub : ∀ n ∈ o, F n) : ∀ {r r' : Roll S}, Like w F asked r r' →
    Like w F asked (o.foldl (Roll.then_ w G asked) r) (o.foldl (Roll.then_ w G asked) r') := by
  induction o with
  | nil => exact fun h => h
  | cons a o ih => intro r r' h; rw [List.foldl_cons, List.foldl_cons]; exact ih (fun n m => sub n (.tail _ m)) (then_like h (sub a (.head _)))
theorem ends_like {K : S → Prop} (sub : ∀ n, K n → F n) {r r' : Roll S} (h : Like w F r.has r r') {e : Roll S} (x : Ends w r K e) : ∃ e', Ends w r' K e' ∧ Like w F r.has e e' := by
  obtain ⟨o, ho, rfl⟩ := x
  exact ⟨_, ⟨o, ho, rfl⟩, h.has ▸ read_like (fun n m => sub n ((ho.all n).mp m)) h⟩
theorem Like.back {r r' : Roll S} (h : Like w F r.has r r') : Like w F r'.has r' r := h.has ▸ h.symm
theorem fix_like {K : S → Prop} (sub : ∀ n, K n → F n) {r r' : Roll S} (h : Like w F r.has r r') (can : ∃ e, Ends w r K e) : Like w F (r.fix w K).has (r.fix w K) (r'.fix w K) := by
  have one : ∀ {r r' : Roll S}, Like w F r.has r r' → (∀ p, (r.fix w K).has p → (r'.fix w K).has p) ∧ (∀ p, (r.fix w K).owner p → (r'.fix w K).owner p) ∧
      (∀ f, F f → ((r.fix w K).may f → (r'.fix w K).may f) ∧ (∀ p, (r.fix w K).clear p f → (r'.fix w K).clear p f) ∧ ((r.fix w K).kept f → (r'.fix w K).kept f) ∧ ((r.fix w K).said f → (r'.fix w K).said f)) := by
    intro r r' h
    refine ⟨fun p ⟨e, x, hp⟩ => ?_, fun p ⟨e, x, hp⟩ => ?_, fun f ff => ⟨?_, fun p a e x => ?_, ?_, fun a e x => ?_⟩⟩
    · obtain ⟨e', x', l⟩ := ends_like sub h x; exact ⟨e', x', l.has ▸ hp⟩
    · obtain ⟨e', x', l⟩ := ends_like sub h x; exact ⟨e', x', l.owner ▸ hp⟩
    · rintro (a | ⟨b, e, x, a⟩)
      · exact .inl fun e x => by obtain ⟨e', x', l⟩ := ends_like sub h.back x; exact (l.may f ff).mpr (a e' x')
      · obtain ⟨e', x', l⟩ := ends_like sub h x; exact .inr ⟨(h.may f ff).mp b, e', x', (l.may f ff).mp a⟩
    · obtain ⟨e', x', l⟩ := ends_like sub h.back x; exact (l.clear f ff p).mpr (a e' x')
    · rintro (a | ⟨b, e, x, a⟩)
      · exact .inl fun e x => by obtain ⟨e', x', l⟩ := ends_like sub h.back x; exact (l.kept f ff).mpr (a e' x')
      · obtain ⟨e', x', l⟩ := ends_like sub h x; exact .inr ⟨(h.kept f ff).mp b, e', x', (l.kept f ff).mp a⟩
    · obtain ⟨e', x', l⟩ := ends_like sub h.back x; exact (l.said f ff).mpr (a e' x')
  -- what is over in every order is over
  have over : ∀ {r r' : Roll S}, Like w F r.has r r' → (∃ e, Ends w r K e) → ∀ m, (r.fix w K).said m → ¬ F m → Old w F (r.fix w K).has (r.fix w K) m := by
    rintro r r' h ⟨e0, x0⟩ m s fm
    have each : ∀ e, Ends w r K e → Old w F r.has e m := fun e x => by obtain ⟨e', _, l⟩ := ends_like sub h x; exact l.old m (s e x) fm
    refine ⟨(each e0 x0).1, ?_⟩
    rcases (each e0 x0).2 with a | ⟨p, d, hp, _⟩ | ⟨p, d, _⟩
    · exact .inl a
    · by_cases one : w.takes ≤ 1
      · exact .inl ⟨one, fun q e => by rw [d] at e; cases e⟩
      · refine .inr (.inl ⟨p, d, ⟨e0, x0, hp⟩, fun f ff b => ?_⟩)
        have : ∀ e, Ends w r K e → e.may f ∧ e.kept f := fun e x => by
          rcases (each e x).2 with a | ⟨q, d', _, ri⟩ | ⟨q, d', _⟩
          · exact absurd a.1 one
          · rw [d] at d'; cases d'; exact ri f ff b
          · rw [d] at d'; cases d'
        exact ⟨.inl fun e x => (this e x).1, .inl fun e x => (this e x).2⟩
    · by_cases one : w.takes ≤ 1
      · exact .inl ⟨one, fun q e => by rw [d] at e; cases e⟩
      · have : ¬ (r.fix w K).has p := fun ⟨e, x, hp⟩ => by
          rcases (each e x).2 with a | ⟨q, d', _⟩ | ⟨q, d', nq, _⟩
          · exact one a.1
          · rw [d] at d'; cases d'
          · rw [d] at d'; cases d'; exact nq hp
        have nk : ∀ f, F f → w.by_ f = p → ∀ e, Ends w r K e → ¬ e.kept f := fun f ff b e x => by
          rcases (each e x).2 with a | ⟨q, d', _⟩ | ⟨q, d', _, _, nk⟩
          · exact absurd a.1 one
          · rw [d] at d'; cases d'
          · rw [d] at d'; cases d'; exact nk f ff b
        exact .inr (.inr ⟨p, d, this, this, fun f ff b k => k.elim (fun k => nk f ff b e0 x0 (k e0 x0)) fun ⟨_, e, x, k⟩ => nk f ff b e x k⟩)
  have a := one h; have b := one h.back
  have has : (r.fix w K).has = (r'.fix w K).has := funext fun p => propext ⟨a.1 p, b.1 p⟩
  have can' : ∃ e, Ends w r' K e := let ⟨_, x⟩ := can; let ⟨e', x', _⟩ := ends_like sub h x; ⟨e', x'⟩
  exact ⟨has, funext fun p => propext ⟨a.2.1 p, b.2.1 p⟩, fun f ff => ⟨(a.2.2 f ff).1, (b.2.2 f ff).1⟩, fun f ff p => ⟨(a.2.2 f ff).2.1 p, (b.2.2 f ff).2.1 p⟩,
    fun f ff => ⟨(a.2.2 f ff).2.2.1, (b.2.2 f ff).2.2.1⟩, fun f ff => ⟨(a.2.2 f ff).2.2.2, (b.2.2 f ff).2.2.2⟩, over h can, has ▸ over h.back can'⟩

/-- `t` is a point in a history with a past `A`, all of which is over, and `u` the same point in a history that begins with `F`. -/
structure Twin (w : Signed S) (A F : S → Prop) (t u : Point S) : Prop where
  roll : Like w F t.roll.has t.roll u.roll
  done : ∀ f, F f → (t.done f ↔ u.done f)
  over : ∀ n, A n → ¬ t.done n → w.does n ≠ .nothing → ¬ t.roll.may n
theorem twin_live (fo : Follows w A F) {t u : Point S} (h : Twin w A F t u) (n : S) : Live w (Both A F) t n ↔ Live w F u n := by
  constructor
  · intro l; induction l with
    | on n here new change may =>
      have f := here.resolve_left fun a => h.over n a new change may
      exact .on n f (fun d => new ((h.done n f).mpr d)) change ((h.roll.may n f).mp may)
    | through n g here new change more lets heard ih =>
      have f := here.resolve_left fun a => (fo n g a ih.here).2 heard
      exact .through n g f (fun d => new ((h.done n f).mpr d)) change ih lets heard
  · intro l; induction l with
    | on n f new change may => exact .on n (.inr f) (fun d => new ((h.done n f).mp d)) change ((h.roll.may n f).mpr may)
    | through n g f new change _ lets heard ih => exact .through n g (.inr f) (fun d => new ((h.done n f).mp d)) change ih lets heard
theorem twin_before (fo : Follows w A F) {r r' : Roll S} (has : r.has = r'.has) (own : r.owner = r'.owner) {L : S → Prop} {c y : S} (fc : F c) (fy : F y) : Before w (Both A F) L r c y ↔ Before w F L r' c y := by
  have e : ∀ {c y : S}, F c → ∀ p, Went w (Both A F) p c y ↔ Went w F p c y := fun {c y} fc p =>
    ⟨fun ⟨m, h, b, k, n⟩ => ⟨m, h.resolve_left fun a => (fo m c a fc).2 k, b, k, n⟩, fun ⟨m, h, x⟩ => ⟨m, .inr h, x⟩⟩
  unfold Before; rw [says_congr (r := r) (r' := r') (fun p => by rw [has]) (fun p => by rw [own]) (fun p _ => e fc p) fun p _ => e fy p]
theorem twin_first (fo : Follows w A F) {t u : Point S} (h : Twin w A F t u) (K : S → Prop) : First w (Both A F) t K ↔ First w F u K := by
  have lv := twin_live fo h
  have eL : Live w (Both A F) t = Live w F u := funext fun n => propext (lv n)
  constructor
  · intro k
    have sub : ∀ n, K n → F n := fun n kn => ((lv n).mp (k.live n kn)).here
    exact ⟨k.some, fun n kn => (lv n).mp (k.live n kn), fun c y kc ly ny => by
        have := k.before c y kc ((lv y).mpr ly) ny; rwa [eL, twin_before fo h.roll.has h.roll.owner (sub c kc) ly.here] at this,
      let ⟨e, x⟩ := k.can; let ⟨e', x', _⟩ := ends_like sub h.roll x; ⟨e', x'⟩,
      fun e e' x x' p => by
        obtain ⟨d, y, l⟩ := ends_like sub h.roll.back x; obtain ⟨d', y', l'⟩ := ends_like sub h.roll.back x'
        rw [l.has, l'.has, l.owner, l'.owner]; exact k.same d d' y y' p⟩
  · intro k
    have sub : ∀ n, K n → F n := fun n kn => (k.live n kn).here
    exact ⟨k.some, fun n kn => (lv n).mpr (k.live n kn), fun c y kc ly ny => by
        have := k.before c y kc ((lv y).mp ly) ny; rwa [eL, twin_before fo h.roll.has h.roll.owner (sub c kc) ((lv y).mp ly).here],
      let ⟨e, x⟩ := k.can; let ⟨e', x', _⟩ := ends_like sub h.roll.back x; ⟨e', x'⟩,
      fun e e' x x' p => by
        obtain ⟨d, y, l⟩ := ends_like sub h.roll x; obtain ⟨d', y', l'⟩ := ends_like sub h.roll x'
        rw [l.has, l'.has, l.owner, l'.owner]; exact k.same d d' y y' p⟩
theorem twin_next (fo : Follows w A F) {t u : Point S} (h : Twin w A F t u) (K : S → Prop) : Next w (Both A F) t K ↔ Next w F u K :=
  ⟨fun k => ⟨(twin_first fo h K).mp k.toFirst, fun K' k' => k.least K' ((twin_first fo h K').mpr k')⟩, fun k => ⟨(twin_first fo h K).mpr k.toFirst, fun K' k' => k.least K' ((twin_first fo h K').mp k')⟩⟩
theorem twin_with (fo : Follows w A F) {t u : Point S} (h : Twin w A F t u) {K : S → Prop} (k : Next w F u K) : Twin w A F (t.with_ w K) (u.with_ w K) := by
  have sub : ∀ n, K n → F n := fun n kn => (k.live n kn).here
  refine ⟨fix_like sub h.roll ((twin_next fo h K).mpr k).can, fun f ff => or_congr (h.done f ff) .rfl, fun n a new change => ?_⟩
  have no : ∀ e, Ends w t.roll K e → ¬ e.may n := fun e x m => (ends_may x m).elim (h.over n a (fun d => new (.inl d)) change) fun ⟨g, kg, _, hd⟩ => (fo n g a (sub g kg)).2 hd
  obtain ⟨e, x⟩ := ((twin_next fo h K).mpr k).can
  exact fun m => m.elim (fun all => no e x (all e x)) fun ⟨_, e, x, m⟩ => no e x m
/-- One step says one thing more, and no other. -/
theorem then_said {G : S → Prop} {asked : Who → Prop} {r : Roll S} {n m : S} (h : (r.then_ w G asked n).said m) : r.said m ∨ m = n := by
  have say : (r.says w n).said m → r.said m ∨ m = n := fun s => s.elim (fun s => .inr s.1) fun s => .inl s.1
  unfold Roll.then_ at h; split at h
  · unfold Roll.with_ at h; split at h <;> first | exact say h | exact say h.1
  · exact say h
/-- What was said is here. -/
theorem ends_said {G : S → Prop} {r e : Roll S} (x : Ends w r G e) {m : S} (h : e.said m) : r.said m ∨ G m := by
  have say : ∀ {n : S} {r' : Roll S}, G n → (∀ m, r'.said m → r.said m ∨ G m) → ∀ m, (r'.says w n).said m → r.said m ∨ G m :=
    fun g i m s => s.elim (fun s => .inr (s.1 ▸ g)) fun s => i m s.1
  refine ends_keeps (P := fun r' => ∀ m, r'.said m → r.said m ∨ G m) (fun n g r' i _ m s => ?_) (fun n g r' i => say g i) (fun _ => .inl) x m h
  unfold Roll.with_ at s; split at s <;> first | exact say g i m s | exact say g i m s.1
theorem goes_said {s t : Point S} (h : ∀ m, s.roll.said m → s.done m) (g : Goes w A s t) : ∀ m, t.roll.said m → t.done m := by
  induction g with | here => exact h | on t K _ next ih => exact fun m s => let ⟨e, x⟩ := next.can; (ends_said x (s e x)).imp (ih m) id
/-- So it is wherever nothing of the past can matter any more and nobody waits, and whoever signs what comes later had heard all of the past. -/
theorem twin_here {t : Point S} (fo : Follows w A F) (own : ∀ f, F f → Full w t.roll f ∧ Own w t.roll f) (done : ∀ n, t.done n → A n) (none : ∀ n, ¬ Live w A t n) (said : ∀ m, t.roll.said m → t.done m)
    (quiet : Quiet w t.roll) : Twin w A F t (opening w t.roll.has t.roll.owner) := by
  refine ⟨⟨rfl, rfl, fun f ff => (own f ff).1.1, fun f ff p => ⟨fun _ => trivial, fun _ => (own f ff).1.2 p⟩, fun f ff => (own f ff).2, fun f ff => ⟨fun s => ?_, fun h => h.elim⟩, fun m s fm => ?_, fun m h => h.elim⟩,
    fun f ff => ⟨fun d => absurd (done f d) fun a => (fo f f a ff).2 (w.self f), fun h => h.elim⟩, fun n a new change may => none n (.on n a new change may)⟩
  · exact absurd (done f (said f s)) fun a => (fo f f a ff).2 (w.self f)
  · refine ⟨fun f ff => (fo m f (done m (said m s)) ff).1, (quiet m s).imp id (Or.imp (fun ⟨p, d, hp⟩ => ⟨p, d, hp, fun f ff b => ?_⟩) fun ⟨p, d, np⟩ => ⟨p, d, np, np, fun f ff b k => np (b ▸ (own f ff).2.mp k)⟩)⟩
    subst b; exact ⟨(own f ff).1.1.mpr hp, (own f ff).2.mpr hp⟩
/-- Both go on to a last point, and there too they are the same as far as `F` can tell. -/
theorem twin_last (few : Few F) (fo : Follows w A F) {t u : Point S} (h : Twin w A F t u) : ∃ t' u', Goes w (Both A F) t t' ∧ (∀ K, ¬ Next w (Both A F) t' K) ∧ Goes w F u u' ∧
    (∀ K, ¬ Next w F u' K) ∧ Twin w A F t' u' ∧ Live w (Both A F) t' = Live w F u' := by
  obtain ⟨u', g, stop⟩ := exists_last (w := w) few u
  have go : ∀ {u'}, Goes w F u u' → ∃ t', Goes w (Both A F) t t' ∧ Twin w A F t' u' := by
    intro u' g; induction g with
    | here => exact ⟨t, .here, h⟩
    | on u' K _ next ih => obtain ⟨t', gt, tw⟩ := ih; exact ⟨_, .on t' K gt ((twin_next fo tw K).mpr next), twin_with fo tw next⟩
  obtain ⟨t', g', tw⟩ := go g
  exact ⟨t', u', g', fun K k => stop K ((twin_next fo tw K).mp k), g, stop, tw, funext fun n => propext (twin_live fo tw n)⟩
/-- **Whatever comes after a past in which nothing is open goes as if the document had begun with those people**, and with that owner. -/
theorem twin_lists' (few : Few F) (fo : Follows w A F) {t u : Point S} (h : Twin w A F t u) (X : (Who → Prop) → (Who → Prop) → Prop) :
    (∃ e, Comes w (Both A F) t e ∧ X e.has e.owner) ↔ ∃ e, Comes w F u e ∧ X e.has e.owner := by
  obtain ⟨t', u', g', stop', g, stop, tw, eq⟩ := twin_last few fo h
  have side : ∀ {r r' : Roll S}, Like w F r.has r r' → (∃ e, Ends w r (Live w F u') e ∧ X e.has e.owner) → ∃ e, Ends w r' (Live w F u') e ∧ X e.has e.owner :=
    fun l ⟨e, x, hx⟩ => let ⟨e', x', l'⟩ := ends_like (fun n lv => lv.here) l x; ⟨e', x', l'.has ▸ l'.owner ▸ hx⟩
  constructor
  · rintro ⟨e, c, hx⟩
    have x := (comes_stop stop' e).mp ((comes_from g' e).mp c); rw [eq] at x
    obtain ⟨e', x', hx'⟩ := side tw.roll ⟨e, x, hx⟩
    exact ⟨e', (comes_from g e').mpr ((comes_stop stop e').mpr x'), hx'⟩
  · rintro ⟨e, c, hx⟩
    have x := (comes_stop stop e).mp ((comes_from g e).mp c)
    obtain ⟨e', x', hx'⟩ := side tw.roll.back ⟨e, x, hx⟩
    exact ⟨e', (comes_from g' e').mpr ((comes_stop stop' e').mpr (eq ▸ x')), hx'⟩
theorem twin_lists (few : Few F) (fo : Follows w A F) {t u : Point S} (h : Twin w A F t u) (X : Who → Prop) :
    (∃ e, Comes w (Both A F) t e ∧ ∀ p, e.has p ↔ X p) ↔ ∃ e, Comes w F u e ∧ ∀ p, e.has p ↔ X p := twin_lists' few fo h fun h _ => ∀ p, h p ↔ X p
/-- And so does every act that comes after it. -/
theorem twin_stays (few : Few F) (fo : Follows w A F) {t u : Point S} (h : Twin w A F t u) {m : S} (fm : F m) : StaysFrom w (Both A F) t m ↔ StaysFrom w F u m := by
  obtain ⟨t', u', g', stop', g, stop, tw, eq⟩ := twin_last few fo h
  have here : ∀ {B : S → Prop} {t : Point S}, (∀ K, ¬ Next w B t K) → (StaysFrom w B t m ↔ (∃ e, Ends w t.roll (Live w B t) e ∧ e.kept m) ∧ ((∀ e, Ends w t.roll (Live w B t) e → e.kept m) ∨ t.roll.kept m)) :=
    fun stop => ⟨fun ⟨_, g, _, x⟩ => by have := g.stops stop; subst this; exact x, fun x => ⟨_, .here, stop, x⟩⟩
  rw [stays_from g', stays_from g, here stop', here stop, eq]
  have side : ∀ {r r' : Roll S}, Like w F r.has r r' → ((∃ e, Ends w r (Live w F u') e ∧ e.kept m) ∧ ((∀ e, Ends w r (Live w F u') e → e.kept m) ∨ r.kept m)) →
      (∃ e, Ends w r' (Live w F u') e ∧ e.kept m) ∧ ((∀ e, Ends w r' (Live w F u') e → e.kept m) ∨ r'.kept m) := by
    rintro r r' l ⟨⟨e, x, k⟩, y⟩
    refine ⟨?_, y.imp (fun all e x => ?_) (l.kept m fm).mp⟩
    · obtain ⟨e', x', l'⟩ := ends_like (fun n lv => lv.here) l x; exact ⟨e', x', (l'.kept m fm).mp k⟩
    · obtain ⟨e', x', l'⟩ := ends_like (fun n lv => lv.here) l.back x; exact (l'.kept m fm).mpr (all e' x')
  exact ⟨side tw.roll, side tw.roll.back⟩

/-! ## What strangers sign, and people who are out for good -/

/-- Whoever made something of `J` is not on the list, and nothing that can still matter lets them in. -/
structure Shut (w : Signed S) (A J : S → Prop) (t : Point S) : Prop where
  tidy : Tidy w t.roll
  owned : Owned t.roll
  out : ∀ j, J j → ¬ t.roll.has (w.by_ j)
  stay : ∀ j, J j → ∀ g, Live w A t g → ¬ w.lets g (w.by_ j)
theorem shut_live {t : Point S} (h : Shut w A J t) (n : S) : Live w (Both A J) t n ↔ Live w A t n := by
  refine ⟨fun l => ?_, live_more⟩
  induction l with
  | on n here new change may => exact .on n (here.resolve_right fun j => h.out n j (h.tidy n may)) new change may
  | through n g here new change _ lets heard ih => exact .through n g (here.resolve_right fun j => h.stay n j g ih lets) new change ih lets heard
theorem shut_first {t : Point S} (h : Shut w A J t) (K : S → Prop) : First w (Both A J) t K ↔ First w A t K := by
  have lv := shut_live h
  have went : ∀ p, t.roll.has p → ∀ c y, Went w (Both A J) p c y ↔ Went w A p c y := fun p hp c y =>
    ⟨fun ⟨m, i, b, r⟩ => ⟨m, i.resolve_right fun j => h.out m j (b ▸ hp), b, r⟩, fun ⟨m, i, r⟩ => ⟨m, .inl i, r⟩⟩
  have bef : ∀ c y, Before w (Both A J) (Live w (Both A J) t) t.roll c y ↔ Before w A (Live w A t) t.roll c y := fun c y => by
    rw [show Live w (Both A J) t = Live w A t from funext fun n => propext (lv n)]
    unfold Before; rw [says_congr (fun _ => .rfl) (fun _ => .rfl) (fun p hp => went p (hp.elim id (h.owned p)) c y) fun p hp => went p (hp.elim id (h.owned p)) y c]
  exact ⟨fun k => ⟨k.some, fun n kn => (lv n).mp (k.live n kn), fun c y kc ly ny => (bef c y).mp (k.before c y kc ((lv y).mpr ly) ny), k.can, k.same⟩,
    fun k => ⟨k.some, fun n kn => (lv n).mpr (k.live n kn), fun c y kc ly ny => (bef c y).mpr (k.before c y kc ((lv y).mp ly) ny), k.can, k.same⟩⟩
theorem shut_with {t : Point S} (h : Shut w A J t) {K : S → Prop} (k : First w A t K) : Shut w A J (t.with_ w K) where
  tidy := fix_tidy h.tidy k
  owned := fix_owned h.owned h.tidy
  out j jj := fun ⟨_, x, hp⟩ => (ends_has x hp).elim (h.out j jj) fun ⟨g, kg, l⟩ => h.stay j jj g (k.live g kg) l
  stay j jj g l := h.stay j jj g (live_less k.live k.can l)
/-- They come to the same last points. -/
theorem shut_last {t : Point S} (h : Shut w A J t) (u : Point S) :
    (Goes w (Both A J) t u ∧ (∀ K, ¬ Next w (Both A J) u K) ↔ Goes w A t u ∧ ∀ K, ¬ Next w A u K) ∧ (Goes w A t u → Live w (Both A J) u = Live w A u) := by
  have next : ∀ {t}, Shut w A J t → ∀ K, Next w (Both A J) t K ↔ Next w A t K := fun h K =>
    ⟨fun k => ⟨(shut_first h K).mp k.toFirst, fun K' k' => k.least K' ((shut_first h K').mpr k')⟩, fun k => ⟨(shut_first h K).mpr k.toFirst, fun K' k' => k.least K' ((shut_first h K').mp k')⟩⟩
  have go : ∀ {u}, Goes w (Both A J) t u → Goes w A t u ∧ Shut w A J u := by
    intro u g; induction g with
    | here => exact ⟨.here, h⟩
    | on u K _ k ih => have k := (next ih.2 K).mp k; exact ⟨.on u K ih.1 k, shut_with ih.2 k.toFirst⟩
  have back : ∀ {u}, Goes w A t u → Goes w (Both A J) t u ∧ Shut w A J u := by
    intro u g; induction g with
    | here => exact ⟨.here, h⟩
    | on u K _ k ih => exact ⟨.on u K ih.1 ((next ih.2 K).mpr k), shut_with ih.2 k.toFirst⟩
  refine ⟨⟨fun ⟨g, stop⟩ => ?_, fun ⟨g, stop⟩ => ?_⟩, fun g => funext fun n => propext (shut_live (back g).2 n)⟩
  · have ⟨g, sh⟩ := go g; exact ⟨g, fun K k => stop K ((next sh K).mpr k)⟩
  · have ⟨g, sh⟩ := back g; exact ⟨g, fun K k => stop K ((next sh K).mp k)⟩
theorem shut_comes {t : Point S} (h : Shut w A J t) (e : Roll S) : Comes w (Both A J) t e ↔ Comes w A t e := by
  constructor
  · rintro ⟨u, g, stop, x⟩; have ⟨a, b⟩ := shut_last h u; have y := a.mp ⟨g, stop⟩; exact ⟨u, y.1, y.2, b y.1 ▸ x⟩
  · rintro ⟨u, g, stop, x⟩; have ⟨a, b⟩ := shut_last h u; have y := a.mpr ⟨g, stop⟩; exact ⟨u, y.1, y.2, (b g).symm ▸ x⟩
theorem shut_stays {t : Point S} (h : Shut w A J t) (m : S) : StaysFrom w (Both A J) t m ↔ StaysFrom w A t m := by
  constructor
  · rintro ⟨u, g, stop, x⟩; have ⟨a, b⟩ := shut_last h u; have y := a.mp ⟨g, stop⟩; exact ⟨u, y.1, y.2, b y.1 ▸ x⟩
  · rintro ⟨u, g, stop, x⟩; have ⟨a, b⟩ := shut_last h u; have y := a.mpr ⟨g, stop⟩; exact ⟨u, y.1, y.2, (b g).symm ▸ x⟩
end Ecrdt.Equal
