import Row
/-! **What the rule keeps.** The wishes E1 to E6 of the brief, each said exactly and proved, for every history and any number of people.

    `Few` and `Grounded` are assumed of what is there: there are only so many signed things, and nobody can name one before it is there. Nothing else is assumed of anybody, unless
    a statement says so. -/
namespace Ecrdt.Equal
variable {S : Type} {w : Signed S} {A B F T : S → Prop} {first first' L : Who → Prop}

/-- **Nothing is open, and these manage.** This is what an application shows. -/
def Shows (w : Signed S) (A : S → Prop) (first L : Who → Prop) : Prop := ∀ X, Lists w A first X ↔ ∀ p, X p ↔ L p
/-- The same, and it is this person's. Where nobody chose an owner it is nobody's (`shown`). -/
def Shown (w : Signed S) (A : S → Prop) (first L own : Who → Prop) : Prop := (∃ e, Comes w A (start w first) e) ∧ ∀ e, Comes w A (start w first) e → e.has = L ∧ e.owner = own
/-- **Nobody waits for anybody.** Whatever was said has come about, or is over, whichever came first. -/
def Calm (w : Signed S) (A : S → Prop) (first : Who → Prop) : Prop := ∀ e, Comes w A (start w first) e → Quiet w e

theorem shown_list {own : Who → Prop} (h : Shown w A first L own) : Shows w A first L := fun X =>
  ⟨fun ⟨e, c, hx⟩ p => by rw [← hx p, (h.2 e c).1], fun hx => let ⟨e, c⟩ := h.1; ⟨e, c, fun p => by rw [(h.2 e c).1]; exact (hx p).symm⟩⟩
theorem comes_nobody (nobody : w.owner = none) {e : Roll S} (c : Comes w A (start w first) e) : ∀ p, ¬ e.owner p := by
  obtain ⟨t, g, _, x⟩ := c; exact ends_nobody (goes_nobody (start_nobody nobody first) g) x
theorem shown (nobody : w.owner = none) : Shows w A first L ↔ Shown w A first L fun _ => False := by
  refine ⟨fun h => ?_, shown_list⟩
  obtain ⟨e, c, _⟩ := (h L).mpr fun _ => .rfl
  exact ⟨⟨e, c⟩, fun e c => ⟨funext fun p => propext ((h e.has).mp ⟨e, c, fun _ => .rfl⟩ p), funext fun p => propext ⟨comes_nobody nobody c p, False.elim⟩⟩⟩
/-- Without an owner nobody hands anything over. -/
theorem nobody_hands {r : Roll S} {n : S} {p : Who} (h : ∀ p, ¬ r.owner p) (d : w.does n = .hand p) : ¬ Stands w r n := by
  unfold Stands; rw [d]; exact fun x => h _ x.2.2.1
theorem ends_no_hand {G : S → Prop} {r e : Roll S} (x : Ends w r G e) (ow : ∀ p, ¬ r.owner p) (h : ∀ m, r.said m → ∀ p, w.does m ≠ .hand p) : ∀ m, e.said m → ∀ p, w.does m ≠ .hand p := by
  have say : ∀ {n : S} {r' : Roll S}, (∀ p, ¬ r'.owner p) → (∀ m, r'.said m → ∀ p, w.does m ≠ .hand p) → ∀ m, (r'.says w n).said m → ∀ p, w.does m ≠ .hand p :=
    fun ow h m s p d => s.elim (fun s => nobody_hands ow (s.1 ▸ d) s.2) fun s => h m s.1 p d
  refine (ends_keeps (P := fun r => (∀ p, ¬ r.owner p) ∧ ∀ m, r.said m → ∀ p, w.does m ≠ .hand p) (fun n _ r' ⟨o, i⟩ x => ⟨?_, fun m s => ?_⟩) (fun n _ r' ⟨o, i⟩ => ⟨o, say o i⟩) ⟨ow, h⟩ x).2
  · unfold Works at x; intro p; unfold Roll.with_; split at x
    · exact o p
    · exact fun k => o p k.2
    · exact fun k => o p k.2
    · rename_i q d; have y := x.2; rw [d] at y; obtain ⟨_, m, _, k, _⟩ := y; exact absurd k (o _)
    · exact o p
  · unfold Roll.with_ at s; split at s <;> first | exact say o i m s | exact say o i m s.1
theorem goes_no_hand {s t : Point S} (ow : ∀ p, ¬ s.roll.owner p) (h : ∀ m, s.roll.said m → ∀ p, w.does m ≠ .hand p) (g : Goes w A s t) : ∀ m, t.roll.said m → ∀ p, w.does m ≠ .hand p := by
  induction g with
  | here => exact h
  | on u K g next ih => obtain ⟨e, x⟩ := next.can; exact fun m s => ends_no_hand x (goes_nobody ow g) ih m (s e x)
theorem goes_quiet (simple : w.Simple) {t : Point S} (g : Goes w A (start w first) t) : Quiet w t.roll :=
  fun m s => .inl ⟨simple.one, goes_no_hand (start_nobody simple.nobody first) (fun _ => False.elim) g m s⟩
/-- **Where one is enough and there is no owner nobody ever waits.** -/
theorem calm (simple : w.Simple) : Calm w A first := fun _ ⟨_, g, _, x⟩ m s =>
  .inl ⟨simple.one, ends_no_hand x (goes_nobody (start_nobody simple.nobody first) g) (goes_no_hand (start_nobody simple.nobody first) (fun _ => False.elim) g) m s⟩

theorem shown_rest {own : Who → Prop} (few : Few A) (ground : Grounded w A) (h : Shown w A first L own) : ∃ t, Goes w A (start w first) t ∧ (∀ n, ¬ Live w A t n) ∧ t.roll.has = L ∧ t.roll.owner = own := by
  obtain ⟨t, g, stop⟩ := exists_last (w := w) few (start w first)
  have sub : ∀ n, Live w A t n → A n := fun n l => l.here
  have one : ∀ e, Ends w t.roll (Live w A t) e → e.has = L ∧ e.owner = own := fun e x => h.2 e ⟨t, g, stop, x⟩
  have none : ∀ n, ¬ Live w A t n := fun n l => by
    have f : First w A t (Live w A t) := ⟨⟨n, l⟩, fun _ l => l, fun _ _ _ l nl => absurd l nl, exists_ends few ground sub _, fun e e' x x' p => by rw [(one e x).1, (one e x).2, (one e' x').1, (one e' x').2]; exact ⟨.rfl, .rfl⟩⟩
    obtain ⟨K, k⟩ := exists_next few f; exact stop K k
  exact ⟨t, g, none, one _ ((ends_none none).mpr rfl)⟩
theorem rest_comes {t : Point S} (g : Goes w A (start w first) t) (none : ∀ n, ¬ Live w A t n) {e : Roll S} : Comes w A (start w first) e ↔ e = t.roll := (comes_from g e).trans (comes_none none)
theorem rest_shown {t : Point S} (g : Goes w A (start w first) t) (none : ∀ n, ¬ Live w A t n) : Shown w A first t.roll.has t.roll.owner :=
  ⟨⟨_, (rest_comes g none).mpr rfl⟩, fun e c => by rw [(rest_comes g none).mp c]; exact ⟨rfl, rfl⟩⟩
theorem shows_rest (nobody : w.owner = none) (few : Few A) (ground : Grounded w A) (h : Shows w A first L) : ∃ t, Goes w A (start w first) t ∧ (∀ n, ¬ Live w A t n) ∧ t.roll.has = L :=
  let ⟨t, g, n, l, _⟩ := shown_rest few ground ((shown nobody).mp h); ⟨t, g, n, l⟩
theorem rest_shows {t : Point S} (g : Goes w A (start w first) t) (none : ∀ n, ¬ Live w A t n) : Shows w A first t.roll.has := shown_list (rest_shown g none)

/-! ## E1. Whoever manages may do all that any other manager may -/

/-- Everybody has heard everything and nothing is open. Then the next change does what it says exactly if whoever makes it is on the list, and nothing else happens. Who they
    are, when they joined and who let them in makes no difference: nobody asks. (Where it takes several, see `Several`.) -/
theorem equal (simple : w.Simple) (few : Few A) {v : S} (aft : ∀ n, A n → w.after v n) (one : ∀ l, w.does v ≠ .these l) (h : Shows w A first L) :
    Shows w (Both A (· = v)) first (Plain w v L) := fun X => by
  rw [talk simple few one aft X]
  constructor
  · rintro ⟨Y, y, hx⟩; have : Y = L := funext fun p => propext ((h Y).mp y p); subst this; exact hx
  · exact fun hx => ⟨L, (h L).mpr fun _ => .rfl, hx⟩
/-- Any of them lets in anybody. -/
theorem lets_in (simple : w.Simple) (few : Few A) {v : S} {q : Who} (aft : ∀ n, A n → w.after v n) (h : Shows w A first L) (on : L (w.by_ v)) (d : w.does v = .in_ q) :
    Shows w (Both A (· = v)) first fun p => L p ∨ p = q := by
  have := equal simple few aft (by rw [d]; simp) h
  have e : Plain w v L = fun p => L p ∨ p = q := funext fun p => by unfold Plain; rw [d]; simp [on]
  rwa [e] at this
/-- Any of them puts out anybody, also whoever let them in, whoever began the document, and themselves, as long as one is left. **Everybody else stays**, whoever had let them in (E3). -/
theorem puts_out (simple : w.Simple) (few : Few A) {v : S} {q : Who} (aft : ∀ n, A n → w.after v n) (h : Shows w A first L) (on : L (w.by_ v)) (d : w.does v = .out q) (left : ∃ o, o ≠ q ∧ L o) :
    Shows w (Both A (· = v)) first fun p => L p ∧ p ≠ q := by
  have := equal simple few aft (by rw [d]; simp) h
  have e : Plain w v L = fun p => L p ∧ p ≠ q := funext fun p => by unfold Plain; rw [d]; simp [on, left]
  rwa [e] at this
/-- **And nobody else can do anything**, whatever the application chose. -/
theorem others_cannot {own : Who → Prop} (few : Few A) {v : S} (aft : ∀ n, A n → w.after v n) (one : ∀ l, w.does v ≠ .these l) (h : Shown w A first L own) (off : ¬ L (w.by_ v)) :
    Shown w (Both A (· = v)) first L own := by
  have key : ∀ e, Comes w A (start w first) e → e.then_ w (fun _ => False) e.has v = e := by
    intro e c; refine then_idle one fun _ m => off ?_
    rw [← (h.2 e c).1]; obtain ⟨t, g, _, x⟩ := c; exact ends_tidy (goes_tidy (start_tidy first) g) x v m
  have m := fun X => one_more (w := w) few (first := first) one aft X
  obtain ⟨e, c⟩ := h.1
  have ⟨e', c', _⟩ := (m fun _ _ => True).mpr ⟨e, c, trivial⟩
  refine ⟨⟨e', c'⟩, fun d cd => ?_⟩
  obtain ⟨e, c, x⟩ := (m fun a b => a = d.has ∧ b = d.owner).mp ⟨d, cd, rfl, rfl⟩
  simp only [key e c] at x; rw [← x.1, ← x.2]; exact h.2 e c

/-! ## E2. The present list is enough -/

theorem today_twin (fo : Follows w A F) {t : Point S} (g : Goes w A (start w first) t) (none : ∀ n, ¬ Live w A t n) (quiet : Quiet w t.roll) : Twin w A F t (opening w t.roll.has t.roll.owner) :=
  twin_here fo (fun f ff => ⟨goes_full (fun n a => (fo n f a ff).1) (start_full first f) g, goes_own (fun n a => fo n f a ff) (show Own w (start w first).roll f from Iff.rfl) g⟩) (goes_done g) none
    (goes_said (fun _ => False.elim) g) quiet
/-- **It goes on as if the document had begun today, with the people on the list**, and with whoever owns it now. Whatever people sign from now on (`F`), in any order and also apart from each
    other, as long as each of them had heard everything there was. Where it takes several, nobody may be waiting for a second word: what waits belongs to the present state, like what is open. -/
theorem from_today {own : Who → Prop} (fewA : Few A) (fewF : Few F) (ground : Grounded w A) (h : Shown w A first L own) (quiet : Calm w A first) (fo : Follows w A F) (X : (Who → Prop) → (Who → Prop) → Prop) :
    (∃ e, Comes w (Both A F) (start w first) e ∧ X e.has e.owner) ↔ ∃ e, Comes w F (opening w L own) e ∧ X e.has e.owner := by
  obtain ⟨t, g, none, rfl, rfl⟩ := shown_rest fewA ground h
  exact (exists_congr fun e => and_congr_left fun _ => comes_from (goes_more fo g) e).trans (twin_lists' fewF fo (today_twin fo g none (quiet _ ((rest_comes g none).mpr rfl))) X)
/-- The same for whether what they do counts. -/
theorem from_today_acts {own : Who → Prop} (fewA : Few A) (fewF : Few F) (ground : Grounded w A) (h : Shown w A first L own) (quiet : Calm w A first) (fo : Follows w A F) {m : S} (fm : F m) :
    Stays w (Both A F) first m ↔ StaysFrom w F (opening w L own) m := by
  obtain ⟨t, g, none, rfl, rfl⟩ := shown_rest fewA ground h
  exact (stays_from (goes_more fo g) m).trans (twin_stays fewF fo (today_twin fo g none (quiet _ ((rest_comes g none).mpr rfl))) fm)
/-- **Two histories that show the same list, and the same owner, have the same future**, whatever became of whom before. `F` names what there was in both, so that the same words can follow either. -/
theorem same_future {own : Who → Prop} (fewA : Few A) (fewB : Few B) (fewF : Few F) (groundA : Grounded w A) (groundB : Grounded w B) (a : Shown w A first L own) (b : Shown w B first' L own)
    (qa : Calm w A first) (qb : Calm w B first') (foA : Follows w A F) (foB : Follows w B F) (X : (Who → Prop) → (Who → Prop) → Prop) :
    (∃ e, Comes w (Both A F) (start w first) e ∧ X e.has e.owner) ↔ ∃ e, Comes w (Both B F) (start w first') e ∧ X e.has e.owner :=
  (from_today fewA fewF groundA a qa foA X).trans (from_today fewB fewF groundB b qb foB X).symm
theorem start_simple (nobody : w.owner = none) (L : Who → Prop) : start w L = opening w L fun _ => False := by
  unfold start; congr 1; funext p; rw [nobody]; simp
/-- Where one is enough and there is no owner, that is all: nothing else about the past has to be known. -/
theorem today (simple : w.Simple) (fewA : Few A) (fewF : Few F) (ground : Grounded w A) (h : Shows w A first L) (fo : Follows w A F) (X : Who → Prop) :
    Lists w (Both A F) first X ↔ Lists w F L X := by
  unfold Lists; rw [start_simple simple.nobody L]; exact from_today fewA fewF ground ((shown simple.nobody).mp h) (calm simple) fo fun h _ => ∀ p, h p ↔ X p
theorem today_acts (simple : w.Simple) (fewA : Few A) (fewF : Few F) (ground : Grounded w A) (h : Shows w A first L) (fo : Follows w A F) {m : S} (fm : F m) :
    Stays w (Both A F) first m ↔ Stays w F L m := by
  unfold Stays; rw [start_simple simple.nobody L]; exact from_today_acts fewA fewF ground ((shown simple.nobody).mp h) (calm simple) fo fm
theorem present_list (simple : w.Simple) (fewA : Few A) (fewB : Few B) (fewF : Few F) (groundA : Grounded w A) (groundB : Grounded w B) (a : Shows w A first L) (b : Shows w B first' L)
    (foA : Follows w A F) (foB : Follows w B F) (X : Who → Prop) : Lists w (Both A F) first X ↔ Lists w (Both B F) first' X :=
  (today simple fewA fewF groundA a foA X).trans (today simple fewB fewF groundB b foB X).symm
theorem present_acts (simple : w.Simple) (fewA : Few A) (fewB : Few B) (fewF : Few F) (groundA : Grounded w A) (groundB : Grounded w B) (a : Shows w A first L) (b : Shows w B first' L)
    (foA : Follows w A F) (foB : Follows w B F) {m : S} (fm : F m) : Stays w (Both A F) first m ↔ Stays w (Both B F) first' m :=
  (today_acts simple fewA fewF groundA a foA fm).trans (today_acts simple fewB fewF groundB b foB fm).symm

/-! ## E4. The same evidence gives the same answer, and out goes before in -/

theorem same_evidence (e : ∀ n, A n ↔ B n) (X : Who → Prop) : Lists w A first X ↔ Lists w B first X := by rw [show A = B from funext fun n => propext (e n)]

/-! ## E5. Somebody who is out cannot come back with statements that claim to be older -/

/-- **Those who are asked have said `P`, and not enough of them can say `Q`.** Either an honest owner has said it (`H` are the honest people). Or more than half have said it, whoever they are, and those who are not
    honest, or have said `Q` as well, are not more than half, or are one alone. That is where there is no owner, or where the owner has said `P` too, whoever they are, or is honest and has said nothing yet. Then
    they are not counted.

    So two are enough of two, if both have confirmed it, and one of them may lie later. -/
def Firm (r : Roll S) (H P Q : Who → Prop) : Prop :=
  ((∃ o, r.owner o) ∧ ∀ o, r.owner o → H o ∧ P o ∧ ¬ Q o) ∨ (∀ o, r.owner o → P o ∨ H o ∧ ¬ Q o) ∧ Most (Voices r r.has P) P ∧ ¬ Most (Voices r r.has P) fun p => Q p ∨ ¬ H p
/-- More than half who are honest are enough. -/
theorem Firm.more {r : Roll S} {H P Q : Who → Prop} (own : ∀ o, r.owner o → P o ∨ H o ∧ ¬ Q o) (h : Most (Voices r r.has P) fun p => H p ∧ P p ∧ ¬ Q p) : Firm r H P Q :=
  .inr ⟨own, h.mono fun _ _ x => x.2.1, fun k => let ⟨_, _, x, y⟩ := h.meet k; y.elim x.2.2 fun n => n x.1⟩
/-- And they go on saying it, whatever turns up later. -/
theorem Firm.says {r : Roll S} {H P Q P' Q' : Who → Prop} (single : Single r) (h : Firm r H P Q) (p : ∀ p, P p → P' p) (q : ∀ p, H p → ¬ Q p → ¬ Q' p) : Says r P' Q' := by
  rcases h with ⟨a, b⟩ | ⟨a, b, c⟩
  · exact .inl ⟨a, fun o x => ⟨p o (b o x).2.1, q o (b o x).1 (b o x).2.2⟩⟩
  · by_cases s : Sure r.owner P' Q'
    · exact .inl s
    · have e : Voices r r.has (fun p => P' p ∨ Q' p) = Voices r r.has P := funext fun u => propext (and_congr_right fun _ =>
        ⟨fun h x => (a u x).elim id fun ⟨hu, nq⟩ => absurd ⟨⟨u, x⟩, fun v y => by rw [single v u y x]; exact ⟨(h x).resolve_right (q u hu nq), q u hu nq⟩⟩ s, fun h x => .inl (p u (h x))⟩)
      refine .inr ⟨fun ⟨⟨o, x⟩, y⟩ => (a o x).elim (fun h => (y o x).2 (p o h)) fun h => q o h.1 h.2 (y o x).1, ?_, fun k => c ?_⟩
      · rw [e]; exact b.mono fun u _ => p u
      · rw [e] at k; exact k.mono fun u _ x => Classical.byContradiction fun no => q u (Classical.not_not.mp fun n => no (.inr n)) (fun n => no (.inl n)) x
theorem Firm.most {r : Roll S} {H P : Who → Prop} (nobody : ∀ p, ¬ r.owner p) (h : Most r.has fun p => H p ∧ P p) : Firm r H P fun _ => False :=
  .more (fun o x => absurd x (nobody o)) (by rw [voices_nobody nobody]; exact h.mono fun _ _ h => ⟨h.1, h.2, id⟩)
theorem Firm.own {r : Roll S} {H P : Who → Prop} {o : Who} (own : ∀ p, r.owner p ↔ p = o) (h : H o) (p : P o) : Firm r H P fun _ => False :=
  .inl ⟨⟨o, (own o).mpr rfl⟩, fun q x => by rw [(own q).mp x]; exact ⟨h, p, id⟩⟩
/-- **Confirmed**, from the point `t` on, with `Z` true of how things stand in the end. Something comes next (`K`) that those who are asked at `t` have confirmed, and who are honest (`H`):
    each of them has signed something that names it, and where something else was signed apart from it, they had heard of this first. And whatever part of that is taken first, the
    same can be said from there. If people made their changes one after the other, all this says is that more than half of those who managed then have confirmed each
    (`in_a_row`), or the owner.

    As long as somebody manages alone, nobody else can confirm anything (`alone`). They have to be honest, and what they changed while they were alone has to come one after the
    other. Whoever is let in later, and turns bad, names how they got in, and so all that came before it. -/
inductive Confirmed (w : Signed S) (A : S → Prop) (H : Who → Prop) (Z : Roll S → Prop) : Point S → Prop where
  | all (t) (none : ∀ n, ¬ Live w A t n) (so : Z t.roll) : Confirmed w A H Z t
  | next (t) (K : S → Prop) (some : ∃ n, K n) (live : ∀ n, K n → Live w A t n) (can : ∃ e, Ends w t.roll K e)
      (same : ∀ e e', Ends w t.roll K e → Ends w t.roll K e' → ∀ p, (e.has p ↔ e'.has p) ∧ (e.owner p ↔ e'.owner p))
      (yes : ∀ c, K c → Firm t.roll H (fun p => ∃ m, A m ∧ w.by_ m = p ∧ w.knows m c ∧ w.own m) fun _ => False)
      (rest : ∀ c y, K c → Live w A t y → ¬ K y → w.after y c ∨ ¬ Past w (Live w A t) y c ∧ ¬ Past w (Live w A t) c y ∧ Firm t.roll H (Went w A · c y) (Went w A · y c))
      (then_ : ∀ K', (∃ n, K' n) → (∀ n, K' n → K n) → Confirmed w A H Z (t.with_ w K')) : Confirmed w A H Z t
  | alone (t) (a : Who) (only : ∀ p, t.roll.has p → p = a) (honest : H a) (c : S) (live : Live w A t c) (rest : ∀ y, Live w A t y → y ≠ c → w.after y c)
      (then_ : Confirmed w A H Z (t.with_ w (· = c))) : Confirmed w A H Z t
theorem Confirmed.weaken {H : Who → Prop} {Z Z' : Roll S → Prop} {t : Point S} (h : Confirmed w A H Z t) (i : ∀ r, Z r → Z' r) : Confirmed w A H Z' t := by
  induction h with
  | all t none so => exact .all t none (i _ so)
  | next t K some live can same yes rest _ ih => exact .next t K some live can same yes rest ih
  | alone t a only honest c live rest _ ih => exact .alone t a only honest c live rest ih

/-- **What is confirmed stays fixed, whatever turns up later.** `T` is what turns up: anything at all, by anybody, naming whatever they like, but nobody had heard of it before.
    What honest people signed among it names all that was there. (And whoever names all that was there stands as they would without it.) -/
theorem stays_fixed {H : Who → Prop} {Z : Roll S → Prop} (few : Few (Both A T)) {s : Point S} (con : Confirmed w A H Z s) (new : ∀ n m, A n → T m → ¬ w.knows n m)
    (honest : ∀ m, T m → H (w.by_ m) → ∀ n, A n → w.knows m n) (tidy : Tidy w s.roll) (single : Single s.roll) : ∃ t, Goes w (Both A T) s t ∧ Z t.roll ∧ (∀ n, ¬ Live w A t n) ∧ (∀ n, t.done n → s.done n ∨ A n) ∧
      ∀ m, (∀ n, A n → w.after m n) → Full w s.roll m → Own w s.roll m → Full w t.roll m ∧ Own w t.roll m := by
  -- one step more, whichever it was
  have step : ∀ {t : Point S} {K K' : S → Prop} {u : Point S}, (∀ n, K n → Live w A t n) → (∀ n, K' n → K n) → Next w (Both A T) t K' →
      (Goes w (Both A T) (t.with_ w K') u ∧ Z u.roll ∧ (∀ n, ¬ Live w A u n) ∧ (∀ n, u.done n → (t.with_ w K').done n ∨ A n) ∧
        ∀ m, (∀ n, A n → w.after m n) → Full w (t.with_ w K').roll m → Own w (t.with_ w K').roll m → Full w u.roll m ∧ Own w u.roll m) →
      Goes w (Both A T) t u ∧ Z u.roll ∧ (∀ n, ¬ Live w A u n) ∧ (∀ n, u.done n → t.done n ∨ A n) ∧
        ∀ m, (∀ n, A n → w.after m n) → Full w t.roll m → Own w t.roll m → Full w u.roll m ∧ Own w u.roll m := by
    rintro t K K' u live sub k' ⟨g, h1, h2, h3, h4⟩
    have a : ∀ n, K' n → A n := fun n k => (live n (sub n k)).here
    exact ⟨(Goes.on t K' .here k').trans g, h1, h2, fun n d => (h3 n d).elim (fun d => d.imp id (a n)) .inr,
      fun m km f o => h4 m km (fix_full k'.toFirst (fun n k => (km n (a n k)).1) f) (fix_own k'.toFirst (fun n k => km n (a n k)) o)⟩
  induction con with
  | all t none list => exact ⟨t, .here, list, none, fun _ d => .inl d, fun _ _ f o => ⟨f, o⟩⟩
  | next t K some live can same yes rest _ ih =>
    have f : First w (Both A T) t K := by
      refine ⟨some, fun n k => live_more (live n k), fun c y kc ly ny => ?_, can, same⟩
      have ac := (live c kc).here
      rcases ly.here with ay | ty
      · rcases rest c y kc (live_back new ly ay) ny with a | ⟨a, b, c1⟩
        · exact .inl a
        · refine .inr (.inr ⟨fun p => a ((past_same new ay).mp p), fun p => b ((past_same new ac).mp p), c1.says single (fun p h => h.imp fun m h => ⟨.inl h.1, h.2⟩) fun p hp no ⟨m, hm, bm, k, nk⟩ => ?_⟩)
          rcases hm with am | tm
          · exact no ⟨m, am, bm, k, nk⟩
          · exact nk.1 (honest m tm (bm ▸ hp) c ac)
      · have ncy : ¬ Past w (Live w (Both A T) t) c y := fun p => p.no new (fun _ l => l.here) ac ty
        by_cases kyc : Past w (Live w (Both A T) t) y c
        · exact .inr (.inl ⟨kyc, ncy⟩)
        · refine .inr (.inr ⟨kyc, ncy, (yes c kc).says single (fun p ⟨m, am, bm, k, ow⟩ => ⟨m, .inl am, bm, k, new m y am ty, ow⟩) fun p hp _ ⟨m, hm, bm, k, nk⟩ => ?_⟩)
          rcases hm with am | tm
          · exact new m y am ty k
          · exact nk.1 (honest m tm (bm ▸ hp) c ac)
    obtain ⟨K', k'⟩ := exists_next few f
    obtain ⟨u, h⟩ := ih K' k'.some (k'.least K f) (fix_tidy tidy k'.toFirst) (fix_single single k'.toFirst)
    exact ⟨u, step live (k'.least K f) k' h⟩
  | alone t a only ha c live rest _ ih =>
    have ac := live.here
    -- whatever can matter names `c`, because it names how its maker got in
    have knows : ∀ y, Live w (Both A T) t y → Past w (Live w (Both A T) t) y c := by
      have old : ∀ y, Live w (Both A T) t y → A y → w.knows y c := fun y l ay => by
        by_cases e : y = c
        · exact e ▸ w.self y
        · exact (rest y (live_back new l ay) e).1
      intro y l
      induction l with
      | on y here fresh change may =>
        rcases here with ay | ty
        · exact .own _ _ (old y (.on y (.inl ay) fresh change may) ay)
        · exact .own _ _ (honest y ty (only _ (tidy y may) ▸ ha) c ac)
      | through y g here fresh change more lets heard ih => exact .by_ y g c heard more ih
    have f : First w (Both A T) t (· = c) := by
      refine ⟨⟨c, rfl⟩, fun n e => e ▸ live_more live, fun c' y e ly ny => ?_, ⟨_, (ends_one _).mpr rfl⟩, fun e e' x x' p => by rw [(ends_one e).mp x, (ends_one e').mp x']; exact ⟨.rfl, .rfl⟩⟩
      rw [show c' = c from e]
      rcases ly.here with ay | ty
      · exact .inl (rest y (live_back new ly ay) ny)
      · exact .inr (.inl ⟨knows y ly, fun p => p.no new (fun _ l => l.here) ac ty⟩)
    obtain ⟨K', k'⟩ := exists_next few f
    have sub := k'.least _ f
    have eK : K' = (· = c) := funext fun n => propext ⟨sub n, fun e => let ⟨m, km⟩ := k'.some; (e.trans (sub m km).symm) ▸ km⟩
    subst eK
    obtain ⟨u, h⟩ := ih (fix_tidy tidy k'.toFirst) (fix_single single k'.toFirst)
    exact ⟨u, step (K := (· = c)) (fun n e => (show n = c from e) ▸ live) (fun _ e => e) k' h⟩
/-- **E5.** All was confirmed, and `L` is the list. Then nothing that people sign who are not on it changes anything: not Mallory, who was put out a year ago and says that he had
    not heard, not his friends who were on it once, and nobody whom any of them invents, however many statements they make. -/
theorem out_is_out {H : Who → Prop} (few : Few (Both A T)) (con : Confirmed w A H (·.has = L) (start w first)) (new : ∀ n m, A n → T m → ¬ w.knows n m)
    (honest : ∀ m, T m → H (w.by_ m) → ∀ n, A n → w.knows m n) (out : ∀ m, T m → ¬ L (w.by_ m)) : Shows w (Both A T) first L := by
  obtain ⟨t, g, hl, none, _⟩ := stays_fixed few con new honest (start_tidy first) (start_single first)
  have tidy := goes_tidy (start_tidy first) g
  have none' : ∀ n, ¬ Live w (Both A T) t n := by
    intro n l
    induction l with
    | on n here fresh change may =>
      rcases here with a | b
      · exact none n (.on n a fresh change may)
      · exact out n b (hl ▸ tidy n may)
    | through _ _ _ _ _ _ _ _ ih => exact ih
  exact hl ▸ rest_shows g none'
/-- What somebody else had not heard of cannot matter. -/
theorem still_out {H : Who → Prop} {own : Who → Prop} (few : Few (Both A T)) (con : Confirmed w A H (fun r => r.has = L ∧ r.owner = own) (start w first)) (new : ∀ n m, A n → T m → ¬ w.knows n m)
    (honest : ∀ m, T m → H (w.by_ m) → ∀ n, A n → w.knows m n) (out : ∀ m, T m → ¬ L (w.by_ m)) : Shown w (Both A T) first L own := by
  obtain ⟨t, g, ⟨hl, ho⟩, none, _⟩ := stays_fixed few con new honest (start_tidy first) (start_single first)
  have tidy := goes_tidy (start_tidy first) g
  have none' : ∀ n, ¬ Live w (Both A T) t n := by
    intro n l
    induction l with
    | on n here fresh change may =>
      rcases here with a | b
      · exact none n (.on n a fresh change may)
      · exact out n b (hl ▸ tidy n may)
    | through _ _ _ _ _ _ _ _ ih => exact ih
  exact hl ▸ ho ▸ rest_shown g none'
/-- One thing that is fixed by itself does what it does when it is read. -/
theorem fix_one (r : Roll S) (c : S) : r.fix w (· = c) = r.then_ w (· = c) r.has c := by
  have all : ∀ {P : Roll S → Prop}, (∀ e, Ends w r (· = c) e → P e) ↔ P (r.then_ w (· = c) r.has c) := ⟨fun h => h _ ((ends_one _).mpr rfl), fun h e x => (ends_one e).mp x ▸ h⟩
  have ex : ∀ {P : Roll S → Prop}, (∃ e, Ends w r (· = c) e ∧ P e) ↔ P (r.then_ w (· = c) r.has c) := ⟨fun ⟨e, x, h⟩ => (ends_one e).mp x ▸ h, fun h => ⟨_, (ends_one _).mpr rfl, h⟩⟩
  unfold Roll.fix; simp only [all, ex]
  have : ∀ {a b : Prop}, (a ∨ b ∧ a) = a := propext ⟨fun h => h.elim id And.right, .inl⟩
  simp only [this]
/-- Read alone. -/
noncomputable def Roll.step (w : Signed S) (r : Roll S) (c : S) : Roll S := r.then_ w (· = c) r.has c
/-- **For changes that were made one after the other**, as almost all are, `Confirmed` says just this: each was confirmed by those who were asked when it was made, and who are honest. Or one person
    managed alone, and is honest. -/
theorem in_a_row_all {H : Who → Prop} : ∀ (cs : List S) (t : Point S), (∀ c ∈ cs, A c ∧ ¬ t.done c ∧ w.does c ≠ .nothing ∧ ∀ l, w.does c ≠ .these l) → cs.Pairwise (fun a b => w.after b a) →
    (∀ n, Live w A t n → n ∈ cs) → (∀ a c b, cs = a ++ c :: b → let r := a.foldl (Roll.step w) t.roll
      Firm r H (fun p => ∃ m, A m ∧ w.by_ m = p ∧ w.knows m c ∧ w.own m) (fun _ => False) ∨ ∃ p, H p ∧ ∀ q, r.has q → q = p) →
    Confirmed w A H (· = cs.foldl (Roll.step w) t.roll) t
  | [], t, _, _, live, _ => .all t (fun n l => by cases live n l) rfl
  | c :: cs, t, is, row, live, conf => by
    have ⟨ac, nc, dc, one⟩ := is c (.head _)
    have row := List.pairwise_cons.mp row
    rw [List.foldl_cons]
    by_cases lc : Live w A t c
    · have rest : ∀ y, Live w A t y → y ≠ c → w.after y c := fun y ly ny => row.1 y ((List.mem_cons.mp (live y ly)).resolve_left ny)
      have hasc : (t.with_ w (· = c)).roll = t.roll.step w c := fix_one ..
      have f : First w A t (· = c) := ⟨⟨c, rfl⟩, fun n e => e ▸ lc, fun n y e ly ny => .inl (e ▸ rest y ly ny),
        ⟨_, (ends_one _).mpr rfl⟩, fun e e' x x' p => by rw [(ends_one e).mp x, (ends_one e').mp x']; exact ⟨.rfl, .rfl⟩⟩
      have more : Confirmed w A H (· = cs.foldl (Roll.step w) (t.roll.step w c)) (t.with_ w (· = c)) := by
        rw [← hasc]
        refine in_a_row_all cs _ (fun d m => ?_) row.2 (fun n l => ?_) fun a d b e => ?_
        · have := is d (.tail _ m); exact ⟨this.1, fun h => h.elim this.2.1 fun e => (row.1 d m).2 (e ▸ w.self d), this.2.2⟩
        · exact (List.mem_cons.mp (live n (live_less f.live f.can l))).resolve_left fun e => l.new (.inr e)
        · rw [hasc]; exact conf (c :: a) d b (by rw [e]; rfl)
      rcases conf [] c cs rfl with yes | ⟨p, hp, only⟩
      · refine .next t (· = c) ⟨c, rfl⟩ (fun n e => e ▸ lc) f.can f.same (fun n e => e ▸ yes) (fun n y e ly ny => .inl (e ▸ rest y ly ny)) fun K' some sub => ?_
        have eK : K' = (· = c) := funext fun n => propext ⟨sub n, fun e => let ⟨m, km⟩ := some; (e.trans (sub m km).symm) ▸ km⟩
        exact eK ▸ more
      · exact .alone t p only hp c lc rest more
    · have same : t.roll.step w c = t.roll := then_idle one fun _ m => lc (.on c ac nc dc m)
      rw [same]
      refine in_a_row_all cs t (fun d m => is d (.tail _ m)) row.2 (fun n l => (List.mem_cons.mp (live n l)).resolve_left fun e => lc (e ▸ l)) fun a d b e => ?_
      have := conf (c :: a) d b (by rw [e]; rfl); rwa [List.foldl_cons, same] at this
theorem steps_plain (simple : w.takes ≤ 1) : ∀ (cs : List S) (r : Roll S), (∀ p, ¬ r.owner p) → (∀ c ∈ cs, ∀ l, w.does c ≠ .these l) → cs.Pairwise (fun a b => w.after b a) → (∀ c ∈ cs, Full w r c) →
    (cs.foldl (Roll.step w) r).has = cs.foldl (fun L v => Plain w v L) r.has ∧ ∀ p, ¬ (cs.foldl (Roll.step w) r).owner p
  | [], _, no, _, _, _ => ⟨rfl, no⟩
  | c :: cs, r, no, one, row, full => by
    have row := List.pairwise_cons.mp row
    have := steps_plain simple cs (r.step w c) (ends_nobody no ((ends_one _).mpr rfl)) (fun d m => one d (.tail _ m)) row.2 fun d m => then_full (row.1 d m).1 (full d (.tail _ m))
    have e : (r.step w c).has = Plain w c r.has := funext fun p => propext (then_plain simple no (one c (.head _)) (full c (.head _)) p)
    rw [List.foldl_cons, List.foldl_cons, ← e]; exact this
/-- The same where one is enough and there is no owner: of those who managed when a change was made, more than half are honest and have signed something that names it. Or one person managed alone,
    and is honest. -/
theorem in_a_row {H : Who → Prop} (simple : w.takes ≤ 1) (cs : List S) (t : Point S) (no : ∀ p, ¬ t.roll.owner p) (is : ∀ c ∈ cs, A c ∧ ¬ t.done c ∧ w.does c ≠ .nothing ∧ ∀ l, w.does c ≠ .these l)
    (row : cs.Pairwise (fun a b => w.after b a)) (live : ∀ n, Live w A t n → n ∈ cs) (full : ∀ c ∈ cs, Full w t.roll c)
    (conf : ∀ a c b, cs = a ++ c :: b → let L := a.foldl (fun L v => Plain w v L) t.roll.has
      Most L (fun p => H p ∧ ∃ m, A m ∧ w.by_ m = p ∧ w.knows m c ∧ w.own m) ∨ ∃ p, H p ∧ ∀ q, L q → q = p) :
    Confirmed w A H (·.has = cs.foldl (fun L v => Plain w v L) t.roll.has) t := by
  have part : ∀ a b, cs = a ++ b → (a.foldl (Roll.step w) t.roll).has = a.foldl (fun L v => Plain w v L) t.roll.has ∧ ∀ p, ¬ (a.foldl (Roll.step w) t.roll).owner p := fun a b e =>
    steps_plain simple a t.roll no (fun c m => (is c (e ▸ List.mem_append_left _ m)).2.2.2) (List.pairwise_append.mp (e ▸ row)).1 fun c m => full c (e ▸ List.mem_append_left _ m)
  refine (in_a_row_all cs t is row live fun a c b e => ?_).weaken fun r e => by rw [e]; exact (part cs [] (by simp)).1
  have ⟨h, o⟩ := part a _ e
  have := conf a c b e
  dsimp only at this ⊢; rw [← h] at this; exact this.imp (Firm.most o) id
/-- **Mallory, a year later.** Alice, Bob, Carol and Mallory manage. Alice puts him out (`x`), and Bob and Carol have signed something since (`b`, `c`). Then whatever he and anybody else signs who
    is not one of the three, the three manage, and nobody else does. -/
theorem a_year_later (simple : w.Simple) {alice bob carol mallory : Who} (four : [alice, bob, carol, mallory].Nodup) {x b c : S} (dx : w.does x = .out mallory) (db : w.does b = .nothing) (dc : w.does c = .nothing)
    (bx : w.by_ x = alice) (bb : w.by_ b = bob) (bc : w.by_ c = carol) (kb : w.knows b x) (kc : w.knows c x) (few : Few T) (new : ∀ m, T m → ¬ w.knows x m ∧ ¬ w.knows b m ∧ ¬ w.knows c m)
    (his : ∀ m, T m → w.by_ m ∉ [alice, bob, carol]) (they : w.own x ∧ w.own b ∧ w.own c) : Shows w (Both (fun n => n = x ∨ n = b ∨ n = c) T) (· ∈ [alice, bob, carol, mallory]) (· ∈ [alice, bob, carol]) := by
  simp only [List.nodup_cons, List.mem_cons, List.not_mem_nil, or_false, not_or, not_false_eq_true, List.nodup_nil, and_true] at four
  obtain ⟨⟨h1, h2, h3⟩, ⟨h4, h5⟩, h6⟩ := four
  let A : S → Prop := fun n => n = x ∨ n = b ∨ n = c
  have pl : [x].foldl (fun L v => Plain w v L) (· ∈ [alice, bob, carol, mallory]) = (· ∈ [alice, bob, carol]) := by
    funext p; show Plain w x _ p = _; unfold Plain; rw [dx, bx]
    simp only [List.mem_cons, List.not_mem_nil, or_false, true_or, true_and, eq_iff_iff]
    have : ∃ o, o ≠ mallory ∧ (o = alice ∨ o = bob ∨ o = carol ∨ o = mallory) := ⟨alice, h3, .inl rfl⟩
    simp only [this, and_true]
    exact ⟨fun ⟨a, n⟩ => a.imp id (Or.imp id fun a => a.resolve_right n), fun a => ⟨a.imp id (Or.imp id .inl), fun e => by subst e; rcases a with a | a | a <;> simp_all⟩⟩
  have con := in_a_row (w := w) (A := A) (H := (· ∈ [alice, bob, carol])) simple.one [x] (start w (· ∈ [alice, bob, carol, mallory])) (start_nobody simple.nobody _) (by simp [A, start, opening, dx]) (by simp)
    (fun n l => by have h := l.here; have ch := l.change; rcases h with rfl | rfl | rfl <;> simp_all) (fun n _ => start_full _ n) (fun a n t e => by
      have : a = [] ∧ n = x := by cases a with | nil => simp at e; exact ⟨rfl, e.1.symm⟩ | cons a l => simp at e
      obtain ⟨rfl, rfl⟩ := this
      refine .inl ⟨[alice, bob, carol, mallory], [alice, bob, carol], fun p => .rfl, by simp_all, by simp_all, fun p m => ⟨by simp_all [start, opening]; rcases m with rfl | rfl | rfl <;> simp, m, ?_⟩, by simp, by simp⟩
      simp only [List.mem_cons, List.not_mem_nil, or_false] at m
      rcases m with rfl | rfl | rfl
      · exact ⟨n, .inl rfl, bx, w.self n, they.1⟩
      · exact ⟨b, .inr (.inl rfl), bb, kb, they.2.1⟩
      · exact ⟨c, .inr (.inr rfl), bc, kc, they.2.2⟩)
  rw [show (start w (· ∈ [alice, bob, carol, mallory])).roll.has = (· ∈ [alice, bob, carol, mallory]) from rfl, pl] at con
  refine out_is_out (H := (· ∈ [alice, bob, carol])) ?_ con ?_ (fun m tm h => absurd h (his m tm)) his
  · obtain ⟨l, hl⟩ := few; exact ⟨x :: b :: c :: l, fun n h => by rcases h with (rfl | rfl | rfl) | h <;> simp_all⟩
  · rintro n m (rfl | rfl | rfl) tm
    · exact (new m tm).1
    · exact (new m tm).2.1
    · exact (new m tm).2.2
/-- **As long as the point stays fixed at which somebody is out, it is as if they had signed nothing since**, in whatever mixture with what others sign, and until something lets them in
    again. (`J` is what they signed. That the point stays fixed with that here is `stays_fixed`.) -/
theorem as_if_silent {J : S → Prop} {t : Point S} (g : Goes w (Both A J) (start w first) t) (out : ∀ j, J j → ¬ t.roll.has (w.by_ j))
    (stay : ∀ j, J j → ∀ n, Live w A t n → ¬ w.lets n (w.by_ j)) (e : Roll S) : Comes w (Both A J) t e ↔ Comes w A t e := shut_comes ⟨goes_tidy (start_tidy first) g, goes_owned (start_owned first) (start_tidy first) g, out, stay⟩ e
/-- What was fixed stays fixed while people go on and lies arrive. -/
theorem goes_on_from {J : S → Prop} (few : Few (Both A (Both F J))) {t : Point S} (g : Goes w (Both A (Both F J)) (start w first) t) (quiet : Quiet w t.roll) (none : ∀ n, ¬ Live w A t n)
    (done : ∀ n, t.done n → (start w first).done n ∨ A n) (own : ∀ m, (∀ n, A n → w.after m n) → Full w (start w first).roll m → Own w (start w first).roll m → Full w t.roll m ∧ Own w t.roll m)
    (fo : Follows w A F) (out : ∀ j, J j → ¬ t.roll.has (w.by_ j)) (stay : ∀ j, J j → ∀ n, F n → ¬ w.lets n (w.by_ j)) :
    (∀ X : (Who → Prop) → (Who → Prop) → Prop, (∃ e, Comes w (Both A (Both F J)) (start w first) e ∧ X e.has e.owner) ↔ ∃ e, Comes w F (opening w t.roll.has t.roll.owner) e ∧ X e.has e.owner) ∧
      ∀ m, F m → (Stays w (Both A (Both F J)) first m ↔ StaysFrom w F (opening w t.roll.has t.roll.owner) m) := by
  have eq : Both A (Both F J) = Both (Both A F) J := funext fun n => propext or_assoc.symm
  have shut : Shut w (Both A F) J t := ⟨goes_tidy (start_tidy first) g, goes_owned (start_owned first) (start_tidy first) g, out, fun j jj n l => l.here.elim (fun a => absurd (live_back fo.no l a) (none n)) (stay j jj n)⟩
  have da : ∀ n, t.done n → A n := fun n d => (done n d).elim False.elim id
  have twin := twin_here fo (fun f ff => own f (fun n a => fo n f a ff) (start_full first f) Iff.rfl) da none (goes_said (fun _ => False.elim) g) quiet
  obtain ⟨l, hl⟩ := few
  have fewF : Few F := ⟨l, fun n f => hl n (.inr (.inl f))⟩
  refine ⟨fun X => ?_, fun m fm => ?_⟩
  · refine (exists_congr fun e => and_congr_left fun _ => comes_from g e).trans ((?_ : _ ↔ _).trans (twin_lists' fewF fo twin X)); rw [eq]; exact exists_congr fun e => and_congr_left fun _ => shut_comes shut e
  · refine (stays_from g m).trans ((?_ : _ ↔ _).trans (twin_stays fewF fo twin fm)); rw [eq]
    exact shut_stays shut m
section
variable {H : Who → Prop} {J : S → Prop} (few : Few (Both A (Both F J))) (fo : Follows w A F) (new : ∀ n m, A n → J m → ¬ w.knows n m) (honest : ∀ m, J m → H (w.by_ m) → ∀ n, A n → w.knows m n)
  (out : ∀ j, J j → ¬ L (w.by_ j)) (stay : ∀ j, J j → ∀ n, F n → ¬ w.lets n (w.by_ j))
include few fo new honest out stay
/-- **Honest people go on while the lies arrive** (E5 and E2 together). `A` was confirmed, and `L` is the list. `F` is what people do from then on who have heard all of that, also apart from
    each other, and some of them after they had heard of the lies. `J` are the lies: anything by people who are not on the list, and whom nobody of those lets in again. Then it all goes
    as if the document had begun with `L`, and nobody had ever told a lie. -/
theorem going_on {own : Who → Prop} (con : Confirmed w A H (fun r => r.has = L ∧ r.owner = own ∧ Quiet w r) (start w first)) :
    (∀ X : (Who → Prop) → (Who → Prop) → Prop, (∃ e, Comes w (Both A (Both F J)) (start w first) e ∧ X e.has e.owner) ↔ ∃ e, Comes w F (opening w L own) e ∧ X e.has e.owner) ∧
      ∀ m, F m → (Stays w (Both A (Both F J)) first m ↔ StaysFrom w F (opening w L own) m) := by
  obtain ⟨t, g, ⟨hl, ho, quiet⟩, none, done, own'⟩ := stays_fixed few con (fun n m a h => h.elim (fo.no n m a) (new n m a)) (fun m h hm n a => h.elim (fun f => (fo n m a f).1) fun j => honest m j hm n a) (start_tidy first) (start_single first)
  subst hl ho; exact goes_on_from few g quiet none done own' fo out stay
theorem goes_on (simple : w.Simple) (con : Confirmed w A H (·.has = L) (start w first)) :
    (∀ X, Lists w (Both A (Both F J)) first X ↔ Lists w F L X) ∧ ∀ m, F m → (Stays w (Both A (Both F J)) first m ↔ Stays w F L m) := by
  obtain ⟨t, g, hl, none, done, own'⟩ := stays_fixed few con (fun n m a h => h.elim (fo.no n m a) (new n m a)) (fun m h hm n a => h.elim (fun f => (fo n m a f).1) fun j => honest m j hm n a) (start_tidy first) (start_single first)
  subst hl
  have := goes_on_from few g (goes_quiet simple g) none done own' fo out stay
  rw [show t.roll.owner = fun _ => False from funext fun p => propext ⟨goes_nobody (start_nobody simple.nobody first) g p, False.elim⟩, ← start_simple simple.nobody] at this
  exact ⟨fun X => this.1 fun h _ => ∀ p, h p ↔ X p, this.2⟩
end
/-- **What strangers sign changes nothing** (E8). -/
theorem strangers_all {J : S → Prop} (out : ∀ j, J j → ¬ first (w.by_ j)) (stay : ∀ j, J j → ∀ n, A n → ¬ w.lets n (w.by_ j)) (e : Roll S) :
    Comes w (Both A J) (start w first) e ↔ Comes w A (start w first) e := shut_comes ⟨start_tidy first, start_owned first, out, fun j jj n l => stay j jj n l.here⟩ e
theorem strangers {J : S → Prop} (out : ∀ j, J j → ¬ first (w.by_ j)) (stay : ∀ j, J j → ∀ n, A n → ¬ w.lets n (w.by_ j)) (X : Who → Prop) :
    Lists w (Both A J) first X ↔ Lists w A first X := exists_congr fun e => and_congr_left fun _ => strangers_all out stay e

/-! ## E6. Nobody can bring about a document that nobody can manage -/

/-- There is always an answer, and somebody on each list that can come out. -/
theorem somebody (few : Few A) (ground : Grounded w A) (some : ∃ p, first p) : (∃ X, Lists w A first X) ∧ ∀ X, Lists w A first X → ∃ p, X p := by
  obtain ⟨e, c⟩ := exists_comes few ground (start w first)
  refine ⟨⟨e.has, e, c, fun _ => .rfl⟩, ?_⟩
  rintro X ⟨e, ⟨t, g, _, x⟩, hx⟩
  obtain ⟨p, hp⟩ := ends_somebody (goes_somebody some g) x; exact ⟨p, (hx p).mp hp⟩
end Ecrdt.Equal
