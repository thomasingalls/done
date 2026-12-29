import Keeps
/-! **Where nothing is open, things go on step by step.** Whoever makes the next change has heard everything. Then what it does can be worked out from how things stand (`Roll.step`), whatever the application chose.
    How things stand is the list, whose it is, and what has been said and still waits for others. -/
namespace Ecrdt.Equal
variable {S : Type} {w : Signed S} {A V : S → Prop} {first L own : Who → Prop} {r : Roll S}

/-- Nothing is open, and this is how things stand. -/
def Rest (w : Signed S) (A : S → Prop) (first : Who → Prop) (r : Roll S) : Prop := ∃ t, Goes w A (start w first) t ∧ (∀ n, ¬ Live w A t n) ∧ t.roll = r
theorem Rest.shown (h : Rest w A first r) : Shown w A first r.has r.owner := let ⟨_, g, n, e⟩ := h; e ▸ rest_shown g n
theorem Rest.comes (h : Rest w A first r) {e : Roll S} : Comes w A (start w first) e ↔ e = r := let ⟨_, g, n, q⟩ := h; q ▸ rest_comes g n
theorem Shown.rest (few : Few A) (ground : Grounded w A) (h : Shown w A first L own) : ∃ r, Rest w A first r ∧ r.has = L ∧ r.owner = own :=
  let ⟨t, g, n, l, o⟩ := shown_rest few ground h; ⟨t.roll, ⟨t, g, n, rfl⟩, l, o⟩
theorem Rest.said (h : Rest w A first r) {m : S} (s : r.said m) : A m := let ⟨_, g, _, e⟩ := h; goes_done g m (goes_said (fun _ => False.elim) g m (e ▸ s))
theorem Rest.full (h : Rest w A first r) {v : S} (aft : ∀ n, A n → w.after v n) : Full w r v := let ⟨_, g, _, e⟩ := h; e ▸ goes_full (fun n a => (aft n a).1) (start_full first v) g
theorem Rest.owned (h : Rest w A first r) : Owned r := let ⟨_, g, _, e⟩ := h; e ▸ goes_owned (start_owned first) (start_tidy first) g
theorem Rest.tidy (h : Rest w A first r) : Tidy w r := let ⟨_, g, _, e⟩ := h; e ▸ goes_tidy (start_tidy first) g
/-- A list that only one has signed changes nothing. -/
theorem step_these {v : S} {l : List Who} (d : w.does v = .these l) : r.step w v = r := by
  have no : ¬ Works w (· = v) r.has r v := by
    unfold Works; rw [d]; rintro ⟨_, ⟨_, yes, _, _, nd, m, _, two⟩, _⟩
    match yes, nd, m, two with
    | a :: b :: _, nd, m, _ =>
      obtain ⟨_, _, rfl, e, _⟩ := m a (.head _); obtain ⟨_, _, rfl, e', _⟩ := m b (.tail _ (.head _))
      exact (List.nodup_cons.mp nd).1 (e ▸ e' ▸ .head _)
  exact (then_not no).trans (says_list d)
/-- **The next change does what it does to how things stand, and nothing is open after it.** -/
theorem Rest.then_ (h : Rest w A first r) {v : S} (aft : ∀ n, A n → w.after v n) : Rest w (Both A (· = v)) first (r.step w v) := by
  obtain ⟨t, g, none, rfl⟩ := h
  have fo : Follows w A (· = v) := fun n m a e => e ▸ aft n a
  have na : ¬ A v := fun a => (aft v a).2 (w.self v)
  have lv : ∀ n, Live w (Both A (· = v)) t n → n = v := fun n l => l.here.resolve_left fun a => none n (live_back fo.no l a)
  by_cases l : Live w (Both A (· = v)) t v
  · have f : First w (Both A (· = v)) t (· = v) := ⟨⟨v, rfl⟩, fun n e => e ▸ l, fun c y _ ly ny => absurd (lv y ly) ny, ⟨_, (ends_one _).mpr rfl⟩,
      fun e e' x x' p => by rw [(ends_one e).mp x, (ends_one e').mp x']; exact ⟨.rfl, .rfl⟩⟩
    have next : Next w (Both A (· = v)) t (· = v) := ⟨f, fun K' k n e => by obtain ⟨u, ku⟩ := k.some; exact e ▸ lv u (k.live u ku) ▸ ku⟩
    exact ⟨_, (goes_more fo g).on t _ next, live_gone f fun n h => lv n h, fix_one ..⟩
  · refine ⟨t, goes_more fo g, fun n h => l (lv n h ▸ h), ?_⟩
    by_cases one : ∃ l, w.does v = .these l
    · obtain ⟨_, d⟩ := one; exact (step_these d).symm
    · exact (then_idle (fun l d => one ⟨l, d⟩) fun d m => l (.on v (.inr rfl) (fun d => na (goes_done g v d)) d m)).symm
theorem Rest.step (h : Rest w A first r) {v : S} (_ : ∀ l, w.does v ≠ .these l) (aft : ∀ n, A n → w.after v n) : Rest w (Both A (· = v)) first (r.step w v) := h.then_ aft
theorem Rest.row {vs : List S} : ∀ {A r}, Rest w A first r → Row w A vs → Rest w (Both A (· ∈ vs)) first (vs.foldl (Roll.step w) r) := by
  induction vs with
  | nil => intro A r h _; rwa [show Both A (· ∈ ([] : List S)) = A from funext fun n => propext ⟨fun h => h.elim id (by simp), .inl⟩]
  | cons v vs ih =>
    intro A r h row
    have p := List.pairwise_cons.mp row.row
    have := ih (h.then_ (row.all v (.head _))) ⟨fun u m n a => a.elim (row.all u (.tail _ m) n) fun e => e ▸ p.1 u m, p.2⟩
    rwa [show Both (Both A (· = v)) (· ∈ vs) = Both A (· ∈ v :: vs) from funext fun n => propext (by simp only [Both, List.mem_cons, or_assoc])] at this
/-- Nobody waits, if nobody waited, and what this says comes about at once or is about somebody else. -/
theorem Rest.calm (h : Rest w A first r) (q : Quiet w r) : Calm w A first := fun _ c => h.comes.mp c ▸ q

/-! ## Two who put each other out -/

/-- Their words are the only ones, apart from each other, that can come in one order or the other. -/
theorem two_orders {x y : S} (nn : x ≠ y) (nxy : ¬ w.knows x y) (nyx : ¬ w.knows y x) {G : S → Prop} (all : ∀ n, G n ↔ n = x ∨ n = y) (o : List S) : Reads w G o ↔ o = [x, y] ∨ o = [y, x] := by
  constructor
  · intro r
    have mx := (r.all x).mpr ((all x).mpr (.inl rfl)); have my := (r.all y).mpr ((all y).mpr (.inr rfl))
    match o, r with
    | [], _ => cases mx
    | [a], _ => exact absurd ((List.mem_singleton.mp mx).trans (List.mem_singleton.mp my).symm) nn
    | [a, b], r =>
      have nd := List.nodup_cons.mp r.once
      have ab : a ≠ b := fun e => nd.1 (e ▸ .head _)
      have fa := (all a).mp ((r.all a).mp (.head _)); have fb := (all b).mp ((r.all b).mp (.tail _ (.head _)))
      rcases fa with rfl | rfl <;> rcases fb with rfl | rfl
      · exact absurd rfl ab
      · exact .inl rfl
      · exact .inr rfl
      · exact absurd rfl ab
    | a :: b :: c :: o, r =>
      have sub := length_le r.once (m := [x, y]) fun n m => by simpa using (all n).mp ((r.all n).mp m)
      simp only [List.length_cons, List.length_nil] at sub; omega
  · rintro (rfl | rfl)
    · exact ⟨by simpa using nn, fun n => by simp [all], by simp [Signed.after, nxy]⟩
    · exact ⟨by simpa using fun e : y = x => nn e.symm, fun n => by simp [all, or_comm], by simp [Signed.after, nyx]⟩
/-- **Two words were said apart, each by somebody who may say it and who does not own the document, and it makes a difference which of them came first.** Nothing was open before. Then both can come out: how things stand if the one was first, and if the other
    was. Only the maker of each went on from it, and one alone is not believed about that. -/
theorem Rest.two_ways (h : Rest w A first r) {x y : S} (ax : ∀ n, A n → w.after x n) (ay : ∀ n, A n → w.after y n) (nxy : ¬ w.knows x y) (nyx : ¬ w.knows y x) (cx : w.does x ≠ .nothing) (cy : w.does y ≠ .nothing) (mx : r.may x) (my : r.may y)
    (nox : ¬ r.owner (w.by_ x)) (noy : ¬ r.owner (w.by_ y)) (differ : ∀ G : S → Prop, ∃ v, ¬ (([x, y].foldl (Roll.then_ w G r.has) r).has v ↔ ([y, x].foldl (Roll.then_ w G r.has) r).has v)) :
    ∃ G : S → Prop, Comes w (Both A fun n => n = x ∨ n = y) (start w first) ([x, y].foldl (Roll.then_ w G r.has) r) ∧ Comes w (Both A fun n => n = x ∨ n = y) (start w first) ([y, x].foldl (Roll.then_ w G r.has) r) := by
  obtain ⟨t, g, none, rfl⟩ := h
  let F := fun n => n = x ∨ n = y
  have fo : Follows w A F := fun n m a f => f.elim (fun e => e ▸ ax n a) fun e => e ▸ ay n a
  have na : ∀ n, F n → ¬ A n := fun n f a => (fo n n a f).2 (w.self n)
  have nn : x ≠ y := fun e => nxy (e ▸ w.self y)
  have live : ∀ n, Live w (Both A F) t n ↔ F n := fun n => ⟨fun l => l.here.resolve_left fun a => none n (live_back fo.no l a), fun f =>
    .on n (.inr f) (fun d => na n f (goes_done g n d)) (f.elim (fun e => e ▸ cx) fun e => e ▸ cy) (f.elim (fun e => e ▸ mx) fun e => e ▸ my)⟩
  -- only the maker of each went on from it, and one is not enough
  have open_ : ∀ {c c' : S}, F c → F c' → ¬ w.knows c c' → ¬ w.knows c' c → ¬ t.roll.owner (w.by_ c) → ¬ Before w (Both A F) (Live w (Both A F) t) t.roll c c' := by
    rintro c c' fc fc' n1 n2 no (b | b | ⟨_, _, s⟩)
    · exact n2 b.1
    · exact n2 (b.1.two fo.no (fun _ l => l.here) (fun n f => by rcases f with rfl | rfl <;> rcases fc with rfl | rfl <;> rcases fc' with rfl | rfl <;> first | exact .inl rfl | exact .inr rfl | exact absurd (w.self _) n1) fc rfl rfl)
    · have went : ∀ p, Went w (Both A F) p c c' → p = w.by_ c := by
        rintro p ⟨m, a | fm, b, k, nk⟩
        · exact absurd k (fo m c a fc).2
        · have : m = c := by
            rcases fm with rfl | rfl <;> rcases fc with rfl | rfl
            · rfl
            · exact absurd k nxy
            · exact absurd k nyx
            · rfl
          exact b ▸ this ▸ rfl
      rcases s with ⟨⟨o, ho⟩, s⟩ | ⟨_, ⟨_, yes, _, _, nd, m, _, two⟩, _⟩
      · exact no (went o (s o ho).1 ▸ ho)
      · match yes, nd, m, two with
        | a :: b :: _, nd, m, _ => exact (List.nodup_cons.mp nd).1 (by rw [went a (m a (.head _)).2, ← went b (m b (.tail _ (.head _))).2]; exact .head _)
  have ends : ∀ {K : S → Prop}, (∀ n, K n ↔ F n) → Ends w t.roll K ([x, y].foldl (Roll.then_ w K t.roll.has) t.roll) ∧ Ends w t.roll K ([y, x].foldl (Roll.then_ w K t.roll.has) t.roll) := fun k =>
    ⟨⟨_, (two_orders nn nxy nyx k _).mpr (.inl rfl), rfl⟩, ⟨_, (two_orders nn nxy nyx k _).mpr (.inr rfl), rfl⟩⟩
  have stop : ∀ K, ¬ Next w (Both A F) t K := by
    intro K k
    obtain ⟨n, kn⟩ := k.some
    have kx : K x := Classical.byContradiction fun no => by
      have ky : K y := ((live n).mp (k.live n kn)).elim (fun e => absurd (e ▸ kn) no) fun e => e ▸ kn
      exact open_ (.inr rfl) (.inl rfl) nyx nxy noy (k.before y x ky ((live x).mpr (.inl rfl)) no)
    have ky : K y := Classical.byContradiction fun no => open_ (.inl rfl) (.inr rfl) nxy nyx nox (k.before x y kx ((live y).mpr (.inr rfl)) no)
    have ⟨xe, xe'⟩ := ends (K := K) fun n => ⟨fun h => (live n).mp (k.live n h), fun f => f.elim (fun e => e ▸ kx) fun e => e ▸ ky⟩
    obtain ⟨v, d⟩ := differ K
    exact d (k.same _ _ xe xe' v).1
  have ⟨xe, xe'⟩ := ends live
  exact ⟨_, ⟨t, goes_more fo g, stop, xe⟩, ⟨t, goes_more fo g, stop, xe'⟩⟩
/-- Whoever says that somebody is out changes nothing else about who manages. And it does not matter with what it is read. -/
theorem then_out {G : S → Prop} {asked : Who → Prop} {r : Roll S} {n : S} {q : Who} (d : w.does n = .out q) : (∀ p, (r.then_ w G asked n).has p ↔ r.has p ∧ (p = q → ¬ Works w G asked r n)) ∧
    (∀ m, (r.then_ w G asked n).may m ↔ r.may m ∧ (w.by_ m = q → ¬ Works w G asked r n)) ∧ ∀ G', (Works w G' asked r n ↔ Works w G asked r n) ∧ r.then_ w G' asked n = r.then_ w G asked n := by
  have sw : ∀ G', Works w G' asked r n ↔ Works w G asked r n := fun G' => by unfold Works; rw [d]
  by_cases wo : Works w G asked r n
  · rw [then_works wo]
    refine ⟨fun p => ?_, fun m => ?_, fun G' => ⟨sw G', ?_⟩⟩
    · unfold Roll.with_; rw [d]; exact ⟨fun h => ⟨h.2, fun e => absurd e h.1⟩, fun h => ⟨fun e => h.2 e wo, h.1⟩⟩
    · unfold Roll.with_; rw [d]; exact ⟨fun h => ⟨h.2, fun e => absurd e h.1⟩, fun h => ⟨fun e => h.2 e wo, h.1⟩⟩
    · rw [then_works ((sw G').mpr wo)]; unfold Roll.with_; rw [d]
  · rw [then_not wo]
    exact ⟨fun p => ⟨fun h => ⟨h, fun _ => wo⟩, And.left⟩, fun m => ⟨fun h => ⟨h, fun _ => wo⟩, And.left⟩, fun G' => ⟨sw G', then_not fun x => wo ((sw G').mp x)⟩⟩
/-- **One says that somebody is out, and another that somebody else is, and neither had heard of the other.** Nothing was open before, and neither owns the document. If somebody is there when the one came first and not when the other did, then both can come out,
    however many it takes. -/
theorem Rest.turned (h : Rest w A first r) {x y : S} {q u : Who} (ax : ∀ n, A n → w.after x n) (ay : ∀ n, A n → w.after y n) (nxy : ¬ w.knows x y) (nyx : ¬ w.knows y x) (dx : w.does x = .out q) (dy : w.does y = .out u) (ne : q ≠ u)
    (nox : ¬ r.owner (w.by_ x)) (noy : ¬ r.owner (w.by_ y)) {v : Who} (diff : ¬ (((r.step w x).step w y).has v ↔ ((r.step w y).step w x).has v)) :
    (∃ e, Comes w (Both A fun n => n = x ∨ n = y) (start w first) e ∧ (e.has v ↔ ((r.step w x).step w y).has v)) ∧ ∃ e, Comes w (Both A fun n => n = x ∨ n = y) (start w first) e ∧ (e.has v ↔ ((r.step w y).step w x).has v) := by
  -- Read together it is as one after the other.
  have read : ∀ {G : S → Prop} {x y : S} {q u : Who}, w.does x = .out q → w.does y = .out u → q ≠ u → ∀ p, ([x, y].foldl (Roll.then_ w G r.has) r).has p ↔ ((r.step w x).step w y).has p := fun {G x y q u} dx dy ne p => by
    rw [List.foldl_cons, List.foldl_cons, List.foldl_nil, show r.then_ w G r.has x = r.step w x from ((then_out (G := (· = x)) dx).2.2 G).2]
    have same : Works w G r.has (r.step w x) y ↔ Works w (· = y) (r.step w x).has (r.step w x) y := by
      have hu : r.has u → (r.step w x).has u := fun k => ((then_out dx).1 u).mpr ⟨k, fun e => absurd e.symm ne⟩
      unfold Works May; rw [dy]
      exact and_congr_left fun _ => and_congr_right fun _ => and_congr_left fun _ => ⟨fun k => k.elim .inl fun k => .inl (hu k), fun k => .inl (k.elim id id)⟩
    show _ ↔ ((r.step w x).then_ w (· = y) (r.step w x).has y).has p
    rw [(then_out dy).1 p, (then_out dy).1 p, same]
  -- Whoever has no voice says nothing.
  have dumb : ∀ {r : Roll S} {n : S} {q : Who}, w.does n = .out q → ¬ r.may n → r.step w n = r := fun {r n q} d no => by
    unfold Roll.step; rw [then_not (by unfold Works May; rw [d]; exact fun x => no x.1.1), says_not no]
  have mx : r.may x := Classical.byContradiction fun no => diff (by rw [dumb dx no, dumb (r := r.step w y) dx fun k => no (((then_out dy).2.1 x).mp k).1])
  have my : r.may y := Classical.byContradiction fun no => diff (by rw [dumb dy no, dumb (r := r.step w x) dy fun k => no (((then_out dx).2.1 y).mp k).1])
  have ⟨G, c1, c2⟩ := h.two_ways ax ay nxy nyx (by rw [dx]; nofun) (by rw [dy]; nofun) mx my nox noy fun G => ⟨v, fun k => diff ((read dx dy ne v).symm.trans (k.trans (read dy dx ne.symm v)))⟩
  exact ⟨⟨_, c1, read dx dy ne v⟩, ⟨_, c2, read dy dx ne.symm v⟩⟩
/-- **Two managers put each other out, and neither had heard of the other's word.** Nothing was open before, and each of the two words alone would have done it (so neither of them owns the document). Then exactly two things can come out,
    whatever the application chose: one of the two is there, or the other. -/
theorem Rest.crossed (h : Rest w A first r) {x y : S} (ax : ∀ n, A n → w.after x n) (ay : ∀ n, A n → w.after y n) (nxy : ¬ w.knows x y) (nyx : ¬ w.knows y x) (dx : w.does x = .out (w.by_ y)) (dy : w.does y = .out (w.by_ x))
    (wx : Works w (· = x) r.has r x) (wy : Works w (· = y) r.has r y) (ne : w.by_ x ≠ w.by_ y) :
    (∃ e, Comes w (Both A fun n => n = x ∨ n = y) (start w first) e ∧ e.has = fun p => p ≠ w.by_ y ∧ r.has p) ∧ ∃ e, Comes w (Both A fun n => n = x ∨ n = y) (start w first) e ∧ e.has = fun p => p ≠ w.by_ x ∧ r.has p := by
  have mx : r.may x := by unfold Works May at wx; rw [dx] at wx; exact wx.1.1
  have my : r.may y := by unfold Works May at wy; rw [dy] at wy; exact wy.1.1
  have nox : ¬ r.owner (w.by_ x) := fun o => by unfold Works May at wy; rw [dy] at wy; exact ne (wy.1.2.2.2 o).symm
  have noy : ¬ r.owner (w.by_ y) := fun o => by unfold Works May at wx; rw [dx] at wx; exact ne (wx.1.2.2.2 o)
  -- one after the other: the second one has no voice any more
  have read : ∀ {G : S → Prop} {x y : S}, w.does x = .out (w.by_ y) → w.does y = .out (w.by_ x) → Works w (· = x) r.has r x → ([x, y].foldl (Roll.then_ w G r.has) r).has = fun p => p ≠ w.by_ y ∧ r.has p := by
    intro G x y dx dy wx
    have wx : Works w G r.has r x := ((then_out dx).2.2 (· = x)).1.mp wx
    funext p; refine propext ?_
    rw [List.foldl_cons, List.foldl_cons, List.foldl_nil, (then_out dy).1 p, (then_out dx).1 p]
    exact ⟨fun k => ⟨fun e => k.1.2 e wx, k.1.1⟩, fun k => ⟨⟨k.2, fun e => absurd e k.1⟩, fun _ y => by unfold Works May at y; rw [dy] at y; exact (((then_out dx).2.1 _).mp y.1.1).2 rfl wx⟩⟩
  have there := h.tidy y my
  have ⟨G, c1, c2⟩ := h.two_ways ax ay nxy nyx (by rw [dx]; nofun) (by rw [dy]; nofun) mx my nox noy fun G => ⟨w.by_ y, fun k => by rw [read dx dy wx, read dy dx wy] at k; exact (k.mpr ⟨fun e => ne e.symm, there⟩).1 rfl⟩
  exact ⟨⟨_, c1, read dx dy wx⟩, ⟨_, c2, read dy dx wy⟩⟩

/-! ## Two who let somebody in -/

/-- Neither ends that somebody manages, or hands over. -/
def Harmless (w : Signed S) (n : S) : Prop := (∀ p, w.does n ≠ .out p) ∧ ∀ p, w.does n ≠ .hand p
section
variable {x y : S} (one : w.takes ≤ 1) (hx : Harmless w x) (hy : Harmless w y) (nxy : ¬ w.knows x y) (nyx : ¬ w.knows y x) {r0 : Roll S}
/-- What the two say changes nothing about what either of them may say. -/
def Beside2 (x y : S) (r0 r : Roll S) : Prop := r.owner = r0.owner ∧ ∀ n, n = x ∨ n = y → (r.may n ↔ r0.may n) ∧ ∀ p, r.clear p n
/-- A list that these two have not both signed changes nothing. -/
theorem no_two {asked : Who → Prop} {r : Roll S} {G : S → Prop} {n : S} {l : List Who} (d : w.does n = .these l) (k : ∀ m, G m → w.knows n m → m = n) : ¬ Works w G asked r n := by
  unfold Works; rw [d]; rintro ⟨_, ⟨_, yes, _, _, nd, m, _, two⟩, _⟩
  match yes, nd, m, two with
  | a :: b :: _, nd, m, _ =>
    obtain ⟨u, gu, rfl, _, ku⟩ := (m a (.head _)).2; obtain ⟨v, gv, rfl, _, kv⟩ := (m b (.tail _ (.head _))).2
    exact (List.nodup_cons.mp nd).1 (by rw [k u gu ku, k v gv kv]; exact .head _)
include one hx hy nxy nyx
theorem read_two {asked : Who → Prop} {G : S → Prop} (sub : ∀ n, G n → n = x ∨ n = y) : ∀ (o : List S) (r : Roll S), (∀ n ∈ o, G n) → Beside2 x y r0 r →
    Beside2 x y r0 (o.foldl (Roll.then_ w G asked) r) ∧ ∀ p, (o.foldl (Roll.then_ w G asked) r).has p ↔ r.has p ∨ ∃ n ∈ o, r0.may n ∧ w.does n = .in_ p
  | [], r, _, b => ⟨b, fun p => ⟨.inl, fun h => h.elim id fun ⟨_, m, _⟩ => nomatch m⟩⟩
  | n :: o, r, m, b => by
    have nn := sub n (m n (.head _))
    have hn : Harmless w n := nn.elim (fun e => e ▸ hx) fun e => e ▸ hy
    have kn : ∀ m, (m = x ∨ m = y) → w.knows m n → m = n := fun m mm k => by
      rcases mm with rfl | rfl <;> rcases nn with rfl | rfl <;> first | rfl | exact absurd k nxy | exact absurd k nyx
    have kn' : ∀ m, G m → w.knows n m → m = n := fun m g k => by
      rcases sub m g with rfl | rfl <;> rcases nn with rfl | rfl <;> first | rfl | exact absurd k nxy | exact absurd k nyx
    have ⟨ow, ma⟩ := b
    have step : Beside2 x y r0 (r.then_ w G asked n) ∧ ∀ p, (r.then_ w G asked n).has p ↔ r.has p ∨ r0.may n ∧ w.does n = .in_ p := by
      by_cases wo : Works w G asked r n
      · rw [then_works wo]
        unfold Works at wo; unfold Roll.with_
        cases d : w.does n with
        | in_ q =>
          rw [d] at wo
          have mn : r.may n := wo.1.1
          refine ⟨⟨ow, fun m mm => ⟨⟨fun z => z.elim (fun z => ?_) (ma m mm).1.mp, fun z => .inr ((ma m mm).1.mpr z)⟩, (ma m mm).2⟩⟩, fun p => ⟨fun z => z.elim (fun e => .inr ⟨(ma n nn).1.mp mn, by rw [e]⟩) .inl, fun z => z.elim .inr fun z => .inl (by cases z.2; rfl)⟩⟩
          rw [kn m mm z.2]; exact (ma n nn).1.mp mn
        | out q => exact absurd d (hn.1 q)
        | these l => exact absurd (by unfold Works; exact wo) (no_two (r := r) (asked := asked) (G := G) d kn')
        | hand q => exact absurd d (hn.2 q)
        | nothing => rw [d] at wo; exact wo.elim
      · rw [then_not wo]
        refine ⟨⟨ow, ma⟩, fun p => ⟨.inl, fun z => z.elim id fun ⟨mn, d⟩ => absurd ?_ wo⟩⟩
        unfold Works May; rw [d]; exact ⟨⟨(ma n nn).1.mpr mn, (ma n nn).2 p⟩, enough_one one _ _⟩
    have ⟨b', h'⟩ := read_two (asked := asked) sub o (r.then_ w G asked n) (fun n mn => m n (.tail _ mn)) step.1
    refine ⟨b', fun p => (h' p).trans ?_⟩
    rw [step.2 p]; simp only [List.mem_cons, exists_eq_or_imp]; exact or_assoc
/-- **Two people each let somebody in, or say anything else that ends nothing, and neither had heard of the other.** Where one is enough that opens nothing: there is one way in which things stand. -/
theorem Rest.beside (h : Rest w A first r) (ax : ∀ n, A n → w.after x n) (ay : ∀ n, A n → w.after y n) {t : Point S} (g : Goes w (Both A fun n => n = x ∨ n = y) (start w first) t) (stop : ∀ K, ¬ Next w (Both A fun n => n = x ∨ n = y) t K)
    {e e' : Roll S} (x1 : Ends w t.roll (Live w (Both A fun n => n = x ∨ n = y) t) e) (x2 : Ends w t.roll (Live w (Both A fun n => n = x ∨ n = y) t) e') : e.has = e'.has ∧ e.owner = e'.owner := by
  obtain ⟨t0, g0, none, rfl⟩ := h
  let F := fun n => n = x ∨ n = y
  have fo : Follows w A F := fun n m a f => f.elim (fun e => e ▸ ax n a) fun e => e ▸ ay n a
  have full : ∀ n, F n → Full w t0.roll n := fun n f => goes_full (fun m a => (fo m n a f).1) (start_full first n) g0
  -- only the two can still matter
  have sub : ∀ {u : Point S}, Goes w (Both A F) t0 u → (∀ n, Live w (Both A F) u n → F n) ∧ Beside2 x y t0.roll u.roll := fun {u} g => by
    induction g with
    | here => exact ⟨fun n l => l.here.resolve_left fun a => none n (live_back fo.no l a), rfl, fun n f => ⟨.rfl, (full n f).2⟩⟩
    | on u K _ k ih =>
      have each : ∀ e, Ends w u.roll K e → Beside2 x y t0.roll e := fun e ⟨o, ho, z⟩ => z ▸ (read_two one hx hy nxy nyx (fun n kn => ih.1 n (k.live n kn)) o u.roll (fun n m => (ho.all n).mp m) ih.2).1
      obtain ⟨e, z⟩ := k.can
      refine ⟨fun n l => ih.1 n (live_less k.live k.can l), ?_, fun n f => ⟨⟨fun m => m.elim (fun a => ((each e z).2 n f).1.mp (a e z)) fun ⟨_, e, z, m⟩ => ((each e z).2 n f).1.mp m, fun m => .inl fun e z => ((each e z).2 n f).1.mpr m⟩, fun p e z => ((each e z).2 n f).2 p⟩⟩
      funext p; exact propext ((k.toFirst.owner z p).trans (by rw [(each e z).1]))
  have ⟨sb, bs⟩ := sub ((goes_more fo g0).either g |>.elim id fun i => by rw [i.stops stop]; exact .here)
  obtain ⟨o, ho, rfl⟩ := x1; obtain ⟨o', ho', rfl⟩ := x2
  have r1 := read_two one hx hy nxy nyx (asked := t.roll.has) sb o t.roll (fun n m => (ho.all n).mp m) bs
  have r2 := read_two one hx hy nxy nyx (asked := t.roll.has) sb o' t.roll (fun n m => (ho'.all n).mp m) bs
  exact ⟨funext fun p => propext ((r1.2 p).trans ((or_congr .rfl (exists_congr fun n => and_congr_left fun _ => (ho.all n).trans (ho'.all n).symm)).trans (r2.2 p).symm)), r1.1.1.trans r2.1.1.symm⟩
end
end Ecrdt.Equal
