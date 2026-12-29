import Breaks4
/-! Bad libraries for what counts: bounds, what lies behind a lock, and kinds of data. -/
namespace Ecrdt.One
variable {K : Nat → Kind} {a : Deciding} {o : Placing}

/-! ## 13 and 14. Bounds

    So that a bound can be shown with two letters, whoever decides keeps one record of each person here (`narrow`). -/

/-- The same, but of nobody more than one record is kept in a part. -/
def narrow (a : Deciding) : Deciding := { a with most := fun _ _ _ => 1 }
theorem narrow_lawful (law : a.Lawful) : (narrow a).Lawful where
  given := law.given
  nearby := law.nearby
  readers := law.readers
  apart := law.apart
  entitled := law.entitled
  here := law.here
  near g := ⟨(law.near g).1, (law.near g).2.1, fun w => ⟨rfl, ((law.near g).2.2 w).2⟩⟩
  device := law.device
  one := law.one
  idle := law.idle
  quiet := law.quiet
  still act te := ⟨(law.still act te).1, (law.still act te).2.1, fun w p => ⟨rfl, ((law.still act te).2.2 w p).2⟩⟩
  steady := law.steady
  bound _ _ _ _ _ := rfl
  reading := law.reading
  somebody := law.somebody
  settled := law.settled
  dropped := law.dropped
/-- **It keeps no bound.** Mallory fills the part until every phone is full. -/
def Unbounded (S : Stage) (r : Record) : Prop := ¬ Listed S r ∧ ∃ m, Good { S with most := fun _ => m } r
noncomputable abbrev noBound (K : Nat → Kind) (a : Deciding) (o : Placing) : Library := judges K a o (saying (fun h p => Unbounded (stage a h p)) .accepted a)
def typed2 : Record := { typed with name := 2 }
def pair : List Fact := [.record typed, .record typed2]
theorem pair_here {s : Record} (x : Here pair s) : s = typed ∨ s = typed2 := by have := x.1; simpa [pair] using this
theorem pair_still : Still pair := fun s w x e => by rcases pair_here x with rfl | rfl <;> cases e
theorem pair_one : OneName pair := fun x y hx hy e => by rcases pair_here hx with rfl | rfl <;> rcases pair_here hy with rfl | rfl <;> first | rfl | exact nomatch e
theorem pair_silent (law : a.Lawful) {p : Part} {s : Record} : ¬ (stage a pair p).says s := fun c => by have ⟨x, ⟨_, w⟩⟩ := law.here c.1; rcases pair_here x with rfl | rfl <;> cases w
/-- Both would count, however much more there is to come. -/
theorem pair_good (law : a.Lawful) (b : Begins a) {r : Record} (x : Here pair r) (m : Nat) (big : 3 ≤ m) : Good { stage a pair 1 with most := fun _ => m } r := by
  have form : r.WellMade ∧ r.needs = [] ∧ r.whole = false ∧ r.claims = none ∧ r.undoes = false ∧ (∀ e ∈ r.effects, ∀ c i, e.does ≠ .lift c i) ∧ r.above = none ∧ r.line = 0 ∧ r.ids = [] ∧ r.follows = [] ∧ r.part = 1 ∧ r.who = 0 ∧ r.count = 0 := by
    rcases pair_here x with rfl | rfl
    · exact ⟨typed_made, rfl, rfl, rfl, rfl, fun e m c i d => (by cases List.mem_singleton.mp m; cases d), rfl, rfl, rfl, rfl, rfl, rfl, rfl⟩
    · exact ⟨⟨rfl, (fun ⟨_, e⟩ => nomatch e), fun e m b s d => (by cases List.mem_singleton.mp m; cases d), fun _ => ⟨rfl, rfl, rfl⟩⟩, rfl, rfl, rfl, rfl, fun e m c i d => (by cases List.mem_singleton.mp m; cases d),
        rfl, rfl, rfl, rfl, rfl, rfl, rfl⟩
  obtain ⟨f1, f2, f3, f4, f5, f6, f7, f8, f9, f10, f11, f12, f13⟩ := form
  have mo := first_may law b pair_still f12
  rw [f11] at mo
  exact good_if f1 f2 f3 f4 f5 f6 mo.1 mo.2 (fun ⟨_, _, _, i, _⟩ => by simp [pair] at i) (fun ⟨_, _, _, c, _⟩ => pair_silent law c) (fun _ ⟨_, _, _, ⟨_, s⟩, _⟩ => pair_silent law s.1.1)
    (room_in (S := { stage a pair 1 with most := fun _ => m }) (h := pair) (fun _ t => t.1.1) (by rw [f13]; show 0 < m; omega) (show 2 < m by omega)) (fun x y tx ty => pair_one x y tx.1 ty.1) (.zero _ f7 f8) (flat_of f7 f8)
    (fun i m => by rw [f9] at m; cases m) fun i m => by rw [f10] at m; cases m
theorem noBound_breaks_COST_5 (law : a.Lawful) (b : Begins a) : ¬ COST_5 (narrow a) (noBound K (narrow a) o) := by
  intro line
  have law' := narrow_lawful law
  have := (line mine (got pair) 0 1 (got_calm _) (got_one _ pair_one)).1 [typed, typed2] (by decide) (fun r m => by
    have x : Here pair r := by rcases List.mem_cons.mp m with rfl | m; exact ⟨.head _, rfl⟩; cases List.mem_singleton.mp m; exact ⟨.tail _ (.head _), rfl⟩
    have e : r.part = 1 ∧ r.who = 0 ∧ ¬ r.isWord := by rcases pair_here x with rfl | rfl <;> exact ⟨rfl, rfl, fun ⟨_, e⟩ => nomatch e⟩
    have nl : ¬ Listed (stage (narrow a) pair 1) r := fun ⟨_, _, _, c, _⟩ => pair_silent law' c
    refine ⟨⟨(got_here _).mpr x, e.1⟩, e.2.1, e.2.2, ⟨e.1, .inr (b.may (got_still pair_still) e.2.1 .add)⟩, by rw [got_stage law']; exact nl, fun rf => ?_⟩
    unfold Ref at rf; rw [got_verdict _ (saying_stage law' _ _).evidence, e.1, saying_yes ⟨nl, 5, pair_good (a := a) law b x 5 (by decide)⟩] at rf
    cases rf)
  exact absurd (show 2 ≤ 1 from this) (by decide)
theorem noBound_keeps (law : a.Lawful) (order : o.Lawful) : let L := noBound K a o; Shows K a o L ∧ Steady K a o L ∧ ByPart a L ∧ RIGHTS_5 a L ∧ KNOW_7 a L ∧ FORGET_25 a L ∧ COST_8 a L ∧ MOVE_4 a L := by
  have lo := saying_stage law Unbounded .accepted
  have up : ∀ h p r, At h p r → r.WellMade → Listed (stage a h p) r → saying (fun h p => Unbounded (stage a h p)) .accepted a h p r = .accepted := fun h p r x m li => by
    rw [saying_no fun w => w.1 li]; exact right_listed x m li
  refine ⟨shows_ law order, steady_ law lo.evidence, by_part law lo, over_RIGHTS_5 fun h p r _ w => ?_, over_KNOW_7 law up (same_words fun _ _ _ w => w.2.choose_spec.made.acts), over_FORGET_25 law up fun h p r _ m be nl => ?_, ?_, over_MOVE_4 order fun h p r _ act e => .inr ?_⟩
  · rw [saying_no fun q => q.2.choose_spec.made.acts w]
  · rw [saying_no fun w => ?_]
    · exact bad_ref m.acts (.ground r .late nl be)
    · cases w.2.choose_spec with | settled _ _ l => exact nl l | fit _ _ cl => exact cl.2.1 .late be
  · intro me l r h S c he act ac nl all has
    have ac := (acc_by me c r).mp ac
    by_cases w : Unbounded S r
    · cases w.2.choose_spec with | settled _ _ l => exact absurd l nl | fit _ _ _ _ _ level => exact in_reach level all has
    · rw [saying_no w] at ac
      cases (answer_yes act ac).1 with | settled _ _ l => exact absurd l nl | fit _ _ _ _ _ level => exact in_reach level all has
  · by_cases w : Unbounded (stage a h p) r
    · exact w.2.choose_spec.made
    · rw [saying_no w] at e; exact right_made act e

/-- Which one of its author's it is here, in the order in which they came. -/
def place (h : List Fact) (p : Part) (r : Record) : Nat := ((recordsOf h).filter fun x => decide (x.part = p) && x.body.acts && x.who == r.who).idxOf r
open Classical in
/-- **It accepts what came first, and turns away what is over the bound by then.** That is the first thing that one would write. Bob's phone and Carol's then keep different records of Mallory, and never agree again. -/
noncomputable def asItCame (a : Deciding) (h : List Fact) (p : Part) (r : Record) : Verdict :=
  if r.isWord ∨ Listed (stage a h p) r then right_ a h p r else if a.most h r.who p ≤ place h p r then .refused (.ground .bound) else answer { stage a h p with most := fun _ => r.count + h.length + 1 } r
noncomputable abbrev firstCome (K : Nat → Kind) (a : Deciding) (o : Placing) : Library := judges K a o (asItCame a)
/-- Whatever comes in open messages is here in the order in which it came. -/
theorem held_row (hs : List (List Fact)) : held a mine (hs.map (Library.bundle mine)) = hs.flatten := by
  have m1 : mail (hs.map (Library.bundle mine)) = hs.map fun h => ({ to := [0], facts := h } : Message) := by
    unfold mail; rw [List.filterMap_map]; induction hs with | nil => rfl | cons h hs ih => rw [List.filterMap_cons]; exact congrArg (_ :: ·) ih
  unfold held evidence; rw [m1, List.filter_eq_self.mpr, List.flatMap_map]
  · exact List.flatMap_id
  · intro m mm; obtain ⟨h, _, rfl⟩ := List.mem_map.mp mm
    exact @decide_eq_true _ (Classical.propDecidable _) ⟨0, ⟨0, .head _, .inl (.head _)⟩, fun n i => nomatch i⟩
theorem firstCome_breaks_MERGE_2 (law : a.Lawful) (b : Begins a) : ¬ MERGE_2 (narrow a) (firstCome K (narrow a) o) := by
  intro line
  have calm : ∀ hs : List (List Fact), Calm (hs.map (Library.bundle mine)) := fun hs e m => by obtain ⟨h, _, rfl⟩ := List.mem_map.mp m; trivial
  have h1 := held_row (a := narrow a) [[.record typed], [.record typed2]]; have h2 := held_row (a := narrow a) [[.record typed2], [.record typed]]
  have := congrFun (line.1 mine mine _ _ (calm [[.record typed], [.record typed2]]) (calm [[.record typed2], [.record typed]]) rfl (by rw [h1, h2]; intro f; simp [or_comm])).verdict typed2
  rw [by_verdict mine (calm _).quiet, by_verdict mine (calm _).quiet, h1, h2] at this
  -- One phone has it as the second record of its author, the other as the first.
  have law' := narrow_lawful law
  have flip_ : ∀ p, stage (narrow a) [.record typed2, .record typed] p = stage (narrow a) pair p := fun p => stage_eq law' fun f _ => by simp [pair, or_comm]
  have act : ¬ typed2.isWord := fun ⟨_, e⟩ => nomatch e
  have nl : ¬ Listed (stage (narrow a) pair 1) typed2 := fun ⟨_, _, _, c, _⟩ => pair_silent law' c
  have x : Here pair typed2 := ⟨.tail _ (.head _), rfl⟩
  have l1 : asItCame (narrow a) pair 1 typed2 = .refused (.ground .bound) := by
    unfold asItCame; rw [ite_eq_right (fun h => h.elim act nl), ite_eq_left (show (narrow a).most pair typed2.who 1 ≤ place pair 1 typed2 from (by decide : 1 ≤ place pair 1 typed2))]
  have l2 : asItCame (narrow a) [.record typed2, .record typed] 1 typed2 ≠ .refused (.ground .bound) := by
    unfold asItCame; rw [flip_, ite_eq_right (fun h => h.elim act nl), ite_eq_right (show ¬ (narrow a).most [.record typed2, .record typed] typed2.who 1 ≤ place [.record typed2, .record typed] 1 typed2 from (by decide : ¬ 1 ≤ place [.record typed2, .record typed] 1 typed2))]
    have g := pair_good (a := a) law b x (typed2.count + 2 + 1) (by decide)
    intro e
    rcases answer_good (S := { stage (narrow a) pair 1 with most := fun _ => typed2.count + 2 + 1 }) g ⟨x, rfl⟩ with ⟨y, _⟩ | ⟨_, ⟨y, _⟩ | ⟨y, _⟩⟩ <;> exact nomatch y.symm.trans e
  exact l2 (this.symm.trans l1)
/-- **And whoever numbered one by one loses their first record**, because the second came before it. -/
def second : Record := { typed with name := 2, count := 1 }
theorem firstCome_breaks_COST_5 (law : a.Lawful) : ¬ COST_5 (narrow a) (firstCome K (narrow a) o) := by
  intro line
  have law' := narrow_lawful law
  have here : ∀ {s}, Here [.record second, .record typed] s → s = second ∨ s = typed := fun x => by have := x.1; simpa using this
  have hd : held (narrow a) mine (got [.record second, .record typed]) = [.record second, .record typed] := (held_row [[.record second, .record typed]]).trans (List.append_nil _)
  have ahead : ∀ x, ¬ Ahead (stage (narrow a) [.record second, .record typed] 1) typed x := fun x ⟨t, _, _, _, q⟩ => by
    rcases here t.1 with rfl | rfl
    · rcases q with q | ⟨q, _⟩
      · exact absurd q (by decide)
      · exact absurd q (by decide)
    · rcases q with q | ⟨_, q⟩
      · exact absurd q (by decide)
      · exact Nat.lt_irrefl _ q
  have nl : ¬ Listed (stage (narrow a) [.record second, .record typed] 1) typed := fun ⟨_, _, _, c, _⟩ => by have ⟨x, ⟨_, w⟩⟩ := law'.here c.1; rcases here x with rfl | rfl <;> cases w
  have := ((line mine (got [.record second, .record typed]) 0 1 (got_calm _) (got_one _ fun x y hx hy e => by rcases here hx with rfl | rfl <;> rcases here hy with rfl | rfl <;> first | rfl | exact nomatch e)).2 typed
    ⟨(got_here _).mpr ⟨.tail _ (.head _), rfl⟩, rfl⟩ rfl (show 0 < 1 by decide) (by rw [got_stage law']; exact fun x h => (ahead x h).elim) (by rw [got_stage law']; exact fun x _ h => (ahead x h).elim)).2
  refine this ?_
  rw [by_verdict mine (got_calm _).quiet, hd]
  show asItCame (narrow a) [.record second, .record typed] 1 typed = _
  unfold asItCame; rw [ite_eq_right (fun h => h.elim typed_made.acts nl), ite_eq_left (show (narrow a).most [.record second, .record typed] typed.who 1 ≤ place [.record second, .record typed] 1 typed from (by decide : 1 ≤ place [.record second, .record typed] 1 typed))]
/-- What is settled it keeps, and what came too late it refuses. -/
theorem firstCome_keeps (law : a.Lawful) (order : o.Lawful) : let L := firstCome K a o; Shows K a o L ∧ RIGHTS_5 a L ∧ KNOW_7 a L ∧ FORGET_25 a L := by
  have up : ∀ h p r, At h p r → r.WellMade → Listed (stage a h p) r → asItCame a h p r = .accepted := fun h p r x m li => (ite_eq_left (.inr li)).trans (right_listed x m li)
  refine ⟨shows_ law order, over_RIGHTS_5 fun h p r _ w => by rw [show asItCame a h p r = _ from ite_eq_left (.inl w)], over_KNOW_7 law up fun h p r _ w e => (ite_eq_left (.inl w)).trans e, over_FORGET_25 law up fun h p r _ m be nl => ?_⟩
  rw [show asItCame a h p r = _ from ite_eq_right fun q => q.elim m.acts nl]; split
  · rfl
  · exact bad_ref (S := { stage a h p with most := fun _ => r.count + h.length + 1 }) m.acts (.ground r .late nl be)

/-! ## 15. It looks at the words to judge an amount

    An expense of more than a hundred is refused, by whoever can read it. **Whoever may not read it accepts it**, and from then on the two show different totals. -/

def TooHigh (a : Deciding) (h : List Fact) (p : Part) (r : Record) : Prop := ¬ r.isWord ∧ ¬ Listed (stage a h p) r ∧ right_ a h p r = .accepted ∧ ∃ i n c k, .content i n c k ∈ h ∧ i.act = r.name ∧ 100 < c
noncomputable abbrev byWords (K : Nat → Kind) (a : Deciding) (o : Placing) : Library := judges K a o (saying (TooHigh a) (.refused .form) a)
theorem TooHigh.evidence (law : a.Lawful) : ByEvidence (saying (TooHigh a) (.refused .form) a) := saying_evidence law fun {h k} s p => funext fun r => by
  unfold TooHigh; rw [stage_eq law (s.agree p), congrFun (right_local law (s.agree p)) r]
  exact propext (and_congr_right fun _ => and_congr_right fun _ => and_congr_right fun _ => exists_congr fun i => exists_congr fun n => exists_congr fun c => exists_congr fun k => by rw [s (.content i n c k) trivial])
def dear : List Fact := [.record typed, .content ⟨1, 0⟩ 0 200 (-195)]
theorem dear_solo : soloActs dear 1 = true := by decide
theorem dear_refused (law : a.Lawful) (b : Begins a) : saying (TooHigh a) (.refused .form) a dear 1 typed = .refused .form :=
  saying_yes ⟨typed_made.acts, fun ⟨_, _, _, c, _⟩ => al_silent dear_solo law c, al_right dear_solo law b (by decide), _, _, _, _, .tail _ (.head _), rfl, by decide⟩
theorem cheap_accepted (law : a.Lawful) (b : Begins a) {h : List Fact} (so : soloActs h 1 = true) (m : typed ∈ actsOf h) (low : ∀ i n c k, .content i n c k ∈ h → c ≤ 100) : saying (TooHigh a) (.refused .form) a h 1 typed = .accepted := by
  rw [saying_no fun w => by obtain ⟨i, n, c, k, x, _, big⟩ := w.2.2.2; exact absurd (low i n c k x) (Nat.not_le.mpr big)]; exact al_right so law b m
theorem byWords_breaks_MERGE_13 (law : a.Lawful) (b : Begins a) : ¬ MERGE_13 (byWords K a o) := by
  intro line
  have := (got_verdict _ (TooHigh.evidence law) typed).symm.trans ((line mine dear typed).trans (got_verdict _ (TooHigh.evidence law) typed))
  rw [show typed.part = 1 from rfl, dear_refused law b, cheap_accepted law b (by decide) (by decide) fun i n c k m => by simp [dear] at m] at this
  cases this
theorem byWords_breaks_SECRET_7 (law : a.Lawful) (b : Begins a) : ¬ SECRET_7 (byWords K a o) := by
  intro line
  have := congrFun (line mine dear 5 ⟨1, 0⟩ 0 (fun _ => 3) fun c k m => ?_).2.2.1 typed
  · have := (got_verdict _ (TooHigh.evidence law) typed).symm.trans (this.trans (got_verdict _ (TooHigh.evidence law) typed))
    rw [show typed.part = 1 from rfl, dear_refused law b, cheap_accepted law b (by decide) (by decide) fun i n c k m => by
      simp [dear, swap] at m; rw [m.2.2.1]; exact (by decide : 3 ≤ 100)] at this
    cases this
  · -- Nobody else may read here.
    obtain ⟨_, p, g, _, _, e⟩ := (by_gives mine (got_calm dear).quiet 5 _).mp m
    unfold wordsAt at e; rw [ite_eq_right fun q => b.reads (got_still (am_still (al_ dear_solo).1)) 5 p .read (by decide) q.1] at e; cases e
theorem byWords_keeps (law : a.Lawful) (order : o.Lawful) : let L := byWords K a o; Shows K a o L ∧ Steady K a o L ∧ Careful a L ∧ GO_1 a L ∧ EVOLVE_12 a L := by
  have ev := TooHigh.evidence law
  refine ⟨shows_ law order, steady_ law ev, refusing law order ⟨nofun, nofun, nofun⟩ (fun _ _ _ _ w => ⟨w.1, w.2.1⟩) (.inl rfl), going law ev fun h r x _ _ xa te _ _ old => ?_, over_EVOLVE_12 fun h p r x act => ?_⟩
  · refine and_congr_right fun _ => and_congr (not_congr (listed_act law xa te)) (and_congr old.1 (exists_congr fun i => exists_congr fun n => exists_congr fun c => exists_congr fun k => and_congr_left fun _ => ?_))
    exact ⟨fun i => (List.mem_cons.mp i).resolve_left nofun, .tail _⟩
  · by_cases w : TooHigh a h p r
    · rw [saying_yes w, w.2.2.1]; exact ⟨nofun, nofun⟩
    · rw [saying_no w]

/-! ## 16. It asks the kind of data whether something counts

    "Where a deletion wins, a line in a deleted note is refused." **An application that chooses otherwise then has another history**, and so has everybody whose copy of the application is a week older. -/

noncomputable abbrev byKind (K : Nat → Kind) (a : Deciding) (o : Placing) : Library := judges K a o (saying (fun h p r => DeletedNote a h p r ∧ (K 0).put = .nothing) (.refused .rests) a)
theorem byKind_breaks_TYPE_18 (law : a.Lawful) (b : Begins a) : ¬ TYPE_18 fun K => byKind K a o := by
  intro line
  have so : soloActs [.record (deletes 3 ⟨1, 0⟩), .record typed, .record inside] 1 = true := by decide
  have ok := al_right (a := a) so law b (r := inside) (by decide)
  have ev : ∀ K : Nat → Kind, ByEvidence (saying (fun h p r => DeletedNote a h p r ∧ (K 0).put = .nothing) (.refused .rests) a) := fun K => (saying_local law fun {p h k} g => funext fun r => by
    unfold DeletedNote; rw [stage_eq law g, congrFun (right_local law g) r]).evidence
  let sheet (s : Saved) : Nat → Kind := fun _ => { ledger with put := s }
  have := line (sheet .nothing) (sheet .itself) mine [.record (deletes 3 ⟨1, 0⟩), .record typed, .record inside] inside
  have := (got_verdict _ (ev _) inside).symm.trans (this.trans (got_verdict _ (ev _) inside))
  rw [saying_yes ⟨⟨fun ⟨_, e⟩ => (nomatch e), fun ⟨_, _, _, c, _⟩ => al_silent so law c, ok, _, ⟨_, .head _, _, rfl, rfl⟩, deletes 3 ⟨1, 0⟩, _, _, ⟨⟨.head _, rfl⟩, rfl⟩, .head _, rfl, .head _⟩, rfl⟩,
    saying_no fun w => nomatch w.2] at this
  exact nomatch this.trans ok
end Ecrdt.One
