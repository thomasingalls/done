import Breaks2
/-! Bad libraries for what counts, the rest: notes that are out, names from elsewhere, amounts that run out, bounds, words, and kinds of data. -/
namespace Ecrdt.One
variable {K : Nat → Kind} {a : Deciding} {o : Placing}

/-! ## 8. It refuses an act whose note was deleted

    Bob types a line into a note while Alice deletes it. **Bob's line is refused**, so nothing brings the note back, and what others wrote that rests on that line falls as well. The deletion says nothing about Bob's
    line, so GO_1 notices. -/

/-- It puts something into this. -/
def Record.into (r : Record) (b : Id) : Prop := ∃ e ∈ r.effects, ∃ s, e.does.spot = some s ∧ s.box = some b
def Buried (S : Stage) (b : Id) : Prop := ∃ x f t, S.there x ∧ f ∈ x.effects ∧ f.does = .hide t ∧ b ∈ t.these
def DeletedNote (a : Deciding) (h : List Fact) (p : Part) (r : Record) : Prop := ¬ r.isWord ∧ ¬ Listed (stage a h p) r ∧ right_ a h p r = .accepted ∧ ∃ b, r.into b ∧ Buried (stage a h p) b
noncomputable abbrev deletedNote (K : Nat → Kind) (a : Deciding) (o : Placing) : Library := judges K a o (saying (DeletedNote a) (.refused .rests) a)
theorem DeletedNote.local_ (law : a.Lawful) : Local (saying (DeletedNote a) (.refused .rests) a) := saying_local law fun {p h k} g => funext fun r => by
  unfold DeletedNote; rw [stage_eq law g, congrFun (right_local law g) r]
/-- A line in the note 1. And that the note 1 is deleted. -/
def inside : Record := { name := 2, who := 0, body := .does [{ does := .make 0 { box := some ⟨1, 0⟩ } }] }
def deletes (n : Name) (i : Id) : Record := { name := n, who := 0, body := .does [{ does := .hide { these := [i] } }] }
theorem deletedNote_breaks_GO_1 (law : a.Lawful) (b : Begins a) : ¬ GO_1 a (deletedNote K a o) := by
  intro line
  have so1 : soloActs [.record typed, .record inside] 1 = true := by decide
  have so2 : soloActs [.record (deletes 3 ⟨1, 0⟩), .record typed, .record inside] 1 = true := by decide
  have here : ∀ {s}, Here [.record typed, .record inside] s → s = typed ∨ s = inside := fun x => by have := x.1; simpa using this
  have lo := (DeletedNote.local_ law).evidence
  have act : ¬ inside.isWord := fun ⟨_, e⟩ => nomatch e
  have un : ∀ y, Under (stage a [.record typed, .record inside] inside.part) inside y → y = typed ∨ y = inside := fun y u => by
    cases u with | self => exact .inr rfl | more _ _ _ is => exact here is.1
  have := (line mine [.record typed, .record inside] inside (deletes 3 ⟨1, 0⟩) (am_ground (al_ so2).1) ⟨.tail _ (.head _), rfl⟩ act (fun ⟨_, e⟩ => nomatch e) (b.dumb (am_still (al_ so1).1) fun ⟨_, e⟩ => nomatch e)
    { taken := fun y c _ _ u e => by rcases un y u with rfl | rfl <;> cases e
      terms := fun y c _ _ _ _ _ u e => by rcases un y u with rfl | rfl <;> cases e
      unnamed := fun y u => ⟨by rcases un y u with rfl | rfl <;> decide, fun n e bb at_ g d => by cases n with | zero => cases g; cases d | succ n => cases g⟩
      climbs := fun y z u c e => by
        have : ∀ {y z}, Climbs (stage a [.record typed, .record inside] inside.part) y z → (y = typed ∨ y = inside) → z = typed ∨ z = inside := fun c h => by cases c with | self => exact h | up _ _ _ is => exact here is.1
        rcases this c (un y u) with rfl | rfl <;> cases e
      room := fun y u q => by rcases un y u with rfl | rfl <;> exact absurd q.2.2 (by decide) }
    fun y u => by rcases un y u with rfl | rfl <;> rfl).1.mpr
  unfold Acc at this
  rw [show (deletedNote K a o).verdict ((deletedNote K a o).on mine [.record typed, .record inside]) inside = _ from got_verdict _ lo inside,
    show (deletedNote K a o).verdict ((deletedNote K a o).on mine (.record (deletes 3 ⟨1, 0⟩) :: [.record typed, .record inside])) inside = _ from got_verdict _ lo inside] at this
  have ok1 := al_right (a := a) so1 law b (r := inside) (by decide)
  have ok2 := al_right (a := a) so2 law b (r := inside) (by decide)
  have in_ : inside.into ⟨1, 0⟩ := ⟨_, .head _, _, rfl, rfl⟩
  have no : ¬ DeletedNote a [.record typed, .record inside] inside.part inside := fun w => by
    obtain ⟨_, _, x, f, t, hx, mf, d, _⟩ := w.2.2.2
    rcases here hx.1 with rfl | rfl <;> cases List.mem_singleton.mp mf <;> cases d
  rw [saying_no no, saying_yes ⟨act, fun ⟨_, _, _, c, _⟩ => al_silent so2 law c, ok2, _, in_, deletes 3 ⟨1, 0⟩, _, _, ⟨⟨.head _, rfl⟩, rfl⟩, .head _, rfl, .head _⟩] at this
  exact nomatch this ok1
theorem deletedNote_keeps (law : a.Lawful) (order : o.Lawful) : let L := deletedNote K a o; Shows K a o L ∧ Steady K a o L ∧ ByPart a L ∧ Careful a L ∧ EVOLVE_12 a L := by
  have lo := DeletedNote.local_ law
  refine ⟨shows_ law order, steady_ law lo.evidence, by_part law lo, refusing law order ⟨nofun, nofun, nofun⟩ (fun _ _ _ _ w => ⟨w.1, w.2.1⟩) (.inl rfl), over_EVOLVE_12 fun h p r x act => ?_⟩
  by_cases w : DeletedNote a h p r
  · rw [saying_yes w, w.2.2.1]; exact ⟨nofun, nofun⟩
  · rw [saying_no w]

/-! ## 9. It refuses an act whose note is out with its maker

    The same, going by whether the record that made the note is refused. MERGE_14 says that the line counts all the same. **And GO_1 notices as well**, because what becomes of the note can hang on something that has nothing
    to do with the line. -/

def OutNote (a : Deciding) (h : List Fact) (p : Part) (r : Record) : Prop := ¬ r.isWord ∧ ¬ Listed (stage a h p) r ∧ right_ a h p r = .accepted ∧ ∃ b x, r.into b ∧ At h p x ∧ x.name = b.act ∧ x.name ≠ r.name ∧ Bad (stage a h p) x
noncomputable abbrev outNote (K : Nat → Kind) (a : Deciding) (o : Placing) : Library := judges K a o (saying (OutNote a) (.refused .rests) a)
theorem OutNote.local_ (law : a.Lawful) : Local (saying (OutNote a) (.refused .rests) a) := saying_local law fun {p h k} g => funext fun r => by
  unfold OutNote; rw [show At h p = At k p from congrArg Stage.there (stage_eq law g), stage_eq law g, congrFun (right_local law g) r]
/-- The line counts wherever its note is known, whatever becomes of that. -/
theorem inside_good (law : a.Lawful) (b : Begins a) {h : List Fact} (nw : ∀ s, Here h s → ¬ s.isWord) (nn : ∀ q x ns, .newer q x ns ∉ h) (few : h.length < 1000) (own : OneName h) {n : Record} (hn : At h 1 n) (n1 : n.name = 1)
    {e : Effect} (ne : n.effects[0]? = some e) : Good (stage a h 1) inside := by
  have st : Still h := fun s w x e => (nw s x ⟨w, e⟩).elim
  have silent : ∀ {q s}, ¬ (stage a h q).says s := fun c => nw _ (law.here c.1).1 (law.here c.1).2
  have mo := first_may law b st (r := inside) rfl
  have big := b.room st (a := a) 0 1
  refine good_if ⟨rfl, (fun ⟨_, e⟩ => nomatch e), (fun e m b s d => by cases List.mem_singleton.mp m; cases d), fun _ => ⟨rfl, rfl, rfl⟩⟩ rfl rfl rfl rfl (fun e m c i d => by cases List.mem_singleton.mp m; cases d) mo.1 mo.2
    (fun ⟨_, _, _, i, _⟩ => nn _ _ _ i) (fun ⟨_, _, _, c, _⟩ => silent c) (fun _ ⟨_, _, _, ⟨_, s⟩, _⟩ => silent s.1.1)
    (room_of (r := inside) (Nat.lt_of_lt_of_le (by decide) big) (Nat.lt_of_lt_of_le few big)) (fun x y tx ty => own x y tx.1 ty.1) (.zero _ rfl rfl) (flat_of rfl rfl) (fun i m => ?_) fun i m => ?_
  · cases List.mem_singleton.mp (show i ∈ [⟨1, 0⟩] from m); exact ⟨n, hn, n1, e, ne⟩
  · exact nomatch (show i ∈ [] from m)
/-- The note takes its number from something that has not come, so it waits. Then that comes, and its number is another. So the note says something false. -/
def risen : Record := { typed with above := some 3, line := 1 }
def base_ : Record := { typed with name := 3, line := 7 }
def OutNote.world : List Fact := [.record risen, .record inside]
theorem OutNote.here {s : Record} (x : Here world s) : s = risen ∨ s = inside := by have := x.1; simpa [world] using this
theorem OutNote.here2 {s : Record} (x : Here (.record base_ :: world) s) : s = base_ ∨ s = risen ∨ s = inside := by have := x.1; simpa [world] using this
theorem outNote_breaks (law : a.Lawful) (b : Begins a) : ¬ GO_1 a (outNote K a o) ∧ ¬ MERGE_14 a (outNote K a o) := by
  have nw1 : ∀ s, Here OutNote.world s → ¬ s.isWord := fun s x ⟨_, w⟩ => by rcases OutNote.here x with rfl | rfl <;> cases w
  have nw2 : ∀ s, Here (.record base_ :: OutNote.world) s → ¬ s.isWord := fun s x ⟨_, w⟩ => by rcases OutNote.here2 x with rfl | rfl | rfl <;> cases w
  have g1 := inside_good law b nw1 (fun q x ns i => by simp [OutNote.world] at i) (by decide) (fun x y hx hy e => by rcases OutNote.here hx with rfl | rfl <;> rcases OutNote.here hy with rfl | rfl <;> first | rfl | exact nomatch e)
    (n := risen) ⟨⟨.head _, rfl⟩, rfl⟩ rfl rfl
  have g2 := inside_good law b nw2 (fun q x ns i => by simp [OutNote.world] at i) (by decide)
    (fun x y hx hy e => by rcases OutNote.here2 hx with rfl | rfl | rfl <;> rcases OutNote.here2 hy with rfl | rfl | rfl <;> first | rfl | exact nomatch e) (n := risen) ⟨⟨.tail _ (.head _), rfl⟩, rfl⟩ rfl rfl
  have gr : Grounded (.record base_ :: OutNote.world) := ⟨fun n => if n = 3 then 0 else n, fun r x n m => by
    rcases OutNote.here2 x with rfl | rfl | rfl
    · cases m
    · cases List.mem_singleton.mp (show n ∈ [3] from m); decide
    · cases List.mem_singleton.mp (show n ∈ [1] from m); decide⟩
  have gr1 : Grounded OutNote.world := let ⟨t, f⟩ := gr; ⟨t, fun r x => f r ⟨.tail _ x.1, x.2⟩⟩
  have free : ∀ s, Here (.record base_ :: OutNote.world) s → s.only = [] := fun s x => by rcases OutNote.here2 x with rfl | rfl | rfl <;> rfl
  have i1 : Here OutNote.world inside := ⟨.tail _ (.head _), rfl⟩
  have i2 : Here (.record base_ :: OutNote.world) inside := ⟨.tail _ i1.1, rfl⟩
  have ok1 := good_right gr1 (fun s x => free s ⟨.tail _ x.1, x.2⟩) (r := inside) i1 g1
  have ok2 := good_right gr free (r := inside) i2 g2
  have bad : Bad (stage a (.record base_ :: OutNote.world) 1) risen := .ground _ .untrue (fun ⟨_, _, _, c, _⟩ => nw2 _ (law.here c.1).1 (law.here c.1).2) (.inr (.inl (.jump _ base_ rfl ⟨⟨.head _, rfl⟩, rfl⟩ (by decide))))
  have off : saying (OutNote a) (.refused .rests) a (.record base_ :: OutNote.world) 1 inside = .refused .rests :=
    saying_yes ⟨g2.made.acts, fun ⟨_, _, _, c, _⟩ => nw2 _ (law.here c.1).1 (law.here c.1).2, ok2, ⟨1, 0⟩, risen, ⟨_, .head _, _, rfl, rfl⟩, ⟨⟨.tail _ (.head _), rfl⟩, rfl⟩, rfl, by decide, bad⟩
  have lo := (OutNote.local_ law).evidence
  refine ⟨fun line => ?_, fun line => ?_⟩
  · have un : ∀ y, Under (stage a OutNote.world inside.part) inside y → y = inside := fun y u => by induction u with | self => rfl | more _ _ _ _ m ih => rw [ih] at m; cases m
    have cl : ∀ z, Climbs (stage a OutNote.world inside.part) inside z → z = inside := fun y u => by induction u with | self => rfl | up _ _ _ _ m ih => rw [ih] at m; cases m
    have st : Still OutNote.world := fun s w x e => (nw1 s x ⟨w, e⟩).elim
    have := (line mine OutNote.world inside base_ gr i1 g1.made.acts (fun ⟨_, e⟩ => nomatch e) (b.dumb st fun ⟨_, e⟩ => nomatch e)
      { taken := fun y c _ _ u e => by rw [un y u] at e; cases e
        terms := fun y c _ _ _ _ _ u e => by rw [un y u] at e; cases e
        unnamed := fun y u => ⟨by rw [un y u]; decide, fun n e bb at_ g d => by cases n with | zero => cases g; cases d | succ n => cases g⟩
        climbs := fun y z u c e => by rw [un y u] at c; rw [cl z c] at e; cases e
        room := fun y u q => by rw [un y u] at q; exact absurd q.2.2 (by decide) }
      fun y u => by rw [un y u]; rfl).1.mpr
    unfold Acc at this
    rw [show (outNote K a o).verdict ((outNote K a o).on mine OutNote.world) inside = _ from got_verdict _ lo inside,
      show (outNote K a o).verdict ((outNote K a o).on mine (.record base_ :: OutNote.world)) inside = _ from got_verdict _ lo inside, show inside.part = 1 from rfl, off,
      saying_no fun w => ?_] at this
    · exact nomatch this ok1
    · -- Until then nobody can say that the note is wrong.
      obtain ⟨bb, x, ⟨e, me, s, sp, bx⟩, hx, xn, ne, bd⟩ := w.2.2.2
      rcases OutNote.here hx.1 with rfl | rfl
      · exact waits law b bd
      · exact ne rfl
  · have := must_count line law gr free (r := inside) i2 g2
    unfold Acc at this; rw [got_verdict _ lo, show inside.part = 1 from rfl, off] at this; cases this
where
  waits (law : a.Lawful) (b : Begins a) (bd : Bad (stage a OutNote.world 1) risen) : False := by
    have silent : ∀ {q s}, ¬ (stage a OutNote.world q).says s := fun c => by have ⟨x, ⟨_, w⟩⟩ := law.here c.1; rcases OutNote.here x with rfl | rfl <;> cases w
    have st : Still OutNote.world := fun s w x e => by rcases OutNote.here x with rfl | rfl <;> cases e
    have mo := first_may law b st (r := risen) rfl
    have big := b.room st (a := a) 0 1
    cases bd with
    | unmade _ no => exact no ⟨rfl, (fun ⟨_, e⟩ => nomatch e), (fun e m b s d => by cases List.mem_singleton.mp m; cases d), fun _ => ⟨rfl, rfl, rfl⟩⟩
    | rests _ x _ need => cases need
    | ground _ g _ is =>
      cases g with
      | untrue =>
        rcases is with ⟨i, mi, _⟩ | rs | ⟨i, mi, _⟩ | ⟨g, mg, c, i, d, _⟩ | ⟨u, _⟩
        · exact nomatch (show i ∈ [] from mi)
        · cases rs with
          | start _ n0 => cases n0
          | jump _ y ab is => rcases OutNote.here is.1 with rfl | rfl <;> cases ab
          | on _ y ab is => rcases OutNote.here is.1 with rfl | rfl <;> cases ab
        · exact nomatch (show i ∈ [] from mi)
        · cases List.mem_singleton.mp mg; cases d
        · cases u
      | right => obtain ⟨x, _, ou⟩ := is; exact mo.2 x ou
      | late => obtain ⟨_, _, _, c, _⟩ := is; exact silent c
      | bound => exact room_of (r := risen) (Nat.lt_of_lt_of_le (by decide) big) (Nat.lt_of_lt_of_le (by decide) big) is
      | closed =>
        rcases is with ⟨_, all⟩ | ⟨w, _⟩
        · obtain ⟨_, _, _, ⟨_, s⟩, _⟩ := all _ (.head _); exact silent s.1.1
        · cases w
      | claim => obtain ⟨_, e, _⟩ := is; cases e
theorem outNote_keeps (law : a.Lawful) (order : o.Lawful) : let L := outNote K a o; Shows K a o L ∧ Steady K a o L ∧ ByPart a L ∧ Careful a L ∧ EVOLVE_12 a L := by
  have lo := OutNote.local_ law
  refine ⟨shows_ law order, steady_ law lo.evidence, by_part law lo, refusing law order ⟨nofun, nofun, nofun⟩ (fun _ _ _ _ w => ⟨w.1, w.2.1⟩) (.inl rfl), over_EVOLVE_12 fun h p r x act => ?_⟩
  by_cases w : OutNote a h p r
  · rw [saying_yes w, w.2.2.1]; exact ⟨nofun, nofun⟩
  · rw [saying_no w]

/-! ## 10. It takes a name from any part

    A letter in the staff's part says that it stands beside a letter in the board's part. **On a device that holds both, it counts. On one that holds only the staff's part, it waits for ever.** So the two show
    different pages, and whoever may not read the board's part can never say why. -/

def Stage.wide (h : List Fact) (S : Stage) : Stage := { S with there := Here h }
def AnyPart (a : Deciding) (h : List Fact) (p : Part) (r : Record) : Prop := Good ((stage a h p).wide h) r ∧ ¬ Good (stage a h p) r
noncomputable abbrev anyPart (K : Nat → Kind) (a : Deciding) (o : Placing) : Library := judges K a o (saying (AnyPart a) .accepted a)
theorem AnyPart.records (law : a.Lawful) : ByRecords (saying (AnyPart a) .accepted a) := saying_records law fun {h k} g p => funext fun r => by
  have : Here h = Here k := funext fun r => propext ((g r.part).here (.inl rfl))
  unfold AnyPart Stage.wide; rw [stage_eq law (g p), this]
def crossing : Record := { name := 2, who := 0, part := 2, body := .does [{ does := .make 0 { slot := .beside (some ⟨1, 0⟩) none true } }] }
theorem anyPart_breaks_MERGE_12 (law : a.Lawful) (b : Begins a) : ¬ MERGE_12 (anyPart K a o) := by
  intro line
  have := (line mine [.record typed, .record crossing] 2).1 crossing rfl
  have ev : ByEvidence (saying (AnyPart a) .accepted a) := (AnyPart.records law).evidence
  rw [show (anyPart K a o).verdict ((anyPart K a o).on mine [.record typed, .record crossing]) crossing = _ from got_verdict _ ev crossing,
    show (anyPart K a o).verdict ((anyPart K a o).on mine (onlyPart [.record typed, .record crossing] 2)) crossing = _ from got_verdict _ ev crossing,
    show onlyPart [.record typed, .record crossing] 2 = [.record crossing] by decide] at this
  have here : ∀ {s}, Here [.record typed, .record crossing] s → s = typed ∨ s = crossing := fun x => by have := x.1; simpa using this
  have here1 : ∀ {s}, Here [.record crossing] s → s = crossing := fun x => by have := x.1; simpa using this
  have lone : ∀ {S : Stage}, (∀ s, ¬ S.says s) → (∀ s, S.there s → s = crossing) → ¬ Good S crossing := fun mute only g => by
    cases g with
    | settled _ _ l => obtain ⟨s, _, _, c, _⟩ := l; exact mute s c
    | fit _ _ _ _ known =>
      obtain ⟨x, tx, n, e, g, q⟩ := known ⟨1, 0⟩ (.head _)
      rw [only x tx] at g q
      cases n with
      | zero => cases g; rcases q with q | ⟨_, _, q, _⟩ <;> cases q
      | succ n => cases g
  have mute : ∀ s, ¬ (stage a [.record typed, .record crossing] 2).says s := fun s c => by have ⟨x, ⟨_, w⟩⟩ := law.here c.1; rcases here x with rfl | rfl <;> cases w
  have mute1 : ∀ s, ¬ (stage a [.record crossing] 2).says s := fun s c => by have ⟨x, ⟨_, w⟩⟩ := law.here c.1; rw [here1 x] at w; cases w
  have st : Still [.record typed, .record crossing] := fun s w x e => by rcases here x with rfl | rfl <;> cases e
  have mo := first_may law b st (r := crossing) rfl
  have big := b.room st (a := a) 0 2
  have good : Good ((stage a [.record typed, .record crossing] 2).wide [.record typed, .record crossing]) crossing := by
    refine good_if ⟨rfl, (fun ⟨_, e⟩ => nomatch e), (fun e m b s d => by cases List.mem_singleton.mp m; cases d), fun _ => ⟨rfl, rfl, rfl⟩⟩ rfl rfl rfl rfl (fun e m c i d => by cases List.mem_singleton.mp m; cases d) mo.1 mo.2
      (fun ⟨_, _, _, i, _⟩ => by simp at i) (fun ⟨_, _, _, c, _⟩ => mute _ c) (fun _ ⟨_, _, _, ⟨_, s⟩, _⟩ => mute _ s.1.1)
      (room_in (S := (stage a [.record typed, .record crossing] 2).wide [.record typed, .record crossing]) (h := [.record typed, .record crossing]) (fun _ t => t.1) (Nat.lt_of_lt_of_le (by decide) big) (Nat.lt_of_lt_of_le (by decide) big))
      (fun x y tx ty e => by rcases here tx with rfl | rfl <;> rcases here ty with rfl | rfl <;> first | rfl | exact nomatch e) (.zero _ rfl rfl) (flat_of rfl rfl) (fun i m => ?_) fun i m => ?_
    · cases List.mem_singleton.mp (show i ∈ [⟨1, 0⟩] from m); exact ⟨typed, ⟨.head _, rfl⟩, rfl, _, rfl⟩
    · exact nomatch (show i ∈ [] from m)
  have alone1 : ∀ s, At [.record typed, .record crossing] 2 s → s = crossing := fun s t => by rcases here t.1 with rfl | rfl; cases t.2; rfl
  rw [show crossing.part = 2 from rfl, saying_yes ⟨good, lone mute alone1⟩, saying_no fun w => lone (S := (stage a [.record crossing] 2).wide [.record crossing]) mute1 (fun _ => here1) w.1] at this
  exact lone mute1 (fun s t => here1 t.1) (answer_yes good.made.acts this.symm).1
theorem anyPart_keeps (law : a.Lawful) (order : o.Lawful) : let L := anyPart K a o; Shows K a o L ∧ Steady K a o L ∧ MERGE_13 L ∧ SECRET_7 L ∧ RIGHTS_5 a L ∧ KNOW_7 a L ∧ FORGET_25 a L ∧ COST_5 a L ∧ MOVE_4 a L := by
  have re := AnyPart.records (a := a) law
  have up : ∀ h p r, At h p r → r.WellMade → Listed (stage a h p) r → saying (AnyPart a) .accepted a h p r = .accepted := fun h p r x m li => by
    rw [saying_no fun w => w.2 (.settled r m li)]; exact right_listed x m li
  -- Whatever words say about it, they say wherever its names are looked up.
  have clear : ∀ {h p r}, AnyPart a h p r → ¬ Behind (stage a h p) r := fun w => by
    cases w.1 with
    | settled _ m l => exact absurd (.settled _ m l) w.2
    | fit _ _ cl => exact cl.2.1 .late
  refine ⟨shows_ law order, steady_ law re.evidence, by_MERGE_13 law re, by_SECRET_7 law re, over_RIGHTS_5 fun h p r _ w => ?_, over_KNOW_7 law up (same_words fun _ _ _ w => w.1.made.acts), over_FORGET_25 law up fun h p r _ m be nl => ?_, over_COST_5 (fun h p r x act nl ov => ?_) (saying_bound nofun),
    over_MOVE_4 order fun h p r _ act e => .inr ?_⟩
  · rw [saying_no fun q => q.1.made.acts w]
  · rw [saying_no fun w => clear w be]; exact bad_ref m.acts (.ground r .late nl be)
  · rw [saying_no fun w => ?_]
    · exact right_over act nl ov
    · cases w.1 with
      | settled _ m l => exact w.2 (.settled _ m l)
      | fit _ _ cl => exact cl.2.1 .bound (ov.imp id fun ⟨l, nd, len, all⟩ => ⟨l, nd, len, fun x mx => ⟨(all x mx).1.1, (all x mx).2⟩⟩)
  · by_cases w : AnyPart a h p r
    · exact w.1.made
    · rw [saying_no w] at e; exact right_made act e
end Ecrdt.One
