import Breaks6
/-! **Bad answers about things.** Each changes one answer of whatever library keeps the lines that are named, and one line notices. All lines that do not ask for that answer are kept. -/
namespace Ecrdt.One
variable {K : Nat → Kind} {a : Deciding} {o : Placing} {L : Library}

/-- The lines that ask what can be said of a thing. And those that ask for each other answer. -/
def asksLook : List Line := [.merge_12, .type_3, .know_8, .edit_10, .type_1, .type_13, .tree_2, .local_1, .type_2, .type_14, .undo_7, .undo_2, .type_5, .map_1, .sum_1, .move_1, .local_22, .cost_18, .secret_35]
def asksPage : List Line := [.merge_12, .tree_1, .join_2, .secret_7, .type_3, .seq_2, .seq_3, .seq_8, .move_4, .sum_1, .local_22, .secret_35]
def asksWhere : List Line := [.merge_12, .tree_1, .type_3, .type_13, .edit_16, .type_2, .undo_2, .move_1, .secret_35]
def asksField : List Line := [.merge_12, .reg_1, .type_14, .undo_2, .map_1, .secret_35]
def asksShows : List Line := [.cheat_7, .text_1, .secret_13, .secret_7, .local_1, .sum_1, .join_12, .secret_35]
section
variable (F : Look → Look)
/-- It says something else of a thing than what is right, going by nothing but what is right. -/
def lookAs (L : Library) : Library := L.re { L.answers with look := fun s w p i => F (L.look s w p i) }
theorem lookAs_keeps {but : List Line} (e : KeepsBut K a o but L) : KeepsBut K a o (asksLook ++ but) (lookAs F L) :=
  keeps_re ⟨fun s t e => by alike_from e else (funext w p i; exact congrArg F (congrFun (congrFun (congrFun e.look w) p) i)),
    fun g s t e => by but_from e else exact fun w p i n => ⟨congrArg F (e.thing w p i n).1, (e.thing w p i n).2⟩,
    fun s t e => by common_from e else (funext w p i; exact congrArg F (congrFun (congrFun (congrFun e.2.2.2.1 w) p) i)), rfl⟩ e _ (by the_rest_is_the_same)
end

/-! ## It shows what was deleted -/
def showsDeleted (L : Library) : Library := lookAs (fun | .hidden => .present | l => l) L
def letterGone : List Fact := [.record typed, .record (deletes 2 ⟨1, 0⟩)]
/-- What any library has to say of it. -/
theorem letter_hidden (m14 : MERGE_14 a L) (k8 : KNOW_8 K a o L) (law : a.Lawful) (b : Begins a) : L.look (L.run mine (got letterGone)) 0 1 ⟨1, 0⟩ = .hidden ∧
    ¬ OnView K o (scene a L (L.run mine (got letterGone)) (held a mine (got letterGone)) 1) ⟨1, 0⟩ := by
  have so : soloActs letterGone 1 = true := by decide
  have pl := any_plain m14 law b so
  have st : still_ (actsOf letterGone) = true := by decide
  have p1 : Put (actsOf letterGone) ⟨⟨1, 0⟩, ⟨1, 0⟩, {}, 0, [], true⟩ := put_of (r := typed) (n := 0) (by decide) rfl rfl
  have th : There K (scene a L (L.run mine (got letterGone)) (held a mine (got letterGone)) 1) ⟨1, 0⟩ := ⟨_, (pl.makes st).mpr p1, rfl⟩
  have cut : Covers K o (scene a L (L.run mine (got letterGone)) (held a mine (got letterGone)) 1) .hide ⟨2, 0⟩ ⟨1, 0⟩ :=
    ⟨deletes 2 ⟨1, 0⟩, 0, _, _, rfl, pl.did.mpr ⟨by decide, rfl⟩, rfl, .inl (.head _)⟩
  have none_ : ∀ m, Put (actsOf letterGone) m → m.spot.box ≠ some ⟨1, 0⟩ := by
    rintro m ⟨r, mr, n, e, k, l, g, d, _⟩ bx
    have : r = typed ∨ r = deletes 2 ⟨1, 0⟩ := by simpa using (show r ∈ [typed, deletes 2 ⟨1, 0⟩] from mr)
    rcases this with rfl | rfl
    · cases n with | zero => cases g; injection d with _ q _; rw [← q] at bx; cases bx | succ n => cases g
    · cases n with | zero => cases g; cases d | succ n => cases g
  have no := pl.gone (K := K) (o := o) st cut none_
  have nf : ¬ Free K o (scene a L (L.run mine (got letterGone)) (held a mine (got letterGone)) 1) ⟨1, 0⟩ := fun f => no _ (f.1.2 _ (.inl rfl)).2.2
  refine ⟨(k8 mine (got letterGone) 0 1 ⟨1, 0⟩ (got_calm _) (so_reads b so)).2.2.2.2.2.2.1.mpr ⟨th, fun v => nf v.1, ?_, nf, no _⟩, fun v => nf v.1⟩
  rintro ⟨_, _, _, ⟨r, n, e, s, _, did, d, _⟩, _⟩
  have ⟨mr, g⟩ := pl.did.mp did
  have : r = typed ∨ r = deletes 2 ⟨1, 0⟩ := by simpa using (show r ∈ [typed, deletes 2 ⟨1, 0⟩] from mr)
  rcases this with rfl | rfl <;> (cases n with | zero => cases g; cases d | succ n => cases g)
theorem showsDeleted_breaks_TYPE_3 (m14 : MERGE_14 a L) (k8 : KNOW_8 K a o L) (law : a.Lawful) (b : Begins a) : ¬ TYPE_3 K a o (showsDeleted L) := fun line => by
  have ⟨hid, no⟩ := letter_hidden m14 k8 law b
  have so : soloActs letterGone 1 = true := by decide
  exact no (((line mine (got letterGone) 0 1 (got_calm _) (so_one so) (so_reads b so)).1 ⟨1, 0⟩).mp (congrArg (fun | .hidden => .present | l => l : Look → Look) hid))

/-! ## It says "deleted" of what it never heard of

    Bob asks for a card that has not reached him yet. **"It was deleted"**, says his phone, and he makes it once more. -/
def callsDeleted (L : Library) : Library := lookAs (fun | .unknown | .notHere => .hidden | l => l) L
theorem callsDeleted_breaks_KNOW_8 (k8 : KNOW_8 K a o L) (b : Begins a) : ¬ KNOW_8 K a o (callsDeleted L) := fun line => by
  have rd : Reads a (held a mine []) 0 1 := b.now (fun s _ x _ => (List.not_mem_nil (a := Fact.record s) x.1).elim) 1 .read
  have calm : Calm [] := fun _ m => nomatch m
  have nk : ∀ {c : Scene}, (∀ r, ¬ c.there r) → ¬ Knows c.there ⟨1, 0⟩ ∧ ¬ ∃ r, c.there r ∧ (1 : Name) ∈ r.names := fun h => ⟨fun ⟨x, t, _⟩ => h x t, fun ⟨x, t, _⟩ => h x t⟩
  have un := (k8 mine [] 0 1 ⟨1, 0⟩ calm rd).1.mpr (nk fun r x => List.not_mem_nil (a := Fact.record r) x.1.1)
  have := (line mine [] 0 1 ⟨1, 0⟩ calm rd).1.mpr (nk fun r x => List.not_mem_nil (a := Fact.record r) x.1.1)
  exact absurd (show Look.hidden = .unknown from (congrArg (fun | .unknown | .notHere => .hidden | l => l : Look → Look) un).symm.trans this) (by decide)

/-! ## It shows what was refused

    Whoever may write nothing here writes all the same, and **their letter shows**, though everybody's library says that it does not count. -/
def showsRefused (L : Library) : Library := lookAs (fun | .excluded => .present | l => l) L
/-- A note that says of itself that its number is 5, and nothing stands under that. -/
def falseNote : Record := { typed with line := 5 }
def badNote : List Fact := [.record falseNote]
theorem badNote_here {s : Record} (x : Here badNote s) : s = falseNote := by have := x.1; simpa [badNote] using this
theorem not_two {v : Verdict} (r : v.isRefused = true) (w : v.isWaiting = true) : False := by cases v with | accepted => cases r | refused _ => cases w | waiting _ => cases r
theorem badNote_bad (law : a.Lawful) {h : List Fact} (nw : ∀ s, Here h s → ¬ s.isWord) : Bad (stage a h 1) falseNote :=
  .ground _ .untrue (fun ⟨_, _, _, c, _⟩ => nw _ (law.here c.1).1 (law.here c.1).2) (.inr (.inl (.start _ rfl (by decide))))
theorem showsRefused_breaks_TYPE_1 (m14 : MERGE_14 a L) (k8 : KNOW_8 K a o L) (law : a.Lawful) (b : Begins a) : ¬ TYPE_1 K a (showsRefused L) := fun line => by
  have here : ∀ {s}, Here (held a mine (got badNote)) s → s = falseNote := fun x => badNote_here ((got_here _).mp x)
  have nw : ∀ s, Here badNote s → ¬ s.isWord := fun s x ⟨_, w⟩ => by rw [badNote_here x] at w; cases w
  have st : Still (held a mine (got badNote)) := fun s w x e => by rw [here x] at e; cases e
  have rd : Reads a (held a mine (got badNote)) 0 1 := b.now st 1 .read
  have ref : Ref L (L.run mine (got badNote)) falseNote := (m14 mine (got badNote) falseNote (got_calm _) ((got_here _).mpr ⟨.head _, rfl⟩) fun ⟨_, e⟩ => nomatch e).2.1 (by
    rw [got_stage law]; exact badNote_bad law nw)
  have nacc : ¬ Acc L (L.run mine (got badNote)) falseNote := fun ac => by unfold Ref at ref; rw [show L.verdict _ falseNote = .accepted from ac] at ref; cases ref
  have empty : ∀ {b'}, ¬ Used K (scene a L (L.run mine (got badNote)) (held a mine (got badNote)) 1) b' := fun u => by
    have none_ : ∀ {r : Record} {n : Nat} {e : Effect} {s : Spot} {b' : Id}, At (held a mine (got badNote)) 1 r → r.effects[n]? = some e → e.does.spot = some s → s.box = some b' → False := fun {r n e s b'} hr g d bx => by
      rw [here hr.1] at g; cases n with | zero => cases g; cases d; cases bx | succ n => cases g
    cases u with
    | here r n e s _ did d bx => exact none_ did.1 did.2.2.1 d bx
    | up r n e k s l _ is does made bx => exact none_ is does (by rw [made]; rfl) bx
  have ex := (k8 mine (got badNote) 0 1 ⟨1, 0⟩ (got_calm _) rd).2.2.2.1.mpr ⟨⟨falseNote, ⟨(got_here _).mpr ⟨.head _, rfl⟩, rfl⟩, 0, _, rfl, .inl rfl⟩, ?_, fun x sx w => ?_⟩
  · have shows_ : (showsRefused L).look ((showsRefused L).run mine (got badNote)) 0 1 ⟨1, 0⟩ = .present := by
      exact congrArg (fun | .excluded => .present | l => l : Look → Look) ex
    obtain ⟨r, n, e, hr, g, h | ⟨_, _, d, _⟩⟩ := line mine (got badNote) 0 1 ⟨1, 0⟩ (got_calm _) (fun x y hx hy _ => (here hx).trans (here hy).symm) rd shows_
    · obtain ⟨_, _, _, _, _, ac | ⟨_, _, u⟩⟩ := h
      · rw [here hr.1] at ac; exact nacc ac
      · exact empty u
    · rw [here hr.1] at g; cases n with | zero => cases g; cases d | succ n => cases g
  · rintro ⟨m, ⟨⟨r, n, e, _, _, _, _, ⟨k, l, d, _, did | ⟨_, _, _, _, u⟩⟩ | ⟨_, d, _, _, did⟩⟩, _⟩, _⟩
    · have := did.2.1.2; rw [here did.1.1] at this; exact nacc this
    · exact empty u
    · have := did.2.1.2; rw [here did.1.1] at this; exact nacc this
  · rw [here sx.1.1] at w; exact not_two ref w

/-! ## It says that a move worked, although there was nothing to move -/
def worksAnyway (L : Library) : Library := L.re { L.answers with fate := fun s i => match L.fate s i with | .nothing (some _) => .works | f => f }
/-- An act that names the note 1 and is right in everything else counts, whatever became of the note. -/
theorem names_good (law : a.Lawful) (b : Begins a) {h : List Fact} (nw : ∀ s, Here h s → ¬ s.isWord) (nn : ∀ q x ns, .newer q x ns ∉ h) (few : h.length < 1000) (own : OneName h) {n r : Record} (hn : At h 1 n) (n1 : n.name = 1)
    {e : Effect} (ne : n.effects[0]? = some e) (form : r.WellMade ∧ r.needs = [] ∧ r.whole = false ∧ r.claims = none ∧ r.undoes = false ∧ r.above = none ∧ r.line = 0 ∧ r.part = 1 ∧ r.who = 0 ∧ r.count = 0)
    (lifts : ∀ e ∈ r.effects, ∀ c i, e.does ≠ .lift c i) (ids : ∀ i ∈ r.ids, i = ⟨1, 0⟩) (fol : r.follows = []) : Good (stage a h 1) r := by
  obtain ⟨f1, f2, f3, f4, f5, f6, f7, f8, f9, f10⟩ := form
  have st : Still h := fun s w x e => (nw s x ⟨w, e⟩).elim
  have silent : ∀ {q s}, ¬ (stage a h q).says s := fun c => nw _ (law.here c.1).1 (law.here c.1).2
  have mo := first_may law b st f9
  rw [f8] at mo
  have big := b.room st (a := a) r.who 1
  exact good_if f1 f2 f3 f4 f5 lifts mo.1 mo.2 (fun ⟨_, _, _, i, _⟩ => nn _ _ _ i) (fun ⟨_, _, _, c, _⟩ => silent c) (fun _ ⟨_, _, _, ⟨_, s⟩, _⟩ => silent s.1.1)
    (room_of (Nat.lt_of_lt_of_le (by rw [f10]; decide) big) (Nat.lt_of_lt_of_le few big)) (fun x y tx ty => own x y tx.1 ty.1) (.zero _ f6 f7) (flat_of f6 f7)
    (fun i m => by rw [ids i m]; exact ⟨n, hn, n1, e, ne⟩) fun i m => by rw [fol] at m; cases m
def mover : Record := { name := 2, who := 0, body := .does [{ does := .put ⟨1, 0⟩ { slot := .under 7 } }] }
theorem mover_form : mover.WellMade ∧ mover.needs = [] ∧ mover.whole = false ∧ mover.claims = none ∧ mover.undoes = false ∧ mover.above = none ∧ mover.line = 0 ∧ mover.part = 1 ∧ mover.who = 0 ∧ mover.count = 0 :=
  ⟨⟨rfl, (fun ⟨_, e⟩ => nomatch e), (fun e m b s d => by cases List.mem_singleton.mp m; cases d), fun _ => ⟨rfl, rfl, rfl⟩⟩, rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl⟩
def moveBad : List Fact := [.record falseNote, .record mover]
theorem worksAnyway_breaks_KNOW_4 (m14 : MERGE_14 a L) (k4 : KNOW_4 K a L) (law : a.Lawful) (b : Begins a) : ¬ KNOW_4 K a (worksAnyway L) := fun line => by
  have here0 : ∀ {s}, Here moveBad s → s = falseNote ∨ s = mover := fun x => by have := x.1; simpa [moveBad] using this
  have here : ∀ {s}, Here (held a mine (got moveBad)) s → s = falseNote ∨ s = mover := fun x => here0 ((got_here _).mp x)
  have nw : ∀ s, Here moveBad s → ¬ s.isWord := fun s x ⟨_, w⟩ => by rcases here0 x with rfl | rfl <;> cases w
  have own : OneName moveBad := fun x y hx hy e => by rcases here0 hx with rfl | rfl <;> rcases here0 hy with rfl | rfl <;> first | rfl | exact nomatch e
  have h1 : Here moveBad falseNote := ⟨.head _, rfl⟩
  have h2 : Here moveBad mover := ⟨.tail _ (.head _), rfl⟩
  have g := names_good law b nw (fun q x ns i => by simp [moveBad] at i) (by decide) own (n := falseNote) ⟨h1, rfl⟩ rfl rfl mover_form (fun e m c i d => by cases List.mem_singleton.mp m; cases d) (fun i m => List.mem_singleton.mp (show i ∈ [⟨1, 0⟩] from m)) rfl
  have gr : Grounded moveBad := ⟨id, fun r x n m => by
    rcases here0 x with rfl | rfl
    · cases m
    · cases List.mem_singleton.mp (show n ∈ [1] from m); exact Nat.lt_succ_self 1⟩
  have ac : Acc L (L.run mine (got moveBad)) mover := must_count m14 law gr (fun s x => by rcases here0 x with rfl | rfl <;> rfl) h2 g
  have ref : Ref L (L.run mine (got moveBad)) falseNote := (m14 mine (got moveBad) falseNote (got_calm _) ((got_here _).mpr h1) fun ⟨_, e⟩ => nomatch e).2.1 (by rw [got_stage law]; exact badNote_bad law nw)
  have nacc : ¬ Acc L (L.run mine (got moveBad)) falseNote := fun ac => by unfold Ref at ref; rw [show L.verdict _ falseNote = .accepted from ac] at ref; cases ref
  let c := scene a L (L.run mine (got moveBad)) (held a mine (got moveBad)) 1
  have spot : ∀ {r : Record} {n : Nat} {e : Effect} {s : Spot} {b' : Id}, Here (held a mine (got moveBad)) r → r.effects[n]? = some e → e.does.spot = some s → s.box = some b' → False := fun {r n e s b'} hr g d bx => by
    rcases here hr with rfl | rfl <;> (cases n with | zero => cases g; cases d; cases bx | succ n => cases g)
  have empty : ∀ {b'}, ¬ Used K c b' := fun u => by
    cases u with
    | here r n e s _ did d bx => exact spot did.1.1 did.2.2.1 d bx
    | up r n e k s l _ is does made bx => exact spot is.1 does (by rw [made]; rfl) bx
  have nt : ¬ There K c ⟨1, 0⟩ := by
    rintro ⟨m, ⟨⟨r, n, e, _, _, _, _, ⟨k, l, d, it, did | ⟨_, _, _, _, u⟩⟩ | ⟨_, d, _, _, did⟩⟩, _⟩, im⟩
    · rcases here did.1.1 with rfl | rfl
      · exact nacc did.2.1.2
      · have g := did.2.2.1; cases n with | zero => cases g; cases d | succ n => cases g
    · exact empty u
    · rcases here did.1.1 with rfl | rfl <;> (have g := did.2.2.1; cases n with | zero => cases g; cases d | succ n => cases g)
  have did : Did c mover 0 { does := .put ⟨1, 0⟩ { slot := .under 7 } } := ⟨⟨(got_here _).mpr h2, rfl⟩, ⟨⟨(got_here _).mpr h2, rfl⟩, ac⟩, rfl, fun ⟨_, _, _, ⟨_, s⟩, _⟩ => by
    have s := s.1.1; rw [got_stage law] at s; exact nw _ (law.here s.1).1 (law.here s.1).2⟩
  have old := k4 mine (got moveBad) mover 0 _ (got_calm _) (got_one _ own) ((got_here _).mpr h2) rfl
  have new := line mine (got moveBad) mover 0 _ (got_calm _) (got_one _ own) ((got_here _).mpr h2) rfl
  have new1 : (match L.fate (L.run mine (got moveBad)) ⟨2, 0⟩ with | .nothing (some _) => Fate.works | f => f) = .works → ∀ i ∈ [(⟨1, 0⟩ : Id)], There K c i := fun e => (new.1.mp e).2
  have wait : ∀ {x}, (x = falseNote ∨ x = mover) → (L.verdict (L.run mine (got moveBad)) x).isWaiting = true → False := fun h w => by
    rcases h with rfl | rfl
    · exact not_two ref w
    · rw [show L.verdict _ mover = .accepted from ac] at w; cases w
  cases f : L.fate (L.run mine (got moveBad)) ⟨2, 0⟩ with
  | works => exact nt ((old.1.mp f).2 _ (.head _))
  | notYet =>
    rcases (old.2.1.mp f).2 with w | ⟨i, mi, nk | ⟨x, sx, w⟩⟩
    · exact wait (.inr rfl) w
    · cases List.mem_singleton.mp (show i ∈ [⟨1, 0⟩] from mi); exact nk ⟨falseNote, ⟨(got_here _).mpr h1, rfl⟩, 0, _, rfl, .inl rfl⟩
    · exact wait (here sx.1.1) w
  | nothing m => cases m with
    | none => exact old.2.2.2 f did
    | some i => exact nt (new1 (by rw [f]) _ (.head _))
theorem worksAnyway_keeps {but : List Line} (e : KeepsBut K a o but L) : KeepsBut K a o ([.know_4] ++ but) (worksAnyway L) :=
  let F : Fate → Fate := fun | .nothing (some _) => .works | f => f
  keeps_re ⟨fun s t e => by alike_from e else (funext i; exact congrArg F (congrFun e.fate i)), fun g s t e => by but_from e else exact fun i n => ⟨congrArg F (e.fate i n).1, (e.fate i n).2⟩,
    fun s t e => by common_from e else (funext i; exact congrArg F (congrFun e.2.2.1 i)), rfl⟩ e _ (by the_rest_is_the_same)

/-! ## It names whoever brought something as the one who made it

    Alice moves Carol's card to the staff's part. **There it says that Alice wrote it.** -/
def creditsBringer (L : Library) : Library := L.re { L.answers with credits := fun s p i => (L.credits s p i).map fun x => (x.2.2.getD x.1, x.2.1, none) }
def carols : Piece := { id := ⟨7, 0⟩, maker := 3, kind := 0, locks := [5] }
def bringer : Record := { name := 1, who := 0, body := .does [{ does := .bring carols {} }] }
theorem creditsBringer_breaks_EDIT_10 (m14 : MERGE_14 a L) (e10 : EDIT_10 K a L) (t2 : TREE_2 K a o L) (law : a.Lawful) (b : Begins a) : ¬ EDIT_10 K a (creditsBringer L) := fun line => by
  have so : soloActs [.record bringer] 1 = true := by decide
  have here : ∀ {s}, Here (held a mine (got [.record bringer])) s → s = bringer := fun x => by have := ((got_here _).mp x).1; simpa using this
  have rd := so_reads b so
  have ac : Acc L (L.run mine (got [.record bringer])) bringer := must_count m14 law (am_ground (al_ so).1) (fun s x => ((al_ so).2.1 s x).2) (r := bringer) ⟨.head _, rfl⟩ (al_good so law b (by decide))
  let c := scene a L (L.run mine (got [.record bringer])) (held a mine (got [.record bringer])) 1
  have hb : At (held a mine (got [.record bringer])) 1 bringer := ⟨(got_here _).mpr ⟨.head _, rfl⟩, rfl⟩
  have eff : ∀ {n : Nat} {e : Effect}, bringer.effects[n]? = some e → n = 0 ∧ e = { does := .bring carols {} } := fun {n e} g => by cases n with | zero => cases g; exact ⟨rfl, rfl⟩ | succ n => cases g
  have did : Did c bringer 0 { does := .bring carols {} } := ⟨hb, ⟨hb, ac⟩, rfl, fun ⟨_, _, _, ⟨_, s⟩, _⟩ => by have s := s.1.1; rw [got_stage law] at s; exact al_silent so law s⟩
  have md : ∀ {m}, Made K c m → m = ⟨⟨1, 0⟩, ⟨7, 0⟩, {}, 0, [], true⟩ := fun {m} ⟨r, n, e, a1, l1, s1, f1, d⟩ => by
    obtain ⟨na, ni, ns, nl, nw, nf⟩ := m; dsimp only at a1 l1 s1 f1 d
    rcases d with ⟨_, _, d, _, h | h⟩ | ⟨b', d, it, _, h⟩
    · rw [here h.1.1] at h; rw [(eff h.2.2.1).2] at d; cases d
    · rw [here h.1.1] at h; rw [(eff h.2.1).2] at d; cases d
    · have hr := here h.1.1; subst hr; have ⟨n0, e0⟩ := eff h.2.2.1; subst n0; subst e0; cases d; rw [a1, l1, s1, f1, it]; rfl
  have mk : Makes K c ⟨⟨1, 0⟩, ⟨7, 0⟩, {}, 0, [], true⟩ := ⟨⟨bringer, 0, _, rfl, rfl, rfl, rfl, .inr ⟨carols, rfl, rfl, rfl, did⟩⟩, fun n hn _ => .inl (md hn)⟩
  have real : c.Real := ⟨⟨[bringer], fun r t => List.mem_singleton.mpr (here t.1)⟩, fun r s x y _ => (here x.1).trans (here y.1).symm⟩
  have loose : ∀ (c' : Scene), c'.there = c.there → ∀ seen u v, ¬ Replaces K o c' seen u v := fun c' t seen u v ⟨_, m, _, k, l, _, _, s, _⟩ => by
    obtain ⟨r, n, e, s0, hr, g, _, sp, _, lv⟩ := lies_put (o := o) (K := K) (c := c') ⟨t ▸ real.few, fun a b x y => real.own a b (t ▸ x) (t ▸ y)⟩ l
    rw [t] at hr; rw [here hr.1] at g; rw [(eff g).2] at sp; cases sp
    rcases lv with q | q <;> rw [q] at s <;> cases s
  have pres := t2 mine (got [.record bringer]) 0 1 (got_calm _) (so_one so) rd (fun r n e x d => by have g := d.2.2.1; rw [here d.1.1] at g; rw [(eff g).2]; exact ⟨nofun, nofun⟩)
    (fun u i h => h.elim (loose c rfl _ u i) (loose (c.readers u) rfl _ u i)) (fun m b' h bx => by rw [md h.1] at bx; cases bx) _ mk
  obtain ⟨m, r, n, e, _, _, _, hr, g, ⟨_, _, _, d, _⟩ | ⟨b1, _, d, cr⟩⟩ := e10 mine (got [.record bringer]) 0 1 ⟨7, 0⟩ (got_calm _) (so_one so) rd pres
  · rw [here hr.1] at g; rw [(eff g).2] at d; cases d
  have hr := here hr.1; subst hr; rw [(eff g).2] at d; cases d
  obtain ⟨m, r, n, e, _, _, _, hr, g, ⟨_, _, _, d, _⟩ | ⟨b1, _, d, cr'⟩⟩ := line mine (got [.record bringer]) 0 1 ⟨7, 0⟩ (got_calm _) (so_one so) rd pres
  · rw [here hr.1] at g; rw [(eff g).2] at d; cases d
  have hr := here hr.1; subst hr; rw [(eff g).2] at d; cases d
  exact absurd ((congrArg (Option.map fun x : Who × Option Nat × Option Who => (x.2.2.getD x.1, x.2.1, none)) cr).symm.trans cr') (by decide)
theorem creditsBringer_keeps {but : List Line} (e : KeepsBut K a o but L) : KeepsBut K a o ([.edit_10, .move_4, .undo_7] ++ but) (creditsBringer L) :=
  let F : Option (Who × Option Nat × Option Who) → Option (Who × Option Nat × Option Who) := Option.map fun x => (x.2.2.getD x.1, x.2.1, none)
  keeps_re ⟨fun s t e => by alike_from e else (funext p i; exact congrArg F (congrFun (congrFun e.credits p) i)),
    fun g s t e => by but_from e else exact fun w p i n => ⟨(e.thing w p i n).1, (e.thing w p i n).2.1, (e.thing w p i n).2.2.1, (e.thing w p i n).2.2.2.1, (e.thing w p i n).2.2.2.2.1, congrArg F (e.thing w p i n).2.2.2.2.2.1, (e.thing w p i n).2.2.2.2.2.2⟩,
    fun s t e => by common_from e else (funext p i; exact congrArg F (congrFun (congrFun e.2.2.2.2.2.2.2.2.2.2.1 p) i)), rfl⟩ e _ (by the_rest_is_the_same)

/-! ## Of two values written apart it keeps the one that shows

    Alice and Bob each correct the price, offline. **One of the two corrections is gone, and nobody is told.** -/
def oneValue (L : Library) : Library := L.re { L.answers with field := fun s w p b k => (L.field s w p b k).take 1 }
def value (n : Name) (k : Lock) : Record := { name := n, who := 0, body := .does [{ does := .make 0 { box := some ⟨1, 0⟩, slot := .under k } }] }
def twoPrices : List Fact := [.record typed, .record (value 2 7), .record (value 3 7)]
theorem stands_in (m14 : MERGE_14 a L) (law : a.Lawful) (b : Begins a) {h : List Fact} (so : soloActs h 1 = true) (cl : clean (actsOf h) = true) {n : Name} {k : Lock} (m : value n k ∈ actsOf h) :
    Stands K o (scene a L (L.run mine (got h)) (held a mine (got h)) 1) ⟨1, 0⟩ k ⟨n, 0⟩ := by
  have pl := any_plain m14 law b so
  have p : Put (actsOf h) ⟨⟨n, 0⟩, ⟨n, 0⟩, { box := some ⟨1, 0⟩, slot := .under k }, 0, [], true⟩ := put_of (r := value n k) (n := 0) m rfl rfl
  exact ⟨pl.shown cl p, _, (pl.lies (clean_still cl)).mpr ⟨p, rfl⟩, rfl⟩
theorem oneValue_breaks_REG_1 (m14 : MERGE_14 a L) (law : a.Lawful) (b : Begins a) : ¬ REG_1 K a o (oneValue L) := fun line => by
  have so : soloActs twoPrices 1 = true := by decide
  have f := (line mine (got twoPrices) 0 1 ⟨1, 0⟩ 7 (got_calm _) (so_one so) (so_reads b so)).1
  have m2 := (f ⟨2, 0⟩).mpr (stands_in m14 law b so (by decide) (by decide)); have m3 := (f ⟨3, 0⟩).mpr (stands_in m14 law b so (by decide) (by decide))
  have m2 : (⟨2, 0⟩ : Id) ∈ (L.field (L.run mine (got twoPrices)) 0 1 ⟨1, 0⟩ 7).take 1 := m2
  have m3 : (⟨3, 0⟩ : Id) ∈ (L.field (L.run mine (got twoPrices)) 0 1 ⟨1, 0⟩ 7).take 1 := m3
  cases e : L.field (L.run mine (got twoPrices)) 0 1 ⟨1, 0⟩ 7 with
  | nil => rw [e] at m2; cases m2
  | cons x l => rw [e] at m2 m3; exact absurd ((List.mem_singleton.mp m2).trans (List.mem_singleton.mp m3).symm) (by decide)
theorem fieldAs_keeps (F : List Id → List Id) {but : List Line} (e : KeepsBut K a o but L) : KeepsBut K a o (asksField ++ but) (L.re { L.answers with field := fun s w p b k => F (L.field s w p b k) }) :=
  keeps_re ⟨fun s t e => by alike_from e else (funext w p b k; exact congrArg F (congrFun (congrFun (congrFun (congrFun e.field w) p) b) k)),
    fun g s t e => by but_from e else exact fun w p i n => ⟨(e.thing w p i n).1, (e.thing w p i n).2.1, (e.thing w p i n).2.2.1, (e.thing w p i n).2.2.2.1, (e.thing w p i n).2.2.2.2.1, (e.thing w p i n).2.2.2.2.2.1, (e.thing w p i n).2.2.2.2.2.2.1,
      funext fun k => congrArg F (congrFun (e.thing w p i n).2.2.2.2.2.2.2.1 k), (e.thing w p i n).2.2.2.2.2.2.2.2⟩,
    fun s t e => by common_from e else (funext w p b k; exact congrArg F (congrFun (congrFun (congrFun (congrFun e.2.2.2.2.2.2.2.1 w) p) b) k)), rfl⟩ e _ (by the_rest_is_the_same)
theorem oneValue_keeps {but : List Line} (e : KeepsBut K a o but L) : KeepsBut K a o (asksField ++ but) (oneValue L) := fieldAs_keeps (List.take 1) e

/-! ## It takes two keys for one

    Names of fields are sealed, and it compares only the last digit of what stands publicly for them. **Whoever writes the price changes the name as well.** -/
def twoKeys (L : Library) : Library := L.re { L.answers with field := fun s w p b k => if k = 1 ∨ k = 3 then L.field s w p b 1 ++ L.field s w p b 3 else L.field s w p b k }
theorem twoKeys_breaks_MAP_1 (m14 : MERGE_14 a L) (t3 : TYPE_3 K a o L) (r1 : REG_1 K a o L) (law : a.Lawful) (b : Begins a) : ¬ MAP_1 a (twoKeys L) := fun line => by
  have so1 : soloActs [.record typed] 1 = true := by decide
  have so2 : soloActs [.record (value 2 3), .record typed] 1 = true := by decide
  have ac1 : ∀ {r}, r ∈ actsOf [.record typed] → Acc L (L.run mine (got [.record typed])) r := fun m =>
    must_count m14 law (am_ground (al_ so1).1) (fun s x => ((al_ so1).2.1 s x).2) (mem_acts.mp m).1 (by rw [(am_is (al_ so1).1 m).part]; exact al_good so1 law b m)
  have ac2 : ∀ {r}, r ∈ actsOf [.record (value 2 3), .record typed] → Acc L (L.run mine (got [.record (value 2 3), .record typed])) r := fun m =>
    must_count m14 law (am_ground (al_ so2).1) (fun s x => ((al_ so2).2.1 s x).2) (mem_acts.mp m).1 (by rw [(am_is (al_ so2).1 m).part]; exact al_good so2 law b m)
  have p1 : Put (actsOf [.record typed]) ⟨⟨1, 0⟩, ⟨1, 0⟩, {}, 0, [], true⟩ := put_of (r := typed) (n := 0) (by decide) rfl rfl
  have p2 : Put (actsOf [.record (value 2 3), .record typed]) ⟨⟨1, 0⟩, ⟨1, 0⟩, {}, 0, [], true⟩ := put_of (r := typed) (n := 0) (by decide) rfl rfl
  have e := line mine [.record typed] (value 2 3) 0 1 ⟨1, 0⟩ 1 3 (am_one (al_ so2).1) (fun ⟨_, e⟩ => nomatch e) (b.dumb (am_still (al_ so1).1) fun ⟨_, e⟩ => nomatch e) (by decide)
    (fun e m => by cases List.mem_singleton.mp m; exact ⟨0, [], rfl⟩) (fun y hy => by
      have : y = typed := by have := hy.1; simpa using this
      subst this; exact ⟨⟨fun _ => ac2 (by decide), fun _ => ac1 (by decide)⟩, by decide⟩) (on_view m14 law b t3 so1 (by decide) p1) (on_view m14 law b t3 so2 (by decide) p2)
  have e : L.field (L.run mine (got [.record (value 2 3), .record typed])) 0 1 ⟨1, 0⟩ 1 ++ L.field (L.run mine (got [.record (value 2 3), .record typed])) 0 1 ⟨1, 0⟩ 3 =
      L.field (L.run mine (got [.record typed])) 0 1 ⟨1, 0⟩ 1 ++ L.field (L.run mine (got [.record typed])) 0 1 ⟨1, 0⟩ 3 := e
  have there := ((r1 mine (got [.record (value 2 3), .record typed]) 0 1 ⟨1, 0⟩ 3 (got_calm _) (so_one so2) (so_reads b so2)).1 ⟨2, 0⟩).mpr (stands_in m14 law b so2 (by decide) (by decide))
  have none_ : ∀ k, (⟨2, 0⟩ : Id) ∉ L.field (L.run mine (got [.record typed])) 0 1 ⟨1, 0⟩ k := fun k m => by
    obtain ⟨_, m, l, _⟩ := ((r1 mine (got [.record typed]) 0 1 ⟨1, 0⟩ k (got_calm _) (so_one so1) (so_reads b so1)).1 ⟨2, 0⟩).mp m
    obtain ⟨⟨r, mr, n, e, _, _, _, _, eq⟩, it⟩ := ((any_plain m14 law b so1).lies (by decide)).mp l
    rw [congrArg Putting.item eq, List.mem_singleton.mp (show r ∈ [typed] from mr)] at it; cases it
  have : (⟨2, 0⟩ : Id) ∈ L.field (L.run mine (got [.record typed])) 0 1 ⟨1, 0⟩ 1 ++ L.field (L.run mine (got [.record typed])) 0 1 ⟨1, 0⟩ 3 := e ▸ List.mem_append_right _ there
  exact (List.mem_append.mp this).elim (none_ 1) (none_ 3)
theorem twoKeys_keeps {but : List Line} (e : KeepsBut K a o but L) : KeepsBut K a o (asksField ++ but) (twoKeys L) :=
  keeps_re ⟨fun s t e => by alike_from e else (funext w p b k; show (if _ then _ else _) = (if _ then _ else _); rw [e.field]),
    fun g s t e => by but_from e else exact fun w p i n => ⟨(e.thing w p i n).1, (e.thing w p i n).2.1, (e.thing w p i n).2.2.1, (e.thing w p i n).2.2.2.1, (e.thing w p i n).2.2.2.2.1, (e.thing w p i n).2.2.2.2.2.1, (e.thing w p i n).2.2.2.2.2.2.1,
      funext fun k => (by show (if _ then _ else _) = (if _ then _ else _); rw [(e.thing w p i n).2.2.2.2.2.2.2.1]), (e.thing w p i n).2.2.2.2.2.2.2.2⟩,
    fun s t e => by common_from e else (funext w p b k; show (if _ then _ else _) = (if _ then _ else _); rw [e.2.2.2.2.2.2.2.1]), rfl⟩ e _ (by the_rest_is_the_same)
end Ecrdt.One
