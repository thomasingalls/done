import Facts
/-! What happens to a history when more is added to it. -/
namespace Ecrdt.Equal
variable {S : Type} {w : Signed S} {A F : S → Prop}

/-! ## Where rights come from -/

/-- Whoever is on the list at the end was on it before, or was let in by something in between. -/
theorem ends_has {G : S → Prop} {r e : Roll S} (x : Ends w r G e) {p : Who} (h : e.has p) : r.has p ∨ ∃ g, G g ∧ w.lets g p := by
  refine ends_keeps (P := fun r' => ∀ p, r'.has p → r.has p ∨ ∃ g, G g ∧ w.lets g p) (fun n gn r' ih _ p => ?_) (fun _ _ _ h => h) (fun p hp => .inl hp) x p h
  unfold Roll.with_; split
  · rename_i q e; rintro (rfl | hp)
    · exact .inr ⟨n, gn, .inl e⟩
    · exact ih p hp
  · exact fun ⟨_, hp⟩ => ih p hp
  · rename_i l e; exact fun hp => .inr ⟨n, gn, .inr ⟨l, e, hp⟩⟩
  · exact ih p
  · exact ih p
theorem ends_may {G : S → Prop} {r e : Roll S} (x : Ends w r G e) {m : S} (h : e.may m) : r.may m ∨ ∃ g, G g ∧ w.lets g (w.by_ m) ∧ w.knows m g := by
  refine ends_keeps (P := fun r' => ∀ m, r'.may m → r.may m ∨ ∃ g, G g ∧ w.lets g (w.by_ m) ∧ w.knows m g) (fun n gn r' ih _ m => ?_) (fun _ _ _ h => h) (fun p hp => .inl hp) x m h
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
/-- What no longer matters never matters again. -/
theorem live_less {t : Point S} {K : S → Prop} (sub : ∀ n, K n → Live w A t n) (can : ∃ e, Ends w t.roll K e) {n : S} (h : Live w A (t.with_ w K) n) : Live w A t n := by
  induction h with
  | on n here new change may =>
    have new' : ¬ t.done n := fun d => new (.inl d)
    have : ∃ e, Ends w t.roll K e ∧ e.may n := by
      rcases may with a | ⟨_, e, x, a⟩
      · obtain ⟨e, x⟩ := can; exact ⟨e, x, a e x⟩
      · exact ⟨e, x, a⟩
    obtain ⟨e, x, a⟩ := this
    rcases ends_may x a with b | ⟨g, kg, l, k⟩
    · exact .on n here new' change b
    · exact .through n g here new' change (sub g kg) l k
  | through n g here new change _ lets heard ih => exact .through n g here (fun d => new (.inl d)) change ih lets heard

/-! ## What is added by people who had heard all of the past leaves the past as it was -/

theorem live_more {t : Point S} {n : S} (h : Live w A t n) : Live w (Both A F) t n := by
  induction h with
  | on n here new change may => exact .on n (.inl here) new change may
  | through n g here new change _ lets heard ih => exact .through n g (.inl here) new change ih lets heard
theorem live_back (no : ∀ n m, A n → F m → ¬ w.knows n m) {t : Point S} {n : S} (h : Live w (Both A F) t n) (a : A n) : Live w A t n := by
  induction h with
  | on n _ new change may => exact .on n a new change may
  | through n g _ new change more lets heard ih => exact .through n g a new change (ih (more.here.resolve_right fun f => no n g a f heard)) lets heard
theorem Follows.no (fo : Follows w A F) : ∀ n m, A n → F m → ¬ w.knows n m := fun n m a f => (fo n m a f).2
theorem went_same (fo : Follows w A F) {c y : S} (ay : A y) (p : Who) : Went w (Both A F) p c y ↔ Went w A p c y :=
  ⟨fun ⟨m, h, b, k, n⟩ => ⟨m, h.resolve_right fun f => n.1 (fo y m ay f).1, b, k, n⟩, fun ⟨m, h, x⟩ => ⟨m, .inl h, x⟩⟩
theorem past_same (no : ∀ n m, A n → F m → ¬ w.knows n m) {t : Point S} {n m : S} (a : A n) : Past w (Live w (Both A F) t) n m ↔ Past w (Live w A t) n m :=
  ⟨fun p => p.back no (fun _ l => l.here) (fun _ a l => live_back no l a) a, fun p => p.mono fun _ => live_more⟩
theorem before_same (fo : Follows w A F) {t : Point S} {r : Roll S} {c y : S} (ac : A c) (ay : A y) : Before w (Both A F) (Live w (Both A F) t) r c y ↔ Before w A (Live w A t) r c y := by
  unfold Before; rw [says_congr (fun _ => .rfl) (fun _ => .rfl) (fun p _ => went_same fo ay p) fun p _ => went_same fo ac p, past_same fo.no ac, past_same fo.no ay]
theorem first_more (fo : Follows w A F) {t : Point S} {K : S → Prop} (h : First w A t K) : First w (Both A F) t K where
  some := h.some
  live n k := live_more (h.live n k)
  before c y kc ly ny := by
    have ac := (h.live c kc).here
    rcases ly.here with ay | fy
    · exact (before_same fo ac ay).mpr (h.before c y kc (live_back fo.no ly ay) ny)
    · exact .inl (fo c y ac fy)
  can := h.can
  same := h.same
theorem first_back (fo : Follows w A F) {t : Point S} {K : S → Prop} (h : First w (Both A F) t K) (sub : ∀ n, K n → A n) : First w A t K where
  some := h.some
  live n k := live_back fo.no (h.live n k) (sub n k)
  before c y kc ly ny := (before_same fo (sub c kc) ly.here).mp (h.before c y kc (live_more ly) ny)
  can := h.can
  same := h.same
theorem next_more (fo : Follows w A F) {t : Point S} {K : S → Prop} (h : Next w A t K) : Next w (Both A F) t K :=
  ⟨first_more fo h.toFirst, fun K' k => ((first_more fo h.toFirst).nested k).elim id fun s =>
    h.least K' (first_back fo k fun n m => (h.live n (s n m)).here)⟩
theorem goes_more (fo : Follows w A F) {s t : Point S} (h : Goes w A s t) : Goes w (Both A F) s t := by
  induction h with | here => exact .here | on t K _ next ih => exact .on t K ih (next_more fo next)

/-! ## Whoever has heard everything has the rights that the list shows, and no others -/

def Full (w : Signed S) (r : Roll S) (m : S) : Prop := (r.may m ↔ r.has (w.by_ m)) ∧ ∀ p, r.clear p m
theorem with_full {G : S → Prop} {asked : Who → Prop} {r : Roll S} {n m : S} (k : w.knows m n) (h : Full w r m) : Full w ((r.says w n).with_ w G asked n) m := by
  unfold Roll.with_; split
  · exact ⟨by simp only [k, and_true, Roll.says, h.1], h.2⟩
  · exact ⟨by simp only [Roll.says, h.1], fun p => ⟨h.2 p, fun _ => .inl k⟩⟩
  · exact ⟨by simp only [k, or_true, and_true], fun p => ⟨h.2 p, .inr k⟩⟩
  · exact h
  · exact h
theorem ends_full {G : S → Prop} {r e : Roll S} {m : S} (k : ∀ n, G n → w.knows m n) (h : Full w r m) (x : Ends w r G e) : Full w e m :=
  ends_keeps (P := fun r => Full w r m) (fun n g _ h _ => with_full (k n g) h) (fun _ _ _ h => h) h x
theorem fix_full {t : Point S} {K : S → Prop} {m : S} (n : First w A t K) (k : ∀ n, K n → w.knows m n) (h : Full w t.roll m) : Full w (t.with_ w K).roll m := by
  refine ⟨⟨?_, fun ⟨e, x, hp⟩ => ?_⟩, fun p e x => (ends_full k h x).2 p⟩
  · rintro (a | ⟨_, e, x, a⟩)
    · obtain ⟨e, x⟩ := n.can; exact ⟨e, x, (ends_full k h x).1.mp (a e x)⟩
    · exact ⟨e, x, (ends_full k h x).1.mp a⟩
  · exact .inl fun e' x' => (ends_full k h x').1.mpr ((n.same e e' x x' _).1.mp hp)
theorem goes_full {s t : Point S} {m : S} (k : ∀ n, A n → w.knows m n) (h : Full w s.roll m) (g : Goes w A s t) : Full w t.roll m := by
  induction g with | here => exact h | on t K _ next ih => exact fix_full next.toFirst (fun n kn => k n (next.live n kn).here) ih
theorem start_full (first : Who → Prop) (m : S) : Full w (start w first).roll m := ⟨.rfl, fun _ => trivial⟩
/-- And what they do counts exactly if they are on the list. This is for an act by somebody who had heard everything there is, and that nobody had heard of yet. -/
def Own (w : Signed S) (r : Roll S) (m : S) : Prop := r.kept m ↔ r.has (w.by_ m)
/-- To say something throws out nothing of anybody who is there. -/
theorem says_own {r : Roll S} {n m : S} (h : Own w r m) : Own w (r.says w n) m := ⟨fun k => h.mp k.1, fun k => ⟨h.mpr k, fun d => d.2.2.1 k⟩⟩
theorem with_own {G : S → Prop} {asked : Who → Prop} {r : Roll S} {n m : S} (a : w.after m n) (h : Own w r m) : Own w (r.with_ w G asked n) m := by
  have no : ∀ L P, ¬ ¬ Gone w L P r n m := fun L P x => x (gone_late a)
  unfold Own at h ⊢; unfold Roll.with_; split
  · simp only [a.1, and_true, h]
  · simp only [no, imp_false, h]; exact And.comm
  · simp only [a.1, no, and_true, or_false, h]; exact ⟨fun x => x.2.elim id fun n => x.1.elim (absurd · n) id, fun i => ⟨.inr i, .inl i⟩⟩
  · exact h
  · exact h
theorem ends_own {G : S → Prop} {r e : Roll S} {m : S} (k : ∀ n, G n → w.after m n) (h : Own w r m) (x : Ends w r G e) : Own w e m := by
  refine ends_keeps (P := fun r => Own w r m) (fun n g r h _ => with_own (k n g) (says_own h)) (fun _ _ _ h => says_own h) h x
theorem fix_own {t : Point S} {K : S → Prop} {m : S} (n : First w A t K) (k : ∀ n, K n → w.after m n) (h : Own w t.roll m) : Own w (t.with_ w K).roll m := by
  have one := fun {e} (x : Ends w t.roll K e) => ends_own k h x
  obtain ⟨e, x⟩ := n.can
  have hh := n.has x (w.by_ m)
  refine ⟨fun h => ?_, fun h => .inl fun e' x' => (one x').mpr ((n.has x' _).mp h)⟩
  rcases h with a | ⟨_, e', x', a⟩
  · exact hh.mpr ((one x).mp (a e x))
  · exact (n.has x' _).mpr ((one x').mp a)
theorem goes_own {s t : Point S} {m : S} (k : ∀ n, A n → w.after m n) (h : Own w s.roll m) (g : Goes w A s t) : Own w t.roll m := by
  induction g with | here => exact h | on t K _ next ih => exact fix_own next.toFirst (fun n kn => k n (next.live n kn).here) ih

/-! ## Where the whole rest can only be fixed at once -/

theorem ends_none {r e : Roll S} {G : S → Prop} (no : ∀ n, ¬ G n) : Ends w r G e ↔ e = r := by
  constructor
  · rintro ⟨o, h, rfl⟩
    cases o with | nil => rfl | cons a o => exact absurd ((h.all a).mp (.head _)) (no a)
  · rintro rfl; exact ⟨[], ⟨.nil, fun n => by simp [no n], .nil⟩, rfl⟩
theorem no_next {t : Point S} (no : ∀ n, ¬ Live w A t n) : ∀ K, ¬ Next w A t K := fun _ h => let ⟨n, k⟩ := h.some; no n (h.live n k)
theorem comes_none {t : Point S} {e : Roll S} (no : ∀ n, ¬ Live w A t n) : Comes w A t e ↔ e = t.roll := by
  constructor
  · rintro ⟨u, g, _, x⟩; have := g.stops (no_next no); subst this; exact (ends_none no).mp x
  · rintro rfl; exact ⟨t, .here, no_next no, (ends_none no).mpr rfl⟩
theorem live_gone {t : Point S} {K : S → Prop} (h : First w A t K) (all : ∀ n, Live w A t n → K n) : ∀ n, ¬ Live w A (t.with_ w K) n :=
  fun n l => l.new (.inr (all n (live_less h.live h.can l)))
/-- Then it makes no difference to the list, nor to whose it is, whether it is. -/
theorem comes_whole' {t : Point S} (whole : ∀ K, First w A t K → ∀ n, Live w A t n → K n) (X : (Who → Prop) → (Who → Prop) → Prop) :
    (∃ e, Comes w A t e ∧ X e.has e.owner) ↔ ∃ e, Ends w t.roll (Live w A t) e ∧ X e.has e.owner := by
  by_cases h : ∃ K, Next w A t K
  · obtain ⟨K, n⟩ := h
    have all := whole K n.toFirst
    have eq : K = Live w A t := funext fun m => propext ⟨n.live m, all m⟩
    have gone := live_gone n.toFirst all
    have same : ∀ e, Ends w t.roll K e → (t.with_ w K).roll.has = e.has ∧ (t.with_ w K).roll.owner = e.owner := fun e x =>
      ⟨funext fun p => propext (n.toFirst.has x p), funext fun p => propext (n.toFirst.owner x p)⟩
    constructor
    · rintro ⟨e, c, hx⟩
      have c := (comes_from (.on t K .here n) e).mp c
      rw [comes_none gone] at c; subst c
      obtain ⟨e, x⟩ := n.can
      rw [(same e x).1, (same e x).2] at hx; exact ⟨e, eq ▸ x, hx⟩
    · rintro ⟨e, x, hx⟩
      have s := same e (eq ▸ x)
      exact ⟨_, (comes_from (.on t K .here n) _).mpr ((comes_none gone).mpr rfl), by rw [s.1, s.2]; exact hx⟩
  · have stop : ∀ K, ¬ Next w A t K := fun K n => h ⟨K, n⟩
    constructor
    · rintro ⟨e, ⟨u, g, _, x⟩, hx⟩; have := g.stops stop; subst this; exact ⟨e, x, hx⟩
    · rintro ⟨e, x, hx⟩; exact ⟨e, ⟨t, .here, stop, x⟩, hx⟩
theorem comes_whole {t : Point S} (whole : ∀ K, First w A t K → ∀ n, Live w A t n → K n) (X : Who → Prop) :
    (∃ e, Comes w A t e ∧ ∀ p, e.has p ↔ X p) ↔ ∃ e, Ends w t.roll (Live w A t) e ∧ ∀ p, e.has p ↔ X p := comes_whole' whole fun h _ => ∀ p, h p ↔ X p
theorem lists_from {first : Who → Prop} {t : Point S} (g : Goes w A (start w first) t) (X : Who → Prop) : Lists w A first X ↔ ∃ e, Comes w A t e ∧ ∀ p, e.has p ↔ X p :=
  exists_congr fun e => and_congr_left fun _ => comes_from g e

/-! ## The order of two groups, one of which had heard of all the other -/

theorem split_order {G R V : S → Prop} [DecidablePred R] (all : ∀ n, G n ↔ R n ∨ V n) (apart : ∀ n, R n → ¬ V n) (aft : ∀ r v, R r → V v → w.after v r) {o : List S}
    (h : Reads w G o) : ∃ a b, o = a ++ b ∧ Reads w R a ∧ Reads w V b := by
  have key : ∀ o : List S, (∀ n ∈ o, R n ∨ V n) → o.Pairwise (fun a b => ¬ w.after a b) → o = (o.filter fun n => decide (R n)) ++ o.filter fun n => decide (¬ R n) := by
    intro o; induction o with
    | nil => exact fun _ _ => rfl
    | cons a o ih =>
      intro m p
      have pc := List.pairwise_cons.mp p
      have ih := ih (fun n h => m n (.tail _ h)) pc.2
      by_cases ra : R a
      · simp only [List.filter_cons, ra, decide_true, ite_true, not_true_eq_false, decide_false, Bool.false_eq_true, ite_false, List.cons_append]; exact congrArg (a :: ·) ih
      · have va := (m a (.head _)).resolve_left ra
        have none : o.filter (fun n => decide (R n)) = [] := List.filter_eq_nil_iff.mpr fun n mn => by simpa using fun rn => pc.1 n mn (aft n a rn va)
        have allv : o.filter (fun n => decide (¬ R n)) = o := by rw [none] at ih; simpa using ih.symm
        rw [List.filter_cons_of_neg (by simpa using ra), none, List.filter_cons_of_pos (by simpa using ra), allv]; rfl
  refine ⟨_, _, key o (fun n m => (all n).mp ((h.all n).mp m)) h.fits, ⟨h.once.sublist List.filter_sublist, fun n => ?_, h.fits.sublist List.filter_sublist⟩,
    ⟨h.once.sublist List.filter_sublist, fun n => ?_, h.fits.sublist List.filter_sublist⟩⟩
  · simp only [List.mem_filter, h.all, all, decide_eq_true_eq]; exact ⟨And.right, fun r => ⟨.inl r, r⟩⟩
  · simp only [List.mem_filter, h.all, all, decide_eq_true_eq]; exact ⟨fun ⟨a, b⟩ => a.resolve_left b, fun v => ⟨.inr v, fun r => apart n r v⟩⟩
theorem join_order {G R V : S → Prop} (all : ∀ n, G n ↔ R n ∨ V n) (apart : ∀ n, R n → ¬ V n) (aft : ∀ r v, R r → V v → w.after v r) {a b : List S}
    (ha : Reads w R a) (hb : Reads w V b) : Reads w G (a ++ b) where
  once := List.nodup_append.mpr ⟨ha.once, hb.once, fun x xa y yb e => apart x ((ha.all x).mp xa) (e ▸ (hb.all y).mp yb)⟩
  all n := by rw [List.mem_append, ha.all, hb.all, all]
  fits := List.pairwise_append.mpr ⟨ha.fits, hb.fits, fun x xa y yb k => (aft x y ((ha.all x).mp xa) ((hb.all y).mp yb)).2 k.1⟩
/-- What was made without knowing of `V` has the same effect whether `V` is there or not. -/
theorem works_same {G R V : S → Prop} (all : ∀ n, G n ↔ R n ∨ V n) {asked : Who → Prop} {r : Roll S} {n : S} (no : ∀ v, V v → ¬ w.knows n v) :
    Works w G asked r n ↔ Works w R asked r n := by
  have e : ∀ g, w.knows n g → (G g ↔ R g) := fun g k => ⟨fun h => ((all g).mp h).resolve_right fun v => no g v k, fun h => (all g).mpr (.inl h)⟩
  unfold Works; split
  · exact .rfl
  · exact .rfl
  · rename_i l _
    have s : (fun p => ∃ u, G u ∧ w.by_ u = p ∧ w.does u = .these l ∧ w.knows n u) = fun p => ∃ u, R u ∧ w.by_ u = p ∧ w.does u = .these l ∧ w.knows n u := funext fun p => propext
      (exists_congr fun u => ⟨fun ⟨a, b, c, d⟩ => ⟨(e u d).mp a, b, c, d⟩, fun ⟨a, b, c, d⟩ => ⟨(e u d).mpr a, b, c, d⟩⟩)
    rw [s]
  · exact .rfl
  · exact .rfl
theorem with_same {G R V : S → Prop} (all : ∀ n, G n ↔ R n ∨ V n) {asked : Who → Prop} {r : Roll S} {n : S} (no : ∀ v, V v → ¬ w.knows n v) : r.with_ w G asked n = r.with_ w R asked n := by
  have e : ∀ m, Gone w asked (fun u => G u ∧ asked (w.by_ u)) r n m ↔ Gone w asked (fun u => R u ∧ asked (w.by_ u)) r n m := fun m => gone_same rfl rfl fun u _ k => and_congr_left fun _ => ⟨fun h => ((all u).mp h).resolve_right fun v => no u v k, fun h => (all u).mpr (.inl h)⟩
  unfold Roll.with_; simp only [e]
theorem read_same {G R V : S → Prop} (all : ∀ n, G n ↔ R n ∨ V n) {asked : Who → Prop} {o : List S} (no : ∀ n ∈ o, ∀ v, V v → ¬ w.knows n v) :
    ∀ r, o.foldl (Roll.then_ w G asked) r = o.foldl (Roll.then_ w R asked) r := by
  induction o with
  | nil => exact fun _ => rfl
  | cons a o ih =>
    intro r; rw [List.foldl_cons, List.foldl_cons, ih fun n m => no n (.tail _ m)]
    have : Roll.then_ w G asked r a = Roll.then_ w R asked r a := by
      have e := propext (works_same (r := r) (asked := asked) all (no a (.head _)))
      unfold Roll.then_; by_cases h : Works w R asked r a <;> simp [e, h, with_same (r := r.says w a) (asked := asked) all (no a (.head _))]
    rw [this]
end Ecrdt.Equal
