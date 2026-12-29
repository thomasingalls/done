import Again
/-! **What several people do one after the other**, each of whom had heard everything before. As many as it takes say the same, and it is done at once, whatever is open besides. -/
namespace Ecrdt.Equal
variable {S : Type} {w : Signed S} {A : S → Prop}

/-- These are said one after the other, and whoever says one had heard everything there was, and those before it. -/
structure Row (w : Signed S) (A : S → Prop) (vs : List S) : Prop where
  all : ∀ v ∈ vs, ∀ n, A n → w.after v n
  row : vs.Pairwise fun a b => w.after b a
theorem few_both {V : S → Prop} (a : Few A) (b : Few V) : Few (Both A V) := by
  obtain ⟨l, h⟩ := a; obtain ⟨m, k⟩ := b; exact ⟨l ++ m, fun n h' => List.mem_append.mpr (h'.imp (h n) (k n))⟩
theorem few_one (v : S) : Few (· = v) := ⟨[v], fun n e => by simp [e]⟩
theorem few_list (vs : List S) : Few (· ∈ vs) := ⟨vs, fun _ m => m⟩
theorem Row.follows {vs : List S} (h : Row w A vs) : Follows w A (· ∈ vs) := fun n m a k => h.all m k n a
/-- Things that nobody who made one of them had heard of the others of, but all of what was there. -/
theorem ground_flat {V : S → Prop} (few : Few A) (ground : Grounded w A) (aft : Follows w A V) (flat : ∀ v u, V v → V u → ¬ w.after v u) : Grounded w (Both A V) := by
  classical
  obtain ⟨l, hl⟩ := few; obtain ⟨time, ht⟩ := ground
  have na : ∀ v, V v → ¬ A v := fun v vv a => (aft v v a vv).2 (w.self v)
  refine ⟨fun n => if A n then time n else (l.map time).sum + 1, ?_⟩
  have sum : ∀ l : List S, ∀ n ∈ l, time n ≤ (l.map time).sum := fun l => by
    induction l with
    | nil => simp
    | cons a l ih => intro n m; simp only [List.map_cons, List.sum_cons]; exact (List.mem_cons.mp m).elim (fun e => by rw [e]; omega) fun m => Nat.le_trans (ih n m) (by omega)
  have low : ∀ n, A n → time n < (l.map time).sum + 1 := fun n a => Nat.lt_succ_of_le (sum l n (hl n a))
  rintro n m (a | v) (b | u) k
  · simp only [a, b, ite_true]; exact ht n m a b k
  · exact absurd k.1 (aft n m a u).2
  · simp only [na n v, b, ite_true, ite_false]; exact low m b
  · exact absurd k (flat n m v u)
theorem ground_one (few : Few A) (ground : Grounded w A) {v : S} (aft : ∀ n, A n → w.after v n) : Grounded w (Both A (· = v)) :=
  ground_flat few ground (fun n _ a e => e ▸ aft n a) fun a b x y k => k.2 (by rw [show a = b from x.trans y.symm]; exact w.self b)
theorem ground_row (few : Few A) (ground : Grounded w A) : ∀ {vs : List S}, Row w A vs → Grounded w (Both A (· ∈ vs)) := by
  intro vs; induction vs generalizing A with
  | nil => intro _; obtain ⟨t, h⟩ := ground; exact ⟨t, fun n m a b => h n m (a.resolve_right (by simp)) (b.resolve_right (by simp))⟩
  | cons v vs ih =>
    intro r
    have p := List.pairwise_cons.mp r.row
    have := ih (few_both few (few_one v)) (ground_one few ground (r.all v (.head _))) ⟨fun u m n a => a.elim (r.all u (.tail _ m) n) fun e => e ▸ p.1 u m, p.2⟩
    rwa [show Both (Both A (· = v)) (· ∈ vs) = Both A (· ∈ v :: vs) from funext fun n => propext (by simp only [Both, List.mem_cons, or_assoc])] at this

theorem read_may {G : S → Prop} {asked : Who → Prop} (o : List S) (r : Roll S) {m : S} (h : (o.foldl (Roll.then_ w G asked) r).may m) : r.may m ∨ ∃ g ∈ o, w.lets g (w.by_ m) ∧ w.knows m g := by
  refine read_keeps (P := fun r' => ∀ m, r'.may m → r.may m ∨ ∃ g ∈ o, w.lets g (w.by_ m) ∧ w.knows m g) (fun n gn r' ih _ m => ?_) (fun _ _ _ h => h) r (fun p hp => .inl hp) m h
  unfold Roll.with_; split
  · rename_i q e; rintro (⟨rfl, k⟩ | hp)
    · exact .inr ⟨n, gn, .inl e, k⟩
    · exact ih m hp
  · exact fun ⟨_, hp⟩ => ih m hp
  · rename_i l e; rintro ⟨i, hp | k⟩
    · exact ih m hp
    · exact .inr ⟨n, gn, .inr ⟨l, e, i⟩, k⟩
  · exact ih m
  · exact ih m

section
/- `I vs r` holds while `vs` are still to come. It goes on holding when the next is read, and when something is fixed. -/
variable {I : List S → Roll S → Prop} (step : ∀ v vs G asked r, (∀ l, w.does v ≠ .these l) → I (v :: vs) r → I vs (r.then_ w G asked v))
include step
/-- Some of `a` are read, which are in `L`, and the others cannot matter. -/
theorem walk {L : S → Prop} {G : S → Prop} {asked : Who → Prop} : ∀ (a b ob : List S) (r : Roll S), (a ++ b).Pairwise (fun a b => w.after b a) → (∀ v ∈ a, ∀ l, w.does v ≠ .these l) → I (a ++ b) r →
    (∀ v ∈ a, ¬ L v → w.does v ≠ .nothing → ¬ r.may v) → (∀ v ∈ a, ∀ g, L g → w.lets g (w.by_ v) → w.knows v g → w.does v ≠ .nothing → L v) → ob.Nodup → (∀ n, n ∈ ob ↔ n ∈ a ∧ L n) →
    ob.Pairwise (fun a b => ¬ w.after a b) → I b (ob.foldl (Roll.then_ w G asked) r)
  | [], b, ob, r, _, _, h, _, _, _, m, _ => by
    cases ob with | nil => exact h | cons x ob => exact absurd ((m x).mp (.head _)).1 (by simp)
  | v :: a, b, ob, r, p, one, h, off, thr, nd, m, fits => by
    have p := List.pairwise_cons.mp p
    have irr : ∀ {n}, ¬ w.after n n := fun a => a.2 a.1
    have only : ∀ n ∈ a, n ≠ v := fun n mn e => irr (e ▸ p.1 n (List.mem_append_left _ mn) : w.after v v)
    have next := step v (a ++ b) G asked r (one v (.head _)) h
    by_cases l : L v
    · obtain ⟨ob', rfl⟩ : ∃ ob', ob = v :: ob' := by
        cases ob with
        | nil => exact absurd ((m v).mpr ⟨.head _, l⟩) (by simp)
        | cons x ob =>
          rcases List.mem_cons.mp ((m x).mp (.head _)).1 with e | mx
          · exact ⟨ob, by rw [e]⟩
          · have xv := p.1 x (List.mem_append_left _ mx)
            have := (List.mem_cons.mp ((m v).mpr ⟨.head _, l⟩)).resolve_left fun e => irr (e ▸ xv)
            exact absurd xv ((List.pairwise_cons.mp fits).1 v this)
      have nd := List.nodup_cons.mp nd
      refine walk a b ob' _ p.2 (fun u mu => one u (.tail _ mu)) next (fun u mu nl d h' => ?_) (fun u mu => thr u (.tail _ mu)) nd.2 (fun n => ⟨fun mn => ?_, fun mn => ?_⟩) (List.pairwise_cons.mp fits).2
      · rcases read_may (w := w) (G := G) (asked := asked) [v] r h' with h' | ⟨g, mg, le, k⟩
        · exact off u (.tail _ mu) nl d h'
        · rw [List.mem_singleton.mp mg] at le k; exact nl (thr u (.tail _ mu) v l le k d)
      · have := (m n).mp (.tail _ mn); exact ⟨(List.mem_cons.mp this.1).resolve_left fun e => nd.1 (e ▸ mn), this.2⟩
      · exact (List.mem_cons.mp ((m n).mpr ⟨.tail _ mn.1, mn.2⟩)).resolve_left (only n mn.1)
    · rw [then_idle (one v (.head _)) (off v (.head _) l)] at next
      exact walk a b ob r p.2 (fun u mu => one u (.tail _ mu)) next (fun u mu => off u (.tail _ mu)) (fun u mu => thr u (.tail _ mu)) nd
        (fun n => (m n).trans ⟨fun x => ⟨(List.mem_cons.mp x.1).resolve_left fun e => l (e ▸ x.2), x.2⟩, fun x => ⟨.tail _ x.1, x.2⟩⟩) fits
omit step in
/-- A row is cut after the last that is in `K`. -/
theorem cut {L K : S → Prop} : ∀ (b : List S), b.Pairwise (fun a b => w.after b a) → (∀ x ∈ b, ∀ y ∈ b, w.after y x → K y → L x → K x) → (∀ n, K n → L n) →
    ∃ a b', b = a ++ b' ∧ (∀ v ∈ a, L v → K v) ∧ ∀ v ∈ b', ¬ K v
  | [], _, _, _ => ⟨[], [], rfl, by simp, by simp⟩
  | v :: b, p, down, sub => by
    have p := List.pairwise_cons.mp p
    by_cases h : ∃ y ∈ v :: b, K y
    · obtain ⟨a, b', rfl, h1, h2⟩ := cut b p.2 (fun x mx y my => down x (.tail _ mx) y (.tail _ my)) sub
      refine ⟨v :: a, b', rfl, fun u mu lu => (List.mem_cons.mp mu).elim (fun e => ?_) fun mu => h1 u mu lu, h2⟩
      obtain ⟨y, my, ky⟩ := h
      rcases List.mem_cons.mp my with e' | my
      · exact e ▸ e' ▸ ky
      · exact down u (e ▸ .head _) y (.tail _ my) (e ▸ p.1 y my) ky lu
    · exact ⟨[], v :: b, rfl, by simp, fun u mu ku => h ⟨u, mu, ku⟩⟩
/-- **Whatever holds once all of a row was read holds of everything that can come out**, whatever was open before it, and whatever is fixed on the way. -/
theorem chain {vs : List S} {t : Point S} (few : Few A) (stop : ∀ K, ¬ Next w A t K) (done : ∀ n, t.done n → A n) (row : Row w A vs) (one : ∀ v ∈ vs, ∀ l, w.does v ≠ .these l)
    (fix : ∀ vs r K, (∃ e, Ends w r K e) → (∀ e e', Ends w r K e → Ends w r K e' → ∀ p, (e.has p ↔ e'.has p) ∧ (e.owner p ↔ e'.owner p)) → (∀ e, Ends w r K e → I vs e) → I vs (r.fix w K))
    (base : ∀ e, Ends w t.roll (Live w A t) e → I vs e) : ∀ e, Comes w (Both A (· ∈ vs)) t e → I [] e := by
  classical
  let B := Both A (· ∈ vs)
  have fo : Follows w A (· ∈ vs) := row.follows
  let At := fun u : Point S => ∃ (R : S → Prop) (a b : List S), vs = a ++ b ∧ (∀ e, Ends w u.roll R e → I b e) ∧ (∀ n, R n → A n) ∧ (∀ n, Live w B u n → R n ∨ n ∈ b) ∧ (∀ v ∈ b, ¬ u.done v) ∧
    (∀ K, First w B u K → ∀ n, R n → K n) ∧ ∀ n, R n → Live w B u n
  -- one part of the way
  have leg : ∀ {u : Point S}, At u → ∀ K : S → Prop, (∀ n, K n → Live w B u n) → (∀ c y, K c → Live w B u y → ¬ K y → Before w B u.roll c y) → (∀ R : S → Prop, (∀ K, First w B u K → ∀ n, R n → K n) →
      (∀ n, R n → Live w B u n) → ∀ n, R n → K n) → ∃ a b, vs = a ++ b ∧ (∀ e, Ends w u.roll K e → I b e) ∧ (∀ n, Live w B u n → ¬ K n → n ∈ b) ∧ (∀ v ∈ b, ¬ u.done v ∧ ¬ K v) := by
    rintro u ⟨R, a0, b, rfl, ib, ra, lv, nd, rk, rl⟩ K sub bef rk'
    have rk2 := rk' R rk rl
    have mb : ∀ v ∈ b, v ∈ a0 ++ b := fun v m => List.mem_append_right _ m
    have pw := (List.pairwise_append.mp row.row).2.1
    have apart : ∀ n, R n → ¬ (K n ∧ n ∈ b) := fun n r k => (row.all n (mb n k.2) n (ra n r)).2 (w.self n)
    obtain ⟨a, b', rfl, h1, h2⟩ := cut (L := Live w B u) (K := K) b pw (fun x mx y my yx ky lx => Classical.byContradiction fun no => by
      rcases bef y x ky lx no with h | h
      · exact yx.2 h.1
      · exact h.2.1 yx.1) sub
    refine ⟨a0 ++ a, b', (List.append_assoc ..).symm, fun e ⟨o, ho, he⟩ => ?_, fun n l nk => ?_, fun v m => ⟨nd v (List.mem_append_right _ m), h2 v m⟩⟩
    · have all : ∀ n, K n ↔ R n ∨ (K n ∧ n ∈ a ++ b') := fun n => ⟨fun k => (lv n (sub n k)).imp id fun m => ⟨k, m⟩, fun h => h.elim (rk2 n) And.left⟩
      obtain ⟨oa, ob, rfl, ha, hb⟩ := split_order all apart (fun r v rr v' => row.all v (mb v v'.2) r (ra r rr)) ho
      rw [he, List.foldl_append]
      have e0 := ib _ ⟨oa, ha, rfl⟩
      rw [← read_same all fun n mn v v' k => (row.all v (mb v v'.2) n (ra n ((ha.all n).mp mn))).2 k] at e0
      have live : ∀ v ∈ a ++ b', w.does v ≠ .nothing → (u.roll.may v ∨ ∃ g, K g ∧ w.lets g (w.by_ v) ∧ w.knows v g) → Live w B u v := fun v m d h =>
        h.elim (.on v (.inr (mb v m)) (nd v m) d) fun ⟨g, kg, le, k⟩ => .through v g (.inr (mb v m)) (nd v m) d (sub g kg) le k
      refine walk step (L := K) a b' ob _ pw (fun v m => one v (mb v (List.mem_append_left _ m))) e0 (fun v m nk d h => nk (h1 v m (live v (List.mem_append_left _ m) d ?_)))
        (fun v m g kg le k d => h1 v m (live v (List.mem_append_left _ m) d (.inr ⟨g, kg, le, k⟩))) hb.once (fun n => ?_) hb.fits
      · exact (read_may oa _ h).imp id fun ⟨g, mg, x⟩ => ⟨g, rk2 g ((ha.all g).mp mg), x⟩
      · rw [hb.all]; exact ⟨fun h => ⟨(List.mem_append.mp h.2).resolve_right fun m => h2 n m h.1, h.1⟩, fun h => ⟨h.2, List.mem_append_left _ h.1⟩⟩
    · exact ((List.mem_append.mp ((lv n l).resolve_left fun r => nk (rk2 n r)))).resolve_left fun m => nk (h1 n m l)
  have inv : ∀ {u}, Goes w B t u → At u := by
    intro u g; induction g with
    | here =>
      refine ⟨Live w A t, [], vs, rfl, base, fun n l => l.here, fun n l => l.here.imp (live_back fo.no l) id, fun v m d => (row.all v m v (done v d)).2 (w.self v), fun K k => ?_, fun n => live_more⟩
      exact first_all few fo stop k
    | on u K _ k ih =>
      obtain ⟨a, b, e, ib, lb, nb⟩ := leg ih K k.live k.before fun R rk _ => rk K k.toFirst
      exact ⟨fun _ => False, a, b, e, fun e x => by rw [(ends_none fun _ => id).mp x]; exact fix b _ K k.can k.same ib, fun _ => False.elim,
        fun n l => .inr (lb n (live_less k.live k.can l) fun kn => l.new (.inr kn)), fun v m d => d.elim (nb v m).1 (nb v m).2, fun _ _ _ => False.elim, fun _ => False.elim⟩
  rintro e ⟨u, g, _, x⟩
  obtain ⟨a, b, rfl, ib, _, nb⟩ := leg (inv g) (Live w B u) (fun _ => id) (fun _ _ _ l nl => absurd l nl) fun R _ rl => rl
  have pw := (List.pairwise_append.mp row.row).2.1
  have := walk step (L := fun _ => False) (G := fun _ => False) (asked := e.has) b [] [] e (by rwa [List.append_nil]) (fun v m => one v (List.mem_append_right _ m)) (by rw [List.append_nil]; exact ib e x)
    (fun v m _ d h => (nb v m).2 ((ends_may x h).elim (.on v (.inr (List.mem_append_right _ m)) (nb v m).1 d) fun ⟨g, kg, le, k⟩ => .through v g (.inr (List.mem_append_right _ m)) (nb v m).1 d kg le k))
    (fun _ _ _ h => h.elim) .nil (fun n => by simp) .nil
  exact this
end

/-! ## As many as it takes say the same -/

theorem then_full {G : S → Prop} {asked : Who → Prop} {r : Roll S} {n m : S} (k : w.knows m n) (h : Full w r m) : Full w (r.then_ w G asked n) m := by
  unfold Roll.then_; split
  · exact with_full k h
  · exact h
theorem full_fix {r : Roll S} {K : S → Prop} {m : S} (can : ∃ e, Ends w r K e) (same : ∀ e e', Ends w r K e → Ends w r K e' → ∀ p, (e.has p ↔ e'.has p) ∧ (e.owner p ↔ e'.owner p))
    (h : ∀ e, Ends w r K e → Full w e m) : Full w (r.fix w K) m := by
  refine ⟨⟨?_, fun ⟨e, x, hp⟩ => .inl fun e' x' => (h e' x').1.mpr ((same e e' x x' _).1.mp hp)⟩, fun p e x => (h e x).2 p⟩
  rintro (a | ⟨_, e, x, a⟩)
  · obtain ⟨e, x⟩ := can; exact ⟨e, x, (h e x).1.mp (a e x)⟩
  · exact ⟨e, x, (h e x).1.mp a⟩
/-- What somebody said goes on standing while others are spoken of. -/
theorem says_keeps {r : Roll S} {n m : S} (h : r.said m) (no : ¬ (w.does n).back (w.does m)) : (r.says w n).said m := .inr ⟨h, fun k => no k.2.2.2⟩

section
variable {first : Who → Prop} {vs : List S} {D : List Who} {In Out : Who → Prop} (few : Few A) (row : Row w A vs) (nd : D.Nodup) (some : D ≠ [])
  (enough : w.takes ≤ D.length ∨ ∀ e, Comes w A (start w first) e → ∀ d ∈ D, e.owner d) (on : ∀ e, Comes w A (start w first) e → ∀ d ∈ D, e.has d) (by_ : ∀ v ∈ vs, w.by_ v ∈ D)
  (what : ∀ v ∈ vs, (∃ p, In p ∧ w.does v = .in_ p) ∨ ∃ p, Out p ∧ w.does v = .out p) (ins : ∀ p, In p → ∀ d ∈ D, ∃ v ∈ vs, w.by_ v = d ∧ w.does v = .in_ p)
  (outs : ∀ p, Out p → ∀ d ∈ D, ∃ v ∈ vs, w.by_ v = d ∧ w.does v = .out p) (not_ : ∀ p, In p → ¬ Out p) (stay : ∀ d ∈ D, ¬ Out d) (own : ∀ e, Comes w A (start w first) e → ∀ p, e.owner p → ¬ Out p)
include few row nd some enough on by_ what ins outs not_ stay own
/-- **What as many as it takes agree on is done at once, all of it, and nothing else.** `D` are on every list that can come out, and are as many as it takes, or `D` is the owner. Each of them says of the
    same people that they are in, and of the same people that they are out, one after the other. However much is open besides, that is so from then on. -/
theorem agree : ∀ e, Comes w (Both A (· ∈ vs)) (start w first) e → ∃ e0, Comes w A (start w first) e0 ∧ ∀ p, (e.has p ↔ In p ∨ e0.has p ∧ ¬ Out p) ∧ (e.owner p ↔ e0.owner p) := by
  obtain ⟨t, g, stop⟩ := exists_last (w := w) few (start w first)
  have fo : Follows w A (· ∈ vs) := row.follows
  have comes : ∀ {e}, Ends w t.roll (Live w A t) e → Comes w A (start w first) e := fun x => ⟨t, g, stop, x⟩
  let I := fun (rem : List S) (r : Roll S) => (∃ a, vs = a ++ rem) ∧ (∀ v ∈ rem, Full w r v) ∧ ∃ e0, Ends w t.roll (Live w A t) e0 ∧ (∀ p, r.owner p ↔ e0.owner p) ∧ (∀ p, ¬ In p → ¬ Out p → (r.has p ↔ e0.has p)) ∧
    (∀ p, Out p → r.has p → e0.has p ∧ (∃ v ∈ rem, w.does v = .out p) ∧ ∀ v ∈ vs, v ∉ rem → w.does v = .out p → r.said v) ∧
    ∀ p, In p → (e0.has p → r.has p) ∧ (¬ r.has p → (∃ v ∈ rem, w.does v = .in_ p) ∧ ∀ v ∈ vs, v ∉ rem → w.does v = .in_ p → r.said v)
  have there : ∀ {rem r}, I rem r → ∀ d ∈ D, r.has d := by
    rintro rem r ⟨_, _, e0, x0, _, same, _, inn⟩ d md
    have h0 := on e0 (comes x0) d md
    by_cases i : In d
    · exact (inn d i).1 h0
    · exact (same d i (stay d md)).mpr h0
  -- the last of them is enough
  have last : ∀ {v rem r} {x : Does}, I (v :: rem) r → w.does v = x → (∀ d ∈ D, ∃ u ∈ vs, w.by_ u = d ∧ w.does u = x) → (∀ u ∈ vs, u ∉ v :: rem → w.does u = x → r.said u) → ¬ Enough w r v → ∃ u ∈ rem, w.does u = x := by
    rintro v rem r x ⟨⟨a, ea⟩, _, e0, x0, ow, _⟩ dv each said no
    refine Classical.byContradiction fun none => no ?_
    have mv : v ∈ vs := by rw [ea]; simp
    rcases enough with en | en
    · refine .inr ⟨D, nd, fun d md => ?_, .inl en⟩
      obtain ⟨u, mu, bu, du⟩ := each d md
      by_cases e : u = v
      · exact .inl (by rw [← bu, e])
      · have nu : u ∉ v :: rem := fun m => (List.mem_cons.mp m).elim e fun m => none ⟨u, m, du⟩
        have pa : u ∈ a := (List.mem_append.mp (ea ▸ mu)).resolve_right nu
        have := (List.pairwise_append.mp (ea ▸ row.row)).2.2 u pa v (.head _)
        exact .inr ⟨u, said u mu nu du, bu, du.trans dv.symm, this.1⟩
    · exact .inl ((ow _).mpr (en e0 (comes x0) _ (by_ v mv)))
  have res := chain (w := w) (I := I) (t := t) (vs := vs) ?step few stop (goes_done g) row (fun v m l e => by rcases what v m with ⟨_, _, d⟩ | ⟨_, _, d⟩ <;> rw [e] at d <;> cases d) ?fix ?base
  · intro e c
    obtain ⟨_, _, e0, x0, ow, same, out, inn⟩ := res e ((comes_from (goes_more fo g) e).mp c)
    refine ⟨e0, comes x0, fun p => ⟨?_, ow p⟩⟩
    by_cases i : In p
    · exact ⟨fun _ => .inl i, fun _ => Classical.byContradiction fun no => by obtain ⟨⟨_, m, _⟩, _⟩ := (inn p i).2 no; cases m⟩
    · by_cases o : Out p
      · exact ⟨fun h => (by obtain ⟨_, ⟨_, m, _⟩, _⟩ := out p o h; cases m), fun h => h.elim (absurd · i) fun h => absurd o h.2⟩
      · rw [same p i o]; exact ⟨fun h => .inr ⟨h, o⟩, fun h => h.elim (absurd · i) And.left⟩
  case step =>
    intro v rem G asked r _ ih
    have ih' := ih
    have hD := there ih
    obtain ⟨⟨a, ea⟩, full, e0, x0, ow, same, out, inn⟩ := ih
    have mv : v ∈ vs := by rw [ea]; simp
    have dv := by_ v mv
    have pw := List.pairwise_cons.mp (List.pairwise_append.mp (ea ▸ row.row)).2.1
    have may : r.may v := (full v (.head _)).1.mpr (hD _ dv)
    refine ⟨⟨a ++ [v], by rw [ea]; simp⟩, fun u mu => then_full (pw.1 u mu).1 (full u (.tail _ mu)), e0, x0, ?_⟩
    have old : ∀ {u}, u ∈ vs → u ∉ rem → u ≠ v → u ∉ v :: rem := fun _ nr ne m => (List.mem_cons.mp m).elim ne nr
    rcases what v mv with ⟨p, ip, d⟩ | ⟨p, op, d⟩
    · have m : May w asked r v := by unfold May; rw [d]; exact ⟨may, (full v (.head _)).2 p⟩
      by_cases en : Enough w r v
      · have wo : Works w G asked r v := by unfold Works; rw [d]; exact ⟨m, en⟩
        rw [then_works wo]; unfold Roll.with_; rw [d]
        refine ⟨ow, fun q i o => ?_, fun q o h => ?_, fun q i => ?_⟩
        · have ne : q ≠ p := fun e => i (e ▸ ip)
          exact ⟨fun h => (same q i o).mp (h.resolve_left ne), fun h => .inr ((same q i o).mpr h)⟩
        · have ne : q ≠ p := fun e => not_ p ip (e ▸ o)
          obtain ⟨h0, ⟨u, mu, du⟩, s⟩ := out q o (h.resolve_left ne)
          have uv : u ≠ v := fun e => by rw [e, d] at du; cases du
          refine ⟨h0, ⟨u, (List.mem_cons.mp mu).resolve_left uv, du⟩, fun u' mu' nr du' => ⟨says_keeps (s u' mu' (old mu' nr fun e => by rw [e, d] at du'; cases du') du') ?_, fun e => ?_⟩⟩
          · rw [d, du']; exact fun e => ne e.symm
          · rw [du'] at e; cases e; exact absurd rfl ne
        · by_cases e : q = p
          · exact ⟨fun _ => .inl e, fun no => absurd (.inl e) no⟩
          · obtain ⟨h1, h2⟩ := inn q i
            refine ⟨fun h => .inr (h1 h), fun no => ?_⟩
            obtain ⟨⟨u, mu, du⟩, s⟩ := h2 fun h => no (.inr h)
            have uv : u ≠ v := fun e' => by rw [e', d] at du; cases du; exact e rfl
            refine ⟨⟨u, (List.mem_cons.mp mu).resolve_left uv, du⟩, fun u' mu' nr du' => ⟨says_keeps (s u' mu' (old mu' nr fun e' => by rw [e', d] at du'; cases du'; exact e rfl) du') ?_, fun e' => ?_⟩⟩
            · rw [d, du']; exact id
            · rw [du'] at e'; cases e'
      · have wo : ¬ Works w G asked r v := by unfold Works; rw [d]; exact fun h => en h.2
        rw [then_not wo]
        refine ⟨ow, same, fun q o h => ?_, fun q i => ?_⟩
        · have ne : q ≠ p := fun e => not_ p ip (e ▸ o)
          obtain ⟨h0, ⟨u, mu, du⟩, s⟩ := out q o h
          have uv : u ≠ v := fun e => by rw [e, d] at du; cases du
          refine ⟨h0, ⟨u, (List.mem_cons.mp mu).resolve_left uv, du⟩, fun u' mu' nr du' => says_keeps (s u' mu' (old mu' nr fun e => by rw [e, d] at du'; cases du') du') ?_⟩
          rw [d, du']; exact fun e => ne e.symm
        · obtain ⟨h1, h2⟩ := inn q i
          refine ⟨h1, fun no => ?_⟩
          obtain ⟨⟨u, mu, du⟩, s⟩ := h2 no
          have keep : ∀ u' ∈ vs, u' ∉ rem → w.does u' = .in_ q → (r.says w v).said u' := fun u' mu' nr du' => by
            by_cases e : u' = v
            · rw [e]; exact .inl ⟨rfl, by unfold Stands; rw [d]; exact ⟨may, (full v (.head _)).2 p⟩⟩
            · refine says_keeps (s u' mu' (old mu' nr e) du') ?_; rw [d, du']; exact id
          refine ⟨?_, keep⟩
          by_cases e : u = v
          · rw [e] at du; exact last ih' du (fun d' md => ins q i d' md) s en
          · exact ⟨u, (List.mem_cons.mp mu).resolve_left e, du⟩
    · have vp : w.by_ v ≠ p := fun e => stay _ dv (e ▸ op)
      have np : ¬ r.owner p := fun o => own e0 (comes x0) p ((ow p).mp o) op
      by_cases wo : Works w G asked r v
      · rw [then_works wo]; unfold Roll.with_; rw [d]
        refine ⟨fun q => ⟨fun h => (ow q).mp h.2, fun h => ⟨fun e => np (e ▸ (ow q).mpr h), (ow q).mpr h⟩⟩, fun q i o => ?_, fun q o h => ?_, fun q i => ?_⟩
        · have ne : q ≠ p := fun e => o (e ▸ op)
          exact ⟨fun h => (same q i o).mp h.2, fun h => ⟨ne, (same q i o).mpr h⟩⟩
        · obtain ⟨h0, ⟨u, mu, du⟩, s⟩ := out q o h.2
          have uv : u ≠ v := fun e => by rw [e, d] at du; cases du; exact h.1 rfl
          refine ⟨h0, ⟨u, (List.mem_cons.mp mu).resolve_left uv, du⟩, fun u' mu' nr du' => ⟨says_keeps (s u' mu' (old mu' nr fun e => by rw [e, d] at du'; cases du'; exact h.1 rfl) du') ?_, fun e => stay _ (by_ u' mu') (e ▸ op), fun e => ?_⟩⟩
          · rw [d, du']; exact id
          · rw [du'] at e; exact absurd e favours_out
        · have ne : q ≠ p := fun e => not_ q i (e ▸ op)
          obtain ⟨h1, h2⟩ := inn q i
          refine ⟨fun h => ⟨ne, h1 h⟩, fun no => ?_⟩
          obtain ⟨⟨u, mu, du⟩, s⟩ := h2 fun h => no ⟨ne, h⟩
          have uv : u ≠ v := fun e => by rw [e, d] at du; cases du
          refine ⟨⟨u, (List.mem_cons.mp mu).resolve_left uv, du⟩, fun u' mu' nr du' => ⟨says_keeps (s u' mu' (old mu' nr fun e => by rw [e, d] at du'; cases du') du') ?_, fun e => stay _ (by_ u' mu') (e ▸ op), fun e => ?_⟩⟩
          · rw [d, du']; exact fun e => ne e.symm
          · rw [du'] at e; exact (ne (favours_in.mp e)).elim
      · rw [then_not wo]
        refine ⟨ow, same, fun q o h => ?_, fun q i => ?_⟩
        · obtain ⟨h0, ⟨u, mu, du⟩, s⟩ := out q o h
          have m : q = p → May w asked r v := fun e => by unfold May; rw [d]; exact ⟨may, .inl (e ▸ h), ⟨_, vp, hD _ dv⟩, fun o => absurd o np⟩
          have keep : ∀ u' ∈ vs, u' ∉ rem → w.does u' = .out q → (r.says w v).said u' := fun u' mu' nr du' => by
            by_cases e : u' = v
            · have qp : q = p := by rw [e, d] at du'; cases du'; rfl
              rw [e]; exact .inl ⟨rfl, by unfold Stands; rw [d]; exact ⟨may, vp.symm, np⟩⟩
            · refine says_keeps (s u' mu' (old mu' nr e) du') ?_; rw [d, du']; exact id
          refine ⟨h0, ?_, keep⟩
          by_cases e : u = v
          · rw [e] at du
            exact last ih' du (fun d' md => outs q o d' md) s fun en => wo (by unfold Works; rw [d]; exact ⟨m (by rw [d] at du; cases du; rfl), .inr en⟩)
          · exact ⟨u, (List.mem_cons.mp mu).resolve_left e, du⟩
        · have ne : q ≠ p := fun e => not_ q i (e ▸ op)
          obtain ⟨h1, h2⟩ := inn q i
          refine ⟨h1, fun no => ?_⟩
          obtain ⟨⟨u, mu, du⟩, s⟩ := h2 no
          have uv : u ≠ v := fun e => by rw [e, d] at du; cases du
          refine ⟨⟨u, (List.mem_cons.mp mu).resolve_left uv, du⟩, fun u' mu' nr du' => says_keeps (s u' mu' (old mu' nr fun e => by rw [e, d] at du'; cases du') du') ?_⟩
          rw [d, du']; exact fun e => ne e.symm
  case fix =>
    intro rem r K can sm all
    obtain ⟨e, x⟩ := can
    have ⟨a, _, e0, x0, ow, same, out, inn⟩ := all e x
    have hh : ∀ p, (r.fix w K).has p ↔ e.has p := fun p => ⟨fun ⟨e', x', h⟩ => (sm e' e x' x p).1.mp h, fun h => ⟨e, x, h⟩⟩
    have oo : ∀ p, (r.fix w K).owner p ↔ e.owner p := fun p => ⟨fun ⟨e', x', h⟩ => (sm e' e x' x p).2.mp h, fun h => ⟨e, x, h⟩⟩
    refine ⟨a, fun v m => full_fix ⟨e, x⟩ sm fun e' x' => (all e' x').2.1 v m, e0, x0, fun p => (oo p).trans (ow p), fun p i o => (hh p).trans (same p i o), fun p o h => ?_, fun p i => ⟨fun h => (hh p).mpr ((inn p i).1 h), fun no => ?_⟩⟩
    · have h := (hh p).mp h
      refine ⟨(out p o h).1, (out p o h).2.1, fun v m nr dv e' x' => ?_⟩
      obtain ⟨_, _, _, _, _, _, out', _⟩ := all e' x'; exact (out' p o ((sm e e' x x' p).1.mp h)).2.2 v m nr dv
    · have no : ¬ e.has p := fun h => no ((hh p).mpr h)
      refine ⟨((inn p i).2 no).1, fun v m nr dv e' x' => ?_⟩
      obtain ⟨_, _, _, _, _, _, _, inn'⟩ := all e' x'; exact ((inn' p i).2 fun h => no ((sm e e' x x' p).1.mpr h)).2 v m nr dv
  case base =>
    intro e x
    have : ∃ d, d ∈ D := by cases D with | nil => exact absurd rfl some | cons d _ => exact ⟨d, .head _⟩
    obtain ⟨d, md⟩ := this
    refine ⟨⟨[], rfl⟩, fun v m => ends_full (fun n l => (row.all v m n l.here).1) (goes_full (fun n a => (row.all v m n a).1) (start_full first v) g) x, e, x, fun _ => .rfl, fun _ _ _ => .rfl, fun p o h => ⟨h, ?_, fun v m nr => absurd m nr⟩,
      fun p i => ⟨id, fun _ => ⟨?_, fun v m nr => absurd m nr⟩⟩⟩
    · obtain ⟨v, m, _, dv⟩ := outs p o d md; exact ⟨v, m, dv⟩
    · obtain ⟨v, m, _, dv⟩ := ins p i d md; exact ⟨v, m, dv⟩
end
end Ecrdt.Equal
