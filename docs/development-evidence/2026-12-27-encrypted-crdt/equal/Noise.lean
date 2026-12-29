import Rest
/-! **Changes made one after the other, while others sign whatever they like** and say that it is older. What such late words cannot do by themselves they cannot do at all, in whatever way they are mixed in
    (`noisy`). This needs nobody to have confirmed anything. -/
namespace Ecrdt.Equal
variable {S : Type} {w : Signed S} {A B T : S → Prop}

section
/- `I vs r` holds while `vs` are still to come. It goes on holding when the next is read, when something late is read, and when something is fixed. -/
variable {I : List S → Roll S → Prop} (step : ∀ v vs G asked r, (∀ l, w.does v ≠ .these l) → I (v :: vs) r → I vs (r.then_ w G asked v))
  (noise : ∀ b b0 r0 (G : S → Prop) r m, T m → I b0 r0 → (∀ n, G n → B n) → I b r → I b (r.then_ w G r0.has m))
include step noise
theorem walk_noise {K G : S → Prop} {b0 : List S} {r0 : Roll S} (i0 : I b0 r0) (gb : ∀ n, G n → B n) (b : List S) : ∀ (k : Nat) (a o : List S) (r : Roll S), a.length + o.length ≤ k → (a ++ b).Pairwise (fun a b => w.after b a) →
    (∀ v ∈ a, ∀ l, w.does v ≠ .these l) → I (a ++ b) r → (∀ v ∈ a, ¬ K v → w.does v ≠ .nothing → ¬ r.may v) → (∀ v ∈ a, ∀ g, K g → w.lets g (w.by_ v) → w.knows v g → w.does v ≠ .nothing → K v) →
    (∀ n ∈ o, (n ∈ a ∨ T n) ∧ K n) → (∀ n ∈ a, K n → n ∈ o) → o.Nodup → o.Pairwise (fun a b => ¬ w.after a b) → I b (o.foldl (Roll.then_ w G r0.has) r)
  | _, [], [], _, _, _, _, h, _, _, _, _, _, _ => h
  | 0, [], _ :: _, _, le, _, _, _, _, _, _, _, _, _ => by simp at le
  | 0, _ :: _, _, _, le, _, _, _, _, _, _, _, _, _ => by simp at le
  | k + 1, [], x :: o, r, le, p, one, h, off, thr, m1, m2, nd, fits => by
    have tx := (m1 x (.head _)).1.resolve_left (by simp)
    exact walk_noise i0 gb b k [] o _ (by simpa using le) p one (noise _ _ _ _ _ _ tx i0 gb h) (by simp) (by simp) (fun n m => m1 n (.tail _ m)) (by simp) (List.nodup_cons.mp nd).2 (List.pairwise_cons.mp fits).2
  | k + 1, v :: a, o, r, le, p, one, h, off, thr, m1, m2, nd, fits => by
    have p' := List.pairwise_cons.mp p
    have irr : ∀ {n}, ¬ w.after n n := fun a => a.2 a.1
    have only : ∀ n ∈ a, n ≠ v := fun n mn e => irr (e ▸ p'.1 n (List.mem_append_left _ mn) : w.after v v)
    have next := fun G asked => step v (a ++ b) G asked r (one v (.head _)) h
    have may : ∀ {x : S} {asked : Who → Prop} {u : S}, (r.then_ w G asked x).may u → r.may u ∨ w.lets x (w.by_ u) ∧ w.knows u x := fun {x asked u} h =>
      (read_may (w := w) (G := G) (asked := asked) [x] r h).imp id fun ⟨g, mg, l⟩ => by rwa [List.mem_singleton.mp mg] at l
    by_cases kv : K v
    · have mv := m2 v (.head _) kv
      match o, mv, m1, m2, nd, fits, le with
      | x :: o, mv, m1, m2, nd, fits, le =>
        have nd := List.nodup_cons.mp nd; have fits := List.pairwise_cons.mp fits
        have off' : ∀ u ∈ v :: a, ¬ K u → w.does u ≠ .nothing → ¬ (r.then_ w G r0.has x).may u := fun u mu nk d h => (may h).elim (off u mu nk d) fun ⟨l, k⟩ => nk (thr u mu x (m1 x (.head _)).2 l k d)
        by_cases e : x = v
        · subst e
          refine walk_noise i0 gb b k a o _ (by simp at le ⊢; omega) p'.2 (fun u mu => one u (.tail _ mu)) (next _ _) (fun u mu => off' u (.tail _ mu)) (fun u mu => thr u (.tail _ mu)) (fun n mn => ?_) (fun n mn kn => ?_) nd.2 fits.2
          · have := m1 n (.tail _ mn); exact ⟨this.1.imp (fun h => (List.mem_cons.mp h).resolve_left fun e => nd.1 (by rw [← e]; exact mn)) id, this.2⟩
          · exact (List.mem_cons.mp (m2 n (.tail _ mn) kn)).resolve_left (only n mn)
        · have mo : v ∈ o := (List.mem_cons.mp mv).resolve_left fun e' => e e'.symm
          have tx : T x := (m1 x (.head _)).1.resolve_left fun h => (List.mem_cons.mp h).elim e fun h => fits.1 v mo (p'.1 x (List.mem_append_left _ h))
          refine walk_noise i0 gb b k (v :: a) o _ (by simp at le ⊢; omega) p one (noise _ _ _ _ _ _ tx i0 gb h) off' thr (fun n mn => m1 n (.tail _ mn)) (fun n mn kn => ?_) nd.2 fits.2
          refine (List.mem_cons.mp (m2 n mn kn)).resolve_left fun e' => ?_
          rcases List.mem_cons.mp mn with e2 | mn
          · exact e (e'.symm.trans e2)
          · exact fits.1 v mo (e' ▸ p'.1 n (List.mem_append_left _ mn))
    · have n1 := next (fun _ => False) (fun _ => False)
      rw [then_idle (one v (.head _)) (off v (.head _) kv)] at n1
      exact walk_noise i0 gb b k a o r (by simp at le ⊢; omega) p'.2 (fun u mu => one u (.tail _ mu)) n1 (fun u mu => off u (.tail _ mu)) (fun u mu => thr u (.tail _ mu))
        (fun n mn => ⟨(m1 n mn).1.imp (fun h => (List.mem_cons.mp h).resolve_left fun e => kv (by rw [← e]; exact (m1 n mn).2)) id, (m1 n mn).2⟩) (fun n mn => m2 n (.tail _ mn)) nd fits
/-- **Whatever holds once all of a row was read holds of everything that can come out**, whatever others say that nobody in the row had heard of. -/
theorem noisy {cs : List S} {s : Point S} (row : cs.Pairwise fun a b => w.after b a) (one : ∀ v ∈ cs, ∀ l, w.does v ≠ .these l) (new : ∀ v ∈ cs, ∀ m, T m → ¬ w.knows v m)
    (hist : ∀ n, B n → w.does n ≠ .nothing → n ∈ cs ∨ T n) (here : ∀ v ∈ cs, B v) (undone : ∀ v ∈ cs, ¬ s.done v)
    (fix : ∀ vs r K, (∃ e, Ends w r K e) → (∀ e e', Ends w r K e → Ends w r K e' → ∀ p, (e.has p ↔ e'.has p) ∧ (e.owner p ↔ e'.owner p)) → (∀ e, Ends w r K e → I vs e) → I vs (r.fix w K))
    (base : I cs s.roll) : ∀ e, Comes w B s e → I [] e := by
  let At := fun u : Point S => ∃ a b, cs = a ++ b ∧ I b u.roll ∧ (∀ v ∈ b, ¬ u.done v) ∧ ∀ n, Live w B u n → n ∈ b ∨ T n
  have leg : ∀ {u : Point S}, At u → ∀ K : S → Prop, (∀ n, K n → Live w B u n) → (∀ c y, K c → Live w B u y → ¬ K y → Before w B (Live w B u) u.roll c y) →
      ∃ a b, cs = a ++ b ∧ (∀ e, Ends w u.roll K e → I b e) ∧ (∀ v ∈ b, ¬ u.done v ∧ ¬ K v) ∧ ∀ n, Live w B u n → ¬ K n → n ∈ b ∨ T n := by
    rintro u ⟨a0, b, rfl, ib, nd, lv⟩ K sub bef
    have mb : ∀ v ∈ b, v ∈ a0 ++ b := fun v m => List.mem_append_right _ m
    have pw := (List.pairwise_append.mp row).2.1
    obtain ⟨a, b', rfl, h1, h2⟩ := cut (L := Live w B u) (K := K) b pw (fun x mx y my yx ky lx => Classical.byContradiction fun no => by
      rcases bef y x ky lx no with h | h | h
      · exact yx.2 h.1
      · exact h.2 (.own _ _ yx.1)
      · exact h.2.1 (.own _ _ yx.1)) sub
    have live : ∀ v ∈ a ++ b', w.does v ≠ .nothing → (u.roll.may v ∨ ∃ g, K g ∧ w.lets g (w.by_ v) ∧ w.knows v g) → Live w B u v := fun v m d h =>
      h.elim (.on v (here v (mb v m)) (nd v m) d) fun ⟨g, kg, le, k⟩ => .through v g (here v (mb v m)) (nd v m) d (sub g kg) le k
    refine ⟨a0 ++ a, b', (List.append_assoc ..).symm, fun e ⟨o, ho, he⟩ => ?_, fun v m => ⟨nd v (List.mem_append_right _ m), h2 v m⟩, fun n l nk => ?_⟩
    · rw [he]
      refine walk_noise step noise (K := K) ib (fun n kn => (sub n kn).here) b' _ a o u.roll (Nat.le_refl _) pw (fun v m => one v (mb v (List.mem_append_left _ m))) ib
        (fun v m nk d h => nk (h1 v m (live v (List.mem_append_left _ m) d (.inl h)))) (fun v m g kg le k d => h1 v m (live v (List.mem_append_left _ m) d (.inr ⟨g, kg, le, k⟩))) (fun n mn => ?_) (fun n _ kn => (ho.all n).mpr kn) ho.once ho.fits
      have kn := (ho.all n).mp mn
      exact ⟨(lv n (sub n kn)).imp (fun m => (List.mem_append.mp m).resolve_right fun m => h2 n m kn) id, kn⟩
    · exact (lv n l).imp (fun m => (List.mem_append.mp m).resolve_left fun m => nk (h1 n m l)) id
  have inv : ∀ {u}, Goes w B s u → At u := by
    intro u g; induction g with
    | here => exact ⟨[], cs, rfl, base, undone, fun n l => hist n l.here l.change⟩
    | on u K _ k ih =>
      obtain ⟨a, b, e, ib, nb, lb⟩ := leg ih K k.live k.before
      exact ⟨a, b, e, fix b _ K k.can k.same ib, fun v m d => d.elim (nb v m).1 (nb v m).2, fun n l => lb n (live_less k.live k.can l) fun kn => l.new (.inr kn)⟩
  rintro e ⟨u, g, _, x⟩
  obtain ⟨a, b, rfl, ib, nb, _⟩ := leg (inv g) (Live w B u) (fun _ => id) fun _ _ _ l nl => absurd l nl
  have pw := (List.pairwise_append.mp row).2.1
  have := walk step (L := fun _ => False) (G := fun _ => False) (asked := e.has) b [] [] e (by rwa [List.append_nil]) (fun v m => one v (List.mem_append_right _ m)) (by rw [List.append_nil]; exact ib e x)
    (fun v m _ d h => (nb v m).2 ((ends_may x h).elim (.on v (here v (List.mem_append_right _ m)) (nb v m).1 d) fun ⟨g, kg, le, k⟩ => .through v g (here v (List.mem_append_right _ m)) (nb v m).1 d kg le k))
    (fun _ _ _ h => h.elim) .nil (fun n => by simp) .nil
  exact this
end

/-- **Two readings of the same changes** (`r` and `q`), and `b` is what is still to be read. In `r` others have said something as well (`T`), but the same people are there, it is the same person's, and of what was said in `A` the
    same is standing. -/
structure Beside (w : Signed S) (A T : S → Prop) (b : List S) (r q : Roll S) : Prop where
  has : r.has = q.has
  owner : r.owner = q.owner
  said : ∀ n, A n → (r.said n ↔ q.said n)
  by_ : ∀ m, r.said m → (A m ∧ (∀ v ∈ b, w.knows v m) ∨ T m) ∧ r.has (w.by_ m)
  only : ∀ m, q.said m → A m
  tidy : Tidy w r
  owned : Owned r
  full : ∀ v ∈ b, Full w r v ∧ Full w q v
/-- The next change does the same in both. -/
theorem Beside.step (new : ∀ n m, A n → T m → ¬ w.knows n m) {v : S} {b : List S} {r q : Roll S} {G : S → Prop} {asked : Who → Prop} (av : A v) (row : ∀ u ∈ b, w.after u v) (one : ∀ l, w.does v ≠ .these l)
    (ch : w.does v ≠ .nothing) (h : Beside w A T (v :: b) r q) : Beside w A T b (r.then_ w G asked v) (q.step w v) := by
  have disj : ∀ {n}, A n → T n → False := fun a t => new _ _ a t (w.self _)
  obtain ⟨h1, h2, h3, h4, h0, h5, h6, h7⟩ := h
  have ⟨fr, fq⟩ := h7 v (.head _)
  -- what is standing and known to `v` is the same in both
  have std : ∀ m, w.knows v m → (r.said m ↔ q.said m) := fun m k => by
    by_cases am : A m
    · exact h3 m am
    · exact ⟨fun s => ((h4 m s).1.elim (fun h => absurd h.1 am) fun t => absurd k (new v m av t)), fun s => absurd (h0 m s) am⟩
  have may : r.may v ↔ q.may v := by rw [fr.1, fq.1, h1]
  have off : Offered w r v ↔ Offered w q v := exists_congr fun m => ⟨fun ⟨a, b, c, d⟩ => ⟨(std m d).mp a, h2 ▸ b, c, d⟩, fun ⟨a, b, c, d⟩ => ⟨(std m d).mpr a, h2 ▸ b, c, d⟩⟩
  have en : Enough w r v ↔ Enough w q v := by
    unfold Enough; rw [h1, h2]
    rw [show (fun p => p = w.by_ v ∨ ∃ m, r.said m ∧ w.by_ m = p ∧ w.does m = w.does v ∧ w.knows v m) = fun p => p = w.by_ v ∨ ∃ m, q.said m ∧ w.by_ m = p ∧ w.does m = w.does v ∧ w.knows v m from
      funext fun p => propext (or_congr .rfl (exists_congr fun m => ⟨fun ⟨a, b, c, d⟩ => ⟨(std m d).mp a, b, c, d⟩, fun ⟨a, b, c, d⟩ => ⟨(std m d).mpr a, b, c, d⟩⟩))]
  have st : Stands w r v ↔ Stands w q v := by
    unfold Stands; rw [may]; refine and_congr_right fun _ => ?_; split
    · exact iff_of_true (fr.2 _) (fq.2 _)
    · rw [h2]
    · rw [h2]; exact and_congr_right fun _ => and_congr_right fun _ => iff_of_true (fr.2 _) (fq.2 _)
    · exact .rfl
  have sd : ∀ n, A n → ((r.says w v).said n ↔ (q.says w v).said n) := fun n a => by unfold Roll.says; dsimp only; rw [st, h3 n a, may]
  have sm : ∀ m, (r.says w v).said m → (A m ∧ (∀ u ∈ b, w.knows u m) ∨ T m) ∧ r.has (w.by_ m) := fun m s => s.elim (fun s => by rw [s.1]; exact ⟨.inl ⟨av, fun u m => (row u m).1⟩, h5 v s.2.1⟩) fun s =>
    ⟨(h4 m s.1).1.imp (fun h => ⟨h.1, fun u m => h.2 u (.tail _ m)⟩) id, (h4 m s.1).2⟩
  have onl : ∀ m, (q.step w v).said m → A m := fun m s => (ends_said ((ends_one _).mpr rfl) s).elim (h0 m) fun e => e ▸ av
  have tail : ∀ u ∈ b, Full w (r.then_ w G asked v) u ∧ Full w (q.then_ w (· = v) q.has v) u := fun u m => ⟨then_full (row u m).1 (h7 u (.tail _ m)).1, then_full (row u m).1 (h7 u (.tail _ m)).2⟩
  have tid : Tidy w (r.then_ w G asked v) := by unfold Roll.then_; split; exact works_tidy h5 ‹_›; exact h5
  unfold Roll.step at onl ⊢
  -- where it works in one and not in the other it puts out somebody who is not there
  by_cases x : Works w G asked r v <;> by_cases y : Works w (· = v) q.has q v
  · rw [then_works x] at tid tail ⊢; rw [then_works y] at tail onl ⊢
    unfold Roll.with_ at tid tail onl ⊢
    cases d : w.does v with
    | in_ p =>
      rw [d] at tid tail onl
      exact ⟨by simp only [Roll.says, h1], h2, fun n an => by dsimp only; rw [sd n an, show (r.says w v).has p ↔ (q.says w v).has p by show r.has p ↔ q.has p; rw [h1]],
        fun m s => ⟨(sm m s.1).1, .inr (sm m s.1).2⟩, onl, tid, fun o ho => .inr (h6 o ho), tail⟩
    | out p =>
      rw [d] at tid tail onl
      exact ⟨by simp only [Roll.says, h1], by simp only [Roll.says, h2], fun n an => by dsimp only; rw [sd n an, show (r.says w v).has p ↔ (q.says w v).has p by show r.has p ↔ q.has p; rw [h1]],
        fun m s => ⟨(sm m s.1).1, s.2.1, (sm m s.1).2⟩, onl, tid, fun o ho => ⟨ho.1, h6 o ho.2⟩, tail⟩
    | these l => exact absurd d (one l)
    | hand p =>
      rw [d] at tid tail onl
      unfold Works May at x; rw [d] at x
      exact ⟨h1, rfl, fun n an => by dsimp only; rw [sd n an], fun m s => sm m s.1, onl, tid, fun o ho => by rw [show o = p from ho, ← x.2.1]; exact h5 v x.1, tail⟩
    | nothing => exact absurd d ch
  · -- only somebody who is not there
    have : ∃ p, w.does v = .out p ∧ ¬ r.has p := by
      unfold Works at x y
      cases d : w.does v with
      | in_ p => rw [d] at x y; refine absurd ⟨?_, en.mp x.2⟩ y; unfold May; rw [d]; exact ⟨may.mp x.1.1, fq.2 p⟩
      | out p =>
        rw [d] at x y; refine ⟨p, rfl, fun hp => y ⟨?_, x.2.imp id en.mp⟩⟩
        have z := x.1; unfold May at z ⊢; rw [d] at z ⊢; exact ⟨may.mp z.1, .inl (h1 ▸ hp), h1 ▸ z.2.2.1, h2 ▸ z.2.2.2⟩
      | these l => exact absurd d (one l)
      | hand p => rw [d] at x y; refine absurd ?_ y; have z := x; unfold May at z ⊢; rw [d] at z ⊢; exact ⟨may.mp z.1, z.2.1, off.mp z.2.2⟩
      | nothing => exact absurd d ch
    obtain ⟨p, d, np⟩ := this
    rw [then_works x] at tid tail ⊢; rw [then_not y] at tail onl ⊢
    unfold Roll.with_ at tid tail ⊢; rw [d] at tid tail ⊢; dsimp only at tid tail ⊢
    have drop : ∀ q, (q ≠ p ∧ r.has q) ↔ r.has q := fun q => ⟨And.right, fun h => ⟨fun e => np (e ▸ h), h⟩⟩
    refine ⟨(funext fun q => propext (drop q)).trans h1, (funext fun q => propext (⟨And.right, fun h => ⟨fun e => np (e ▸ h6 q h), h⟩⟩ : (q ≠ p ∧ r.owner q) ↔ r.owner q)).trans h2, fun n an => ?_, fun m s => ⟨(sm m s.1).1, s.2.1, (sm m s.1).2⟩, onl, tid,
      fun o ho => ⟨ho.1, h6 o ho.2⟩, tail⟩
    rw [← sd n an]
    refine ⟨And.left, fun s => ⟨s, fun e => np (e ▸ (sm n s).2), fun dn => ⟨np, ?_⟩⟩⟩
    rcases s with s | s
    · rw [s.1, d] at dn; exact absurd dn favours_out
    · exact (h4 n s.1).1.elim (fun h => h.2 v (.head _)) fun t => (disj an t).elim
  · exfalso
    unfold Works at x y
    cases d : w.does v with
    | in_ p => rw [d] at x y; refine x ⟨?_, en.mpr y.2⟩; unfold May; rw [d]; exact ⟨may.mpr y.1.1, fr.2 p⟩
    | out p =>
      rw [d] at x y; refine x ⟨?_, y.2.imp id en.mpr⟩
      have z := y.1; unfold May at z ⊢; rw [d] at z ⊢; exact ⟨may.mpr z.1, .inl (h1 ▸ z.2.1.elim id id), h1 ▸ z.2.2.1, h2 ▸ z.2.2.2⟩
    | these l => exact absurd d (one l)
    | hand p => rw [d] at x y; refine x ?_; have z := y; unfold May at z ⊢; rw [d] at z ⊢; exact ⟨may.mpr z.1, z.2.1, off.mpr z.2.2⟩
    | nothing => exact absurd d ch
  · rw [then_not x] at tid tail ⊢; rw [then_not y] at tail onl ⊢
    exact ⟨h1, h2, sd, sm, onl, tid, h6, tail⟩
theorem Beside.start {b : List S} (first : Who → Prop) : Beside w A T b (start w first).roll (start w first).roll :=
  ⟨rfl, rfl, fun _ _ => .rfl, fun _ => False.elim, fun _ => False.elim, start_tidy first, start_owned first, fun v _ => ⟨start_full first v, start_full first v⟩⟩
end Ecrdt.Equal
