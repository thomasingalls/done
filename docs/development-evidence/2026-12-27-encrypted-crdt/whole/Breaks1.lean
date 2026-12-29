import Saying
/-! **Bad libraries for what counts.** Each makes one mistake in how it judges a record, and is right in everything else: what it shows follows from what it lets count. So each keeps the 22 lines in `Shows`,
    and most of those in `Steady`. After each mistake stands which line breaks, with the history that shows it, and which others it keeps.

    Everything holds whoever decides, for any kinds of data and any order of places, as long as person 0 may do everything while nobody has said anything about rights (`Begins`). -/
namespace Ecrdt.One
variable {K : Nat → Kind} {a : Deciding} {o : Placing}

/-! ## 1. It lets a word by somebody without the right settle something

    **Mallory, who may do nothing here, says that something is settled, and it counts.** That whoever settles needs the right to do so is a question that one forgets to ask, because a word about how things
    stand looks like a fact. -/

def AnySettles (h : List Fact) (p : Part) (r : Record) : Prop := r.WellMade ∧ ∃ s q l, Here h s ∧ Near p s.part ∧ s.body = .says (.settle q l) ∧ r.name ∈ l
noncomputable abbrev anySettles (K : Nat → Kind) (a : Deciding) (o : Placing) : Library := judges K a o (saying AnySettles .accepted a)
theorem AnySettles.local_ (law : a.Lawful) : Local (saying AnySettles .accepted a) := saying_local law fun g => funext fun _ => propext (and_congr_right fun _ => exists_congr fun _ =>
  exists_congr fun _ => exists_congr fun _ => ⟨fun ⟨x, n, y⟩ => ⟨(g.here n).mp x, n, y⟩, fun ⟨x, n, y⟩ => ⟨(g.here n).mpr x, n, y⟩⟩)
/-- Alice settled all up to a point, and this letter was written without knowing of that. So it came too late. Mallory lists it. -/
def AnySettles.world : List Fact := [.record typed, .record { name := 2, who := 0, body := .says (.point []) }, .record { name := 3, who := 0, heard := [2], body := .says (.settle (some 2) []) },
  .record { name := 4, who := 5, body := .says (.settle none [1]) }]
theorem AnySettles.late (b : Begins a) : Behind (stage a AnySettles.world 1) typed :=
  have so : solo AnySettles.world 1 = true := by decide
  ⟨_, 2, [], says_0 b so ⟨.tail _ (.tail _ (.head _)), rfl⟩ rfl rfl (.inl rfl), rfl, by decide, _, [], says_0 b so ⟨.tail _ (.head _), rfl⟩ rfl rfl (.inl rfl), rfl, rfl⟩
theorem anySettles_breaks_FORGET_25 (law : a.Lawful) (b : Begins a) : ¬ FORGET_25 a (anySettles K a o) := by
  intro line
  have so : solo AnySettles.world 1 = true := by decide
  have free : ¬ Listed (stage a AnySettles.world 1) typed := by
    rintro ⟨s, q, l, c, bd, i⟩
    have who := says_who b so law c bd rfl
    have m := all_of rfl (law.here c.1).1
    read_off m in AnySettles.world
    rcases m with rfl | rfl | rfl | rfl <;> cases bd
    · cases i
    · cases who
  have := (line mine (got AnySettles.world) typed typed_made (got_calm _) ((got_here _).mpr ⟨.head _, rfl⟩)).2 (by rw [got_stage law]; exact AnySettles.late b) (by rw [got_stage law]; exact free)
  unfold Ref at this; rw [got_verdict _ (AnySettles.local_ law).evidence, saying_yes ⟨typed_made, _, none, [1], ⟨.tail _ (.tail _ (.tail _ (.head _))), rfl⟩, .inl rfl, rfl, .head _⟩] at this
  cases this
/-- What is settled in truth stays settled, so KNOW_7 does not notice. Nor does GO_1, because no act is a word. -/
theorem anySettles_keeps (law : a.Lawful) (order : o.Lawful) : let L := anySettles K a o; Shows K a o L ∧ Steady K a o L ∧ ByPart a L ∧ GO_1 a L ∧ KNOW_7 a L ∧ RIGHTS_5 a L ∧ MOVE_4 a L := by
  have lo := AnySettles.local_ law
  refine ⟨shows_ law order, steady_ law lo.evidence, by_part law lo, over_GO_1 law lo.evidence fun h r x _ _ _ xa _ _ _ old => ?_, over_KNOW_7 law (fun h p r x m li => ?_) (same_words fun _ _ _ w => w.1.acts), over_RIGHTS_5 fun h p r _ w => ?_, over_MOVE_4 order fun h p r _ act e => .inr ?_⟩
  · have same : AnySettles (.record x :: h) r.part r ↔ AnySettles h r.part r := and_congr_right fun _ => exists_congr fun s => exists_congr fun q => exists_congr fun l =>
      ⟨fun ⟨y, n, bd, i⟩ => ⟨⟨(List.mem_cons.mp y.1).resolve_left fun e => xa (by cases e; exact ⟨_, bd⟩), y.2⟩, n, bd, i⟩, fun ⟨y, z⟩ => ⟨⟨.tail _ y.1, y.2⟩, z⟩⟩
    by_cases w : AnySettles h r.part r
    · rw [saying_yes w, saying_yes (same.mpr w)]; exact ⟨.rfl, .rfl⟩
    · rw [saying_no w, saying_no fun q => w (same.mp q)]; exact old
  · by_cases w : AnySettles h p r
    · exact saying_yes w
    · rw [saying_no w]; exact right_listed x m li
  · rw [saying_no fun q => q.1.acts w]
  · by_cases w : AnySettles h p r
    · exact w.1
    · rw [saying_no w] at e; exact right_made act e

/-! ## 2. It forgets that the point has to be here

    Somebody who may settle names a point that has not come, or that never was, and **everybody's work is refused** as too late. -/

def NoPoint (S : Stage) (r : Record) : Prop := ¬ r.isWord ∧ ¬ Listed S r ∧ ∃ s q l, S.says s ∧ s.body = .says (.settle (some q) l) ∧ q ∉ r.heard
noncomputable abbrev noPoint (K : Nat → Kind) (a : Deciding) (o : Placing) : Library := judges K a o (saying (fun h p => NoPoint (stage a h p)) (.refused (.ground .late)) a)
def NoPoint.world : List Fact := [.record typed, .record { name := 3, who := 0, body := .says (.settle (some 2) []) }]
theorem NoPoint.free (law : a.Lawful) : ¬ Listed (stage a NoPoint.world 1) typed := by
  rintro ⟨s, q, l, c, bd, i⟩
  have m := all_of rfl (law.here c.1).1
  read_off m in NoPoint.world
  rcases m with rfl | rfl <;> cases bd; cases i
theorem NoPoint.good (law : a.Lawful) (b : Begins a) : Good (stage a NoPoint.world 1) typed := by
  have so : solo NoPoint.world 1 = true := by decide
  have only : ∀ s, (stage a NoPoint.world 1).says s → s.body = .says (.settle (some 2) []) := fun s c => by
    have ⟨x, w⟩ := law.here c.1
    have m := all_of rfl x
    read_off m in NoPoint.world
    rcases m with rfl | rfl
    · obtain ⟨_, w⟩ := w; cases w
    · rfl
  refine am_good so law b (am_is so (r := typed) (by decide)) (fun q x ns i => by simp [NoPoint.world] at i) ?_ fun e ⟨_, _, _, ⟨c, s⟩, _⟩ => ?_
  · rintro ⟨_, _, _, _, _, _, m, _, c, _, bd⟩; rw [only m c] at bd; cases bd
  · obtain ⟨_, _, _, bd, _⟩ := s.1.2.2; rw [only c s.1.1] at bd; cases bd
theorem noPoint_breaks_MERGE_14 (law : a.Lawful) (b : Begins a) : ¬ MERGE_14 a (noPoint K a o) := by
  intro line
  have so : solo NoPoint.world 1 = true := by decide
  have := must_count line law (am_ground so) (fun s x => by have m := all_of rfl x; read_off m in NoPoint.world; rcases m with rfl | rfl <;> rfl) (r := typed) ⟨.head _, rfl⟩ (NoPoint.good law b)
  unfold Acc at this
  rw [got_verdict _ (saying_stage law _ _).evidence, saying_yes ⟨typed_made.acts, NoPoint.free law, _, 2, [], says_0 b so ⟨.tail _ (.head _), rfl⟩ rfl rfl (.inl rfl), rfl, by decide⟩] at this
  cases this
/-- All that is wrong with it is that it says no too often. So every line of the form "never more than" is kept, and FORGET_25 as well. -/
theorem noPoint_keeps (law : a.Lawful) (order : o.Lawful) : let L := noPoint K a o; Shows K a o L ∧ Steady K a o L ∧ ByPart a L ∧ Careful a L := by
  have lo := saying_stage law NoPoint (.refused (.ground .late))
  exact ⟨shows_ law order, steady_ law lo.evidence, by_part law lo, refusing law order ⟨nofun, nofun, nofun⟩ (fun _ _ _ _ w => ⟨w.1, w.2.1⟩) (.inl rfl)⟩

/-! ## 3. It believes a number that nothing stands under

    Mallory writes that her value has the number 1000. **No honest value ever gets past that**, because each names the highest that it knows of and is one more. -/

def AnyNumber (S : Stage) (r : Record) : Prop := ¬ r.isWord ∧ ¬ Listed S r ∧ Raised S r ∧ Good S { r with line := 0, above := none }
noncomputable abbrev anyNumber (K : Nat → Kind) (a : Deciding) (o : Placing) : Library := judges K a o (saying (fun h p => AnyNumber (stage a h p)) .accepted a)
def AnyNumber.high : Record := { typed with line := 1000 }
theorem AnyNumber.silent (law : a.Lawful) {p : Part} {s : Record} : ¬ (stage a [.record high] p).says s := fun c => by
  have ⟨x, w⟩ := law.here c.1
  have : s = high := by have := x.1; simpa using this
  subst this; obtain ⟨_, w⟩ := w; cases w
theorem AnyNumber.good (law : a.Lawful) (b : Begins a) : Good (stage a [.record high] 1) typed := by
  have st : Still [.record high] := fun s w x e => by have : s = high := by have := x.1; simpa using this
                                                      subst this; cases e
  have mo := first_may law b st (r := typed) rfl
  have big := b.room st (a := a) 0 1
  exact good_if typed_made rfl rfl rfl rfl (fun e m c i d => by cases List.mem_singleton.mp m; cases d) mo.1 mo.2 (fun ⟨_, _, _, i, _⟩ => by simp at i) (fun ⟨_, _, _, c, _⟩ => silent law c)
    (fun _ ⟨_, _, _, ⟨_, s⟩, _⟩ => silent law s.1.1) (room_of (show 0 < _ by exact Nat.lt_of_lt_of_le (by decide) big) (Nat.lt_of_lt_of_le (by decide) big))
    (fun x y tx ty _ => by have hx := tx.1.1; have hy := ty.1.1; simp at hx hy; exact hx.trans hy.symm) (.zero _ rfl rfl) (flat_of rfl rfl) (fun i m => nomatch m) fun i m => nomatch m
theorem anyNumber_breaks_COST_8 (law : a.Lawful) (b : Begins a) : ¬ COST_8 a (anyNumber K a o) := by
  intro line
  have act : ¬ AnyNumber.high.isWord := fun ⟨_, e⟩ => by cases e
  have free : ¬ Listed (stage a [.record AnyNumber.high] 1) AnyNumber.high := fun ⟨_, _, _, c, _⟩ => AnyNumber.silent law c
  have := line mine (got [.record AnyNumber.high]) AnyNumber.high (got_calm _) ((got_here _).mpr ⟨.head _, rfl⟩) act (by
    unfold Acc; rw [got_verdict _ (saying_stage law _ _).evidence]; exact saying_yes ⟨act, free, .start _ rfl (by decide), AnyNumber.good law b⟩) (by rw [got_stage law]; exact free) [AnyNumber.high] (fun x tx => by
      rw [got_stage law] at tx; exact tx.1.1 |> fun h => by simp at h; exact List.mem_singleton.mpr h)
  obtain ⟨base, e | ⟨y, li, _⟩, le⟩ := this
  · subst e; exact absurd le (by decide)
  · rw [got_stage law] at li; obtain ⟨_, _, _, c, _⟩ := li; exact AnyNumber.silent law c
theorem anyNumber_keeps (law : a.Lawful) (order : o.Lawful) : let L := anyNumber K a o; Shows K a o L ∧ Steady K a o L ∧ ByPart a L ∧ COST_5 a L ∧ FORGET_25 a L ∧ KNOW_7 a L ∧ RIGHTS_5 a L ∧ MOVE_4 a L := by
  have lo := saying_stage law AnyNumber .accepted
  have up : ∀ h p r, At h p r → r.WellMade → Listed (stage a h p) r → saying (fun h p => AnyNumber (stage a h p)) .accepted a h p r = .accepted := fun h p r x m li => by
    rw [saying_no fun w => w.2.1 li]; exact right_listed x m li
  -- Its number apart, it would count. So nothing else speaks against it.
  have clear : ∀ {S : Stage} {r : Record}, AnyNumber S r → ¬ Over S r ∧ ¬ Behind S r := fun w => by
    cases w.2.2.2 with
    | settled _ _ l => exact absurd l w.2.1
    | fit _ _ cl => exact ⟨cl.2.1 .bound, cl.2.1 .late⟩
  refine ⟨shows_ law order, steady_ law lo.evidence, by_part law lo, over_COST_5 (fun h p r _ act nl ov => ?_) (saying_bound nofun), over_FORGET_25 law up fun h p r _ m be nl => ?_, over_KNOW_7 law up (same_words fun _ _ _ w => w.1), over_RIGHTS_5 fun h p r _ w => ?_,
    over_MOVE_4 order fun h p r _ act e => .inr ?_⟩
  · rw [saying_no fun w => (clear w).1 ov]; exact right_over act nl ov
  · rw [saying_no fun w => (clear w).2 be]; exact bad_ref m.acts (.ground r .late nl be)
  · rw [saying_no fun q => q.1 w]
  · by_cases w : AnyNumber (stage a h p) r
    · have := w.2.2.2.made; exact ⟨this.here, this.acts, this.fits, this.alone⟩
    · rw [saying_no w] at e; exact right_made act e
end Ecrdt.One
