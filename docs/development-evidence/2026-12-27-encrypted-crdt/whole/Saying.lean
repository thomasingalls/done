import World1
/-! **Judging by a rule of one's own.** A library that says something of its own in some cases, and otherwise what is right (`saying`), and what it keeps by that. The mistakes in `Breaks1` are made of this.

    Whoever says no too often keeps other lines than whoever says yes too often: `refusing`. -/
namespace Ecrdt.One
variable {K : Nat → Kind} {a : Deciding} {o : Placing}

/-- A device of the person who began the document. -/
def mine : Owner := ⟨0, 0, 0⟩
section
variable {J : List Fact → Part → Record → Verdict} (law : a.Lawful) (h : List Fact)
/-- That device after one message with all of this. -/
abbrev got (h : List Fact) : List Event := [Library.bundle mine h]
theorem got_calm : Calm (got h) := calm_bundle mine h
theorem got_same : Same (held a mine (got h)) h := evidence_bundle mine h
theorem got_here {r : Record} : Here (held a mine (got h)) r ↔ Here h r := ⟨fun x => ⟨(got_same h _).mp x.1, x.2⟩, fun x => ⟨(got_same h _).mpr x.1, x.2⟩⟩
theorem got_one (one : OneName h) : OneName (held a mine (got h)) := fun x y hx hy => one x y ((got_here h).mp hx) ((got_here h).mp hy)
theorem got_ground (g : Grounded h) : Grounded (held a mine (got h)) := let ⟨t, f⟩ := g; ⟨t, fun r x => f r ((got_here h).mp x)⟩
include law
theorem got_stage (p : Part) : stage a (held a mine (got h)) p = stage a h p := stage_eq law ((got_same h).agree p)
omit law in
theorem got_verdict (ev : ByEvidence J) (r : Record) : (judges K a o J).verdict ((judges K a o J).run mine (got h)) r = J h r.part r := by
  rw [by_verdict mine (got_calm h).quiet]; exact congrFun (ev (got_same h).like r.part) r
end

/-! ## Judging something by a rule of one's own -/

open Classical in
/-- In this case it says that, and otherwise what is right. -/
noncomputable def saying (when : List Fact → Part → Record → Prop) (v : Verdict) (a : Deciding) (h : List Fact) (p : Part) (r : Record) : Verdict := if when h p r then v else right_ a h p r
section
variable {when : List Fact → Part → Record → Prop} {v : Verdict} {h : List Fact} {p : Part} {r : Record}
theorem saying_yes (c : when h p r) : saying when v a h p r = v := ite_eq_left c
theorem saying_no (c : ¬ when h p r) : saying when v a h p r = right_ a h p r := ite_eq_right c
theorem right_local (law : a.Lawful) : Local (right_ a) := fun _ _ _ g => by funext r; unfold right_; rw [stage_eq law g]
theorem saying_evidence (law : a.Lawful) (e : ∀ {h k}, Like h k → ∀ p, when h p = when k p) : ByEvidence (saying when v a) := fun _ _ s p => by
  funext r; unfold saying; rw [e s p, show right_ a _ p r = _ from congrFun ((right_local law).evidence s p) r]
theorem saying_records (law : a.Lawful) (e : ∀ {h k}, (∀ p, Agree p h k) → ∀ p, when h p = when k p) : ByRecords (saying when v a) := fun _ _ s p => by
  funext r; unfold saying; rw [e s p, show right_ a _ p r = _ from congrFun ((right_local law).records s p) r]
theorem saying_local (law : a.Lawful) (e : ∀ {p h k}, Agree p h k → when h p = when k p) : Local (saying when v a) := fun _ _ _ g => by
  funext r; unfold saying; rw [e g, show right_ a _ _ r = _ from congrFun (right_local law g) r]
end

section
variable {h : List Fact} {p q : Part} (b : Begins a) (so : solo h p = true)
include b so
/-- What person 0 says counts, and what anybody else says does not, where it takes a right to say it. -/
theorem says_0 {s : Record} {w : Word} (x : Here h s) (bd : s.body = .says w) (who : s.who = 0) (n : Near q s.part) : (stage a h q).says s := ⟨b.says (am_still so) x bd who, n⟩
theorem says_who (law : a.Lawful) {s : Record} {w : Word} {x : Right} (c : (stage a h q).says s) (bd : s.body = .says w) (t : w.takes = some x) : s.who = 0 :=
  Classical.byContradiction fun ne => b.others (am_still so) s x ne (law.entitled c.1 bd t)
end
/-- If it goes by the stage of the part, it goes by that part alone. -/
theorem saying_stage (law : a.Lawful) (W : Stage → Record → Prop) (v : Verdict) : Local (saying (fun h p => W (stage a h p)) v a) := saying_local law fun g => by rw [stage_eq law g]
/-- A rule of one's own about acts leaves words alone. -/
theorem same_words {when : List Fact → Part → Record → Prop} {v : Verdict} (only : ∀ h p r, when h p r → ¬ r.isWord) : ∀ h p r, At h p r → r.isWord → right_ a h p r = .accepted → saying when v a h p r = .accepted :=
  fun h p r _ w e => (saying_no fun q => only h p r q w).trans e
/-- "No room" is only ever said where there is none. -/
theorem right_bound {h : List Fact} {p : Part} {r : Record} (e : right_ a h p r = .refused (.ground .bound)) : Over (stage a h p) r := by
  by_cases w : r.isWord
  · unfold right_ answer at e; rw [ite_eq_left w] at e; repeat' split at e
    all_goals cases e
  · by_cases b : Bad (stage a h p) r
    · rw [show right_ a h p r = _ from answer_bad w b] at e
      rcases bad_reason b with ⟨q, _⟩ | ⟨g, q, _, ag⟩ | ⟨q, _⟩
      · rw [q] at e; cases e
      · rw [q] at e; cases e; exact ag
      · rw [q] at e; cases e
    · by_cases g : Good (stage a h p) r
      · rw [show right_ a h p r = _ from answer_act w, ite_eq_right b, ite_eq_left g] at e; repeat' split at e
        all_goals cases e
      · rw [show right_ a h p r = _ from answer_waits w b g] at e; cases e
theorem saying_bound {when : List Fact → Part → Record → Prop} {v : Verdict} (n : v ≠ .refused (.ground .bound)) : ∀ h p r, At h p r → saying when v a h p r = .refused (.ground .bound) → Over (stage a h p) r := fun h p r _ e => by
  by_cases w : when h p r
  · rw [saying_yes w] at e; exact absurd e n
  · rw [saying_no w] at e; exact right_bound e
/-- What has to count does count, if a library keeps MERGE_14. -/
theorem must_count {L : Library} (line : MERGE_14 a L) (law : a.Lawful) {h : List Fact} (gr : Grounded h) (free : ∀ s, Here h s → s.only = []) {r : Record} (x : Here h r) (g : Good (stage a h r.part) r) :
    Acc L (L.run mine (got h)) r :=
  (line mine (got h) r (got_calm h) ((got_here h).mpr x) g.made.acts).2.2.2 (got_ground h gr) (fun y u => by
    rw [got_stage law] at u; cases u with | self => exact free _ x | more _ _ _ is => exact free _ is.1) (by rw [got_stage law]; exact g)

/-! ### What is kept by whoever only says no more often, and by whoever says yes too often -/

/-- Lines that hold as long as nothing counts that ought not to, and whatever is settled counts. -/
structure Careful (a : Deciding) (L : Library) : Prop where
  cost_5 : COST_5 a L
  cost_8 : COST_8 a L
  claim_3 : CLAIM_3 a L
  forget_25 : FORGET_25 a L
  know_7 : KNOW_7 a L
  rights_5 : RIGHTS_5 a L
  move_4 : MOVE_4 a L
section
theorem right_over {h : List Fact} {p : Part} {r : Record} (act : ¬ r.isWord) (nl : ¬ Listed (stage a h p) r) (ov : Over (stage a h p) r) : (right_ a h p r).isRefused = true := bad_ref act (.ground r .bound nl ov)
theorem right_listed {h : List Fact} {p : Part} {r : Record} (x : At h p r) (made : r.WellMade) (li : Listed (stage a h p) r) : right_ a h p r = .accepted :=
  ((answer_good (.settled r made li) x).resolve_right fun z => z.1 (.inl li)).1
variable (law : a.Lawful) (order : o.Lawful)
include law order
/-- **Somebody who says no, or not yet, where that is wrong**, but never about a word or about what is settled. -/
theorem refusing {when : List Fact → Part → Record → Prop} {v : Verdict} (no : v ≠ .accepted ∧ v ≠ .refused (.ground .claim) ∧ v ≠ .refused (.ground .bound)) (only : ∀ h p r, At h p r → when h p r → ¬ r.isWord ∧ ¬ Listed (stage a h p) r)
    (still : v.isRefused = true ∨ ∀ h p r, At h p r → when h p r → ¬ (right_ a h p r).isRefused = true) : Careful a (judges K a o (saying when v a)) := by
  have strict : ∀ h p r, At h p r → saying when v a h p r = .accepted → right_ a h p r = .accepted := fun h p r _ e => by
    by_cases w : when h p r
    · rw [saying_yes w] at e; exact absurd e no.1
    · rwa [saying_no w] at e
  have ref : ∀ h p r, At h p r → (right_ a h p r).isRefused = true → (saying when v a h p r).isRefused = true := fun h p r x e => by
    by_cases w : when h p r
    · rw [saying_yes w]; exact still.resolve_right fun q => q h p r x w e
    · rwa [saying_no w]
  have up : ∀ h p r, At h p r → r.WellMade → Listed (stage a h p) r → saying when v a h p r = .accepted := fun h p r x m li => by
    rw [saying_no fun w => (only h p r x w).2 li]; exact right_listed x m li
  have words : ∀ h p r, At h p r → r.isWord → saying when v a h p r = right_ a h p r := fun h p r x w => saying_no fun q => (only h p r x q).1 w
  exact ⟨over_COST_5 (fun h p r x act nl ov => ref h p r x (right_over act nl ov)) (saying_bound no.2.2), over_COST_8 fun h p r x _ _ => strict h p r x,
    over_CLAIM_3 law (fun h p r x _ => strict h p r x) fun h p r x _ e => (by
      by_cases w : when h p r
      · rw [saying_yes w] at e; exact absurd e no.2.1
      · rwa [saying_no w] at e),
    over_FORGET_25 law up fun h p r x m be nl => ref h p r x (bad_ref m.acts (.ground r .late nl be)), over_KNOW_7 law up fun h p r x w e => (words h p r x w).trans e,
    over_RIGHTS_5 fun h p r x w => by rw [words h p r x w], over_MOVE_4 order fun h p r x act e => .inr (right_made act (strict h p r x e))⟩
end

/-- All that is here, one after another. -/
theorem all_of {h : List Fact} {T : List Record} (e : recordsOf h = T) {s : Record} (x : Here h s) : s ∈ T := e ▸ mem_records.mpr x
/-- A letter that person 0 typed. Its name is 1. -/
def typed : Record := { name := 1, who := 0, body := .does [{ does := .make 0 {} [5] }] }

/-- Which records are here can be read off. -/
macro "read_off " m:ident " in " w:ident : tactic =>
  `(tactic| simp only [$w:ident, recordsOf, List.filterMap_cons, List.filterMap_nil, typed, ite_true, List.mem_cons, List.not_mem_nil, or_false] at $m:ident)
theorem typed_made : typed.WellMade := ⟨rfl, fun ⟨_, e⟩ => (by cases e), fun e m b s d => (by cases List.mem_singleton.mp m; cases d), fun _ => ⟨rfl, rfl, rfl⟩⟩
/-- And it counts, whatever else is here, as long as nobody said anything against it. -/
theorem typed_good (law : a.Lawful) (b : Begins a) {h : List Fact} (st : Still h) (few : h.length < 1000) (one : OneName h) (sky : ¬ (stage a h 1).clouded typed)
    (late : ¬ Behind (stage a h 1) typed) (off : ∀ e, ¬ ShutOff (stage a h 1) typed e) : Good (stage a h 1) typed :=
  have mo := first_may law b st (r := typed) rfl
  have big := b.room st 0 1
  good_if typed_made rfl rfl rfl rfl (fun e m c i d => by cases List.mem_singleton.mp m; cases d) mo.1 mo.2 sky late off (room_of (r := typed) (Nat.lt_of_lt_of_le (by decide) big) (Nat.lt_of_lt_of_le few big))
    (fun x y tx ty => one x y tx.1 ty.1) (.zero _ rfl rfl) (flat_of rfl rfl) (fun i m => nomatch m) fun i m => nomatch m
theorem got_still {h : List Fact} (st : Still h) : Still (held a mine (got h)) := fun s w x => st s w ((got_here h).mp x)
/-- One more act that is no testimony leaves all words and rights as they were. -/
theorem listed_act (law : a.Lawful) {h : List Fact} {x r : Record} {p : Part} (act : ¬ x.isWord) (te : ¬ a.tells h x) : Listed (stage a (.record x :: h) p) r ↔ Listed (stage a h p) r :=
  exists_congr fun s => exists_congr fun _ => exists_congr fun _ => and_congr_left fun _ => and_congr_left fun _ => (law.still act te).1 s
/-- A rule of one's own that one more act without a say does not touch. -/
theorem going {when : List Fact → Part → Record → Prop} {v : Verdict} (law : a.Lawful) (lo : ByEvidence (saying when v a)) (same : ∀ h r x, Here h r → ¬ r.isWord → ¬ x.isWord → ¬ a.tells h x → NoSay (stage a h r.part) r x →
    (∀ y, Under (stage a h r.part) r y → y.only = []) → ((right_ a (.record x :: h) r.part r = .accepted ↔ right_ a h r.part r = .accepted) ∧ ((right_ a (.record x :: h) r.part r).isRefused = true ↔ (right_ a h r.part r).isRefused = true)) →
    (when (.record x :: h) r.part r ↔ when h r.part r)) : GO_1 a (judges K a o (saying when v a)) :=
  over_GO_1 law lo fun h r x _ he ra xa te no un old => by
    have := same h r x he ra xa te no un old
    by_cases w : when h r.part r
    · rw [saying_yes w, saying_yes (this.mpr w)]; exact ⟨.rfl, .rfl⟩
    · rw [saying_no w, saying_no fun q => w (this.mp q)]; exact old
/-- The lines of the first layer that only ask for acts, apart from what `Careful` and `ByPart` hold. -/
structure Exact (K : Nat → Kind) (a : Deciding) (o : Placing) (L : Library) : Prop where
  merge_14 : MERGE_14 a L
  go_1 : GO_1 a L
  rights_9 : RIGHTS_9 a L
  app_6 : APP_6 a L
  evolve_12 : EVOLVE_12 a L
  edit_16 : EDIT_16 K a o L
/-- Whoever judges acts right keeps all of these. -/
theorem acts_right {J : List Fact → Part → Record → Verdict} (law : a.Lawful) (order : o.Lawful) (lo : ByEvidence J) (e : ∀ h p r, ¬ r.isWord → J h p r = right_ a h p r) : Exact K a o (judges K a o J) where
  merge_14 := over_MERGE_14 fun h p r x act => by rw [e h p r act]; exact right_MERGE_14 x act
  go_1 := over_GO_1 law lo fun h r x _ _ act _ _ _ _ old => by rw [e _ _ r act, e _ _ r act]; exact old
  rights_9 := over_RIGHTS_9 law lo fun h r x _ _ _ act _ _ _ old => by rw [e _ _ r act, e _ _ r act]; exact old
  app_6 := over_APP_6 fun h p r f => e h p r f.2.1
  evolve_12 := over_EVOLVE_12 fun h p r _ act => by rw [e h p r act]
  edit_16 := over_EDIT_16 order (fun h p r _ act ac => right_made act (e h p r act ▸ ac)) fun h p r x act ac nl n m => by
    obtain ⟨y, y1, y2, y3, y4⟩ := right_needs x act (e h p r act ▸ ac) nl n m
    exact ⟨y, y1, y2, (e h p y y3.made.acts).trans y4⟩
/-- **What one person's work shows in any library that keeps MERGE_14.** -/
theorem any_plain {L : Library} (line : MERGE_14 a L) (law : a.Lawful) (b : Begins a) {h : List Fact} {p : Part} (so : soloActs h p = true) :
    Flat (scene a L (L.run mine (got h)) (held a mine (got h)) p) (actsOf h) := by
  refine plain_of so law b (got_same h) fun r => ⟨fun x => (al_at so).mp ⟨(got_here h).mp x.1.1, x.1.2⟩, fun m => ?_⟩
  have x := am_at (al_ so).1 m
  exact ⟨⟨(got_here h).mpr x.1, x.2⟩, must_count line law (am_ground (al_ so).1) (fun s x => ((al_ so).2.1 s x).2) x.1 (by rw [x.2]; exact al_good so law b m)⟩
end Ecrdt.One
