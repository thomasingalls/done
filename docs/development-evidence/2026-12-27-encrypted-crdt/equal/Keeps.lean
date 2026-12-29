import Again
/-! **What the rule keeps.** The wishes E1 to E6 of the brief, each said exactly and proved, for every history and any number of people.

    `Few` and `Grounded` are assumed of what is there: there are only so many signed things, and nobody can name one before it is there. Nothing else is assumed of anybody, unless
    a statement says so. -/
namespace Ecrdt.Equal
variable {S : Type} {w : Signed S} {A B F T : S → Prop} {first first' L : Who → Prop}

/-- **Nothing is open, and these manage.** This is what an application shows. -/
def Shows (w : Signed S) (A : S → Prop) (first L : Who → Prop) : Prop := ∀ X, Lists w A first X ↔ ∀ p, X p ↔ L p

theorem shows_rest (few : Few A) (ground : Grounded w A) (h : Shows w A first L) : ∃ t, Goes w A (start w first) t ∧ (∀ n, ¬ Live w A t n) ∧ t.roll.has = L := by
  obtain ⟨t, g, stop⟩ := exists_last (w := w) few (start w first)
  have sub : ∀ n, Live w A t n → A n := fun n l => l.here
  have one : ∀ e, Ends w t.roll (Live w A t) e → ∀ p, e.has p ↔ L p := fun e x => (h e.has).mp ((lists_from g _).mpr ⟨e, (comes_stop stop e).mpr x, fun _ => .rfl⟩)
  have none : ∀ n, ¬ Live w A t n := fun n l => by
    have f : First w A t (Live w A t) := ⟨⟨n, l⟩, fun _ l => l, fun _ _ _ l nl => absurd l nl, exists_ends few ground sub _, fun e e' x x' p => (one e x p).trans (one e' x' p).symm⟩
    obtain ⟨K, k⟩ := exists_next few f; exact stop K k
  exact ⟨t, g, none, funext fun p => propext (one _ ((ends_none none).mpr rfl) p)⟩
theorem rest_shows {t : Point S} (g : Goes w A (start w first) t) (none : ∀ n, ¬ Live w A t n) : Shows w A first t.roll.has := fun X => by
  rw [lists_from g X]
  exact ⟨fun ⟨e, c, hx⟩ => by rw [comes_none none] at c; subst c; exact fun p => (hx p).symm, fun hx => ⟨_, (comes_none none).mpr rfl, fun p => (hx p).symm⟩⟩

/-! ## E1. Whoever manages may do all that any other manager may -/

/-- Everybody has heard everything and nothing is open. Then the next change does what it says exactly if whoever makes it is on the list, and nothing else happens. Who they
    are, when they joined and who let them in makes no difference: nobody asks. -/
theorem equal (few : Few A) {v : S} (aft : ∀ n, A n → w.after v n) (one : ∀ l, w.does v ≠ .these l) (h : Shows w A first L) :
    Shows w (Both A (· = v)) first (Plain w v L) := fun X => by
  rw [talk few one aft X]
  constructor
  · rintro ⟨Y, y, hx⟩; have : Y = L := funext fun p => propext ((h Y).mp y p); subst this; exact hx
  · exact fun hx => ⟨L, (h L).mpr fun _ => .rfl, hx⟩
/-- Any of them lets in anybody. -/
theorem lets_in (few : Few A) {v : S} {q : Who} (aft : ∀ n, A n → w.after v n) (h : Shows w A first L) (on : L (w.by_ v)) (d : w.does v = .in_ q) :
    Shows w (Both A (· = v)) first fun p => L p ∨ p = q := by
  have := equal few aft (by rw [d]; simp) h
  have e : Plain w v L = fun p => L p ∨ p = q := funext fun p => by unfold Plain; rw [d]; simp [on]
  rwa [e] at this
/-- Any of them puts out anybody, also whoever let them in, whoever began the document, and themselves, as long as one is left. **Everybody else stays**, whoever had let them in (E3). -/
theorem puts_out (few : Few A) {v : S} {q : Who} (aft : ∀ n, A n → w.after v n) (h : Shows w A first L) (on : L (w.by_ v)) (d : w.does v = .out q) (left : ∃ o, o ≠ q ∧ L o) :
    Shows w (Both A (· = v)) first fun p => L p ∧ p ≠ q := by
  have := equal few aft (by rw [d]; simp) h
  have e : Plain w v L = fun p => L p ∧ p ≠ q := funext fun p => by unfold Plain; rw [d]; simp [on, left]
  rwa [e] at this
/-- And nobody else can do anything. -/
theorem others_cannot (few : Few A) {v : S} (aft : ∀ n, A n → w.after v n) (one : ∀ l, w.does v ≠ .these l) (h : Shows w A first L) (off : ¬ L (w.by_ v)) :
    Shows w (Both A (· = v)) first L := by
  have := equal few aft one h
  have e : Plain w v L = L := funext fun p => by unfold Plain; split <;> simp [off]
  rwa [e] at this

/-! ## E2. The present list is enough -/

theorem today_twin (fo : Follows w A F) {t : Point S} (g : Goes w A (start w first) t) (none : ∀ n, ¬ Live w A t n) : Twin w A F t (start w t.roll.has) :=
  twin_here fo (fun f ff => ⟨goes_full (fun n a => (fo n f a ff).1) (start_full first f) g, goes_own (fun n a => fo n f a ff) (show Own w (start w first).roll f from Iff.rfl) g⟩) (goes_done g) none
/-- **It goes on as if the document had begun today, with the people on the list.** Whatever people sign from now on (`F`), in any order and also apart from each other, as long as
    each of them had heard everything there was. -/
theorem today (fewA : Few A) (fewF : Few F) (ground : Grounded w A) (h : Shows w A first L) (fo : Follows w A F) (X : Who → Prop) :
    Lists w (Both A F) first X ↔ Lists w F L X := by
  obtain ⟨t, g, none, rfl⟩ := shows_rest fewA ground h
  rw [lists_from (goes_more fo g) X]; exact twin_lists fewF fo (today_twin fo g none) X
/-- The same for whether what they do counts. -/
theorem today_acts (fewA : Few A) (fewF : Few F) (ground : Grounded w A) (h : Shows w A first L) (fo : Follows w A F) {m : S} (fm : F m) :
    Stays w (Both A F) first m ↔ Stays w F L m := by
  obtain ⟨t, g, none, rfl⟩ := shows_rest fewA ground h
  exact (stays_from (goes_more fo g) m).trans (twin_stays fewF fo (today_twin fo g none) fm)
/-- **Two histories that show the same list have the same future**, whatever became of whom before. `F` names what there was in both, so that the same words can follow either. -/
theorem present_list (fewA : Few A) (fewB : Few B) (fewF : Few F) (groundA : Grounded w A) (groundB : Grounded w B) (a : Shows w A first L) (b : Shows w B first' L)
    (foA : Follows w A F) (foB : Follows w B F) (X : Who → Prop) : Lists w (Both A F) first X ↔ Lists w (Both B F) first' X :=
  (today fewA fewF groundA a foA X).trans (today fewB fewF groundB b foB X).symm
theorem present_acts (fewA : Few A) (fewB : Few B) (fewF : Few F) (groundA : Grounded w A) (groundB : Grounded w B) (a : Shows w A first L) (b : Shows w B first' L)
    (foA : Follows w A F) (foB : Follows w B F) {m : S} (fm : F m) : Stays w (Both A F) first m ↔ Stays w (Both B F) first' m :=
  (today_acts fewA fewF groundA a foA fm).trans (today_acts fewB fewF groundB b foB fm).symm

/-! ## E4. The same evidence gives the same answer, and out goes before in -/

theorem same_evidence (e : ∀ n, A n ↔ B n) (X : Who → Prop) : Lists w A first X ↔ Lists w B first X := by rw [show A = B from funext fun n => propext (e n)]

/-! ## E5. Somebody who is out cannot come back with statements that claim to be older -/

/-- Whoever names something names with it all that its maker had heard of. -/
def Closed (w : Signed S) : Prop := ∀ a b c, w.knows a b → w.knows b c → w.knows a c
/-- **Confirmed**, from the point `t` on, with `L` as the list in the end. Something comes next (`K`) that more than half of those who manage at `t` have confirmed, who are honest (`H`):
    each of them has signed something that names it, and where something else was signed apart from it, they had heard of this first. And whatever part of that is taken first, the
    same can be said from there. If people made their changes one after the other, all this says is that more than half of those who managed then have confirmed each
    (`in_a_row`).

    As long as somebody manages alone, nobody else can confirm anything (`alone`). They have to be honest, and what they changed while they were alone has to come one after the
    other. Whoever is let in later, and turns bad, names how they got in, and so all that came before it. -/
inductive Confirmed (w : Signed S) (A : S → Prop) (H : Who → Prop) (L : Who → Prop) : Point S → Prop where
  | all (t) (none : ∀ n, ¬ Live w A t n) (list : t.roll.has = L) : Confirmed w A H L t
  | next (t) (K : S → Prop) (some : ∃ n, K n) (live : ∀ n, K n → Live w A t n) (can : ∃ e, Ends w t.roll K e)
      (same : ∀ e e', Ends w t.roll K e → Ends w t.roll K e' → ∀ p, e.has p ↔ e'.has p)
      (yes : ∀ c, K c → Most t.roll.has fun p => H p ∧ ∃ m, A m ∧ w.by_ m = p ∧ w.knows m c)
      (rest : ∀ c y, K c → Live w A t y → ¬ K y → w.after y c ∨ ¬ w.knows y c ∧ ¬ w.knows c y ∧ Most t.roll.has fun p => H p ∧ Went w A p c y ∧ ¬ Went w A p y c)
      (then_ : ∀ K', (∃ n, K' n) → (∀ n, K' n → K n) → Confirmed w A H L (t.with_ w K')) : Confirmed w A H L t
  | alone (t) (closed : Closed w) (a : Who) (only : ∀ p, t.roll.has p → p = a) (honest : H a) (c : S) (live : Live w A t c) (rest : ∀ y, Live w A t y → y ≠ c → w.after y c)
      (then_ : Confirmed w A H L (t.with_ w (· = c))) : Confirmed w A H L t

/-- **What is confirmed stays fixed, whatever turns up later.** `T` is what turns up: anything at all, by anybody, naming whatever they like, but nobody had heard of it before.
    What honest people signed among it names all that was there. (And whoever names all that was there stands as they would without it.) -/
theorem stays_fixed {H : Who → Prop} (few : Few (Both A T)) {s : Point S} (con : Confirmed w A H L s) (new : ∀ n m, A n → T m → ¬ w.knows n m)
    (honest : ∀ m, T m → H (w.by_ m) → ∀ n, A n → w.knows m n) (tidy : Tidy w s.roll) : ∃ t, Goes w (Both A T) s t ∧ t.roll.has = L ∧ (∀ n, ¬ Live w A t n) ∧ (∀ n, t.done n → s.done n ∨ A n) ∧
      ∀ m, (∀ n, A n → w.after m n) → Full w s.roll m → Own w s.roll m → Full w t.roll m ∧ Own w t.roll m := by
  -- one step more, whichever it was
  have step : ∀ {t : Point S} {K K' : S → Prop} {u : Point S}, (∀ n, K n → Live w A t n) → (∀ n, K' n → K n) → Next w (Both A T) t K' →
      (Goes w (Both A T) (t.with_ w K') u ∧ u.roll.has = L ∧ (∀ n, ¬ Live w A u n) ∧ (∀ n, u.done n → (t.with_ w K').done n ∨ A n) ∧
        ∀ m, (∀ n, A n → w.after m n) → Full w (t.with_ w K').roll m → Own w (t.with_ w K').roll m → Full w u.roll m ∧ Own w u.roll m) →
      Goes w (Both A T) t u ∧ u.roll.has = L ∧ (∀ n, ¬ Live w A u n) ∧ (∀ n, u.done n → t.done n ∨ A n) ∧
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
        · refine .inr ⟨a, b, c1.mono fun p _ h => h.2.1.imp fun m h => ⟨.inl h.1, h.2⟩, fun other => ?_⟩
          obtain ⟨p, _, ⟨hp, _, no⟩, m, hm, bm, k, nk⟩ := c1.meet other
          rcases hm with am | tm
          · exact no ⟨m, am, bm, k, nk⟩
          · exact nk (honest m tm (bm ▸ hp) c ac)
      · have ncy := new c y ac ty
        by_cases kyc : w.knows y c
        · exact .inl ⟨kyc, ncy⟩
        · refine .inr ⟨kyc, ncy, (yes c kc).mono fun p _ ⟨_, m, am, bm, k⟩ => ⟨m, .inl am, bm, k, new m y am ty⟩, fun other => ?_⟩
          obtain ⟨p, _, ⟨hp, _⟩, m, hm, bm, k, nk⟩ := (yes c kc).meet other
          rcases hm with am | tm
          · exact new m y am ty k
          · exact nk (honest m tm (bm ▸ hp) c ac)
    obtain ⟨K', k'⟩ := exists_next few f
    obtain ⟨u, h⟩ := ih K' k'.some (k'.least K f) (fix_tidy tidy k'.toFirst)
    exact ⟨u, step live (k'.least K f) k' h⟩
  | alone t closed a only ha c live rest _ ih =>
    have ac := live.here
    -- whatever can matter names `c`, because it names how its maker got in
    have knows : ∀ y, Live w (Both A T) t y → w.knows y c := by
      have old : ∀ y, Live w (Both A T) t y → A y → w.knows y c := fun y l ay => by
        by_cases e : y = c
        · exact e ▸ w.self y
        · exact (rest y (live_back new l ay) e).1
      intro y l
      induction l with
      | on y here fresh change may =>
        rcases here with ay | ty
        · exact old y (.on y (.inl ay) fresh change may) ay
        · exact honest y ty (only _ (tidy y may) ▸ ha) c ac
      | through y g here fresh change more lets heard ih => exact closed y g c heard ih
    have f : First w (Both A T) t (· = c) := by
      refine ⟨⟨c, rfl⟩, fun n e => e ▸ live_more live, fun c' y e ly ny => .inl ?_, ⟨_, (ends_one _).mpr rfl⟩, fun e e' x x' p => by rw [(ends_one e).mp x, (ends_one e').mp x']⟩
      rw [show c' = c from e]
      refine ⟨knows y ly, ?_⟩
      rcases ly.here with ay | ty
      · exact (rest y (live_back new ly ay) ny).2
      · exact new c y ac ty
    obtain ⟨K', k'⟩ := exists_next few f
    have sub := k'.least _ f
    have eK : K' = (· = c) := funext fun n => propext ⟨sub n, fun e => let ⟨m, km⟩ := k'.some; (e.trans (sub m km).symm) ▸ km⟩
    subst eK
    obtain ⟨u, h⟩ := ih (fix_tidy tidy k'.toFirst)
    exact ⟨u, step (K := (· = c)) (fun n e => (show n = c from e) ▸ live) (fun _ e => e) k' h⟩
/-- **E5.** All was confirmed, and `L` is the list. Then nothing that people sign who are not on it changes anything: not Mallory, who was put out a year ago and says that he had
    not heard, not his friends who were on it once, and nobody whom any of them invents, however many statements they make. -/
theorem out_is_out {H : Who → Prop} (few : Few (Both A T)) (con : Confirmed w A H L (start w first)) (new : ∀ n m, A n → T m → ¬ w.knows n m)
    (honest : ∀ m, T m → H (w.by_ m) → ∀ n, A n → w.knows m n) (out : ∀ m, T m → ¬ L (w.by_ m)) : Shows w (Both A T) first L := by
  obtain ⟨t, g, hl, none, _⟩ := stays_fixed few con new honest (start_tidy first)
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
/-- **For changes that were made one after the other**, as almost all are, `Confirmed` says just this: of those who managed when a change was made, more than half are honest and have
    signed something that names it. Or one person managed alone, and is honest. -/
theorem in_a_row {H : Who → Prop} : ∀ (cs : List S) (t : Point S), (∀ c ∈ cs, A c ∧ ¬ t.done c ∧ w.does c ≠ .nothing ∧ ∀ l, w.does c ≠ .these l) → cs.Pairwise (fun a b => w.after b a) →
    (∀ n, Live w A t n → n ∈ cs) → (∀ c ∈ cs, Full w t.roll c) →
    (∀ a c b, cs = a ++ c :: b → let L := a.foldl (fun L v => Plain w v L) t.roll.has
      Most L (fun p => H p ∧ ∃ m, A m ∧ w.by_ m = p ∧ w.knows m c) ∨ Closed w ∧ ∃ p, H p ∧ ∀ q, L q → q = p) →
    Confirmed w A H (cs.foldl (fun L v => Plain w v L) t.roll.has) t
  | [], t, _, _, live, _, _ => .all t (fun n l => by cases live n l) rfl
  | c :: cs, t, is, row, live, full, conf => by
    have ⟨ac, nc, dc, one⟩ := is c (.head _)
    have row := List.pairwise_cons.mp row
    rw [List.foldl_cons]
    by_cases lc : Live w A t c
    · have rest : ∀ y, Live w A t y → y ≠ c → w.after y c := fun y ly ny => row.1 y ((List.mem_cons.mp (live y ly)).resolve_left ny)
      have hasc : (t.with_ w (· = c)).roll.has = Plain w c t.roll.has := funext fun p => propext (by
        show (∃ e, _) ↔ _
        rw [show (∃ e, Ends w t.roll (· = c) e ∧ e.has p) ↔ (t.roll.then_ w (· = c) t.roll.has c).has p from ⟨fun ⟨e, x, h⟩ => (ends_one e).mp x ▸ h, fun h => ⟨_, (ends_one _).mpr rfl, h⟩⟩]
        exact then_plain one (full c (.head _)) p)
      have f : First w A t (· = c) := ⟨⟨c, rfl⟩, fun n e => e ▸ lc, fun n y e ly ny => .inl (e ▸ rest y ly ny),
        ⟨_, (ends_one _).mpr rfl⟩, fun e e' x x' p => by rw [(ends_one e).mp x, (ends_one e').mp x']⟩
      have more : Confirmed w A H (cs.foldl (fun L v => Plain w v L) (Plain w c t.roll.has)) (t.with_ w (· = c)) := by
        rw [← hasc]
        refine in_a_row cs _ (fun d m => ?_) row.2 (fun n l => ?_) (fun d m => fix_full f (fun n e => e ▸ (row.1 d m).1) (full d (.tail _ m))) fun a d b e => ?_
        · have := is d (.tail _ m); exact ⟨this.1, fun h => h.elim this.2.1 fun e => (row.1 d m).2 (e ▸ w.self d), this.2.2⟩
        · exact (List.mem_cons.mp (live n (live_less f.live f.can l))).resolve_left fun e => l.new (.inr e)
        · rw [hasc]; exact conf (c :: a) d b (by rw [e]; rfl)
      rcases conf [] c cs rfl with yes | ⟨closed, p, hp, only⟩
      · refine .next t (· = c) ⟨c, rfl⟩ (fun n e => e ▸ lc) f.can f.same (fun n e => e ▸ yes) (fun n y e ly ny => .inl (e ▸ rest y ly ny)) fun K' some sub => ?_
        have eK : K' = (· = c) := funext fun n => propext ⟨sub n, fun e => let ⟨m, km⟩ := some; (e.trans (sub m km).symm) ▸ km⟩
        exact eK ▸ more
      · exact .alone t closed p only hp c lc rest more
    · have off : ¬ t.roll.has (w.by_ c) := fun h => lc (.on c ac nc dc ((full c (.head _)).1.mpr h))
      have same : Plain w c t.roll.has = t.roll.has := funext fun p => by unfold Plain; split <;> simp [off]
      rw [same]
      refine in_a_row cs t (fun d m => is d (.tail _ m)) row.2 (fun n l => (List.mem_cons.mp (live n l)).resolve_left fun e => lc (e ▸ l)) (fun d m => full d (.tail _ m)) fun a d b e => ?_
      have := conf (c :: a) d b (by rw [e]; rfl); rwa [List.foldl_cons, same] at this
/-- **Mallory, a year later.** Alice, Bob, Carol and Mallory manage. Alice puts him out (`x`), and Bob and Carol have signed something since (`b`, `c`). Then whatever he and anybody else signs who
    is not one of the three, the three manage, and nobody else does. -/
theorem a_year_later {alice bob carol mallory : Who} (four : [alice, bob, carol, mallory].Nodup) {x b c : S} (dx : w.does x = .out mallory) (db : w.does b = .nothing) (dc : w.does c = .nothing)
    (bx : w.by_ x = alice) (bb : w.by_ b = bob) (bc : w.by_ c = carol) (kb : w.knows b x) (kc : w.knows c x) (few : Few T) (new : ∀ m, T m → ¬ w.knows x m ∧ ¬ w.knows b m ∧ ¬ w.knows c m)
    (his : ∀ m, T m → w.by_ m ∉ [alice, bob, carol]) : Shows w (Both (fun n => n = x ∨ n = b ∨ n = c) T) (· ∈ [alice, bob, carol, mallory]) (· ∈ [alice, bob, carol]) := by
  simp only [List.nodup_cons, List.mem_cons, List.not_mem_nil, or_false, not_or, not_false_eq_true, List.nodup_nil, and_true] at four
  obtain ⟨⟨h1, h2, h3⟩, ⟨h4, h5⟩, h6⟩ := four
  let A : S → Prop := fun n => n = x ∨ n = b ∨ n = c
  have pl : [x].foldl (fun L v => Plain w v L) (· ∈ [alice, bob, carol, mallory]) = (· ∈ [alice, bob, carol]) := by
    funext p; show Plain w x _ p = _; unfold Plain; rw [dx, bx]
    simp only [List.mem_cons, List.not_mem_nil, or_false, true_or, true_and, eq_iff_iff]
    have : ∃ o, o ≠ mallory ∧ (o = alice ∨ o = bob ∨ o = carol ∨ o = mallory) := ⟨alice, h3, .inl rfl⟩
    simp only [this, and_true]
    exact ⟨fun ⟨a, n⟩ => a.imp id (Or.imp id fun a => a.resolve_right n), fun a => ⟨a.imp id (Or.imp id .inl), fun e => by subst e; rcases a with a | a | a <;> simp_all⟩⟩
  have con := in_a_row (w := w) (A := A) (H := (· ∈ [alice, bob, carol])) [x] (start w (· ∈ [alice, bob, carol, mallory])) (by simp [A, start, dx]) (by simp)
    (fun n l => by have h := l.here; have ch := l.change; rcases h with rfl | rfl | rfl <;> simp_all) (fun n _ => start_full _ n) (fun a n t e => by
      have : a = [] ∧ n = x := by cases a with | nil => simp at e; exact ⟨rfl, e.1.symm⟩ | cons a l => simp at e
      obtain ⟨rfl, rfl⟩ := this
      refine .inl ⟨[alice, bob, carol, mallory], [alice, bob, carol], fun p => .rfl, by simp_all, by simp_all, fun p m => ⟨by simp_all [start]; rcases m with rfl | rfl | rfl <;> simp, m, ?_⟩, by simp, by simp⟩
      simp only [List.mem_cons, List.not_mem_nil, or_false] at m
      rcases m with rfl | rfl | rfl
      · exact ⟨n, .inl rfl, bx, w.self n⟩
      · exact ⟨b, .inr (.inl rfl), bb, kb⟩
      · exact ⟨c, .inr (.inr rfl), bc, kc⟩)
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
    (stay : ∀ j, J j → ∀ n, Live w A t n → ¬ w.lets n (w.by_ j)) (e : Roll S) : Comes w (Both A J) t e ↔ Comes w A t e := shut_comes ⟨goes_tidy (start_tidy first) g, out, stay⟩ e
/-- **Honest people go on while the lies arrive** (E5 and E2 together). `A` was confirmed, and `L` is the list. `F` is what people do from then on who have heard all of that, also apart from
    each other, and some of them after they had heard of the lies. `J` are the lies: anything by people who are not on the list, and whom nobody of those lets in again. Then it all goes
    as if the document had begun with `L`, and nobody had ever told a lie. -/
theorem goes_on {H : Who → Prop} {J : S → Prop} (few : Few (Both A (Both F J))) (con : Confirmed w A H L (start w first)) (fo : Follows w A F) (new : ∀ n m, A n → J m → ¬ w.knows n m)
    (honest : ∀ m, J m → H (w.by_ m) → ∀ n, A n → w.knows m n) (out : ∀ j, J j → ¬ L (w.by_ j)) (stay : ∀ j, J j → ∀ n, F n → ¬ w.lets n (w.by_ j)) :
    (∀ X, Lists w (Both A (Both F J)) first X ↔ Lists w F L X) ∧ ∀ m, F m → (Stays w (Both A (Both F J)) first m ↔ Stays w F L m) := by
  obtain ⟨t, g, rfl, none, done, own⟩ := stays_fixed few con (fun n m a h => h.elim (fo.no n m a) (new n m a)) (fun m h hm n a => h.elim (fun f => (fo n m a f).1) fun j => honest m j hm n a) (start_tidy first)
  have eq : Both A (Both F J) = Both (Both A F) J := funext fun n => propext or_assoc.symm
  have shut : Shut w (Both A F) J t := ⟨goes_tidy (start_tidy first) g, out, fun j jj n l => l.here.elim (fun a => absurd (live_back fo.no l a) (none n)) (stay j jj n)⟩
  have twin := twin_here fo (fun f ff => own f (fun n a => fo n f a ff) (start_full first f) Iff.rfl) (fun n d => (done n d).elim False.elim id) none
  obtain ⟨l, hl⟩ := few
  have fewF : Few F := ⟨l, fun n f => hl n (.inr (.inl f))⟩
  refine ⟨fun X => ?_, fun m fm => ?_⟩
  · refine (lists_from g X).trans ((?_ : _ ↔ _).trans (twin_lists fewF fo twin X)); rw [eq]; exact exists_congr fun e => and_congr_left fun _ => shut_comes shut e
  · refine (stays_from g m).trans ((?_ : _ ↔ _).trans (twin_stays fewF fo twin fm)); rw [eq]
    exact shut_stays shut m
/-- **What strangers sign changes nothing** (E8). -/
theorem strangers {J : S → Prop} (out : ∀ j, J j → ¬ first (w.by_ j)) (stay : ∀ j, J j → ∀ n, A n → ¬ w.lets n (w.by_ j)) (X : Who → Prop) :
    Lists w (Both A J) first X ↔ Lists w A first X :=
  exists_congr fun e => and_congr_left fun _ => shut_comes ⟨start_tidy first, out, fun j jj n l => stay j jj n l.here⟩ e

/-! ## E6. Nobody can bring about a document that nobody can manage -/

/-- There is always an answer, and somebody on each list that can come out. -/
theorem somebody (few : Few A) (ground : Grounded w A) (some : ∃ p, first p) : (∃ X, Lists w A first X) ∧ ∀ X, Lists w A first X → ∃ p, X p := by
  obtain ⟨e, c⟩ := exists_comes few ground (start w first)
  refine ⟨⟨e.has, e, c, fun _ => .rfl⟩, ?_⟩
  rintro X ⟨e, ⟨t, g, _, x⟩, hx⟩
  obtain ⟨p, hp⟩ := ends_somebody (goes_somebody some g) x; exact ⟨p, (hx p).mp hp⟩
end Ecrdt.Equal
