import Settles
/-! **What people do apart from each other.** Whatever does not touch works, all of it, and nothing is open. Two who put each other out are both open, and nobody else is. And people who
    want to go on together always can. -/
namespace Ecrdt.Equal
variable {S : Type} {w : Signed S} {A V : S → Prop} {first L : Who → Prop}

/-! ## Changes that do not touch each other all work -/

/-- How things stand once `D` was read, out of changes that do not touch each other. -/
structure Went1 (w : Signed S) (V : S → Prop) (L : Who → Prop) (D : S → Prop) (r : Roll S) : Prop where
  may : ∀ v, V v → ¬ D v → r.may v
  has : ∀ p, r.has p ↔ (L p ∨ ∃ v, D v ∧ w.does v = .in_ p) ∧ ∀ v, D v → w.does v ≠ .out p
  clear : ∀ p v, V v → ¬ D v → (r.clear p v ↔ ∀ d, D d → w.does d ≠ .out p)
  nobody : ∀ p, ¬ r.owner p
section
variable (simple : w.Simple) (on : ∀ v, V v → L (w.by_ v)) (kind : ∀ v, V v → (∃ p, w.does v = .in_ p) ∨ (∃ p, w.does v = .out p ∧ L p) ∨ w.does v = .nothing)
  (unheard : ∀ v u, V v → V u → v ≠ u → ¬ w.knows v u) (safe : ∀ v p, V v → w.does v = .out p → ∀ u, V u → w.by_ u ≠ p)
include simple on kind unheard safe
theorem went1_then {G : S → Prop} {asked : Who → Prop} {D : S → Prop} (sub : ∀ n, D n → V n) {r : Roll S} (h : Went1 w V L D r) {n : S} (vn : V n) (nd : ¬ D n) :
    Went1 w V L (fun m => D m ∨ m = n) (r.then_ w G asked n) := by
  have or_ : ∀ P : S → Prop, (∀ d, D d ∨ d = n → P d) ↔ (∀ d, D d → P d) ∧ P n := fun P =>
    ⟨fun a => ⟨fun d x => a d (.inl x), a n (.inr rfl)⟩, fun ⟨a, b⟩ d x => x.elim (a d) fun e => e ▸ b⟩
  have ex : ∀ P : S → Prop, (∃ d, (D d ∨ d = n) ∧ P d) ↔ (∃ d, D d ∧ P d) ∨ P n := fun P =>
    ⟨fun ⟨d, x, y⟩ => x.elim (fun x => .inl ⟨d, x, y⟩) fun e => .inr (e ▸ y), fun a => a.elim (fun ⟨d, x, y⟩ => ⟨d, .inl x, y⟩) fun y => ⟨n, .inr rfl, y⟩⟩
  have old : ∀ {m}, ¬ (D m ∨ m = n) → ¬ D m := fun x d => x (.inl d)
  have en := enough_one simple.one r n
  have ow := then_nobody (w := w) (G := G) (asked := asked) (n := n) h.nobody
  rcases kind n vn with ⟨p, d⟩ | ⟨p, d, lp⟩ | d
  · have wo : Works w G asked r n ↔ ∀ d, D d → w.does d ≠ .out p := by unfold Works May; rw [d]; exact ⟨fun x => (h.clear p n vn nd).mp x.1.2, fun x => ⟨⟨h.may n vn nd, (h.clear p n vn nd).mpr x⟩, en⟩⟩
    unfold Roll.then_ at ow ⊢
    by_cases c : Works w G asked r n
    · rw [ite_eq_left c] at ow ⊢; unfold Roll.with_ at ow ⊢; rw [d] at ow ⊢
      refine ⟨fun v a b => .inr (h.may v a (old b)), fun q => ?_, fun q v a b => ?_, ow⟩
      · simp only [Roll.says, or_, ex, d, ne_eq, reduceCtorEq, not_false_eq_true, and_true, h.has, Does.in_.injEq]
        constructor
        · rintro (rfl | ⟨x, y⟩)
          · exact ⟨.inr (.inr rfl), wo.mp c⟩
          · exact ⟨x.imp id .inl, y⟩
        · rintro ⟨x | x | x, y⟩
          · exact .inr ⟨.inl x, y⟩
          · exact .inr ⟨.inr x, y⟩
          · exact .inl x.symm
      · simp only [or_, d, ne_eq, reduceCtorEq, not_false_eq_true, and_true]; exact h.clear q v a (old b)
    · rw [ite_eq_right c] at ow ⊢
      refine ⟨fun v a b => h.may v a (old b), fun q => ?_, fun q v a b => ?_, ow⟩
      · simp only [Roll.says, or_, ex, d, ne_eq, reduceCtorEq, not_false_eq_true, and_true, h.has, Does.in_.injEq]
        refine and_congr_left fun y => ⟨fun x => x.imp id .inl, fun x => x.imp id fun x => x.resolve_right fun e => c (wo.mpr (e ▸ y))⟩
      · simp only [or_, d, ne_eq, reduceCtorEq, not_false_eq_true, and_true]; exact h.clear q v a (old b)
  · have me : r.has (w.by_ n) := (h.has _).mpr ⟨.inl (on n vn), fun v dv e => safe v _ (sub v dv) e n vn rfl⟩
    have ne := safe n p vn d n vn
    unfold Roll.then_ at ow ⊢
    by_cases c : Works w G asked r n
    · rw [ite_eq_left c] at ow ⊢; unfold Roll.with_ at ow ⊢; rw [d] at ow ⊢
      refine ⟨fun v a b => ⟨safe n p vn d v a, h.may v a (old b)⟩, fun q => ?_, fun q v a b => ?_, ow⟩
      · simp only [Roll.says, or_, ex, d, ne_eq, reduceCtorEq, or_false, h.has, Does.out.injEq]
        exact ⟨fun ⟨x, y, z⟩ => ⟨y, z, fun e => x e.symm⟩, fun ⟨y, z, x⟩ => ⟨fun e => x e.symm, y, z⟩⟩
      · have k : ¬ w.knows v n := unheard v n a vn fun e => b (.inr e)
        have k' : ¬ w.knows n v := unheard n v vn a fun e => b (.inr e.symm)
        simp only [or_, d, ne_eq, Does.out.injEq, k, k', and_false, or_false, imp_false]
        exact and_congr (h.clear q v a (old b)) ⟨fun x e => x e.symm, fun x e => x e.symm⟩
    · -- then somebody else has put them out already
      have : ¬ ∀ v, D v → w.does v ≠ .out p := fun x => c (by unfold Works May; rw [d]; exact ⟨⟨h.may n vn nd, .inl ((h.has p).mpr ⟨.inl lp, x⟩), ⟨_, ne, me⟩, fun o => absurd o (h.nobody _)⟩, .inr en⟩)
      have same : ∀ q, ((∀ v, D v → w.does v ≠ .out q) ∧ w.does n ≠ .out q) ↔ ∀ v, D v → w.does v ≠ .out q := fun q =>
        ⟨And.left, fun x => ⟨x, fun e => this (by rw [d] at e; cases e; exact x)⟩⟩
      rw [ite_eq_right c] at ow ⊢
      refine ⟨fun v a b => h.may v a (old b), fun q => ?_, fun q v a b => ?_, ow⟩
      · rw [or_, ex, same, show (r.says w n).has q ↔ _ from h.has q]; simp only [d, reduceCtorEq, or_false]
      · rw [or_, same]; exact h.clear q v a (old b)
  · have no : ¬ Works w G asked r n := by unfold Works; rw [d]; exact id
    unfold Roll.then_ at ow ⊢; rw [ite_eq_right no] at ow ⊢
    refine ⟨fun v a b => h.may v a (old b), fun q => ?_, fun q v a b => ?_, ow⟩
    · simp only [Roll.says, or_, ex, d, ne_eq, reduceCtorEq, not_false_eq_true, and_true, or_false, h.has]
    · simp only [or_, d, ne_eq, reduceCtorEq, not_false_eq_true, and_true]; exact h.clear q v a (old b)
theorem went1_ends {K D : S → Prop} (sub : ∀ n, D n → V n) {r : Roll S} (h : Went1 w V L D r) (kv : ∀ n, K n → V n ∧ ¬ D n) {e : Roll S} (x : Ends w r K e) :
    Went1 w V L (fun m => D m ∨ K m) e := by
  have go : ∀ {G : S → Prop} {asked : Who → Prop} (o : List S) (D : S → Prop) (r : Roll S), (∀ n, D n → V n) → Went1 w V L D r → o.Nodup → (∀ n ∈ o, V n ∧ ¬ D n) →
      Went1 w V L (fun m => D m ∨ m ∈ o) (o.foldl (Roll.then_ w G asked) r) := by
    intro G asked o; induction o with
    | nil => intro D r _ h _ _; simpa using h
    | cons a o ih =>
      intro D r sub h nd m
      have ⟨va, na⟩ := m a (.head _)
      have nd := List.nodup_cons.mp nd
      have := ih (fun m => D m ∨ m = a) (r.then_ w G asked a) (fun n x => x.elim (sub n) fun e => e ▸ va) (went1_then simple on kind unheard safe sub h va na) nd.2
        fun n mn => ⟨(m n (.tail _ mn)).1, fun x => x.elim (m n (.tail _ mn)).2 fun e => nd.1 (e ▸ mn)⟩
      rw [List.foldl_cons]; simpa only [List.mem_cons, or_assoc] using this
  obtain ⟨o, ho, rfl⟩ := x
  have := go (G := K) (asked := r.has) o D r sub h ho.once fun n m => kv n ((ho.all n).mp m)
  simpa only [ho.all] using this
/-- **What people do apart from each other and what does not touch works, all of it** (E1, E3). Nothing is open, and managers who had heard everything, but not each other, let people in and
    put others out. If none of them puts out one who is doing something there, everybody who was let in is in, and everybody who was put out is out, and nothing is open. -/
theorem apart (few : Few A) (fewV : Few V) (ground : Grounded w A) (h : Shows w A first L) (fo : Follows w A V) :
    Shows w (Both A V) first fun p => (L p ∨ ∃ v, V v ∧ w.does v = .in_ p) ∧ ∀ v, V v → w.does v ≠ .out p := by
  have groundV : Grounded w V := ⟨fun _ => 0, fun n m vn vm a => absurd a.1 (unheard n m vn vm fun e => a.2 (e ▸ w.self n))⟩
  have inv : ∀ {u}, Goes w V (start w L) u → Went1 w V L u.done u.roll := by
    intro u g; induction g with
    | here => exact ⟨fun v a _ => on v a, fun p => by simp [start, opening], fun p v _ _ => by simp [start, opening], start_nobody simple.nobody L⟩
    | on u K g k ih =>
      have each := fun {e} (x : Ends w u.roll K e) => went1_ends simple on kind unheard safe (goes_done g) ih (fun n kn => ⟨(k.live n kn).here, (k.live n kn).new⟩) x
      obtain ⟨e, x⟩ := k.can
      exact ⟨fun v a b => .inl fun e x => (each x).may v a b, fun p => (k.toFirst.has x p).trans ((each x).has p),
        fun p v a b => ⟨fun c => ((each x).clear p v a b).mp (c e x), fun c e x => ((each x).clear p v a b).mpr c⟩, fun p ⟨_, x, o⟩ => (each x).nobody p o⟩
  have fin : ∀ e, Comes w V (start w L) e → e.has = fun p => (L p ∨ ∃ v, V v ∧ w.does v = .in_ p) ∧ ∀ v, V v → w.does v ≠ .out p := by
    rintro e ⟨u, g, _, x⟩
    have i := inv g
    have j := went1_ends simple on kind unheard safe (goes_done g) i (fun n l => ⟨l.here, l.new⟩) x
    have all : ∀ v, V v → w.does v ≠ .nothing → u.done v ∨ Live w V u v := fun v a c => (Classical.em _).imp id fun nd => .on v a nd c (i.may v a nd)
    have back : ∀ v, u.done v ∨ Live w V u v → V v := fun v d => d.elim (goes_done g v) Live.here
    funext p; refine propext ((j.has p).trans (and_congr (or_congr .rfl (exists_congr fun v => and_congr_left fun d => ⟨back v, fun a => all v a (by rw [d]; simp)⟩)) ?_))
    exact ⟨fun c v a d => c v (all v a (by rw [d]; simp)) d, fun c v d => c v (back v d)⟩
  intro X
  rw [today simple few fewV ground h fo X]
  constructor
  · rintro ⟨e, c, hx⟩; exact fun p => (hx p).symm.trans (by rw [fin e c])
  · intro h; obtain ⟨e, c⟩ := exists_comes fewV groundV (start w L); exact ⟨e, c, fun p => by rw [fin e c]; exact (h p).symm⟩
end

/-! ## Whoever wants to go on together can -/

/-- **Everybody whose place is open says of all that they are in** (E6). They say so one after the other, and each names all of them. Then all are in, and nothing is open, whatever had
    happened, also where two are alone, and in every ring. So a document is stuck only as long as somebody does not want to go on with the others, or is not to be found. Where it takes several, all
    speak of one person before they speak of the next. -/
theorem everybody (few : Few A) (ground : Grounded w A) (some : ∃ p, first p) {C : List Who} (cover : ∀ Y, Lists w A first Y → ∀ p, Y p → p ∈ C) {us : List S}
    (each : ∀ v ∈ us, ∃ q ∈ C, w.does v = .in_ q) (all : ∀ p ∈ C, ∀ q ∈ C, ∃ v ∈ us, w.by_ v = p ∧ w.does v = .in_ q) (row : Row w A us)
    (turn : w.takes ≤ 1 ∨ ∀ a v b, us = a ++ v :: b → ∀ u ∈ a, ∀ u' ∈ b, w.does u = w.does u' → w.does v = w.does u) : Shows w (Both A (· ∈ us)) first (· ∈ C) := by
  obtain ⟨t, g, stop⟩ := exists_last (w := w) few (start w first)
  have comes : ∀ {e}, Ends w t.roll (Live w A t) e → Comes w A (start w first) e := fun x => ⟨t, g, stop, x⟩
  have ⟨_, nobody⟩ := somebody few ground some
  let I := fun (rem : List S) (r : Roll S) => (∃ a, us = a ++ rem) ∧ (∀ v ∈ rem, Full w r v) ∧ (∀ p, r.has p → p ∈ C) ∧ (∀ q ∈ C, ¬ r.has q → ∃ u ∈ rem, r.has (w.by_ u) ∧ w.does u = .in_ q) ∧
    (w.takes ≤ 1 ∨ ∀ q, ¬ r.has q → ∀ u ∈ us, u ∉ rem → w.does u = .in_ q → r.has (w.by_ u) → r.said u)
  have res := chain (w := w) (I := I) (t := t) (vs := us) ?step few stop (goes_done g) row (fun v m l e => by obtain ⟨_, _, d⟩ := each v m; rw [e] at d; cases d) ?fix ?base
  · have key : ∀ e, Comes w (Both A (· ∈ us)) (start w first) e → ∀ p, e.has p ↔ p ∈ C := fun e c p => by
      obtain ⟨_, _, low, up, _⟩ := res e ((comes_from (goes_more row.follows g) e).mp c)
      exact ⟨low p, fun m => Classical.byContradiction fun no => by obtain ⟨_, m, _⟩ := up p m no; cases m⟩
    intro Y
    constructor
    · rintro ⟨e, c, hy⟩; exact fun p => (hy p).symm.trans (key e c p)
    · intro h; obtain ⟨e, c⟩ := exists_comes (few_both few (few_list us)) (ground_row few ground row) (start w first); exact ⟨e, c, fun p => (key e c p).trans (h p).symm⟩
  case step =>
    rintro v rem G asked r one ⟨⟨a, ea⟩, full, low, up, sd⟩
    have mv : v ∈ us := by rw [ea]; simp
    obtain ⟨q, mq, d⟩ := each v mv
    have pw := List.pairwise_cons.mp (List.pairwise_append.mp (ea ▸ row.row)).2.1
    have old : ∀ {u}, u ∈ us → u ∉ rem → u ≠ v → u ∉ v :: rem := fun _ nr ne m => (List.mem_cons.mp m).elim ne nr
    have pre : ∀ {u}, u ∈ us → u ∉ v :: rem → u ∈ a := fun m nr => (List.mem_append.mp (ea ▸ m)).resolve_right nr
    refine ⟨⟨a ++ [v], by rw [ea]; simp⟩, fun u mu => then_full (pw.1 u mu).1 (full u (.tail _ mu)), ?_⟩
    by_cases on : r.has (w.by_ v)
    · have m : May w asked r v := by unfold May; rw [d]; exact ⟨(full v (.head _)).1.mpr on, (full v (.head _)).2 q⟩
      by_cases en : Enough w r v
      · rw [then_works (show Works w G asked r v by unfold Works; rw [d]; exact ⟨m, en⟩)]; unfold Roll.with_; rw [d]
        refine ⟨fun p h => h.elim (fun e => e ▸ mq) (low p), fun q' mq' no => ?_, ?_⟩
        · obtain ⟨u, mu, h, du⟩ := up q' mq' fun h => no (.inr h)
          exact ⟨u, (List.mem_cons.mp mu).resolve_left fun e => no (.inl (by rw [e, d] at du; cases du; rfl)), .inr h, du⟩
        · refine (Nat.lt_or_ge 1 w.takes).symm.imp id fun two q' no u mu nr du h => ?_
          -- whoever speaks of somebody else now has done with everybody before
          have uv : u ≠ v := fun e => no (.inl (by rw [e, d] at du; cases du; rfl))
          obtain ⟨u', mu', h', du'⟩ := up q' (by obtain ⟨x, mx, dx⟩ := each u mu; rw [du] at dx; cases dx; exact mx) fun h => no (.inr h)
          have uv' : u' ≠ v := fun e => no (.inl (by rw [e, d] at du'; cases du'; rfl))
          have := (turn.resolve_left fun h => by omega) a v rem ea u (pre mu (old mu nr uv)) u' ((List.mem_cons.mp mu').resolve_left uv') (du.trans du'.symm)
          rw [d, du] at this; cases this; exact absurd (.inl rfl) no
      · rw [then_not (show ¬ Works w G asked r v by unfold Works; rw [d]; exact fun h => en h.2)]
        have two : ¬ w.takes ≤ 1 := fun h => en (enough_one h r v)
        have sd := sd.resolve_left two
        have keep : ∀ q', ¬ r.has q' → ∀ u ∈ us, u ∉ rem → w.does u = .in_ q' → r.has (w.by_ u) → (r.says w v).said u := fun q' no u mu nr du h => by
          by_cases e : u = v
          · rw [e]; exact .inl ⟨rfl, by unfold Stands; rw [d]; exact ⟨m.1, (full v (.head _)).2 q⟩⟩
          · refine says_keeps (sd q' no u mu (old mu nr e) du h) ?_; rw [d, du]; exact id
        refine ⟨low, fun q' mq' no => ?_, .inr keep⟩
        by_cases e : q' = q
        · subst e
          refine Classical.byContradiction fun none => en (.inr ?_)
          obtain ⟨D, nd, hD⟩ : ∃ D : List Who, D.Nodup ∧ ∀ p, p ∈ D ↔ r.has p := by
            have go : ∀ C : List Who, ∃ D : List Who, D.Nodup ∧ ∀ p, p ∈ D ↔ p ∈ C ∧ r.has p := by
              intro C; induction C with
              | nil => exact ⟨[], .nil, by simp⟩
              | cons a C ih =>
                obtain ⟨D, nd, h⟩ := ih
                by_cases x : r.has a ∧ a ∉ D
                · exact ⟨a :: D, List.nodup_cons.mpr ⟨x.2, nd⟩, fun p => by rw [List.mem_cons, List.mem_cons, h]; exact ⟨fun k => k.elim (fun e => ⟨.inl e, e ▸ x.1⟩) fun k => ⟨.inr k.1, k.2⟩, fun k => k.1.imp id fun m => ⟨m, k.2⟩⟩⟩
                · refine ⟨D, nd, fun p => ?_⟩
                  rw [List.mem_cons, h]; refine ⟨fun k => ⟨.inr k.1, k.2⟩, fun k => ⟨k.1.elim (fun e => ?_) id, k.2⟩⟩
                  exact ((h a).mp (Classical.byContradiction fun no => x ⟨e ▸ k.2, no⟩)).1 |> fun m => e ▸ m
            obtain ⟨D, nd, h⟩ := go C; exact ⟨D, nd, fun p => (h p).trans ⟨And.right, fun k => ⟨low p k, k⟩⟩⟩
          refine ⟨D, nd, fun p mp => ?_, .inr fun p h => (hD p).mpr h⟩
          have hp := (hD p).mp mp
          obtain ⟨u, mu, bu, du⟩ := all p (low p hp) q' mq
          by_cases e : u = v
          · exact .inl (by rw [← bu, e])
          · have nr : u ∉ rem := fun m => none ⟨u, m, bu ▸ hp, du⟩
            have := (List.pairwise_append.mp (ea ▸ row.row)).2.2 u (pre mu (old mu nr e)) v (.head _)
            exact .inr ⟨u, sd q' no u mu (old mu nr e) du (bu ▸ hp), bu, du.trans d.symm, this.1⟩
        · obtain ⟨u, mu, h, du⟩ := up q' mq' no
          exact ⟨u, (List.mem_cons.mp mu).resolve_left fun e' => e (by rw [e', d] at du; cases du; rfl), h, du⟩
    · rw [then_idle one fun _ h => on ((full v (.head _)).1.mp h)]
      refine ⟨low, fun q' mq' no => ?_, sd.imp id fun sd q' no u mu nr du h => sd q' no u mu (old mu nr fun e => on (e ▸ h)) du h⟩
      obtain ⟨u, mu, h, du⟩ := up q' mq' no
      exact ⟨u, (List.mem_cons.mp mu).resolve_left fun e => on (e ▸ h), h, du⟩
  case fix =>
    intro rem r K can sm all
    obtain ⟨e, x⟩ := can
    have ⟨a, _, low, up, _⟩ := all e x
    have hh : ∀ p, (r.fix w K).has p ↔ e.has p := fun p => ⟨fun ⟨e', x', h⟩ => (sm e' e x' x p).1.mp h, fun h => ⟨e, x, h⟩⟩
    refine ⟨a, fun v m => full_fix ⟨e, x⟩ sm fun e' x' => (all e' x').2.1 v m, fun p h => low p ((hh p).mp h), fun q mq no => ?_, (Nat.lt_or_ge 1 w.takes).symm.imp id fun two q no u mu nr du h e' x' => ?_⟩
    · obtain ⟨u, mu, h, du⟩ := up q mq fun h => no ((hh q).mpr h); exact ⟨u, mu, (hh _).mpr h, du⟩
    · have s := (all e' x').2.2.2.2.resolve_left fun h => by omega
      exact s q (fun h => no ((hh q).mpr ((sm e' e x' x q).1.mp h))) u mu nr du ((sm e' e x' x _).1.mpr ((hh _).mp h))
  case base =>
    intro e x
    have y : Lists w A first e.has := ⟨e, comes x, fun _ => .rfl⟩
    obtain ⟨p, hp⟩ := nobody _ y
    refine ⟨⟨[], rfl⟩, fun v m => ends_full (fun n l => (row.all v m n l.here).1) (goes_full (fun n a => (row.all v m n a).1) (start_full first v) g) x, cover _ y, fun q mq _ => ?_, .inr fun _ _ u m nr => absurd m nr⟩
    obtain ⟨u, mu, bu, du⟩ := all p (cover _ y p hp) q mq; exact ⟨u, mu, bu ▸ hp, du⟩

/-! ## The hard case -/

/-- **Two put each other out, and neither had heard** (E6). Nothing else is said. Then there are two possible lists: all but the one, and all but the other. So both are there and open,
    everybody else is there for certain, and any one of those decides it (`alone`). Where there is nobody else, it is up to the two (`everybody`). -/
theorem quarrel (simple : w.Simple) (few : Few A) (ground : Grounded w A) (h : Shows w A first L) {x y : S} (ax : ∀ n, A n → w.after x n) (ay : ∀ n, A n → w.after y n) (lx : L (w.by_ x)) (ly : L (w.by_ y))
    (ne : w.by_ x ≠ w.by_ y) (dx : w.does x = .out (w.by_ y)) (dy : w.does y = .out (w.by_ x)) (nxy : ¬ w.knows x y) (nyx : ¬ w.knows y x) (X : Who → Prop) :
    Lists w (Both A fun n => n = x ∨ n = y) first X ↔ (∀ p, X p ↔ L p ∧ p ≠ w.by_ y) ∨ ∀ p, X p ↔ L p ∧ p ≠ w.by_ x := by
  let F : S → Prop := fun n => n = x ∨ n = y
  have nn : x ≠ y := fun e => nxy (e ▸ w.self x)
  have fo : Follows w A F := fun n m a f => f.elim (fun e => e ▸ ax n a) fun e => e ▸ ay n a
  have fewF : Few F := ⟨[x, y], fun n f => by simpa using f⟩
  rw [today simple few fewF ground h fo X]
  have live : ∀ n, Live w F (start w L) n ↔ F n := fun n => ⟨Live.here, fun f => f.elim (fun e => e ▸ .on x (.inl rfl) id (by rw [dx]; simp) lx) fun e => e ▸ .on y (.inr rfl) id (by rw [dy]; simp) ly⟩
  -- only the maker of each went on from it
  have none : ∀ {c c'}, F c → F c' → ¬ w.knows c c' → ¬ w.knows c' c → ¬ Before w F (Live w F (start w L)) (start w L).roll c c' := by
    rintro c c' fc fc' n1 n2 (b | b | ⟨_, _, o | ⟨_, ⟨_, yes, _, _, nd, m, _, two⟩, _⟩⟩)
    · exact n2 b.1
    · exact n2 (b.1.two (A := fun _ => False) (F := F) (fun _ _ a => a.elim) (fun _ l => .inr l.here) (fun n f => by rcases f with rfl | rfl <;> rcases fc with rfl | rfl <;> rcases fc' with rfl | rfl <;> first | exact .inl rfl | exact .inr rfl | exact absurd (w.self _) n1) fc rfl rfl)
    · exact absurd o.1.choose_spec (start_nobody simple.nobody L _)
    · have all : ∀ p ∈ yes, p = w.by_ c := by
        intro p mp; obtain ⟨_, m', fm, b, k, nk⟩ := m p mp
        have : m' = c := by
          rcases fm with rfl | rfl <;> rcases fc with rfl | rfl
          · rfl
          · exact absurd k nxy
          · exact absurd k nyx
          · rfl
        exact b ▸ this ▸ rfl
      match yes, nd, two with
      | a :: b :: _, nd, _ => exact (List.nodup_cons.mp nd).1 (by rw [all a (.head _), ← all b (.tail _ (.head _))]; exact .head _)
  -- one after the other
  have read : ∀ {G : S → Prop} {x y : S}, L (w.by_ x) → L (w.by_ y) → w.by_ x ≠ w.by_ y → w.does x = .out (w.by_ y) → w.does y = .out (w.by_ x) →
      ([x, y].foldl (Roll.then_ w G L) (start w L).roll).has = fun p => L p ∧ p ≠ w.by_ y := by
    intro G x y lx ly ne dx dy
    have w1 : Works w G L (start w L).roll x := by
      unfold Works May; rw [dx]; exact ⟨⟨lx, .inl ly, ⟨_, ne, lx⟩, fun o => absurd o (start_nobody simple.nobody L _)⟩, .inr (enough_one simple.one _ _)⟩
    have r1 : Roll.then_ w G L (start w L).roll x = ((start w L).roll.says w x).with_ w G L x := then_works w1
    have no : ¬ Works w G L (((start w L).roll.says w x).with_ w G L x) y := by unfold Works May; rw [dy]; unfold Roll.with_; rw [dx]; exact fun h => h.1.1.1 rfl
    rw [List.foldl_cons, List.foldl_cons, List.foldl_nil, r1, then_not no]
    show ((Roll.says w (start w L).roll x).with_ w G L x).has = _
    unfold Roll.with_; rw [dx]; exact funext fun p => propext And.comm
  have orders : ∀ o, Reads w F o ↔ o = [x, y] ∨ o = [y, x] := by
    intro o; constructor
    · intro r
      have mx := (r.all x).mpr (.inl rfl); have my := (r.all y).mpr (.inr rfl)
      match o, r with
      | [], _ => cases mx
      | [a], _ => exact absurd ((List.mem_singleton.mp mx).trans (List.mem_singleton.mp my).symm) nn
      | [a, b], r =>
        have nd := List.nodup_cons.mp r.once
        have ab : a ≠ b := fun e => nd.1 (e ▸ .head _)
        have fa := (r.all a).mp (.head _); have fb := (r.all b).mp (.tail _ (.head _))
        rcases fa with rfl | rfl <;> rcases fb with rfl | rfl
        · exact absurd rfl ab
        · exact .inl rfl
        · exact .inr rfl
        · exact absurd rfl ab
      | a :: b :: c :: o, r =>
        have sub := length_le r.once (m := [x, y]) fun n m => by simpa using (r.all n).mp m
        simp only [List.length_cons, List.length_nil] at sub; omega
    · rintro (rfl | rfl)
      · exact ⟨by simpa using nn, fun n => by simp [F], by simp [Signed.after, nxy]⟩
      · exact ⟨by simpa using fun e : y = x => nn e.symm, fun n => by simp [F, or_comm], by simp [Signed.after, nyx]⟩
  have ends : ∀ {K : S → Prop}, (∀ n, K n ↔ F n) → ∀ e, Ends w (start w L).roll K e → e.has = (fun p => L p ∧ p ≠ w.by_ y) ∨ e.has = fun p => L p ∧ p ≠ w.by_ x := by
    rintro K k e ⟨o, r, rfl⟩
    rcases (orders o).mp ⟨r.once, fun n => (r.all n).trans (k n), r.fits⟩ with rfl | rfl
    · exact .inl (read lx ly ne dx dy)
    · exact .inr (read ly lx (fun e => ne e.symm) dy dx)
  have both : ∀ {K : S → Prop}, (∀ n, K n ↔ F n) → (∃ e, Ends w (start w L).roll K e ∧ e.has = fun p => L p ∧ p ≠ w.by_ y) ∧ ∃ e, Ends w (start w L).roll K e ∧ e.has = fun p => L p ∧ p ≠ w.by_ x := by
    intro K k
    have r := fun o h => let r := (orders o).mpr h; (⟨r.once, fun n => (r.all n).trans (k n).symm, r.fits⟩ : Reads w K o)
    exact ⟨⟨_, ⟨_, r _ (.inl rfl), rfl⟩, read lx ly ne dx dy⟩, ⟨_, ⟨_, r _ (.inr rfl), rfl⟩, read ly lx (fun e => ne e.symm) dy dx⟩⟩
  have stop : ∀ K, ¬ Next w F (start w L) K := by
    intro K k
    obtain ⟨n, kn⟩ := k.some
    have kx : K x := Classical.byContradiction fun no => by
      have ky : K y := (k.live n kn).here.elim (fun e => absurd (e ▸ kn) no) fun e => e ▸ kn
      exact none (.inr rfl) (.inl rfl) nyx nxy (k.before y x ky ((live x).mpr (.inl rfl)) no)
    have ky : K y := Classical.byContradiction fun no => none (.inl rfl) (.inr rfl) nxy nyx (k.before x y kx ((live y).mpr (.inr rfl)) no)
    obtain ⟨⟨e, xe, he⟩, e', xe', he'⟩ := both (K := K) fun n => ⟨fun h => (k.live n h).here, fun f => f.elim (fun e => e ▸ kx) fun e => e ▸ ky⟩
    have := (k.same e e' xe xe' (w.by_ y)).1.mpr (by rw [he']; exact ⟨ly, fun e => ne e.symm⟩)
    rw [he] at this; exact this.2 rfl
  constructor
  · rintro ⟨e, c, hx⟩
    exact (ends live e ((comes_stop stop e).mp c)).imp (fun h p => by rw [← hx p, h]) fun h p => by rw [← hx p, h]
  · intro h
    obtain ⟨⟨e, xe, he⟩, e', xe', he'⟩ := both (K := Live w F (start w L)) live
    rcases h with h | h
    · exact ⟨e, (comes_stop stop e).mpr xe, fun p => by rw [he]; exact (h p).symm⟩
    · exact ⟨e', (comes_stop stop e').mpr xe', fun p => by rw [he']; exact (h p).symm⟩
end Ecrdt.Equal
