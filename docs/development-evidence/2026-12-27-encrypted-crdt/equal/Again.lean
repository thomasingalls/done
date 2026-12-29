import Talk
/-! Two readings side by side: the same people and the same later changes, after two different pasts. And one reading with more in it that can never matter. -/
namespace Ecrdt.Equal
variable {S : Type} {w : Signed S} {A F J : S → Prop}

/-- As far as anything in `F` can tell, the two are the same. -/
structure Like (F : S → Prop) (r r' : Roll S) : Prop where
  has : r.has = r'.has
  may : ∀ f, F f → (r.may f ↔ r'.may f)
  clear : ∀ f, F f → ∀ p, (r.clear p f ↔ r'.clear p f)
  kept : ∀ f, F f → (r.kept f ↔ r'.kept f)
theorem with_like {r r' : Roll S} (h : Like F r r') (n : S) : Like F (r.with_ w n) (r'.with_ w n) := by
  unfold Roll.with_; split
  · exact ⟨by simp only [h.has], fun f ff => by simp only [h.may f ff], fun f ff p => h.clear f ff p, fun f ff => by simp only [h.kept f ff]⟩
  · exact ⟨by simp only [h.has], fun f ff => by simp only [h.may f ff], fun f ff p => by simp only [h.clear f ff p], fun f ff => by simp only [h.kept f ff]⟩
  · exact ⟨rfl, fun f ff => by simp only [h.may f ff], fun f ff p => by simp only [h.clear f ff p], fun f ff => by simp only [h.kept f ff]⟩
  · exact h
theorem works_like {G : S → Prop} {asked : Who → Prop} {r r' : Roll S} (h : Like F r r') {n : S} (f : F n) : Works w G asked r n ↔ Works w G asked r' n := by
  unfold Works; split
  · rw [h.may n f, h.clear n f]
  · rw [h.may n f, h.has]
  · exact .rfl
  · exact .rfl
theorem read_like {G : S → Prop} {asked : Who → Prop} {o : List S} (sub : ∀ n ∈ o, F n) : ∀ {r r' : Roll S}, Like F r r' →
    Like F (o.foldl (Roll.then_ w G asked) r) (o.foldl (Roll.then_ w G asked) r') := by
  induction o with
  | nil => exact fun h => h
  | cons a o ih =>
    intro r r' h; rw [List.foldl_cons, List.foldl_cons]; refine ih (fun n m => sub n (.tail _ m)) ?_
    have e := works_like (w := w) (G := G) (asked := asked) h (sub a (.head _))
    unfold Roll.then_
    by_cases x : Works w G asked r a
    · rw [ite_eq_left x, ite_eq_left (e.mp x)]; exact with_like h a
    · rw [ite_eq_right x, ite_eq_right fun y => x (e.mpr y)]; exact h
theorem ends_like {K : S → Prop} (sub : ∀ n, K n → F n) {r r' : Roll S} (h : Like F r r') {e : Roll S} (x : Ends w r K e) : ∃ e', Ends w r' K e' ∧ Like F e e' := by
  obtain ⟨o, ho, rfl⟩ := x
  exact ⟨_, ⟨o, ho, rfl⟩, h.has ▸ read_like (fun n m => sub n ((ho.all n).mp m)) h⟩
theorem Like.symm {r r' : Roll S} (h : Like F r r') : Like F r' r := ⟨h.has.symm, fun f ff => (h.may f ff).symm, fun f ff p => (h.clear f ff p).symm, fun f ff => (h.kept f ff).symm⟩
theorem fix_like {K : S → Prop} (sub : ∀ n, K n → F n) {r r' : Roll S} (h : Like F r r') : Like F (r.fix w K) (r'.fix w K) := by
  have one : ∀ {r r' : Roll S}, Like F r r' → (∀ p, (r.fix w K).has p → (r'.fix w K).has p) ∧ (∀ f, F f → ((r.fix w K).may f → (r'.fix w K).may f) ∧
      (∀ p, (r.fix w K).clear p f → (r'.fix w K).clear p f) ∧ ((r.fix w K).kept f → (r'.fix w K).kept f)) := by
    intro r r' h
    refine ⟨fun p ⟨e, x, hp⟩ => ?_, fun f ff => ⟨?_, fun p a e x => ?_, ?_⟩⟩
    · obtain ⟨e', x', l⟩ := ends_like sub h x; exact ⟨e', x', l.has ▸ hp⟩
    · rintro (a | ⟨b, e, x, a⟩)
      · exact .inl fun e x => by obtain ⟨e', x', l⟩ := ends_like sub h.symm x; exact (l.may f ff).mpr (a e' x')
      · obtain ⟨e', x', l⟩ := ends_like sub h x; exact .inr ⟨(h.may f ff).mp b, e', x', (l.may f ff).mp a⟩
    · obtain ⟨e', x', l⟩ := ends_like sub h.symm x; exact (l.clear f ff p).mpr (a e' x')
    · rintro (a | ⟨b, e, x, a⟩)
      · exact .inl fun e x => by obtain ⟨e', x', l⟩ := ends_like sub h.symm x; exact (l.kept f ff).mpr (a e' x')
      · obtain ⟨e', x', l⟩ := ends_like sub h x; exact .inr ⟨(h.kept f ff).mp b, e', x', (l.kept f ff).mp a⟩
  have a := one h; have b := one h.symm
  exact ⟨funext fun p => propext ⟨a.1 p, b.1 p⟩, fun f ff => ⟨(a.2 f ff).1, (b.2 f ff).1⟩, fun f ff p => ⟨(a.2 f ff).2.1 p, (b.2 f ff).2.1 p⟩, fun f ff => ⟨(a.2 f ff).2.2, (b.2 f ff).2.2⟩⟩

/-- `t` is a point in a history with a past `A`, all of which is over, and `u` the same point in a history that begins with `F`. -/
structure Twin (w : Signed S) (A F : S → Prop) (t u : Point S) : Prop where
  roll : Like F t.roll u.roll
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
theorem twin_before (fo : Follows w A F) (asked : Who → Prop) {c y : S} (fc : F c) (fy : F y) : Before w (Both A F) asked c y ↔ Before w F asked c y := by
  have e : ∀ {c y : S}, F c → ∀ p, Went w (Both A F) p c y ↔ Went w F p c y := fun {c y} fc p =>
    ⟨fun ⟨m, h, b, k, n⟩ => ⟨m, h.resolve_left fun a => (fo m c a fc).2 k, b, k, n⟩, fun ⟨m, h, x⟩ => ⟨m, .inr h, x⟩⟩
  unfold Before; rw [most_congr (fun _ => .rfl) fun p _ => e fc p, most_congr (fun _ => .rfl) fun p _ => e fy p]
theorem twin_first (fo : Follows w A F) {t u : Point S} (h : Twin w A F t u) (K : S → Prop) : First w (Both A F) t K ↔ First w F u K := by
  have lv := twin_live fo h
  constructor
  · intro k
    have sub : ∀ n, K n → F n := fun n kn => ((lv n).mp (k.live n kn)).here
    exact ⟨k.some, fun n kn => (lv n).mp (k.live n kn), fun c y kc ly ny => by
        have := k.before c y kc ((lv y).mpr ly) ny; rw [twin_before fo _ (sub c kc) ly.here] at this; exact h.roll.has ▸ this,
      let ⟨e, x⟩ := k.can; let ⟨e', x', _⟩ := ends_like sub h.roll x; ⟨e', x'⟩,
      fun e e' x x' p => by
        obtain ⟨d, y, l⟩ := ends_like sub h.roll.symm x; obtain ⟨d', y', l'⟩ := ends_like sub h.roll.symm x'
        rw [l.has, l'.has]; exact k.same d d' y y' p⟩
  · intro k
    have sub : ∀ n, K n → F n := fun n kn => (k.live n kn).here
    exact ⟨k.some, fun n kn => (lv n).mpr (k.live n kn), fun c y kc ly ny => by
        have := k.before c y kc ((lv y).mp ly) ny; rw [twin_before fo _ (sub c kc) ((lv y).mp ly).here]; exact h.roll.has ▸ this,
      let ⟨e, x⟩ := k.can; let ⟨e', x', _⟩ := ends_like sub h.roll.symm x; ⟨e', x'⟩,
      fun e e' x x' p => by
        obtain ⟨d, y, l⟩ := ends_like sub h.roll x; obtain ⟨d', y', l'⟩ := ends_like sub h.roll x'
        rw [l.has, l'.has]; exact k.same d d' y y' p⟩
theorem twin_next (fo : Follows w A F) {t u : Point S} (h : Twin w A F t u) (K : S → Prop) : Next w (Both A F) t K ↔ Next w F u K :=
  ⟨fun k => ⟨(twin_first fo h K).mp k.toFirst, fun K' k' => k.least K' ((twin_first fo h K').mpr k')⟩, fun k => ⟨(twin_first fo h K).mpr k.toFirst, fun K' k' => k.least K' ((twin_first fo h K').mp k')⟩⟩
theorem twin_with (fo : Follows w A F) {t u : Point S} (h : Twin w A F t u) {K : S → Prop} (k : Next w F u K) : Twin w A F (t.with_ w K) (u.with_ w K) := by
  have sub : ∀ n, K n → F n := fun n kn => (k.live n kn).here
  refine ⟨fix_like sub h.roll, fun f ff => or_congr (h.done f ff) .rfl, fun n a new change => ?_⟩
  have no : ∀ e, Ends w t.roll K e → ¬ e.may n := fun e x m => (ends_may x m).elim (h.over n a (fun d => new (.inl d)) change) fun ⟨g, kg, _, hd⟩ => (fo n g a (sub g kg)).2 hd
  obtain ⟨e, x⟩ := ((twin_next fo h K).mpr k).can
  exact fun m => m.elim (fun all => no e x (all e x)) fun ⟨_, e, x, m⟩ => no e x m
/-- So it is wherever nothing of the past can matter any more, and whoever signs what comes later had heard all of the past. -/
theorem twin_here {t : Point S} (fo : Follows w A F) (own : ∀ f, F f → Full w t.roll f ∧ Own w t.roll f) (done : ∀ n, t.done n → A n) (none : ∀ n, ¬ Live w A t n) : Twin w A F t (start w t.roll.has) :=
  ⟨⟨rfl, fun f ff => (own f ff).1.1, fun f ff p => ⟨fun _ => trivial, fun _ => (own f ff).1.2 p⟩, fun f ff => (own f ff).2⟩,
    fun f ff => ⟨fun d => absurd (done f d) fun a => (fo f f a ff).2 (w.self f), fun h => h.elim⟩, fun n a new change may => none n (.on n a new change may)⟩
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
/-- **Whatever comes after a past in which nothing is open goes as if the document had begun with those people.** -/
theorem twin_lists (few : Few F) (fo : Follows w A F) {t u : Point S} (h : Twin w A F t u) (X : Who → Prop) :
    (∃ e, Comes w (Both A F) t e ∧ ∀ p, e.has p ↔ X p) ↔ ∃ e, Comes w F u e ∧ ∀ p, e.has p ↔ X p := by
  obtain ⟨t', u', g', stop', g, stop, tw, eq⟩ := twin_last few fo h
  have side : ∀ {r r' : Roll S}, Like F r r' → (∃ e, Ends w r (Live w F u') e ∧ ∀ p, e.has p ↔ X p) → ∃ e, Ends w r' (Live w F u') e ∧ ∀ p, e.has p ↔ X p :=
    fun l ⟨e, x, hx⟩ => let ⟨e', x', l'⟩ := ends_like (fun n lv => lv.here) l x; ⟨e', x', l'.has ▸ hx⟩
  constructor
  · rintro ⟨e, c, hx⟩
    have x := (comes_stop stop' e).mp ((comes_from g' e).mp c); rw [eq] at x
    obtain ⟨e', x', hx'⟩ := side tw.roll ⟨e, x, hx⟩
    exact ⟨e', (comes_from g e').mpr ((comes_stop stop e').mpr x'), hx'⟩
  · rintro ⟨e, c, hx⟩
    have x := (comes_stop stop e).mp ((comes_from g e).mp c)
    obtain ⟨e', x', hx'⟩ := side tw.roll.symm ⟨e, x, hx⟩
    exact ⟨e', (comes_from g' e').mpr ((comes_stop stop' e').mpr (eq ▸ x')), hx'⟩
/-- And so does every act that comes after it. -/
theorem twin_stays (few : Few F) (fo : Follows w A F) {t u : Point S} (h : Twin w A F t u) {m : S} (fm : F m) : StaysFrom w (Both A F) t m ↔ StaysFrom w F u m := by
  obtain ⟨t', u', g', stop', g, stop, tw, eq⟩ := twin_last few fo h
  have here : ∀ {B : S → Prop} {t : Point S}, (∀ K, ¬ Next w B t K) → (StaysFrom w B t m ↔ (∃ e, Ends w t.roll (Live w B t) e ∧ e.kept m) ∧ ((∀ e, Ends w t.roll (Live w B t) e → e.kept m) ∨ t.roll.kept m)) :=
    fun stop => ⟨fun ⟨_, g, _, x⟩ => by have := g.stops stop; subst this; exact x, fun x => ⟨_, .here, stop, x⟩⟩
  rw [stays_from g', stays_from g, here stop', here stop, eq]
  have side : ∀ {r r' : Roll S}, Like F r r' → ((∃ e, Ends w r (Live w F u') e ∧ e.kept m) ∧ ((∀ e, Ends w r (Live w F u') e → e.kept m) ∨ r.kept m)) →
      (∃ e, Ends w r' (Live w F u') e ∧ e.kept m) ∧ ((∀ e, Ends w r' (Live w F u') e → e.kept m) ∨ r'.kept m) := by
    rintro r r' l ⟨⟨e, x, k⟩, y⟩
    refine ⟨?_, y.imp (fun all e x => ?_) (l.kept m fm).mp⟩
    · obtain ⟨e', x', l'⟩ := ends_like (fun n lv => lv.here) l x; exact ⟨e', x', (l'.kept m fm).mp k⟩
    · obtain ⟨e', x', l'⟩ := ends_like (fun n lv => lv.here) l.symm x; exact (l'.kept m fm).mpr (all e' x')
  exact ⟨side tw.roll, side tw.roll.symm⟩

/-! ## What strangers sign, and people who are out for good -/

/-- Whoever made something of `J` is not on the list, and nothing that can still matter lets them in. -/
structure Shut (w : Signed S) (A J : S → Prop) (t : Point S) : Prop where
  tidy : Tidy w t.roll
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
  have bef : ∀ c y, Before w (Both A J) t.roll.has c y ↔ Before w A t.roll.has c y := fun c y => by
    unfold Before; rw [most_congr (fun _ => .rfl) fun p hp => went p hp c y, most_congr (fun _ => .rfl) fun p hp => went p hp y c]
  exact ⟨fun k => ⟨k.some, fun n kn => (lv n).mp (k.live n kn), fun c y kc ly ny => (bef c y).mp (k.before c y kc ((lv y).mpr ly) ny), k.can, k.same⟩,
    fun k => ⟨k.some, fun n kn => (lv n).mpr (k.live n kn), fun c y kc ly ny => (bef c y).mpr (k.before c y kc ((lv y).mp ly) ny), k.can, k.same⟩⟩
theorem shut_with {t : Point S} (h : Shut w A J t) {K : S → Prop} (k : First w A t K) : Shut w A J (t.with_ w K) where
  tidy := fix_tidy h.tidy k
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
