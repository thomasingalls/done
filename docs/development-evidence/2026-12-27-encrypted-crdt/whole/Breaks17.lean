import Breaks16
/-! Bad libraries for the rest of `Layer1`: conditions, claims, gaps, faults, contradictions, splits, and reading. -/
namespace Ecrdt.One
variable {K : Nat → Kind} {a : Deciding} {o : Placing}

/-! ## A condition is only a wish

    Alice and Bob each book the room, "only if nobody else has". **Both are told that they have it.** -/
noncomputable abbrev noConditions (K : Nat → Kind) (a : Deciding) (o : Placing) : Library := judges K a o (saying (fun h p r => ¬ r.isWord ∧ right_ a h p r = .refused .condition) .accepted a)
theorem noConditions_breaks (law : a.Lawful) (b : Begins a) : ¬ TYPE_20 a (noConditions K a o) ∧ ¬ APP_6 a (noConditions K a o) := by
  have so : solo Stopped.world 1 = true := by decide
  have m2 : Stopped.books 2 ∈ actsOf Stopped.world := by decide
  have m3 : Stopped.books 3 ∈ actsOf Stopped.world := by decide
  have h2 := (mem_acts.mp m2).1; have h3 := (mem_acts.mp m3).1
  have f2 := Stopped.fit law b m2; have f3 := Stopped.fit law b m3
  have lo : Local (saying (fun h p r => ¬ r.isWord ∧ right_ a h p r = .refused .condition) .accepted a) := saying_local law fun {p h k} g => funext fun r => by rw [congrFun (right_local law g) r]
  -- Neither needs anything. So if one of them does not stand, that is for its condition.
  have acc : ∀ {r}, Fit (stage a Stopped.world 1) r → r.needs = [] → r.part = 1 → Acc (noConditions K a o) ((noConditions K a o).run mine (got Stopped.world)) r := fun {r} f n p => by
    unfold Acc; rw [got_verdict _ lo.evidence, p]
    by_cases w : right_ a Stopped.world 1 r = .refused .condition
    · exact saying_yes ⟨f.2.1, w⟩
    · rw [saying_no fun q => w q.2]
      rcases answer_good f.2.2 f.1 with ⟨y, _⟩ | ⟨ns, ⟨y, _⟩ | ⟨_, nh⟩⟩
      · exact y
      · exact absurd y w
      · exfalso
        rcases (right_answer (a := a) Stopped.world 1 r f).2 ns with ⟨x, fx, sx, st⟩ | ⟨y, x, fy, st, rn, fx, sx, rn'⟩ | ⟨_, _, s, _⟩
        · exact nh (.inl ⟨x, fx, sx, st⟩)
        · exact nh (.inr ⟨y, x, fy, st, rn, fx, sx, rn'⟩)
        · have := s.2.2; rw [n] at this; cases this
  have stop := Stopped.stop law h3 h2 (by decide) (by decide) (by decide)
  refine ⟨fun line => ?_, fun line => ?_⟩
  · have nl : ¬ Listed (stage a Stopped.world 1) (Stopped.books 2) := stop.1
    have := (line.2.2 mine (got Stopped.world) (Stopped.books 2) (got_calm _) ((got_here _).mpr h2) f2.2.1 (by rw [got_stage law]; exact nl)).1 (acc f2 rfl rfl) (Stopped.books 3) (by rw [got_stage law]; exact f3.1) f3.2.1 (acc f3 rfl rfl)
      (by rw [got_stage law]; exact stop.2.1)
    rw [got_stage law] at this
    rcases this with e | k | k
    · cases e
    · exact stop.2.2.2.1 k
    · exact stop.2.2.2.2 k
  · have j := (line mine (got Stopped.world) 1 (got_calm _)).1
    rw [got_stage law] at j
    exact ((j _ f2).1 (acc f2 rfl rfl)).1 _ f3 stop (acc f3 rfl rfl)
theorem noConditions_keeps (law : a.Lawful) (order : o.Lawful) : let L := noConditions K a o; Shows K a o L ∧ Steady K a o L ∧ ByPart a L ∧ RIGHTS_5 a L ∧ KNOW_7 a L ∧ MOVE_4 a L ∧ EVOLVE_12 a L := by
  have lo : Local (saying (fun h p r => ¬ r.isWord ∧ right_ a h p r = .refused .condition) .accepted a) := saying_local law fun {p h k} g => funext fun r => by rw [congrFun (right_local law g) r]
  refine ⟨shows_ law order, steady_ law lo.evidence, by_part law lo, over_RIGHTS_5 fun h p r _ w => ?_, over_KNOW_7 law (fun h p r x m li => ?_) (same_words fun _ _ _ w => w.1), over_MOVE_4 order fun h p r x act e => .inr ?_, over_EVOLVE_12 fun h p r _ act => ?_⟩
  · rw [saying_no fun q => q.1 w]
  · rw [saying_no fun q => by rw [right_listed x m li] at q; exact nomatch q.2]; exact right_listed x m li
  · by_cases w : right_ a h p r = .refused .condition
    · exact ((right_MERGE_14 x act).2.2.1 (by rw [w]; rfl)).elim (fun bd => (by
        rw [show right_ a h p r = _ from answer_bad act bd] at w
        rcases bad_reason bd with ⟨q, _⟩ | ⟨_, q, _⟩ | ⟨q, _⟩ <;> rw [q] at w <;> cases w)) fun g => g.1.made
    · rw [saying_no fun q => w q.2] at e; exact right_made act e
  · by_cases w : ¬ r.isWord ∧ right_ a h p r = .refused .condition
    · rw [saying_yes w, w.2]; exact ⟨nofun, nofun⟩
    · rw [saying_no w]

/-! ## Two people have one seat -/
theorem twice_breaks_CLAIM_1 (law : a.Lawful) (b : Begins a) : ¬ CLAIM_1 a (grants Twice K a o) := by
  have here : ∀ {s}, Here Twice.world s → s = seats 2 ∨ s = asks 3 2 ∨ s = asks 4 2 ∨ s = awardOf 5 2 3 ∨ s = awardOf 6 2 4 := fun x => by have := x.1; simpa [Twice.world] using this
  have st : Still Twice.world := fun s w x e => by rcases here x with rfl | rfl | rfl | rfl | rfl <;> cases e <;> rfl
  have own : OneName Twice.world := fun x y hx hy e => by rcases here hx with rfl | rfl | rfl | rfl | rfl <;> rcases here hy with rfl | rfl | rfl | rfl | rfl <;> first | rfl | exact nomatch e
  have plain : ∀ s w, Here Twice.world s → s.body = .says w → (∃ g ds n m sh, w = .terms g ds n m sh) ∨ ∃ t c k, w = .award t c k := fun s w x e => by
    rcases here x with rfl | rfl | rfl | rfl | rfl <;> cases e <;> first | exact .inl ⟨_, _, _, _, _, rfl⟩ | exact .inr ⟨_, _, _, rfl⟩
  have say : ∀ {s w}, .record s ∈ Twice.world → s.body = .says w → s.doc = home → s.who = 0 → s.part = 1 → (stage a Twice.world 1).says s := fun m e d w p => ⟨b.says st ⟨m, d⟩ e w, .inl p⟩
  have t2 := say (s := seats 2) (.head _) rfl rfl rfl rfl
  have won : ∀ n c, .record (awardOf n 2 c) ∈ Twice.world → Twice (stage a Twice.world 1) 2 c 1 := fun n c m =>
    ⟨seats 2, _, [0], 1, 1, [], t2, rfl, rfl, fun t _ _ _ _ c _ bd => .inl (by rcases here (law.here c.1).1 with rfl | rfl | rfl | rfl | rfl <;> cases bd; rfl), by decide, [0], by simp, by decide,
      fun d md => by cases List.mem_singleton.mp md; exact ⟨.head _, _, say m rfl rfl rfl rfl, rfl, rfl⟩⟩
  intro line
  have nn : ∀ q x ns, .newer q x ns ∉ Twice.world := fun q x ns i => by simp [Twice.world] at i
  have h3 : Here Twice.world (asks 3 2) := ⟨.tail _ (.head _), rfl⟩
  have h4 : Here Twice.world (asks 4 2) := ⟨.tail _ (.tail _ (.head _)), rfl⟩
  have acc : ∀ n, (won' : Twice (stage a Twice.world 1) 2 n 1) → Acc (grants Twice K a o) ((grants Twice K a o).run mine (got Twice.world)) (asks n 2) := fun n w => by
    unfold Acc; rw [got_verdict _ (saying_stage law _ _).evidence]
    exact saying_yes ⟨(fun ⟨_, e⟩ => nomatch e), asks_free law plain, _, rfl, w, asks_good law b st (by decide) own nn plain n 2⟩
  have reg : Regarding (stage a (held a mine (got Twice.world)) 1) 2 ⟨1, 0⟩ := ⟨seats 2, [0], 1, 1, [], .inr (by rw [got_stage law]; exact t2), rfl, rfl⟩
  rcases line.1 mine (got Twice.world) 1 ⟨1, 0⟩ (got_calm _) (got_one _ own) (fun t ds need m sh c _ bd => by rw [got_stage law] at c; rcases here (law.here c.1).1 with rfl | rfl | rfl | rfl | rfl <;> cases bd; exact Nat.le_refl 1)
    (asks 3 2) (asks 4 2) 0 0 ⟨(got_here _).mpr h3, rfl⟩ ⟨(got_here _).mpr h4, rfl⟩ (fun ⟨_, e⟩ => nomatch e) (fun ⟨_, e⟩ => nomatch e) (acc 3 (won 5 3 (by simp [Twice.world]))) (acc 4 (won 6 4 (by simp [Twice.world]))) ⟨2, rfl, reg⟩ ⟨2, rfl, reg⟩ with e | ⟨l, _⟩
  · cases e
  · rw [got_stage law] at l; exact asks_free law plain l

/-! ## Something is final before what it rests on is -/
theorem soldEarly_breaks_CLAIM_7 (law : a.Lawful) (b : Begins a) : ¬ CLAIM_7 a (soldEarly K a o) := fun line => by
  have here : ∀ {s}, Here SoldEarly.world s → s = typed ∨ s = sale ∨ s.body = .says (.settle none [2]) := fun x => by
    have m := all_of rfl x; simp only [SoldEarly.world, recordsOf, List.filterMap_cons, List.filterMap_nil, typed, sale, ite_true, List.mem_cons, List.not_mem_nil, or_false] at m
    rcases m with rfl | rfl | rfl
    · exact .inl rfl
    · exact .inr (.inl rfl)
    · exact .inr (.inr rfl)
  have st : Still SoldEarly.world := fun s w x e => by rcases here x with rfl | rfl | e' <;> first | (rw [e'] at e; cases e; rfl) | cases e
  have made : sale.WellMade := ⟨rfl, (fun ⟨_, e⟩ => nomatch e), (fun e m b s d => by cases List.mem_singleton.mp m; cases d), fun ⟨e, m, h⟩ => by cases List.mem_singleton.mp m; rcases h with ⟨_, h⟩ | h <;> cases h⟩
  have li : Listed (stage a SoldEarly.world 1) sale := ⟨{ name := 3, who := 0, body := .says (.settle none [2]) }, none, [2], ⟨b.says st ⟨.tail _ (.tail _ (.head _)), rfl⟩ rfl rfl, .inl rfl⟩, rfl, .head _⟩
  obtain ⟨x, _, e, f⟩ := ((line mine (got SoldEarly.world) sale (got_calm _) ((got_here _).mpr ⟨.tail _ (.head _), rfl⟩) ((soldEarly_final (got_calm _)).mpr ⟨made, by rw [got_stage law]; exact li⟩)).1 made.acts).2.1 1 (.head _)
  obtain ⟨_, s, q, l, c, bd, i⟩ := (soldEarly_final (got_calm _)).mp f
  rcases here ((got_here _).mp (law.here c.1).1) with rfl | rfl | e'
  · cases bd
  · cases bd
  · rw [e'] at bd; cases bd; rw [e] at i; exact absurd (List.mem_singleton.mp i) (by decide)

/-! ## While a claim waits, all else that its author does waits -/

/-- A rule of one's own that holds back what is right for the sake of something else that is here. Everything of this kind keeps the same lines. -/
def Held (a : Deciding) (other : List Fact → Part → Record → Prop) (h : List Fact) (p : Part) (r : Record) : Prop := ¬ r.isWord ∧ ¬ Listed (stage a h p) r ∧ right_ a h p r = .accepted ∧ other h p r
theorem Held.keeps {other : List Fact → Part → Record → Prop} (law : a.Lawful) (order : o.Lawful) (at_ : ∀ {p h k}, Agree p h k → other h p = other k p) {v : Verdict} (no : v ≠ .accepted ∧ v ≠ .refused (.ground .claim) ∧ v ≠ .refused (.ground .bound)) (nw : v ≠ .waiting .newer) :
    let L := judges K a o (saying (Held a other) v a); Shows K a o L ∧ Steady K a o L ∧ ByPart a L ∧ Careful a L ∧ EVOLVE_12 a L := by
  have lo : Local (saying (Held a other) v a) := saying_local law fun {p h k} g => funext fun r => by unfold Held; rw [stage_eq law g, congrFun (right_local law g) r, at_ g]
  refine ⟨shows_ law order, steady_ law lo.evidence, by_part law lo, refusing law order no (fun _ _ _ _ w => ⟨w.1, w.2.1⟩) (.inr fun _ _ _ _ w => by rw [w.2.2.1]; decide), over_EVOLVE_12 fun h p r _ act => ?_⟩
  by_cases w : Held a other h p r
  · rw [saying_yes w, w.2.2.1]; exact ⟨fun e => absurd e nw, nofun⟩
  · rw [saying_no w]
theorem at_same {p : Part} {h k : List Fact} (law : a.Lawful) (g : Agree p h k) : At h p = At k p := congrArg Stage.there (stage_eq law g)
def ClaimWaits (a : Deciding) (h : List Fact) (p : Part) (r : Record) : Prop := ∃ c, At h p c ∧ c.name ≠ r.name ∧ c.who = r.who ∧ c.claims ≠ none ∧ (right_ a h p c).isWaiting = true
noncomputable abbrev claimsBlock (K : Nat → Kind) (a : Deciding) (o : Placing) : Library := judges K a o (saying (Held a (ClaimWaits a)) (.waiting .rests) a)
theorem ClaimWaits.at_ (law : a.Lawful) {p : Part} {h k : List Fact} (g : Agree p h k) : ClaimWaits a h p = ClaimWaits a k p := funext fun r => by unfold ClaimWaits; rw [at_same law g, right_local law g]
theorem claimsBlock_keeps (law : a.Lawful) (order : o.Lawful) : let L := claimsBlock K a o; Shows K a o L ∧ Steady K a o L ∧ ByPart a L ∧ Careful a L ∧ EVOLVE_12 a L := Held.keeps law order (ClaimWaits.at_ law) ⟨nofun, nofun, nofun⟩ nofun
/-- What holds in a small world of two acts. -/
theorem two_acts (law : a.Lawful) {x y : Record} (hx : ¬ x.isWord) (hy : ¬ y.isWord) : let h : List Fact := [.record x, .record y];
    Still h ∧ (∀ {p s}, ¬ (stage a h p).says s) ∧ (∀ q z ns, .newer q z ns ∉ h) := by
  have nw : ∀ s, Here [.record x, .record y] s → ¬ s.isWord := fun s z => by rcases two_here z with rfl | rfl; exact hx; exact hy
  exact ⟨fun s w z e => (nw s z ⟨w, e⟩).elim, fun c => nw _ (law.here c.1).1 (law.here c.1).2, fun q z ns i => by simp at i⟩
theorem claimsBlock_breaks_CLAIM_5 (law : a.Lawful) (b : Begins a) : ¬ CLAIM_5 a (claimsBlock K a o) := fun line => by
  have lo : ByEvidence (saying (Held a (ClaimWaits a)) (.waiting .rests) a) := (saying_local law fun {p h k} g => funext fun r => by unfold Held; rw [stage_eq law g, congrFun (right_local law g) r, ClaimWaits.at_ law g]).evidence
  have so1 : soloActs [.record typed] 1 = true := by decide
  have cact : ¬ (asks 3 2).isWord := fun ⟨_, e⟩ => nomatch e
  have ⟨st, silent, nn⟩ := two_acts law cact typed_made.acts
  have big := b.room st (a := a) 0 1
  have mo := first_may law b st (r := asks 3 2) rfl
  have noterms : ∀ {n ds need left sh}, ¬ Terms (stage a [.record (asks 3 2), .record typed] 1) n ds need left sh := fun ⟨_, _, _, ⟨c, _⟩, _⟩ => silent c
  -- Nobody said how much there is, so nobody can say yet.
  have waits : (right_ a [.record (asks 3 2), .record typed] 1 (asks 3 2)).isWaiting = true := by
    rw [show right_ a [.record (asks 3 2), .record typed] 1 (asks 3 2) = _ from answer_waits cact ?_ ?_]; rfl
    · exact not_bad_if ⟨rfl, cact, (fun e m b s d => by cases List.mem_singleton.mp m; cases d), fun _ => ⟨rfl, rfl, rfl⟩⟩ rfl rfl (fun c _ l => l.elim (fun ⟨_, _, _, _, t, _⟩ => noterms t) fun ⟨_, _, _, _, t, _⟩ => noterms t) rfl
        (fun e m c i d => by cases List.mem_singleton.mp m; cases d) mo.2 (fun ⟨_, _, _, c, _⟩ => silent c) (fun _ ⟨_, _, _, ⟨_, s⟩, _⟩ => silent s.1.1) (room_of (r := asks 3 2) (Nat.lt_of_lt_of_le (by decide) big) (Nat.lt_of_lt_of_le (by decide) big)) (flat_of rfl rfl) rfl rfl
    · intro g; cases g with
      | settled _ _ l => obtain ⟨_, _, _, c, _⟩ := l; exact silent c
      | fit _ _ cl => rcases cl.2.2 _ rfl with ⟨_, _, _, _, t, _⟩ | ⟨_, _, _, _, _, t, _⟩ <;> exact noterms t
  have free : ∀ s, Here [.record (asks 3 2), .record typed] s → s.only = [] := fun s x => by rcases two_here x with rfl | rfl <;> rfl
  have ok2 := (typed_counts law b st (by decide) (two_one (by decide)) (two_ground (fun n m => nomatch m) fun n m => nomatch m) free nn (fun s c => (silent c).elim) ⟨.tail _ (.head _), rfl⟩).2
  have ok1 := al_right (a := a) so1 law b (r := typed) (by decide)
  have := line mine [.record typed] typed (asks 3 2) (two_ground (fun n m => nomatch m) fun n m => nomatch m) ⟨.head _, rfl⟩ typed_made.acts cact nofun (by
      rw [show (claimsBlock K a o).verdict ((claimsBlock K a o).on mine (.record (asks 3 2) :: [.record typed])) (asks 3 2) = _ from got_verdict _ lo (asks 3 2), saying_no fun w => ?_]
      · exact waits
      · have e := w.2.2.1; have ww := waits; rw [show right_ a [.record (asks 3 2), .record typed] 1 (asks 3 2) = .accepted from e] at ww; cases ww)
    ⟨(fun ⟨_, e⟩ => nomatch e), fun _ => ⟨b.dumb (am_still (al_ so1).1) cact, typed_apart (by decide) fun e m b s d => by cases List.mem_singleton.mp m; cases d⟩⟩
    (fun y u => by rw [typed_under u]; exact ⟨fun ov => (room_of (r := typed) (Nat.lt_of_lt_of_le (by decide) big) (Nat.lt_of_lt_of_le (by decide) big) ov).elim, fun _ e => nomatch e⟩) (fun y u => by rw [typed_under u]; rfl) (by
      unfold Acc; rw [show (claimsBlock K a o).verdict ((claimsBlock K a o).on mine [.record typed]) typed = _ from got_verdict _ lo typed, saying_no fun w => ?_]
      · exact ok1
      · obtain ⟨c, hc, n, _⟩ := w.2.2.2; have := hc.1.1; simp at this; subst this; exact n rfl)
  unfold Acc at this
  rw [show (claimsBlock K a o).verdict ((claimsBlock K a o).on mine (.record (asks 3 2) :: [.record typed])) typed = _ from got_verdict _ lo typed,
    saying_yes ⟨typed_made.acts, fun ⟨_, _, _, c, _⟩ => silent c, ok2, asks 3 2, ⟨⟨.head _, rfl⟩, rfl⟩, by decide, rfl, nofun, waits⟩] at this
  cases this
end Ecrdt.One
