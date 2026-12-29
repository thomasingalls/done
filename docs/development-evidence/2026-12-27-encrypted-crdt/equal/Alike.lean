import Again
/-! Two histories in which the same things can still matter, and in which the same people went on from the same things, give the same answers. -/
namespace Ecrdt.Equal
variable {S : Type} {w : Signed S} {A B : S → Prop}

/-- As long as `P` holds the two look the same, and it goes on holding. -/
structure Alike (w : Signed S) (A B : S → Prop) (P : Point S → Prop) : Prop where
  live : ∀ t, P t → ∀ n, Live w B t n ↔ Live w A t n
  before : ∀ t, P t → ∀ c y, Live w A t c → Live w A t y → (Before w B (Live w B t) t.roll c y ↔ Before w A (Live w A t) t.roll c y)
  on : ∀ t K, P t → First w A t K → P (t.with_ w K)
variable {P : Point S → Prop} (h : Alike w A B P)
include h
theorem Alike.first {t : Point S} (p : P t) (K : S → Prop) : First w B t K ↔ First w A t K := by
  have lv := h.live t p
  exact ⟨fun k => ⟨k.some, fun n kn => (lv n).mp (k.live n kn), fun c y kc ly ny => (h.before t p c y ((lv c).mp (k.live c kc)) ly).mp (k.before c y kc ((lv y).mpr ly) ny), k.can, k.same⟩,
    fun k => ⟨k.some, fun n kn => (lv n).mpr (k.live n kn), fun c y kc ly ny => (h.before t p c y (k.live c kc) ((lv y).mp ly)).mpr (k.before c y kc ((lv y).mp ly) ny), k.can, k.same⟩⟩
theorem Alike.next {t : Point S} (p : P t) (K : S → Prop) : Next w B t K ↔ Next w A t K :=
  ⟨fun k => ⟨(h.first p K).mp k.toFirst, fun K' k' => k.least K' ((h.first p K').mpr k')⟩, fun k => ⟨(h.first p K).mpr k.toFirst, fun K' k' => k.least K' ((h.first p K').mp k')⟩⟩
theorem Alike.goes {s : Point S} (p : P s) (t : Point S) : (Goes w B s t ↔ Goes w A s t) ∧ (Goes w A s t → P t) := by
  have keep : ∀ {t}, Goes w A s t → P t := fun g => by induction g with | here => exact p | on u K _ k ih => exact h.on u K ih k.toFirst
  refine ⟨⟨fun g => ?_, fun g => ?_⟩, keep⟩
  · induction g with | here => exact .here | on u K _ k ih => exact .on u K ih ((h.next (keep ih) K).mp k)
  · induction g with | here => exact .here | on u K g k ih => exact .on u K ih ((h.next (keep g) K).mpr k)
/-- The same last point, and the same can come out from there. -/
theorem Alike.last {s : Point S} (p : P s) (t : Point S) : (Goes w B s t ∧ (∀ K, ¬ Next w B t K) ↔ Goes w A s t ∧ ∀ K, ¬ Next w A t K) ∧
    (Goes w A s t → ∀ e, Ends w t.roll (Live w B t) e ↔ Ends w t.roll (Live w A t) e) := by
  have g := h.goes p t
  constructor
  · constructor
    · rintro ⟨x, stop⟩; have y := g.1.mp x; exact ⟨y, fun K k => stop K ((h.next (g.2 y) K).mpr k)⟩
    · rintro ⟨y, stop⟩; exact ⟨g.1.mpr y, fun K k => stop K ((h.next (g.2 y) K).mp k)⟩
  · intro y e; rw [show Live w B t = Live w A t from funext fun n => propext (h.live t (g.2 y) n)]
omit h
/-- Its maker, who signed it themselves, had heard of one of two changes that were made apart from each other, and not of the other. Only so can anybody say which came first. -/
def Splits (w : Signed S) (A : S → Prop) (x : S) : Prop :=
  ∃ a b, A a ∧ A b ∧ w.does a ≠ .nothing ∧ w.does b ≠ .nothing ∧ ¬ w.knows a b ∧ ¬ w.knows b a ∧ w.knows x a ∧ ¬ w.knows x b ∧ w.own x
/-- One more thing that says nothing about managers, and nothing about which of two changes came first. -/
theorem alike_dumb {x : S} (no : w.does x = .nothing) (dumb : ¬ Splits w A x) : Alike w A (fun n => n = x ∨ A n) fun _ => True where
  live t _ n := by
    constructor
    · intro l; induction l with
      | on n here new change may => exact .on n (here.resolve_left fun e => change (e ▸ no)) new change may
      | through n g here new change _ lets heard ih => exact .through n g (here.resolve_left fun e => change (e ▸ no)) new change ih lets heard
    · intro l; induction l with
      | on n here new change may => exact .on n (.inr here) new change may
      | through n g here new change _ lets heard ih => exact .through n g (.inr here) new change ih lets heard
  before t _ c y lc ly := by
    have went : ∀ {c y}, Live w A t c → Live w A t y → ¬ w.knows c y → ¬ w.knows y c → ∀ p, Went w (fun n => n = x ∨ A n) p c y ↔ Went w A p c y := fun {c y} lc ly n1 n2 p =>
      ⟨fun ⟨m, i, b, k, r⟩ => ⟨m, i.resolve_left fun e => dumb ⟨c, y, lc.here, ly.here, lc.change, ly.change, n1, n2, e ▸ k, e ▸ r.1, e ▸ r.2⟩, b, k, r⟩, fun ⟨m, i, r⟩ => ⟨m, .inr i, r⟩⟩
    rw [show Live w (fun n => n = x ∨ A n) t = Live w A t from funext fun n => propext (by
      constructor
      · intro l; induction l with
        | on n here new change may => exact .on n (here.resolve_left fun e => change (e ▸ no)) new change may
        | through n g here new change _ lets heard ih => exact .through n g (here.resolve_left fun e => change (e ▸ no)) new change ih lets heard
      · intro l; induction l with
        | on n here new change may => exact .on n (.inr here) new change may
        | through n g here new change _ lets heard ih => exact .through n g (.inr here) new change ih lets heard)]
    unfold Before; refine or_congr .rfl (or_congr .rfl (and_congr_right fun n1 => and_congr_right fun n2 => ?_))
    have n1 := fun k => n1 (.own _ _ k); have n2 := fun k => n2 (.own _ _ k)
    rw [says_congr (fun _ => .rfl) (fun _ => .rfl) (fun p _ => went lc ly n2 n1 p) fun p _ => went ly lc n1 n2 p]
  on _ _ _ _ := trivial
/-- What was once kept was so before, or its maker was let in. -/
theorem ends_kept {G : S → Prop} {r e : Roll S} (x : Ends w r G e) {m : S} (h : e.kept m) : r.kept m ∨ ∃ g, G g ∧ w.lets g (w.by_ m) := by
  refine ends_keeps (P := fun r' => ∀ m, r'.kept m → r.kept m ∨ ∃ g, G g ∧ w.lets g (w.by_ m)) (fun n gn r' ih _ m => ?_) (fun _ _ _ h m k => h m k.1) (fun p hp => .inl hp) x m h
  unfold Roll.with_; split
  · rename_i q e; rintro (⟨b, _⟩ | hp)
    · exact .inr ⟨n, gn, b ▸ .inl e⟩
    · exact ih m hp.1
  · exact fun ⟨hp, _⟩ => ih m hp.1
  · rename_i l e; rintro ⟨hp | ⟨b, _⟩, _⟩
    · exact ih m hp.1
    · exact .inr ⟨n, gn, .inr ⟨l, e, b⟩⟩
  · exact fun hp => ih m hp.1
  · exact fun hp => ih m hp.1
/-- One more thing by somebody whom nobody ever let in. -/
theorem alike_nobody {x : S} : Alike w A (fun n => n = x ∨ A n) fun t => Shut w A (· = x) t ∧ ¬ t.roll.kept x := by
  have eq : (fun n => n = x ∨ A n) = Both A (· = x) := funext fun n => propext Or.comm
  rw [eq]
  refine ⟨fun t h => shut_live h.1, fun t h c y _ _ => ?_, fun t K h k => ⟨shut_with h.1 k, ?_⟩⟩
  · have went : ∀ p, t.roll.has p → ∀ c y, Went w (Both A (· = x)) p c y ↔ Went w A p c y := fun p hp c y =>
      ⟨fun ⟨m, i, b, r⟩ => ⟨m, i.resolve_right fun j => h.1.out m j (b ▸ hp), b, r⟩, fun ⟨m, i, r⟩ => ⟨m, .inl i, r⟩⟩
    rw [show Live w (Both A (· = x)) t = Live w A t from funext fun n => propext (shut_live h.1 n)]
    unfold Before; rw [says_congr (fun _ => .rfl) (fun _ => .rfl) (fun p hp => went p (hp.elim id (h.1.owned p)) c y) fun p hp => went p (hp.elim id (h.1.owned p)) y c]
  · have no : ∀ e, Ends w t.roll K e → ¬ e.kept x := fun e en k' => (ends_kept en k').elim h.2 fun ⟨g, kg, l⟩ => h.1.stay x rfl g (k.live g kg) l
    obtain ⟨e, en⟩ := k.can
    exact fun k' => k'.elim (fun a => no e en (a e en)) fun ⟨b, _⟩ => h.2 b

/-! ## What an ending lets stand makes no difference to who manages, and neither does which acts somebody had heard of -/

/-- The same signed things. They may differ in what an ending lets stand, and in who had heard of what does not speak of managers. -/
structure Resigned (w v : Signed S) : Prop where
  choice : v.toChoice = w.toChoice
  by_ : v.by_ = w.by_
  does : v.does = w.does
  knows : ∀ n m, w.does m ≠ .nothing → (v.knows n m ↔ w.knows n m)
  own : v.own = w.own
section
variable {v : Signed S} (re : Resigned w v)
theorem Resigned.symm (re : Resigned w v) : Resigned v w := ⟨re.choice.symm, re.by_.symm, re.does.symm, fun n m d => (re.knows n m (re.does ▸ d)).symm, re.own.symm⟩
include re
theorem re_works {G : S → Prop} {asked : Who → Prop} {r : Roll S} {n : S} : Works v G asked r n ↔ Works w G asked r n := by
  obtain ⟨c, b, d, k, _⟩ := re
  have t : v.takes = w.takes := congrArg Choice.takes c
  have off : Offered v r n ↔ Offered w r n := exists_congr fun m => and_congr_right fun _ => by
    rw [b, d]; exact and_congr_right fun _ => and_congr_right fun e => k n m (by rw [e]; simp)
  have en : w.does n ≠ .nothing → (Enough v r n ↔ Enough w r n) := fun ne => by
    unfold Enough; rw [b, t, show (fun p => p = w.by_ n ∨ ∃ m, r.said m ∧ w.by_ m = p ∧ v.does m = v.does n ∧ v.knows n m) = fun p => p = w.by_ n ∨ ∃ m, r.said m ∧ w.by_ m = p ∧ w.does m = w.does n ∧ w.knows n m from
      funext fun p => propext (or_congr .rfl (exists_congr fun m => and_congr_right fun _ => and_congr_right fun _ => by rw [d]; exact and_congr_right fun e => k n m (e ▸ ne)))]
  unfold Works May; rw [off, b, d, t]
  cases e : w.does n with
  | in_ p => dsimp only; rw [en (by rw [e]; simp)]
  | out p => dsimp only; rw [en (by rw [e]; simp)]
  | these l =>
    have s : ∀ p, (∃ u, G u ∧ w.by_ u = p ∧ w.does u = .these l ∧ v.knows n u) ↔ ∃ u, G u ∧ w.by_ u = p ∧ w.does u = .these l ∧ w.knows n u := fun p =>
      exists_congr fun u => and_congr_right fun _ => and_congr_right fun _ => and_congr_right fun e => k n u (by rw [e]; simp)
    simp only [s]
  | hand p => exact .rfl
  | nothing => exact .rfl
/-- The same goes by one and by the other, if whoever said it lets the same stand. -/
theorem re_gone {L : Who → Prop} {P : S → Prop} {r : Roll S} {n m : S} (ne : w.does n ≠ .nothing) (sn : ∀ m, v.spares n m ↔ w.spares n m) (sp : ∀ u, P u → ∀ m, v.spares u m ↔ w.spares u m) : Gone v L P r n m ↔ Gone w L P r n m := by
  obtain ⟨c, b, d, k, _⟩ := re
  have t : v.takes = w.takes := congrArg Choice.takes c
  have : ∀ p, (∃ u, P u ∧ w.by_ u = p ∧ w.does u = w.does n ∧ v.knows n u ∧ ¬ v.spares u m) ↔ ∃ u, P u ∧ w.by_ u = p ∧ w.does u = w.does n ∧ w.knows n u ∧ ¬ w.spares u m := fun p =>
    exists_congr fun u => and_congr_right fun a => and_congr_right fun _ => and_congr_right fun e => and_congr (k n u (e ▸ ne)) (not_congr (sp u a m))
  unfold Gone; rw [b, d, t, sn m, k m n ne]; simp only [this]
/-- Read by one, or by the other. -/
theorem re_then {G : S → Prop} {asked : Who → Prop} {r : Roll S} {n : S} (sn : ∀ m, v.spares n m ↔ w.spares n m) (sg : ∀ u, G u → ∀ m, v.spares u m ↔ w.spares u m) (ss : ∀ u, r.said u → ∀ m, v.spares u m ↔ w.spares u m) :
    r.then_ v G asked n = r.then_ w G asked n := by
  have wo := re_works re (G := G) (asked := asked) (r := r) (n := n)
  have gone := fun {L : Who → Prop} {P : S → Prop} {r : Roll S} {m : S} (ne : w.does n ≠ .nothing) (sp : ∀ u, P u → ∀ m, v.spares u m ↔ w.spares u m) => re_gone re (L := L) (P := P) (r := r) (n := n) (m := m) ne sn sp
  obtain ⟨c, b, d, k, _⟩ := re
  have says : r.says v n = r.says w n := by
    have dr : ∀ m, Drops v r n m ↔ Drops w r n m := fun m => by
      unfold Drops; rw [b, d]; exact and_congr_right fun _ => and_congr_right fun e => and_congr_right fun _ => and_congr_right fun _ => gone (by rw [e]; simp) fun u a => a.1.elim (fun e => e ▸ sn) (ss u)
    unfold Roll.says Stands; simp only [dr]; rw [b, d]; congr 1
    funext m; refine propext (or_congr .rfl (and_congr_right fun _ => not_congr (and_congr_right fun _ => and_congr_right fun _ => ⟨fun ⟨x, y⟩ => ⟨(k n m ?_).mp x, y⟩, fun ⟨x, y⟩ => ⟨(k n m ?_).mpr x, y⟩⟩)))
      <;> (intro e; rw [e] at y; revert y; cases w.does n <;> exact id)
  have with_ : ∀ r : Roll S, (∀ u, r.said u → ∀ m, v.spares u m ↔ w.spares u m) → w.does n ≠ .nothing → r.with_ v G asked n = r.with_ w G asked n := fun r sr ne => by
    have own : ∀ {m q}, (w.does m = .out q ∧ v.knows n m) ↔ (w.does m = .out q ∧ w.knows n m) := fun {m q} => and_congr_right fun e => k n m (by rw [e]; simp)
    have g1 : ∀ m, Gone v r.has r.said r n m ↔ Gone w r.has r.said r n m := fun m => gone ne sr
    have g2 : ∀ m, Gone v asked (fun u => G u ∧ asked (w.by_ u)) r n m ↔ Gone w asked (fun u => G u ∧ asked (w.by_ u)) r n m := fun m => gone ne fun u a => sg u a.1
    have kn : ∀ m, v.knows m n ↔ w.knows m n := fun m => k m n ne
    have out : ∀ {m q}, (w.does m = .out q → v.knows n m → r.has q) ↔ (w.does m = .out q → w.knows n m → r.has q) := fun {m q} => imp_congr_right fun e => imp_congr_left (k n m (by rw [e]; simp))
    have fav : ∀ {m q} {P : Prop}, ((w.does m).favours q → P ∧ v.knows n m) ↔ ((w.does m).favours q → P ∧ w.knows n m) := fun {m q P} =>
      imp_congr_right fun f => and_congr_right fun _ => k n m (fun e => by rw [e] at f; exact f.elim nofun nofun)
    have los : ∀ {m q} {l : List Who}, (w.does m = .out q → v.knows n m → q ∉ l) ↔ (w.does m = .out q → w.knows n m → q ∉ l) := fun {m q l} => imp_congr_right fun e => imp_congr_left (k n m (by rw [e]; simp))
    unfold Roll.with_; rw [d]; cases w.does n <;> simp only [b, kn, out, fav, los, g1, g2, own]
  unfold Roll.then_; rw [says]
  by_cases x : Works w G asked r n
  · rw [ite_eq_left x, ite_eq_left (wo.mpr x)]; exact with_ _ (fun u s => s.elim (fun s => s.1 ▸ sn) fun s => ss u s.1) fun e => by unfold Works at x; rw [e] at x; exact x
  · rw [ite_eq_right x, ite_eq_right fun y => x (wo.mp y)]
theorem re_live {t : Point S} (n : S) : Live v A t n ↔ Live w A t n := by
  have one : ∀ {w v : Signed S}, Resigned w v → ∀ {n}, Live v A t n → Live w A t n := fun {w v} re {n} l => by
    have ⟨_, b, d, k, _⟩ := re
    induction l with
    | on n here new change may => exact .on n here new (d ▸ change) may
    | through n g here new change more lets heard ih =>
      have lets : w.lets g (w.by_ n) := by unfold Signed.lets at lets ⊢; rwa [d, b] at lets
      exact .through n g here new (d ▸ change) ih lets ((k n g (d ▸ more.change)).mp heard)
  exact ⟨one re, one re.symm⟩
theorem re_ends {r : Roll S} {G D : S → Prop} (ch : ∀ n, G n → w.does n ≠ .nothing) (sp : ∀ n, D n → ∀ m, v.spares n m ↔ w.spares n m) (sg : ∀ n, G n → D n) (ss : ∀ n, r.said n → D n) (e : Roll S) : Ends v r G e ↔ Ends w r G e := by
  refine exists_congr fun o => ?_
  have rd : Reads v G o ↔ Reads w G o := by
    have af : ∀ {a b}, a ∈ o → b ∈ o → (∀ n, n ∈ o ↔ G n) → (v.after a b ↔ w.after a b) := fun {a b} ma mb all => and_congr (re.knows a b (ch b ((all b).mp mb))) (not_congr (re.knows b a (ch a ((all a).mp ma))))
    exact ⟨fun ⟨a, b, c⟩ => ⟨a, b, c.imp_of_mem fun ma mb x y => x ((af ma mb b).mpr y)⟩, fun ⟨a, b, c⟩ => ⟨a, b, c.imp_of_mem fun ma mb x y => x ((af ma mb b).mp y)⟩⟩
  rw [rd]; refine and_congr_right fun ho => ?_
  have go : ∀ (o : List S) (r' : Roll S), (∀ n ∈ o, G n) → (∀ n, r'.said n → D n) → o.foldl (Roll.then_ v G r.has) r' = o.foldl (Roll.then_ w G r.has) r' := fun o => by
    induction o with
    | nil => exact fun _ _ _ => rfl
    | cons a o ih =>
      intro r' m s; rw [List.foldl_cons, List.foldl_cons, re_then re (sp a (sg a (m a (.head _)))) (fun u g => sp u (sg u g)) (fun u i => sp u (s u i)), ih _ (fun n mn => m n (.tail _ mn)) fun n i => ?_]
      exact (then_said i).elim (s n) fun e => e ▸ sg a (m a (.head _))
  rw [go o r (fun n m => (ho.all n).mp m) ss]
/-- And whoever names a change has heard the same. -/
theorem re_past {L : S → Prop} (ch : ∀ g, L g → w.does g ≠ .nothing) {n m : S} (dm : w.does m ≠ .nothing) : Past v L n m ↔ Past w L n m := by
  constructor <;> intro p <;> induction p with
  | own n m k => first | exact .own n m ((re.knows n m dm).mp k) | exact .own n m ((re.knows n m dm).mpr k)
  | by_ n g m k l _ ih => first | exact .by_ n g m ((re.knows n g (ch g l)).mp k) l (ih dm) | exact .by_ n g m ((re.knows n g (ch g l)).mpr k) l (ih dm)
/-- **The same last points, and the same can come out from there**, as long as whatever can matter lets the same stand. -/
theorem re_last {P : Point S → Prop} {D : S → Prop} (keep : ∀ t K, P t → First w A t K → P (t.with_ w K)) (sp : ∀ n, D n → ∀ m, v.spares n m ↔ w.spares n m) (live : ∀ t, P t → ∀ n, Live w A t n → D n) {s : Point S} (p : P s)
    (said : ∀ n, s.roll.said n → D n) (t : Point S) :
    (Goes v A s t ∧ (∀ K, ¬ Next v A t K) ↔ Goes w A s t ∧ ∀ K, ¬ Next w A t K) ∧ (Goes w A s t → ∀ e, Ends v t.roll (Live v A t) e ↔ Ends w t.roll (Live w A t) e) := by
  -- Whatever is said by then is of the kind that is asked about.
  have keep' : ∀ t K, (P t ∧ ∀ n, t.roll.said n → D n) → First w A t K → P (t.with_ w K) ∧ ∀ n, (t.with_ w K).roll.said n → D n := fun t K p k =>
    ⟨keep t K p.1 k, fun n s => let ⟨e, x⟩ := k.can; (ends_said x (s e x)).elim (p.2 n) fun kn => live t p.1 n (k.live n kn)⟩
  have p : P s ∧ ∀ n, s.roll.said n → D n := ⟨p, said⟩
  have ch : ∀ {t : Point S} {K : S → Prop}, (∀ n, K n → Live w A t n) → ∀ n, K n → w.does n ≠ .nothing := fun sub n k => (sub n k).change
  have en : ∀ {t : Point S} {K : S → Prop}, (P t ∧ ∀ n, t.roll.said n → D n) → (∀ n, K n → Live w A t n) → ∀ e, Ends v t.roll K e ↔ Ends w t.roll K e := fun {t K} p sub => re_ends re (ch sub) sp (fun n k => live t p.1 n (sub n k)) p.2
  have bef : ∀ {t : Point S} {c y}, w.does c ≠ .nothing → w.does y ≠ .nothing → (Before v A (Live v A t) t.roll c y ↔ Before w A (Live w A t) t.roll c y) := fun {t c y} dc dy => by
    rw [show Live v A t = Live w A t from funext fun n => propext (re_live re n)]
    have went : ∀ {c y}, w.does c ≠ .nothing → w.does y ≠ .nothing → ∀ p, Went v A p c y ↔ Went w A p c y := fun {c y} dc dy p =>
      exists_congr fun m => and_congr_right fun _ => and_congr (by rw [re.by_]) (and_congr (re.knows m c dc) (and_congr (not_congr (re.knows m y dy)) (by rw [re.own])))
    unfold Before Signed.after; rw [re_past re (fun _ l => l.change) dc, re_past re (fun _ l => l.change) dy, re.knows y c dc, re.knows c y dy, says_congr (fun _ => .rfl) (fun _ => .rfl) (fun p _ => went dc dy p) fun p _ => went dy dc p]
  have first : ∀ {t : Point S}, (P t ∧ ∀ n, t.roll.said n → D n) → ∀ K, First v A t K ↔ First w A t K := fun {t} p K => by
    have lv := fun n => re_live re (A := A) (t := t) n
    constructor
    · intro k
      have sub : ∀ n, K n → Live w A t n := fun n kn => (lv n).mp (k.live n kn)
      exact ⟨k.some, sub, fun c y kc ly ny => (bef (sub c kc).change ly.change).mp (k.before c y kc ((lv y).mpr ly) ny), k.can.imp fun e => (en p sub e).mp, fun e e' x x' => k.same e e' ((en p sub e).mpr x) ((en p sub e').mpr x')⟩
    · intro k
      exact ⟨k.some, fun n kn => (lv n).mpr (k.live n kn), fun c y kc ly ny => (bef (k.live c kc).change ((lv y).mp ly).change).mpr (k.before c y kc ((lv y).mp ly) ny),
        k.can.imp fun e => (en p k.live e).mpr, fun e e' x x' => k.same e e' ((en p k.live e).mp x) ((en p k.live e').mp x')⟩
  have next : ∀ {t : Point S}, (P t ∧ ∀ n, t.roll.said n → D n) → ∀ K, Next v A t K ↔ Next w A t K := fun p K =>
    ⟨fun k => ⟨(first p K).mp k.toFirst, fun K' k' => k.least K' ((first p K').mpr k')⟩, fun k => ⟨(first p K).mpr k.toFirst, fun K' k' => k.least K' ((first p K').mp k')⟩⟩
  have with_ : ∀ {t : Point S} {K : S → Prop}, (P t ∧ ∀ n, t.roll.said n → D n) → First w A t K → t.with_ v K = t.with_ w K := fun {t K} p k => by
    unfold Point.with_ Roll.fix; simp only [en p k.live]
  have go : ∀ {t : Point S}, Goes v A s t → Goes w A s t ∧ P t ∧ ∀ n, t.roll.said n → D n := fun {t} g => by
    induction g with
    | here => exact ⟨.here, p⟩
    | on t K _ k ih => have k := (next ih.2 K).mp k; rw [with_ ih.2 k.toFirst]; exact ⟨.on t K ih.1 k, keep' t K ih.2 k.toFirst⟩
  have back : ∀ {t : Point S}, Goes w A s t → Goes v A s t ∧ P t ∧ ∀ n, t.roll.said n → D n := fun {t} g => by
    induction g with
    | here => exact ⟨.here, p⟩
    | on t K _ k ih => exact ⟨by rw [← with_ ih.2 k.toFirst]; exact .on t K ih.1 ((next ih.2 K).mpr k), keep' t K ih.2 k.toFirst⟩
  refine ⟨⟨fun ⟨g, stop⟩ => ?_, fun ⟨g, stop⟩ => ?_⟩, fun g e => ?_⟩
  · have ⟨g, pt⟩ := go g; exact ⟨g, fun K k => stop K ((next pt K).mpr k)⟩
  · have ⟨g, pt⟩ := back g; exact ⟨g, fun K k => stop K ((next pt K).mp k)⟩
  · have pt := (back g).2; rw [show Live v A t = Live w A t from funext fun n => propext (re_live re n)]; exact en pt (fun _ => id) e
end

/-- They agree on everything but on whose acts count. -/
structure Level (r q : Roll S) : Prop where
  has : r.has = q.has
  may : r.may = q.may
  clear : r.clear = q.clear
  said : r.said = q.said
  owner : r.owner = q.owner
theorem level_then {v : Signed S} (re : Resigned w v) {G : S → Prop} {asked : Who → Prop} {r q : Roll S} (h : Level r q) (n : S) : Level (r.then_ w G asked n) (q.then_ v G asked n) := by
  obtain ⟨a, b, c, k, s, o⟩ := r; obtain ⟨a', b', c', k', s', o'⟩ := q
  obtain ⟨h1, h2, h3, h4, h5⟩ := h; cases h1; cases h2; cases h3; cases h4; cases h5
  have wo : Works v G asked ⟨a, b, c, k', s, o⟩ n ↔ Works w G asked ⟨a, b, c, k, s, o⟩ n := re_works re (r := ⟨a, b, c, k, s, o⟩)
  have says : Level (Roll.says w ⟨a, b, c, k, s, o⟩ n) (Roll.says v ⟨a, b, c, k', s, o⟩ n) := by
    refine ⟨rfl, rfl, rfl, ?_, rfl⟩
    have ⟨_, by_, d, kn, _⟩ := re
    unfold Roll.says Stands; dsimp only; rw [by_, d]
    funext m; refine propext (or_congr .rfl (and_congr_right fun _ => not_congr (and_congr_right fun _ => and_congr_right fun _ => ⟨fun ⟨x, y⟩ => ⟨(kn n m ?_).mpr x, y⟩, fun ⟨x, y⟩ => ⟨(kn n m ?_).mp x, y⟩⟩)))
      <;> (intro e; rw [e] at y; revert y; cases w.does n <;> exact id)
  have with_ : ∀ {r q : Roll S}, Level r q → w.does n ≠ .nothing → Level (r.with_ w G asked n) (q.with_ v G asked n) := fun {r q} h ne => by
    have ⟨_, by_, d, kn, _⟩ := re
    have kk : ∀ m, v.knows m n ↔ w.knows m n := fun m => kn m n ne
    have own : ∀ {m q}, (w.does m = .out q ∧ v.knows n m) ↔ (w.does m = .out q ∧ w.knows n m) := fun {m q} => and_congr_right fun e => kn n m (by rw [e]; simp)
    have out : ∀ {m p}, (w.does m = .out p → v.knows n m → r.has p) ↔ (w.does m = .out p → w.knows n m → r.has p) := fun {m p} => imp_congr_right fun e => imp_congr_left (kn n m (by rw [e]; simp))
    have fav : ∀ {m p} {P : Prop}, ((w.does m).favours p → P ∧ v.knows n m) ↔ ((w.does m).favours p → P ∧ w.knows n m) := fun {m p P} =>
      imp_congr_right fun f => and_congr_right fun _ => kn n m (fun e => by rw [e] at f; exact f.elim nofun nofun)
    have los : ∀ {m p} {l : List Who}, (w.does m = .out p → v.knows n m → p ∉ l) ↔ (w.does m = .out p → w.knows n m → p ∉ l) := fun {m p l} => imp_congr_right fun e => imp_congr_left (kn n m (by rw [e]; simp))
    unfold Roll.with_; rw [d]; cases w.does n <;> constructor <;> simp only [by_, kk, out, fav, los, own, ← h.has, ← h.may, ← h.clear, ← h.said, ← h.owner]
  unfold Roll.then_
  by_cases x : Works w G asked ⟨a, b, c, k, s, o⟩ n
  · rw [ite_eq_left x, ite_eq_left (wo.mpr x)]; exact with_ says fun e => by unfold Works at x; rw [e] at x; exact x
  · rw [ite_eq_right x, ite_eq_right fun y => x (wo.mp y)]; exact says
theorem level_ends {v : Signed S} (re : Resigned w v) {G : S → Prop} (ch : ∀ n, G n → w.does n ≠ .nothing) {r q : Roll S} (h : Level r q) {e : Roll S} (x : Ends w r G e) : ∃ e', Ends v q G e' ∧ Level e e' := by
  obtain ⟨o, ho, rfl⟩ := x
  have af : ∀ {a b}, a ∈ o → b ∈ o → (v.after a b ↔ w.after a b) := fun {a b} ma mb => and_congr (re.knows a b (ch b ((ho.all b).mp mb))) (not_congr (re.knows b a (ch a ((ho.all a).mp ma))))
  refine ⟨_, ⟨o, ⟨ho.once, ho.all, ho.fits.imp_of_mem fun ma mb x y => x ((af ma mb).mp y)⟩, rfl⟩, ?_⟩
  rw [← h.has]
  have go : ∀ (o : List S) (r' q' : Roll S), Level r' q' → Level (o.foldl (Roll.then_ w G r.has) r') (o.foldl (Roll.then_ v G r.has) q') := fun o => by
    induction o with | nil => exact fun _ _ h => h | cons a o ih => exact fun r' q' h => ih _ _ (level_then re h a)
  exact go o r q h
/-- **Who manages, and whose the document is, does not go by what any ending lets stand**: the same can come out. -/
theorem level_last {v : Signed S} (re : Resigned w v) {s t : Point S} (l : Goes w A s t ∧ ∀ K, ¬ Next w A t K) {s' : Point S} (d : s'.done = s.done) (h : Level s.roll s'.roll) :
    ∃ t', (Goes v A s' t' ∧ ∀ K, ¬ Next v A t' K) ∧ Level t.roll t'.roll ∧ ∀ e, Ends w t.roll (Live w A t) e → ∃ e', Ends v t'.roll (Live v A t') e' ∧ Level e e' := by
  have live : ∀ {w v : Signed S} {t t' : Point S}, Resigned w v → t'.done = t.done → Level t.roll t'.roll → ∀ n, Live w A t n → Live v A t' n := fun {w v t t'} re d h n l => by
    have ⟨_, by_, dd, kn, _⟩ := re
    induction l with
    | on n here new change may => exact .on n here (d ▸ new) (dd ▸ change) (h.may ▸ may)
    | through n g here new change more lets heard ih =>
      have lets : v.lets g (v.by_ n) := by unfold Signed.lets at lets ⊢; rwa [dd, by_]
      exact .through n g here (d ▸ new) (dd ▸ change) ih lets ((kn n g more.change).mpr heard)
  have bef : ∀ {w v : Signed S} {t t' : Point S} {c y}, Resigned w v → t'.done = t.done → Level t.roll t'.roll → w.does c ≠ .nothing → w.does y ≠ .nothing → (Before w A (Live w A t) t.roll c y ↔ Before v A (Live v A t') t'.roll c y) := fun {w v t t' c y} re d h dc dy => by
    rw [show Live v A t' = Live w A t from funext fun n => propext ⟨live re.symm d.symm ⟨h.has.symm, h.may.symm, h.clear.symm, h.said.symm, h.owner.symm⟩ n, live re d h n⟩]
    have went : ∀ {c y}, w.does c ≠ .nothing → w.does y ≠ .nothing → ∀ p, Went w A p c y ↔ Went v A p c y := fun {c y} dc dy p =>
      exists_congr fun m => and_congr_right fun _ => and_congr (by rw [re.by_]) (and_congr (re.knows m c dc).symm (and_congr (not_congr (re.knows m y dy).symm) (by rw [re.own])))
    unfold Before Signed.after; rw [re_past re (fun _ l => l.change) dc, re_past re (fun _ l => l.change) dy, re.knows y c dc, re.knows c y dy, says_congr (r' := t'.roll) (fun p => by rw [h.has]) (fun p => by rw [h.owner]) (fun p _ => went dc dy p) fun p _ => went dy dc p]
  have Level.symm : ∀ {r q : Roll S}, Level r q → Level q r := fun h => ⟨h.has.symm, h.may.symm, h.clear.symm, h.said.symm, h.owner.symm⟩
  have first : ∀ {w v : Signed S} {t t' : Point S} {K : S → Prop}, Resigned w v → t'.done = t.done → Level t.roll t'.roll → First w A t K → First v A t' K := fun {w v t t' K} re d h k => by
    have ch : ∀ n, K n → v.does n ≠ .nothing := fun n kn => re.does ▸ (k.live n kn).change
    have lv := fun n => live re d h n; have lb := fun n => live re.symm d.symm (Level.symm h) n
    refine ⟨k.some, fun n kn => lv n (k.live n kn), fun c y kc ly ny => (bef re d h (k.live c kc).change (lb y ly).change).mp (k.before c y kc (lb y ly) ny),
      let ⟨e, x⟩ := k.can; let ⟨e', x', _⟩ := level_ends re (fun n kn => (k.live n kn).change) h x; ⟨e', x'⟩, fun e e' x x' p => ?_⟩
    obtain ⟨a, y, l⟩ := level_ends re.symm ch (Level.symm h) x; obtain ⟨a', y', l'⟩ := level_ends re.symm ch (Level.symm h) x'
    rw [l.has, l'.has, l.owner, l'.owner]; exact k.same a a' y y' p
  have next : ∀ {w v : Signed S} {t t' : Point S} {K : S → Prop}, Resigned w v → t'.done = t.done → Level t.roll t'.roll → Next w A t K → Next v A t' K := fun re d h k =>
    ⟨first re d h k.toFirst, fun K' k' => k.least K' (first re.symm d.symm (Level.symm h) k')⟩
  have fix : ∀ {t t' : Point S} {K : S → Prop}, Level t.roll t'.roll → First w A t K → Level (t.with_ w K).roll (t'.with_ v K).roll := fun {t t' K} h k => by
    have ch : ∀ n, K n → w.does n ≠ .nothing := fun n kn => (k.live n kn).change
    have ex : ∀ {P : Roll S → Prop}, (∀ {e e'}, Level e e' → (P e ↔ P e')) → ((∃ e, Ends w t.roll K e ∧ P e) ↔ ∃ e, Ends v t'.roll K e ∧ P e) := fun i =>
      ⟨fun ⟨e, x, p⟩ => let ⟨e', x', l⟩ := level_ends re ch h x; ⟨e', x', (i l).mp p⟩, fun ⟨e, x, p⟩ => let ⟨e', x', l⟩ := level_ends re.symm (fun n kn => re.does ▸ ch n kn) (Level.symm h) x; ⟨e', x', (i l).mp p⟩⟩
    have al : ∀ {P : Roll S → Prop}, (∀ {e e'}, Level e e' → (P e ↔ P e')) → ((∀ e, Ends w t.roll K e → P e) ↔ ∀ e, Ends v t'.roll K e → P e) := fun i =>
      ⟨fun a e x => let ⟨e', x', l⟩ := level_ends re.symm (fun n kn => re.does ▸ ch n kn) (Level.symm h) x; (i l).mpr (a e' x'), fun a e x => let ⟨e', x', l⟩ := level_ends re ch h x; (i l).mpr (a e' x')⟩
    refine ⟨funext fun p => propext (ex fun l => by rw [l.has]), funext fun m => propext (or_congr (al fun l => by rw [l.may]) (and_congr (by rw [h.may]) (ex fun l => by rw [l.may]))), funext fun p => funext fun m => propext (al fun l => by rw [l.clear]),
      funext fun m => propext (al fun l => by rw [l.said]), funext fun p => propext (ex fun l => by rw [l.owner])⟩
  obtain ⟨g, stop⟩ := l
  have : ∃ t', Goes v A s' t' ∧ t'.done = t.done ∧ Level t.roll t'.roll := by
    clear stop; induction g with
    | here => exact ⟨s', .here, d, h⟩
    | on t K _ k ih => obtain ⟨t', g', d', h'⟩ := ih; exact ⟨t'.with_ v K, .on t' K g' (next re d' h' k), by show (fun n => _ ∨ _) = fun n => _ ∨ _; rw [d'], fix h' k.toFirst⟩
  obtain ⟨t', g', d', h'⟩ := this
  refine ⟨t', ⟨g', fun K k => stop K (next re.symm d'.symm (Level.symm h') k)⟩, h', fun e x => ?_⟩
  obtain ⟨e', x', l⟩ := level_ends re (fun n l => l.change) h' x
  have eq : Live v A t' = Live w A t := funext fun n => propext ⟨live re.symm d'.symm (Level.symm h') n, live re d' h' n⟩
  exact ⟨e', eq ▸ x', l⟩
end Ecrdt.Equal
