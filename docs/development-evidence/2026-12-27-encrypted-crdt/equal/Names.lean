import Keeps
/-! **Nobody is preferred** (E1 and E4). Give all people other names, in everything that was signed and among those who began the document. Then the answers are the same with those other
    names. So neither a name, nor who joined first, nor who let whom in, decides anything by itself. What signed things are called does not come into the rule at all. -/
namespace Ecrdt.Equal
variable {S : Type}

def Does.named (f : Who → Who) : Does → Does | .in_ p => .in_ (f p) | .out p => .out (f p) | .these l => .these (l.map f) | .hand p => .hand (f p) | .nothing => .nothing
/-- The same signed things, by people with other names. -/
def Signed.named (w : Signed S) (f : Who → Who) : Signed S :=
  { takes := w.takes, owner := w.owner.map f, by_ := fun n => f (w.by_ n), does := fun n => (w.does n).named f, knows := w.knows, self := w.self, spares := w.spares, spares_self := w.spares_self, early := w.early, own := w.own }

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
theorem many_named {k : Nat} {L P : Who → Prop} : Many k (fun p => L (g p)) (fun p => P (g p)) ↔ Many k L P := by
  have one : ∀ {f g : Who → Who}, (∀ p, g (f p) = p) → (∀ p, f (g p) = p) → ∀ {L P : Who → Prop}, Many k L P → Many k (fun p => L (g p)) fun p => P (g p) := by
    rintro f g gf fg L P ⟨y, h1, h2, h3⟩
    refine ⟨y.map f, List.Pairwise.map f (fun a b ne e => ne (by rw [← gf a, e, gf])) h1, fun p m => h2 _ ((mem_iff gf fg p y).mp m), h3.imp (by simp) fun h p l => (mem_iff gf fg p y).mpr (h _ l)⟩
  refine ⟨fun h => ?_, one gf fg⟩
  have := one fg gf h; simpa only [gf] using this
theorem lets_named (n : S) (p : Who) : (w.named f).lets n p ↔ w.lets n (g p) := by
  unfold Signed.lets; rw [show (w.named f).does n = (w.does n).named f from rfl]
  have e := eq_iff gf fg p; have m := mem_iff gf fg p
  cases w.does n with
  | in_ q => simp only [Does.named, Does.in_.injEq, reduceCtorEq, false_and, exists_false, or_false]; exact ⟨fun h => ((e q).mp h.symm).symm, fun h => ((e q).mpr h.symm).symm⟩
  | out q => simp [Does.named]
  | these l => simp only [Does.named, reduceCtorEq, false_or, Does.these.injEq]; exact ⟨fun ⟨_, e, h⟩ => ⟨l, rfl, (m l).mp (e ▸ h)⟩, fun ⟨_, e, h⟩ => ⟨_, rfl, (m l).mpr (e ▸ h)⟩⟩
  | hand q => simp [Does.named]
  | nothing => simp [Does.named]
/-- The same roll with other names. -/
def Roll.named (r : Roll S) (g : Who → Who) : Roll S := ⟨fun p => r.has (g p), r.may, fun p => r.clear (g p), r.kept, r.said, fun p => r.owner (g p)⟩
theorem does_named (m : S) : (∀ q, (w.named f).does m = .in_ q ↔ w.does m = .in_ (g q)) ∧ (∀ q, (w.named f).does m = .out q ↔ w.does m = .out (g q)) ∧ (∀ q, (w.named f).does m = .hand q ↔ w.does m = .hand (g q)) ∧
    ∀ l, (w.named f).does m = .these l ↔ w.does m = .these (l.map g) := by
  have e := fun a b => eq_iff gf fg a b
  have b : ∀ q, (f q = q) = (f q = q) := fun _ => rfl
  refine ⟨fun q => ?_, fun q => ?_, fun q => ?_, fun l => ?_⟩ <;> show (w.does m).named f = _ ↔ _ <;> cases w.does m <;> simp only [Does.named, reduceCtorEq, Does.in_.injEq, Does.out.injEq, Does.hand.injEq, Does.these.injEq]
  · rename_i p; exact ⟨fun h => ((e _ _).mp h.symm).symm, fun h => ((e _ _).mpr h.symm).symm⟩
  · rename_i p; exact ⟨fun h => ((e _ _).mp h.symm).symm, fun h => ((e _ _).mpr h.symm).symm⟩
  · rename_i p; exact ⟨fun h => ((e _ _).mp h.symm).symm, fun h => ((e _ _).mpr h.symm).symm⟩
  · rename_i m; exact ⟨fun h => by rw [← h, List.map_map, show g ∘ f = id from funext gf, List.map_id], fun h => by rw [h, List.map_map, show f ∘ g = id from funext fg, List.map_id]⟩
omit fg in
theorem same_named (m n : S) : (w.named f).does m = (w.named f).does n ↔ w.does m = w.does n := by
  show (w.does m).named f = (w.does n).named f ↔ _
  refine ⟨fun h => ?_, fun h => by rw [h]⟩
  have := congrArg (Does.named g) h
  have id_ : ∀ d : Does, (d.named f).named g = d := fun d => by cases d <;> simp [Does.named, gf, List.map_map, Function.comp_def]
  rwa [id_, id_] at this
theorem gone_named {L : Who → Prop} {P : S → Prop} {r : Roll S} {n m : S} : Gone (w.named f) (fun p => L (g p)) P (r.named g) n m ↔ Gone w L P r n m := by
  have inj : ∀ a b, f a = f b ↔ a = b := fun a b => ⟨fun e => by rw [← gf a, e, gf], fun e => by rw [e]⟩
  have own : (w.named f).does n = .out ((w.named f).by_ n) ↔ w.does n = .out (w.by_ n) := by
    show (w.does n).named f = .out (f _) ↔ _; cases w.does n <;> simp only [Does.named, reduceCtorEq, Does.out.injEq, inj]
  unfold Gone; rw [own]
  refine and_congr (imp_congr_left (or_congr (and_congr_right fun _ => not_congr (inj _ _)) .rfl)) (or_congr .rfl (or_congr .rfl (or_congr (and_congr_right fun _ => and_congr_left fun _ => by show r.owner (g (f _)) ↔ _; rw [gf]) ?_)))
  rw [← many_named gf fg (L := L)]
  have : (fun p => ∃ u, P u ∧ (w.named f).by_ u = p ∧ (w.named f).does u = (w.named f).does n ∧ (w.named f).knows n u ∧ ¬ (w.named f).spares u m) =
      fun p => ∃ u, P u ∧ w.by_ u = g p ∧ w.does u = w.does n ∧ w.knows n u ∧ ¬ w.spares u m := funext fun p => propext
    (exists_congr fun u => and_congr_right fun _ => and_congr ⟨fun e => by rw [← e]; exact (gf _).symm, fun e => by show f _ = p; rw [e, fg]⟩ (and_congr (same_named gf u n) .rfl))
  rw [this]; exact .rfl
theorem with_named {G : S → Prop} {asked : Who → Prop} (r : Roll S) (n : S) : (r.named g).with_ (w.named f) G (fun p => asked (g p)) n = (r.with_ w G asked n).named g := by
  have inj : ∀ a b, f a = f b ↔ a = b := fun a b => ⟨fun e => by rw [← gf a, e, gf], fun e => by rw [e]⟩
  have sw : ∀ a b : Who, a = f b ↔ g a = b := eq_iff gf fg
  have me : ∀ a (l : List Who), a ∈ l.map f ↔ g a ∈ l := fun a l => mem_iff gf fg a l
  have b : ∀ m, (w.named f).by_ m = f (w.by_ m) := fun _ => rfl
  have k : ∀ m m', (w.named f).knows m m' = w.knows m m' := fun _ _ => rfl
  have go : ∀ m, Gone (w.named f) (fun p => r.has (g p)) r.said (r.named g) n m ↔ Gone w r.has r.said r n m := fun m => gone_named gf fg
  have g2 : ∀ m, Gone (w.named f) (fun p => asked (g p)) (fun u => G u ∧ asked (w.by_ u)) (r.named g) n m ↔ Gone w asked (fun u => G u ∧ asked (w.by_ u)) r n m := fun m => gone_named gf fg
  unfold Roll.named at go g2
  have d := fun m => does_named (w := w) gf fg m
  have fa : ∀ m q, ((w.named f).does m).favours q ↔ (w.does m).favours (g q) := fun m q => or_congr ((d m).1 q) ((d m).2.2.1 q)
  have qs : ∀ P : Who → Prop, (∀ q, P (g q)) ↔ ∀ q, P q := fun P => ⟨fun h q => by have := h (f q); rwa [gf] at this, fun h q => h _⟩
  unfold Roll.with_; rw [show (w.named f).does n = (w.does n).named f from rfl]
  cases w.does n with
  | in_ p => simp only [Does.named, Roll.named, b, k, inj, sw, (d _).2.1, gf]
  | out p => simp only [Does.named, Roll.named, go, b, k, inj, sw, fa, gf, ne_eq, (d _).2.1]
  | these l =>
    simp only [Does.named, Roll.named, g2, b, k, me, gf, fa, (d _).2.1]; congr 1
    funext m; exact propext (and_congr_right fun _ => and_congr_right fun _ => qs fun q => ((w.does m).favours q → q ∈ l) ∧ (w.does m = Does.out q → w.knows n m → ¬ q ∈ l))
  | hand p =>
    simp only [Does.named, Roll.named, sw, (d _).2.1, (d _).2.2.1, gf, ne_eq]; congr 1
    funext m; exact propext (and_congr_right fun _ => and_congr_right fun _ => qs fun q => ¬ w.does m = Does.hand q)
  | nothing => rfl
theorem may_named {asked : Who → Prop} {r : Roll S} {n : S} : May (w.named f) (fun p => asked (g p)) (r.named g) n ↔ May w asked r n := by
  have ex : ∀ q, (∃ o, o ≠ f q ∧ r.has (g o)) ↔ ∃ o, o ≠ q ∧ r.has o := fun q =>
    ⟨fun ⟨o, ne, h⟩ => ⟨g o, fun e => ne (by rw [← e, fg]), h⟩, fun ⟨o, ne, h⟩ => ⟨f o, fun e => ne (by rw [← gf o, e, gf]), by rw [gf]; exact h⟩⟩
  have b : (w.named f).by_ n = f (w.by_ n) := rfl
  have inj : ∀ a b, f a = f b ↔ a = b := fun a b => ⟨fun e => by rw [← gf a, e, gf], fun e => by rw [e]⟩
  have off : Offered (w.named f) (r.named g) n ↔ Offered w r n := exists_congr fun m => and_congr_right fun _ => by
    rw [(does_named (w := w) gf fg m).2.2.1, b, gf]; exact and_congr (by show r.owner (g (f _)) ↔ _; rw [gf]) .rfl
  unfold May; rw [off, show (w.named f).does n = (w.does n).named f from rfl, b]
  cases w.does n <;> simp only [Does.named, Roll.named, gf, ex, inj]
omit fg in
theorem stands_named {r : Roll S} {n : S} : Stands (w.named f) (r.named g) n ↔ Stands w r n := by
  have sw : ∀ a b, f a = f b ↔ a = b := fun a b => ⟨fun e => by rw [← gf a, e, gf], fun e => by rw [e]⟩
  unfold Stands; rw [show (w.named f).does n = (w.does n).named f from rfl, show (w.named f).by_ n = f (w.by_ n) from rfl]
  cases w.does n <;> simp only [Does.named, Roll.named, gf, ne_eq, sw]
theorem enough_named {r : Roll S} {n : S} : Enough (w.named f) (r.named g) n ↔ Enough w r n := by
  unfold Enough
  refine or_congr (by show r.owner (g (f _)) ↔ _; rw [gf]) ?_
  rw [← many_named gf fg (L := r.has)]
  have : (fun p => p = (w.named f).by_ n ∨ ∃ m, (r.named g).said m ∧ (w.named f).by_ m = p ∧ (w.named f).does m = (w.named f).does n ∧ (w.named f).knows n m) =
      fun p => g p = w.by_ n ∨ ∃ m, r.said m ∧ w.by_ m = g p ∧ w.does m = w.does n ∧ w.knows n m := funext fun p => propext
    (or_congr (eq_iff gf fg p _) (exists_congr fun m => and_congr_right fun _ => and_congr ⟨fun e => by rw [← e]; exact (gf _).symm, fun e => by show f _ = p; rw [e, fg]⟩ (and_congr (same_named gf m n) .rfl)))
  rw [this]; exact .rfl
theorem works_named {G : S → Prop} {asked : Who → Prop} {r : Roll S} {n : S} : Works (w.named f) G (fun p => asked (g p)) (r.named g) n ↔ Works w G asked r n := by
  have inj : ∀ a b, f a = f b ↔ a = b := fun a b => ⟨fun e => by rw [← gf a, e, gf], fun e => by rw [e]⟩
  have b : (w.named f).by_ n = f (w.by_ n) := rfl
  unfold Works
  rw [may_named gf fg, enough_named gf fg, show (w.named f).does n = (w.does n).named f from rfl, b]
  cases w.does n with
  | in_ q => exact .rfl
  | out q => simp only [Does.named, inj]
  | hand q => exact .rfl
  | nothing => exact .rfl
  | these m =>
    simp only [Does.named, ne_eq, List.map_eq_nil_iff]
    refine and_congr_right fun _ => ?_
    have e : (fun p => ∃ u, G u ∧ (w.named f).by_ u = p ∧ (w.named f).does u = .these (m.map f) ∧ (w.named f).knows n u) = fun p => ∃ u, G u ∧ w.by_ u = g p ∧ w.does u = .these m ∧ w.knows n u := funext fun p => propext
      (exists_congr fun u => and_congr_right fun _ => and_congr ⟨fun e => by rw [← e]; exact (gf _).symm, fun e => by show f _ = p; rw [e, fg]⟩ (and_congr
        (by rw [(does_named (w := w) gf fg u).2.2.2, List.map_map, show g ∘ f = id from funext gf, List.map_id]) .rfl))
    have e1 := fun p => congrFun e p
    simp only [e1]
    refine and_congr (most_named gf fg (L := Voices r asked fun p => ∃ u, G u ∧ w.by_ u = p ∧ w.does u = .these m ∧ w.knows n u) (P := fun p => ∃ u, G u ∧ w.by_ u = p ∧ w.does u = .these m ∧ w.knows n u)) (and_congr
      (many_named gf fg (L := asked) (P := fun p => asked p ∧ ∃ u, G u ∧ w.by_ u = p ∧ w.does u = .these m ∧ w.knows n u)) ?_)
    refine ⟨fun h o x => ?_, fun h o x => ?_⟩
    · have := h (f o) (by show r.owner (g (f o)); rwa [gf]); rwa [mem_iff gf fg, gf] at this
    · have := h (g o) x; rwa [mem_iff gf fg]
theorem says_named {r : Roll S} {n : S} : (r.named g).says (w.named f) n = (r.says w n).named g := by
  have inj : ∀ a b, f a = f b ↔ a = b := fun a b => ⟨fun e => by rw [← gf a, e, gf], fun e => by rw [e]⟩
  have bk : ∀ m, ((w.named f).does n).back ((w.named f).does m) ↔ (w.does n).back (w.does m) := fun m => by
    show ((w.does n).named f).back ((w.does m).named f) ↔ _
    cases w.does n <;> cases w.does m <;> simp only [Does.named, Does.back, inj]
  unfold Roll.says; simp only [stands_named gf, bk]
  have dr : ∀ m, Drops (w.named f) (r.named g) n m ↔ Drops w r n m := fun m => by
    unfold Drops; have e : (w.named f).does n = .out ((w.named f).by_ m) ↔ w.does n = .out (w.by_ m) := by show (w.does n).named f = .out (f _) ↔ _; cases w.does n <;> simp only [Does.named, reduceCtorEq, Does.out.injEq, inj]
    rw [e, show (w.named f).by_ m = f (w.by_ m) from rfl]; show _ ∧ _ ∧ ¬ r.has (g (f _)) ∧ r.clear (g (f _)) n ∧ Gone (w.named f) (fun p => r.has (g p)) (fun u => (u = n ∨ r.said u) ∧ r.clear (g (f _)) u) (r.named g) n m ↔ _; rw [gf, gone_named gf fg]; exact .rfl
  show Roll.mk _ _ _ _ _ _ = Roll.named _ g; unfold Roll.named; congr 1
  · funext m; exact propext (and_congr_right fun _ => not_congr (dr m))
  funext m; rw [show ((w.named f).by_ m = (w.named f).by_ n) = (w.by_ m = w.by_ n) from propext (inj _ _)]; rfl
theorem then_named {G : S → Prop} {asked : Who → Prop} {r : Roll S} {n : S} : (r.named g).then_ (w.named f) G (fun p => asked (g p)) n = (r.then_ w G asked n).named g := by
  unfold Roll.then_
  by_cases h : Works w G asked r n
  · rw [ite_eq_left h, ite_eq_left ((works_named gf fg).mpr h), says_named gf fg, with_named gf fg]
  · rw [ite_eq_right h, ite_eq_right fun x => h ((works_named gf fg).mp x), says_named gf fg]
theorem read_named {G : S → Prop} {asked : Who → Prop} (o : List S) : ∀ r : Roll S, o.foldl (Roll.then_ (w.named f) G fun p => asked (g p)) (r.named g) = (o.foldl (Roll.then_ w G asked) r).named g := by
  induction o with | nil => exact fun _ => rfl | cons a o ih => intro r; rw [List.foldl_cons, List.foldl_cons, then_named gf fg]; exact ih _
theorem ends_named {r : Roll S} {K : S → Prop} {e : Roll S} : Ends (w.named f) (r.named g) K e ↔ ∃ d, Ends w r K d ∧ e = d.named g := by
  have rd : ∀ o, Reads (w.named f) K o ↔ Reads w K o := fun o => ⟨fun h => ⟨h.once, h.all, h.fits⟩, fun h => ⟨h.once, h.all, h.fits⟩⟩
  constructor
  · rintro ⟨o, h, rfl⟩; exact ⟨_, ⟨o, (rd o).mp h, rfl⟩, read_named gf fg (asked := r.has) o r⟩
  · rintro ⟨_, ⟨o, h, rfl⟩, rfl⟩; exact ⟨o, (rd o).mpr h, (read_named gf fg (asked := r.has) o r).symm⟩
theorem fix_named (r : Roll S) (K : S → Prop) : (r.named g).fix (w.named f) K = (r.fix w K).named g := by
  have ex : ∀ P : Roll S → Prop, (∃ e, Ends (w.named f) (r.named g) K e ∧ P e) ↔ ∃ d, Ends w r K d ∧ P (d.named g) := fun P =>
    ⟨fun ⟨_, x, h⟩ => let ⟨d, y, e⟩ := (ends_named gf fg).mp x; ⟨d, y, e ▸ h⟩, fun ⟨d, x, h⟩ => ⟨_, (ends_named gf fg).mpr ⟨d, x, rfl⟩, h⟩⟩
  have all : ∀ P : Roll S → Prop, (∀ e, Ends (w.named f) (r.named g) K e → P e) ↔ ∀ d, Ends w r K d → P (d.named g) := fun P =>
    ⟨fun h d x => h _ ((ends_named gf fg).mpr ⟨d, x, rfl⟩), fun h _ x => let ⟨d, y, e⟩ := (ends_named gf fg).mp x; e ▸ h d y⟩
  unfold Roll.fix; simp only [ex, all]; rfl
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
omit gf fg in
theorem past_named {L : S → Prop} {n m : S} : Past (w.named f) L n m ↔ Past w L n m := by
  constructor <;> intro p <;> induction p with
  | own n m k => exact .own n m k
  | by_ n g m k l _ ih => exact .by_ n g m k l ih
theorem before_named {L : S → Prop} {r : Roll S} (c y : S) : Before (w.named f) A L (r.named g) c y ↔ Before w A L r c y := by
  have went : ∀ p c y, Went (w.named f) A p c y ↔ Went w A (g p) c y := fun p c y => exists_congr fun m => and_congr_right fun _ => and_congr_left fun _ => by
    show f (w.by_ m) = p ↔ _; exact ⟨fun e => by rw [← e, gf], fun e => by rw [e, fg]⟩
  have sure : ∀ P Q : Who → Prop, Sure (r.named g).owner (fun p => P (g p)) (fun p => Q (g p)) ↔ Sure r.owner P Q := fun P Q =>
    and_congr ⟨fun ⟨o, h⟩ => ⟨g o, h⟩, fun ⟨o, h⟩ => ⟨f o, by show r.owner (g (f o)); rwa [gf]⟩⟩ ⟨fun h o x => by have := h (f o) (by show r.owner (g (f o)); rwa [gf]); simpa only [gf] using this, fun h o x => h (g o) x⟩
  have go : ∀ c y, (fun p => Went (w.named f) A p c y) = fun p => Went w A (g p) c y := fun c y => funext fun p => propext (went p c y)
  let V := Voices r r.has fun p => Went w A p c y ∨ Went w A p y c
  have voi : (Voices (r.named g) (r.named g).has fun p => Went (w.named f) A p c y ∨ Went (w.named f) A p y c) = fun p => V (g p) := funext fun p => propext (and_congr_right fun _ => imp_congr_right fun _ => or_congr (went p c y) (went p y c))
  unfold Before Says; rw [past_named, past_named, voi, go, go, sure (Went w A · c y) (Went w A · y c), sure (Went w A · y c) (Went w A · c y)]
  rw [most_named gf fg (L := V) (P := fun p => Went w A p c y), most_named gf fg (L := V) (P := fun p => Went w A p y c)]; exact .rfl
theorem first_named {t : Point S} {K : S → Prop} : First (w.named f) A (t.named g) K ↔ First w A t K := by
  have lv := @live_named S w A f g gf fg t
  have en := fun e => @ends_named S w f g gf fg t.roll K e
  have eL : Live (w.named f) A (t.named g) = Live w A t := funext fun n => propext (lv n)
  constructor
  · intro h
    refine ⟨h.some, fun n k => (lv n).mp (h.live n k), fun c y kc ly ny => (before_named gf fg c y).mp (by have := h.before c y kc ((lv y).mpr ly) ny; rw [eL] at this; exact this), ?_, fun e e' x x' p => ?_⟩
    · obtain ⟨e, x⟩ := h.can; obtain ⟨d, y, _⟩ := (en e).mp x; exact ⟨d, y⟩
    · have := h.same _ _ ((en _).mpr ⟨e, x, rfl⟩) ((en _).mpr ⟨e', x', rfl⟩) (f p); simpa only [Roll.named, gf] using this
  · intro h
    refine ⟨h.some, fun n k => (lv n).mpr (h.live n k), fun c y kc ly ny => by rw [eL]; exact (before_named gf fg c y).mpr (h.before c y kc ((lv y).mp ly) ny), ?_, fun e e' x x' p => ?_⟩
    · obtain ⟨e, x⟩ := h.can; exact ⟨_, (en _).mpr ⟨e, x, rfl⟩⟩
    · obtain ⟨d, y, rfl⟩ := (en e).mp x; obtain ⟨d', y', rfl⟩ := (en e').mp x'; exact h.same d d' y y' (g p)
theorem next_named {t : Point S} {K : S → Prop} : Next (w.named f) A (t.named g) K ↔ Next w A t K :=
  ⟨fun h => ⟨(first_named gf fg).mp h.toFirst, fun K' k => h.least K' ((first_named gf fg).mpr k)⟩, fun h => ⟨(first_named gf fg).mpr h.toFirst, fun K' k => h.least K' ((first_named gf fg).mp k)⟩⟩
/-- **Exchange the names of the people, and the answers have the names exchanged.** -/
theorem names {first : Who → Prop} (X : Who → Prop) : Lists (w.named f) A (fun p => first (g p)) (fun p => X (g p)) ↔ Lists w A first X := by
  have st : start (w.named f) (fun p => first (g p)) = (start w first).named g := by
    unfold start opening Point.named Roll.named Signed.named; simp only [gf]; congr 2
    funext p; refine propext (and_congr_left fun _ => ?_)
    cases w.owner with
    | none => simp
    | some o => simp only [Option.map_some, Option.some.injEq]; exact ⟨fun e => by rw [← e, gf], fun e => by rw [e, fg]⟩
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
