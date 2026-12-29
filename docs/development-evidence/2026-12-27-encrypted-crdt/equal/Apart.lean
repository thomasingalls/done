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
section
variable (on : ∀ v, V v → L (w.by_ v)) (kind : ∀ v, V v → (∃ p, w.does v = .in_ p) ∨ (∃ p, w.does v = .out p ∧ L p) ∨ w.does v = .nothing)
  (unheard : ∀ v u, V v → V u → v ≠ u → ¬ w.knows v u) (safe : ∀ v p, V v → w.does v = .out p → ∀ u, V u → w.by_ u ≠ p)
include on kind unheard safe
theorem went1_then {G : S → Prop} {asked : Who → Prop} {D : S → Prop} (sub : ∀ n, D n → V n) {r : Roll S} (h : Went1 w V L D r) {n : S} (vn : V n) (nd : ¬ D n) :
    Went1 w V L (fun m => D m ∨ m = n) (r.then_ w G asked n) := by
  have or_ : ∀ P : S → Prop, (∀ d, D d ∨ d = n → P d) ↔ (∀ d, D d → P d) ∧ P n := fun P =>
    ⟨fun a => ⟨fun d x => a d (.inl x), a n (.inr rfl)⟩, fun ⟨a, b⟩ d x => x.elim (a d) fun e => e ▸ b⟩
  have ex : ∀ P : S → Prop, (∃ d, (D d ∨ d = n) ∧ P d) ↔ (∃ d, D d ∧ P d) ∨ P n := fun P =>
    ⟨fun ⟨d, x, y⟩ => x.elim (fun x => .inl ⟨d, x, y⟩) fun e => .inr (e ▸ y), fun a => a.elim (fun ⟨d, x, y⟩ => ⟨d, .inl x, y⟩) fun y => ⟨n, .inr rfl, y⟩⟩
  have old : ∀ {m}, ¬ (D m ∨ m = n) → ¬ D m := fun x d => x (.inl d)
  rcases kind n vn with ⟨p, d⟩ | ⟨p, d, lp⟩ | d
  · have wo : Works w G asked r n ↔ ∀ d, D d → w.does d ≠ .out p := by unfold Works; rw [d]; exact ⟨fun x => (h.clear p n vn nd).mp x.2, fun x => ⟨h.may n vn nd, (h.clear p n vn nd).mpr x⟩⟩
    unfold Roll.then_
    by_cases c : Works w G asked r n
    · rw [ite_eq_left c]; unfold Roll.with_; rw [d]
      refine ⟨fun v a b => .inr (h.may v a (old b)), fun q => ?_, fun q v a b => ?_⟩
      · simp only [or_, ex, d, ne_eq, reduceCtorEq, not_false_eq_true, and_true, h.has, Does.in_.injEq]
        constructor
        · rintro (rfl | ⟨x, y⟩)
          · exact ⟨.inr (.inr rfl), wo.mp c⟩
          · exact ⟨x.imp id .inl, y⟩
        · rintro ⟨x | x | x, y⟩
          · exact .inr ⟨.inl x, y⟩
          · exact .inr ⟨.inr x, y⟩
          · exact .inl x.symm
      · simp only [or_, d, ne_eq, reduceCtorEq, not_false_eq_true, and_true]; exact h.clear q v a (old b)
    · rw [ite_eq_right c]
      refine ⟨fun v a b => h.may v a (old b), fun q => ?_, fun q v a b => ?_⟩
      · simp only [or_, ex, d, ne_eq, reduceCtorEq, not_false_eq_true, and_true, h.has, Does.in_.injEq]
        refine and_congr_left fun y => ⟨fun x => x.imp id .inl, fun x => x.imp id fun x => x.resolve_right fun e => c (wo.mpr (e ▸ y))⟩
      · simp only [or_, d, ne_eq, reduceCtorEq, not_false_eq_true, and_true]; exact h.clear q v a (old b)
  · have me : r.has (w.by_ n) := (h.has _).mpr ⟨.inl (on n vn), fun v dv e => safe v _ (sub v dv) e n vn rfl⟩
    have ne := safe n p vn d n vn
    unfold Roll.then_
    by_cases c : Works w G asked r n
    · rw [ite_eq_left c]; unfold Roll.with_; rw [d]
      refine ⟨fun v a b => ⟨safe n p vn d v a, h.may v a (old b)⟩, fun q => ?_, fun q v a b => ?_⟩
      · simp only [or_, ex, d, ne_eq, reduceCtorEq, or_false, h.has, Does.out.injEq]
        exact ⟨fun ⟨x, y, z⟩ => ⟨y, z, fun e => x e.symm⟩, fun ⟨y, z, x⟩ => ⟨fun e => x e.symm, y, z⟩⟩
      · have k : ¬ w.knows v n := unheard v n a vn fun e => b (.inr e)
        simp only [or_, d, ne_eq, Does.out.injEq, k, imp_false]
        exact and_congr (h.clear q v a (old b)) ⟨fun x e => x e.symm, fun x e => x e.symm⟩
    · -- then somebody else has put them out already
      have : ¬ ∀ v, D v → w.does v ≠ .out p := fun x => c (by unfold Works; rw [d]; exact ⟨h.may n vn nd, .inl ((h.has p).mpr ⟨.inl lp, x⟩), _, ne, me⟩)
      have same : ∀ q, ((∀ v, D v → w.does v ≠ .out q) ∧ w.does n ≠ .out q) ↔ ∀ v, D v → w.does v ≠ .out q := fun q =>
        ⟨And.left, fun x => ⟨x, fun e => this (by rw [d] at e; cases e; exact x)⟩⟩
      rw [ite_eq_right c]
      refine ⟨fun v a b => h.may v a (old b), fun q => ?_, fun q v a b => ?_⟩
      · rw [or_, ex, same, h.has]; simp only [d, reduceCtorEq, or_false]
      · rw [or_, same]; exact h.clear q v a (old b)
  · have no : ¬ Works w G asked r n := by unfold Works; rw [d]; exact id
    unfold Roll.then_; rw [ite_eq_right no]
    refine ⟨fun v a b => h.may v a (old b), fun q => ?_, fun q v a b => ?_⟩
    · simp only [or_, ex, d, ne_eq, reduceCtorEq, not_false_eq_true, and_true, or_false, h.has]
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
      have := ih (fun m => D m ∨ m = a) (r.then_ w G asked a) (fun n x => x.elim (sub n) fun e => e ▸ va) (went1_then on kind unheard safe sub h va na) nd.2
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
    | here => exact ⟨fun v a _ => on v a, fun p => by simp [start], fun p v _ _ => by simp [start]⟩
    | on u K g k ih =>
      have each := fun {e} (x : Ends w u.roll K e) => went1_ends on kind unheard safe (goes_done g) ih (fun n kn => ⟨(k.live n kn).here, (k.live n kn).new⟩) x
      obtain ⟨e, x⟩ := k.can
      exact ⟨fun v a b => .inl fun e x => (each x).may v a b, fun p => (k.toFirst.has x p).trans ((each x).has p),
        fun p v a b => ⟨fun c => ((each x).clear p v a b).mp (c e x), fun c e x => ((each x).clear p v a b).mpr c⟩⟩
  have fin : ∀ e, Comes w V (start w L) e → e.has = fun p => (L p ∨ ∃ v, V v ∧ w.does v = .in_ p) ∧ ∀ v, V v → w.does v ≠ .out p := by
    rintro e ⟨u, g, _, x⟩
    have i := inv g
    have j := went1_ends on kind unheard safe (goes_done g) i (fun n l => ⟨l.here, l.new⟩) x
    have all : ∀ v, V v → w.does v ≠ .nothing → u.done v ∨ Live w V u v := fun v a c => (Classical.em _).imp id fun nd => .on v a nd c (i.may v a nd)
    have back : ∀ v, u.done v ∨ Live w V u v → V v := fun v d => d.elim (goes_done g v) Live.here
    funext p; refine propext ((j.has p).trans (and_congr (or_congr .rfl (exists_congr fun v => and_congr_left fun d => ⟨back v, fun a => all v a (by rw [d]; simp)⟩)) ?_))
    exact ⟨fun c v a d => c v (all v a (by rw [d]; simp)) d, fun c v d => c v (back v d)⟩
  intro X
  rw [today few fewV ground h fo X]
  constructor
  · rintro ⟨e, c, hx⟩; exact fun p => (hx p).symm.trans (by rw [fin e c])
  · intro h; obtain ⟨e, c⟩ := exists_comes fewV groundV (start w L); exact ⟨e, c, fun p => by rw [fin e c]; exact (h p).symm⟩
end

/-! ## Whoever wants to go on together can -/

/-- **Everybody whose place is open says of all that they are in** (E6). They say so one after the other, and each names all of them. Then all are in, and nothing is open, whatever had
    happened, also where two are alone, and in every ring. So a document is stuck only as long as somebody does not want to go on with the others, or is not to be found. -/
theorem everybody (few : Few A) (ground : Grounded w A) (some : ∃ p, first p) {C : List Who} (cover : ∀ Y, Lists w A first Y → ∀ p, Y p → p ∈ C) {us : List S}
    (each : ∀ v ∈ us, ∃ q ∈ C, w.does v = .in_ q) (all : ∀ p ∈ C, ∀ q ∈ C, ∃ v ∈ us, w.by_ v = p ∧ w.does v = .in_ q) (r : Row w A us) : Shows w (With A us) first (· ∈ C) := fun Z => by
  have one : ∀ v ∈ us, ∀ l, w.does v ≠ .these l := fun v m l e => by obtain ⟨q, _, d⟩ := each v m; rw [d] at e; cases e
  have low : ∀ (us : List S), (∀ v ∈ us, ∃ q ∈ C, w.does v = .in_ q) → ∀ Y : Who → Prop, (∀ p, Y p → p ∈ C) → ∀ p, us.foldl (fun L v => Plain w v L) Y p → p ∈ C := by
    intro us; induction us with
    | nil => exact fun _ _ h => h
    | cons a us ih =>
      intro each Y h; rw [List.foldl_cons]; refine ih (fun v m => each v (.tail _ m)) _ fun p => ?_
      obtain ⟨q, m, d⟩ := each a (.head _); unfold Plain; rw [d]; exact fun x => x.elim (h p) fun x => x.2 ▸ m
  have up : ∀ (us : List S), (∀ v ∈ us, ∃ q ∈ C, w.does v = .in_ q) → ∀ Y : Who → Prop, ∀ p, Y p → us.foldl (fun L v => Plain w v L) Y p := by
    intro us; induction us with
    | nil => exact fun _ _ _ h => h
    | cons a us ih =>
      intro each Y p h; rw [List.foldl_cons]; refine ih (fun v m => each v (.tail _ m)) _ p ?_
      obtain ⟨q, _, d⟩ := each a (.head _); unfold Plain; rw [d]; exact .inl h
  have get : ∀ (us : List S), (∀ v ∈ us, ∃ q ∈ C, w.does v = .in_ q) → ∀ Y : Who → Prop, ∀ p q, Y p → (∃ v ∈ us, w.by_ v = p ∧ w.does v = .in_ q) → us.foldl (fun L v => Plain w v L) Y q := by
    intro us; induction us with
    | nil => rintro _ _ _ _ _ ⟨_, m, _⟩; cases m
    | cons a us ih =>
      rintro each Y p q h ⟨v, m, b, d⟩; rw [List.foldl_cons]
      rcases List.mem_cons.mp m with rfl | m
      · refine up us (fun v m => each v (.tail _ m)) _ q ?_; unfold Plain; rw [d]; exact .inr ⟨b ▸ h, rfl⟩
      · refine ih (fun v m => each v (.tail _ m)) _ p q ?_ ⟨v, m, b, d⟩
        obtain ⟨q', _, d'⟩ := each a (.head _); unfold Plain; rw [d']; exact .inl h
  have ⟨⟨Y0, y0⟩, nobody⟩ := somebody few ground some
  have fold : ∀ Y, Lists w A first Y → us.foldl (fun L v => Plain w v L) Y = (· ∈ C) := fun Y y => by
    obtain ⟨p, hp⟩ := nobody Y y
    exact funext fun q => propext ⟨low us each Y (cover Y y) q, fun m => get us each Y p q hp (all p (cover Y y p hp) q m)⟩
  rw [row us one few r Z]
  exact ⟨fun ⟨Y, y, e⟩ p => by rw [e, fold Y y], fun h => ⟨Y0, y0, by rw [fold Y0 y0]; exact same_list h⟩⟩

/-! ## The hard case -/

/-- **Two put each other out, and neither had heard** (E6). Nothing else is said. Then there are two possible lists: all but the one, and all but the other. So both are there and open,
    everybody else is there for certain, and any one of those decides it (`alone`). Where there is nobody else, it is up to the two (`everybody`). -/
theorem quarrel (few : Few A) (ground : Grounded w A) (h : Shows w A first L) {x y : S} (ax : ∀ n, A n → w.after x n) (ay : ∀ n, A n → w.after y n) (lx : L (w.by_ x)) (ly : L (w.by_ y))
    (ne : w.by_ x ≠ w.by_ y) (dx : w.does x = .out (w.by_ y)) (dy : w.does y = .out (w.by_ x)) (nxy : ¬ w.knows x y) (nyx : ¬ w.knows y x) (X : Who → Prop) :
    Lists w (Both A fun n => n = x ∨ n = y) first X ↔ (∀ p, X p ↔ L p ∧ p ≠ w.by_ y) ∨ ∀ p, X p ↔ L p ∧ p ≠ w.by_ x := by
  let F : S → Prop := fun n => n = x ∨ n = y
  have nn : x ≠ y := fun e => nxy (e ▸ w.self x)
  have fo : Follows w A F := fun n m a f => f.elim (fun e => e ▸ ax n a) fun e => e ▸ ay n a
  have fewF : Few F := ⟨[x, y], fun n f => by simpa using f⟩
  rw [today few fewF ground h fo X]
  have live : ∀ n, Live w F (start w L) n ↔ F n := fun n => ⟨Live.here, fun f => f.elim (fun e => e ▸ .on x (.inl rfl) id (by rw [dx]; simp) lx) fun e => e ▸ .on y (.inr rfl) id (by rw [dy]; simp) ly⟩
  -- only the maker of each went on from it
  have none : ∀ {c c'}, F c → F c' → ¬ w.knows c c' → ¬ w.knows c' c → ¬ Before w F L c c' := by
    rintro c c' fc fc' n1 n2 (b | ⟨_, _, ⟨_, yes, _, _, nd, m, _, two⟩, _⟩)
    · exact n2 b.1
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
    have w1 : Works w G L (start w L).roll x := by unfold Works; rw [dx]; exact ⟨lx, .inl ly, _, ne, lx⟩
    have r1 : Roll.then_ w G L (start w L).roll x = (start w L).roll.with_ w x := by unfold Roll.then_; rw [ite_eq_left w1]
    have no : ¬ Works w G L ((start w L).roll.with_ w x) y := by unfold Works; rw [dy]; unfold Roll.with_; rw [dx]; exact fun h => h.1.1 rfl
    rw [List.foldl_cons, List.foldl_cons, List.foldl_nil, r1, show Roll.then_ w G L ((start w L).roll.with_ w x) y = _ from ite_eq_right no]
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
    have := (k.same e e' xe xe' (w.by_ y)).mpr (by rw [he']; exact ⟨ly, fun e => ne e.symm⟩)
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
