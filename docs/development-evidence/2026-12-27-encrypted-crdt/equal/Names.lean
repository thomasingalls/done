import Keeps
/-! **Nobody is preferred** (E1 and E4). Give all people other names, in everything that was signed and among those who began the document. Then the answers are the same with those other
    names. So neither a name, nor who joined first, nor who let whom in, decides anything by itself. What signed things are called does not come into the rule at all. -/
namespace Ecrdt.Equal
variable {S : Type}

def Does.named (f : Who → Who) : Does → Does | .in_ p => .in_ (f p) | .out p => .out (f p) | .these l => .these (l.map f) | .nothing => .nothing
/-- The same signed things, by people with other names. -/
def Signed.named (w : Signed S) (f : Who → Who) : Signed S := ⟨fun n => f (w.by_ n), fun n => (w.does n).named f, w.knows, w.self⟩

section
variable {w : Signed S} {A : S → Prop} {f g : Who → Who} (gf : ∀ p, g (f p) = p) (fg : ∀ p, f (g p) = p)
include gf fg
theorem eq_iff (p q : Who) : p = f q ↔ g p = q := ⟨fun e => by rw [e, gf], fun e => by rw [← e, fg]⟩
theorem mem_iff (p : Who) (l : List Who) : p ∈ l.map f ↔ g p ∈ l := by
  rw [List.mem_map]; exact ⟨fun ⟨q, m, e⟩ => by rw [← e, gf]; exact m, fun m => ⟨g p, m, fg p⟩⟩
theorem most_named {L P : Who → Prop} : Most (fun p => L (g p)) (fun p => P (g p)) ↔ Most L P := by
  have one : ∀ {f g : Who → Who}, (∀ p, g (f p) = p) → (∀ p, f (g p) = p) → ∀ {L P : Who → Prop}, Most L P → Most (fun p => L (g p)) fun p => P (g p) := by
    rintro f g gf fg L P ⟨a, y, h1, h2, h3, h4, h5⟩
    have inj : ∀ {l : List Who}, l.Nodup → (l.map f).Nodup := fun h => List.Pairwise.map f (fun a b ne e => ne (by rw [← gf a, e, gf])) h
    exact ⟨a.map f, y.map f, fun p => by rw [mem_iff gf fg, h1], inj h2, inj h3, fun p m => h4 _ ((mem_iff gf fg p y).mp m), by simpa using h5⟩
  refine ⟨fun h => ?_, one gf fg⟩
  have := one fg gf h; simpa only [gf] using this
theorem lets_named (n : S) (p : Who) : (w.named f).lets n p ↔ w.lets n (g p) := by
  unfold Signed.lets; rw [show (w.named f).does n = (w.does n).named f from rfl]
  have e := eq_iff gf fg p; have m := mem_iff gf fg p
  cases w.does n with
  | in_ q => simp only [Does.named, Does.in_.injEq, reduceCtorEq, false_and, exists_false, or_false]; exact ⟨fun h => ((e q).mp h.symm).symm, fun h => ((e q).mpr h.symm).symm⟩
  | out q => simp [Does.named]
  | these l => simp only [Does.named, reduceCtorEq, false_or, Does.these.injEq]; exact ⟨fun ⟨_, e, h⟩ => ⟨l, rfl, (m l).mp (e ▸ h)⟩, fun ⟨_, e, h⟩ => ⟨_, rfl, (m l).mpr (e ▸ h)⟩⟩
  | nothing => simp [Does.named]
/-- The same roll with other names. -/
def Roll.named (r : Roll S) (g : Who → Who) : Roll S := ⟨fun p => r.has (g p), r.may, fun p => r.clear (g p), r.kept⟩
omit fg in
theorem with_named (r : Roll S) (n : S) (fg : ∀ p, f (g p) = p) : (r.named g).with_ (w.named f) n = (r.with_ w n).named g := by
  have inj : ∀ a b, f a = f b ↔ a = b := fun a b => ⟨fun e => by rw [← gf a, e, gf], fun e => by rw [e]⟩
  have sw : ∀ a b : Who, a = f b ↔ g a = b := eq_iff gf fg
  have me : ∀ a (l : List Who), a ∈ l.map f ↔ g a ∈ l := fun a l => mem_iff gf fg a l
  have b : ∀ m, (w.named f).by_ m = f (w.by_ m) := fun _ => rfl
  have k : ∀ m m', (w.named f).knows m m' = w.knows m m' := fun _ _ => rfl
  unfold Roll.with_; rw [show (w.named f).does n = (w.does n).named f from rfl]
  cases w.does n <;> simp only [Does.named, Roll.named, b, k, inj, sw, me, gf, ne_eq]
theorem works_named {G : S → Prop} {asked : Who → Prop} {r : Roll S} {n : S} : Works (w.named f) G (fun p => asked (g p)) (r.named g) n ↔ Works w G asked r n := by
  have ex : ∀ q, (∃ o, o ≠ f q ∧ r.has (g o)) ↔ ∃ o, o ≠ q ∧ r.has o := fun q =>
    ⟨fun ⟨o, ne, h⟩ => ⟨g o, fun e => ne (by rw [← e, fg]), h⟩, fun ⟨o, ne, h⟩ => ⟨f o, fun e => ne (by rw [← gf o, e, gf]), by rw [gf]; exact h⟩⟩
  unfold Works
  have d : (w.named f).does n = (w.does n).named f := rfl
  rw [d]
  cases w.does n with
  | in_ q => simp only [Does.named, Roll.named, gf]
  | out q => simp only [Does.named, Roll.named, gf, ex]
  | these m =>
    simp only [Does.named, ne_eq, List.map_eq_nil_iff]
    refine and_congr_right fun _ => ?_
    rw [← most_named gf fg (L := asked)]
    refine most_congr (fun _ => .rfl) fun p _ => exists_congr fun u => ?_
    have e1 : (w.named f).by_ u = p ↔ w.by_ u = g p := by show f (w.by_ u) = p ↔ _; exact ⟨fun e => by rw [← e, gf], fun e => by rw [e, fg]⟩
    have e2 : (w.named f).does u = .these (m.map f) ↔ w.does u = .these m := by
      show (w.does u).named f = _ ↔ _
      cases w.does u <;> simp only [Does.named, reduceCtorEq]
      rw [Does.these.injEq, Does.these.injEq]
      exact ⟨fun e => by have := congrArg (List.map g) e; simpa [List.map_map, Function.comp_def, gf] using this, fun e => by rw [e]⟩
    rw [e1, e2]; exact .rfl
  | nothing => exact .rfl
theorem then_named {G : S → Prop} {asked : Who → Prop} {r : Roll S} {n : S} : (r.named g).then_ (w.named f) G (fun p => asked (g p)) n = (r.then_ w G asked n).named g := by
  unfold Roll.then_
  by_cases h : Works w G asked r n
  · rw [ite_eq_left h, ite_eq_left ((works_named gf fg).mpr h), with_named gf r n fg]
  · rw [ite_eq_right h, ite_eq_right fun x => h ((works_named gf fg).mp x)]
theorem read_named {G : S → Prop} {asked : Who → Prop} (o : List S) : ∀ r : Roll S, o.foldl (Roll.then_ (w.named f) G fun p => asked (g p)) (r.named g) = (o.foldl (Roll.then_ w G asked) r).named g := by
  induction o with | nil => exact fun _ => rfl | cons a o ih => intro r; rw [List.foldl_cons, List.foldl_cons, then_named gf fg]; exact ih _
theorem ends_named {r : Roll S} {K : S → Prop} {e : Roll S} : Ends (w.named f) (r.named g) K e ↔ ∃ d, Ends w r K d ∧ e = d.named g := by
  have rd : ∀ o, Reads (w.named f) K o ↔ Reads w K o := fun o => ⟨fun h => ⟨h.once, h.all, h.fits⟩, fun h => ⟨h.once, h.all, h.fits⟩⟩
  constructor
  · rintro ⟨o, h, rfl⟩; exact ⟨_, ⟨o, (rd o).mp h, rfl⟩, read_named gf fg (asked := r.has) o r⟩
  · rintro ⟨_, ⟨o, h, rfl⟩, rfl⟩; exact ⟨o, (rd o).mpr h, (read_named gf fg (asked := r.has) o r).symm⟩
theorem fix_named (r : Roll S) (K : S → Prop) : (r.named g).fix (w.named f) K = (r.fix w K).named g := by
  unfold Roll.fix; simp only [ends_named gf fg]; unfold Roll.named
  congr 1
  · funext p; exact propext ⟨fun ⟨_, ⟨d, x, e⟩, h⟩ => ⟨d, x, by subst e; exact h⟩, fun ⟨d, x, h⟩ => ⟨d.named g, ⟨d, x, rfl⟩, h⟩⟩
  · funext m; refine propext (or_congr ⟨fun h d x => h (d.named g) ⟨d, x, rfl⟩, fun h _ ⟨d, x, e⟩ => e ▸ h d x⟩ (and_congr_right fun _ => ⟨fun ⟨_, ⟨d, x, e⟩, h⟩ => ⟨d, x, by subst e; exact h⟩, fun ⟨d, x, h⟩ => ⟨d.named g, ⟨d, x, rfl⟩, h⟩⟩))
  · funext p m; exact propext ⟨fun h d x => h (d.named g) ⟨d, x, rfl⟩, fun h _ ⟨d, x, e⟩ => e ▸ h d x⟩
  · funext m; refine propext (or_congr ⟨fun h d x => h (d.named g) ⟨d, x, rfl⟩, fun h _ ⟨d, x, e⟩ => e ▸ h d x⟩ (and_congr_right fun _ => ⟨fun ⟨_, ⟨d, x, e⟩, h⟩ => ⟨d, x, by subst e; exact h⟩, fun ⟨d, x, h⟩ => ⟨d.named g, ⟨d, x, rfl⟩, h⟩⟩))
def Point.named (t : Point S) (g : Who → Who) : Point S := ⟨t.done, t.roll.named g⟩
theorem live_named {t : Point S} (n : S) : Live (w.named f) A (t.named g) n ↔ Live w A t n := by
  have ch : ∀ n, (w.named f).does n ≠ .nothing ↔ w.does n ≠ .nothing := fun n => by show (w.does n).named f ≠ _ ↔ _; cases w.does n <;> simp [Does.named]
  constructor
  · intro l; induction l with
    | on n here new change may => exact .on n here new ((ch n).mp change) may
    | through n g' here new change _ lets heard ih => exact .through n g' here new ((ch n).mp change) ih (by have := (lets_named gf fg _ _).mp lets; rwa [show (w.named f).by_ n = f (w.by_ n) from rfl, gf] at this) heard
  · intro l; induction l with
    | on n here new change may => exact .on n here new ((ch n).mpr change) may
    | through n g' here new change _ lets heard ih => exact .through n g' here new ((ch n).mpr change) ih ((lets_named gf fg _ _).mpr (by rwa [show (w.named f).by_ n = f (w.by_ n) from rfl, gf])) heard
theorem before_named {asked : Who → Prop} (c y : S) : Before (w.named f) A (fun p => asked (g p)) c y ↔ Before w A asked c y := by
  have went : ∀ p c y, Went (w.named f) A p c y ↔ Went w A (g p) c y := fun p c y => exists_congr fun m => and_congr_right fun _ => and_congr_left fun _ => by
    show f (w.by_ m) = p ↔ _; exact ⟨fun e => by rw [← e, gf], fun e => by rw [e, fg]⟩
  unfold Before
  rw [most_congr (fun _ => .rfl) fun p _ => went p c y, most_congr (fun _ => .rfl) fun p _ => went p y c, most_named gf fg (L := asked) (P := fun p => Went w A p c y),
    most_named gf fg (L := asked) (P := fun p => Went w A p y c)]; exact .rfl
theorem first_named {t : Point S} {K : S → Prop} : First (w.named f) A (t.named g) K ↔ First w A t K := by
  have lv := @live_named S w A f g gf fg t
  have en := fun e => @ends_named S w f g gf fg t.roll K e
  constructor
  · intro h
    refine ⟨h.some, fun n k => (lv n).mp (h.live n k), fun c y kc ly ny => (before_named gf fg c y).mp (h.before c y kc ((lv y).mpr ly) ny), ?_, fun e e' x x' p => ?_⟩
    · obtain ⟨e, x⟩ := h.can; obtain ⟨d, y, _⟩ := (en e).mp x; exact ⟨d, y⟩
    · have := h.same _ _ ((en _).mpr ⟨e, x, rfl⟩) ((en _).mpr ⟨e', x', rfl⟩) (f p); simpa only [Roll.named, gf] using this
  · intro h
    refine ⟨h.some, fun n k => (lv n).mpr (h.live n k), fun c y kc ly ny => (before_named gf fg c y).mpr (h.before c y kc ((lv y).mp ly) ny), ?_, fun e e' x x' p => ?_⟩
    · obtain ⟨e, x⟩ := h.can; exact ⟨_, (en _).mpr ⟨e, x, rfl⟩⟩
    · obtain ⟨d, y, rfl⟩ := (en e).mp x; obtain ⟨d', y', rfl⟩ := (en e').mp x'; exact h.same d d' y y' (g p)
theorem next_named {t : Point S} {K : S → Prop} : Next (w.named f) A (t.named g) K ↔ Next w A t K :=
  ⟨fun h => ⟨(first_named gf fg).mp h.toFirst, fun K' k => h.least K' ((first_named gf fg).mpr k)⟩, fun h => ⟨(first_named gf fg).mpr h.toFirst, fun K' k => h.least K' ((first_named gf fg).mp k)⟩⟩
/-- **Exchange the names of the people, and the answers have the names exchanged.** -/
theorem names {first : Who → Prop} (X : Who → Prop) : Lists (w.named f) A (fun p => first (g p)) (fun p => X (g p)) ↔ Lists w A first X := by
  have st : start (w.named f) (fun p => first (g p)) = (start w first).named g := by
    unfold start Point.named Roll.named Signed.named; simp only [gf]
  have wi : ∀ (t : Point S) K, (t.named g).with_ (w.named f) K = (t.with_ w K).named g := fun t K => by unfold Point.with_ Point.named; rw [← fix_named gf fg]
  have go : ∀ {s t : Point S}, Goes w A s t → Goes (w.named f) A (s.named g) (t.named g) := fun h => by
    induction h with | here => exact .here | on t K _ k ih => rw [← wi]; exact .on _ K ih ((next_named gf fg).mpr k)
  have back : ∀ {s u}, Goes (w.named f) A (s.named g) u → ∃ t, u = t.named g ∧ Goes w A s t := fun {s u} h => by
    induction h with
    | here => exact ⟨s, rfl, .here⟩
    | on u K _ k ih => obtain ⟨t, rfl, h⟩ := ih; exact ⟨_, wi t K, .on t K h ((next_named gf fg).mp k)⟩
  have lv : ∀ t : Point S, Live (w.named f) A (t.named g) = Live w A t := fun t => funext fun n => propext (live_named gf fg n)
  unfold Lists Comes; rw [st]
  constructor
  · rintro ⟨e, ⟨u, h, stop, x⟩, hx⟩
    obtain ⟨t, rfl, h'⟩ := back h
    rw [lv] at x; obtain ⟨d, y, rfl⟩ := (ends_named gf fg).mp x
    exact ⟨d, ⟨t, h', fun K k => stop K ((next_named gf fg).mpr k), y⟩, fun p => by have := hx (f p); simpa only [Roll.named, gf] using this⟩
  · rintro ⟨e, ⟨t, h, stop, x⟩, hx⟩
    exact ⟨e.named g, ⟨t.named g, go h, fun K k => stop K ((next_named gf fg).mp k), by rw [lv]; exact (ends_named gf fg).mpr ⟨e, x, rfl⟩⟩, fun p => hx (g p)⟩
end
end Ecrdt.Equal
