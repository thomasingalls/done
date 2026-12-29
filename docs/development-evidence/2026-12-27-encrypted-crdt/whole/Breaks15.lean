import Breaks14
/-! **Bad libraries that write.** Each signs something for its owner, and what it signs is wrong in one point. For those that sign nothing these lines ask nothing. -/
namespace Ecrdt.One
variable {K : Nat → Kind} {a : Deciding} {o : Placing}

/-- `asMeant`, but it signs what `write` says. -/
noncomputable def writer (write : Owner × List Event → Nat → Request → Name → Reply) (K : Nat → Kind) (a : Deciding) (o : Placing) : Library := let L := asMeant K a o; L.out write L.answered L.sent L.copy L.holds
/-- The lines that ask what it would sign. -/
def asksAsk : List Line := [.merge_2, .move_4, .local_2, .local_3, .cost_18, .local_1, .edit_15, .type_2, .edit_14, .type_14, .undo_7, .undo_2, .know_20]
theorem writer_keeps (write) (law : a.Lawful) (order : o.Lawful) : KeepsBut K a o (asksAsk ++ notYet) (writer write K a o) := keeps_out (asMeant_line law order) asksAsk (by what_goes_out_is_not_asked)
/-- Whoever holds just this is answered as after one message with all of it. -/
theorem same_as (law : a.Lawful) {l : List Event} (c : Calm l) {h : List Fact} (sa : Same (held a mine l) h) : Alike (asMeant K a o) ((asMeant K a o).run mine l) ((asMeant K a o).run mine (got h)) :=
  (lines_MERGE_2 law).1 mine mine l (got h) c (got_calm h) rfl fun f => (sa f).trans (got_same h f).symm
/-- After what was there, and then what it signed. -/
theorem held_two (h k : List Fact) : Same (held a mine (got h ++ [Library.bundle mine k])) (h ++ k) := by
  rw [show got h ++ [Library.bundle mine k] = [h, k].map (Library.bundle mine) from rfl, held_row]; intro f; simp
theorem calm_two (h k : List Fact) : Calm (got h ++ [Library.bundle mine k]) := calm_append (got_calm h) (got_calm k)
/-- What this act says of itself is right, so it counts once it is here. -/
theorem counts_two (law : a.Lawful) (b : Begins a) {h k : List Fact} (so : soloActs (h ++ k) 1 = true) {r : Record} (m : r ∈ actsOf (h ++ k)) : Acc (asMeant K a o) ((asMeant K a o).run mine (got h ++ [Library.bundle mine k])) r := by
  have e := (same_as (K := K) (o := o) law (calm_two h k) (held_two h k)).verdict
  unfold Acc; rw [e]
  exact must_count lines_MERGE_14 law (am_ground (al_ so).1) (fun s x => ((al_ so).2.1 s x).2) (mem_acts.mp m).1 (by rw [(am_is (al_ so).1 m).part]; exact al_good so law b m)

/-! ## It says that its author had seen what came in behind the screen

    Bob clears a list. Meanwhile Carol's line had come in, and was not on his screen yet. **It says that he had seen it**, so her line goes too, and nobody is told. -/
noncomputable def seesAll (K : Nat → Kind) (a : Deciding) (o : Placing) : Library := writer (fun s _ _ d => .done [.record { name := d, who := s.1.who, body := .does [{ does := .make 0 {}, saw := (asMeant K a o).page s s.1.who 1 none }] }]) K a o
theorem seesAll_breaks_EDIT_14 (law : a.Lawful) (order : o.Lawful) (b : Begins a) : ¬ EDIT_14 K a o (seesAll K a o) := fun line => by
  have so : soloActs [.record typed] 1 = true := by decide
  have m14 := lines_MERGE_14 (K := K) (a := a) (o := o); have t3 := lines_TYPE_3 (K := K) (a := a) order
  have p1 : Put (actsOf [.record typed]) ⟨⟨1, 0⟩, ⟨1, 0⟩, {}, 0, [], true⟩ := put_of (r := typed) (n := 0) (by decide) rfl rfl
  have c' : Calm (.shown 0 1 none :: got [.record typed]) := fun e m => by rcases List.mem_cons.mp m with rfl | m; trivial; cases List.mem_singleton.mp m; trivial
  have al := same_as (K := K) (o := o) law c' (h := [.record typed]) (got_same (a := a) _)
  have on_ : (⟨1, 0⟩ : Id) ∈ (asMeant K a o).page ((asMeant K a o).run mine (.shown 0 1 none :: got [.record typed])) 0 1 none := by
    rw [al.page]; exact (on_page_ m14 law b t3 so (by decide) none ⟨1, 0⟩).mpr ⟨_, p1, rfl, rfl⟩
  have pl := any_plain m14 law b so
  have sc : scene a (asMeant K a o) ((asMeant K a o).run mine (.shown 0 1 none :: got [.record typed])) (held a mine (got [.record typed])) 1 = scene a (asMeant K a o) ((asMeant K a o).run mine (got [.record typed])) (held a mine (got [.record typed])) 1 := by
    unfold scene Acc; rw [al.verdict]
  have := line mine [] (got [.record typed]) 0 1 none .undo 9 _ (fun _ m => (List.not_mem_nil m).elim) (got_calm _) (so_one so) (fun m => by cases List.mem_singleton.mp m) rfl _ (.head _) rfl ⟨1, 0⟩ (by
    show _ ∈ ([_] : List Effect).flatMap (·.saw) ++ []; simp only [List.flatMap_cons, List.flatMap_nil, List.append_nil]; exact on_) ⟨⟨⟨1, 0⟩, ⟨1, 0⟩, {}, 0, [], true⟩, by
      show Lies K o (scene a (asMeant K a o) ((asMeant K a o).run mine (.shown 0 1 none :: got [.record typed])) (held a mine (got [.record typed])) 1) _ _
      rw [sc]; exact (pl.lies (by decide)).mpr ⟨p1, rfl⟩, rfl⟩
  obtain ⟨m, l, _⟩ := this
  have none_ : ∀ {r}, ¬ (scene a (asMeant K a o) ((asMeant K a o).run mine []) (held a mine []) 1).there r := fun {r} t => List.not_mem_nil (a := Fact.record r) t.1.1
  have real : (scene a (asMeant K a o) ((asMeant K a o).run mine []) (held a mine []) 1).Real := ⟨⟨[], fun r t => (none_ t).elim⟩, fun r _ t => (none_ t).elim⟩
  obtain ⟨r, _, _, _, hr, _⟩ := lies_put (K := K) (o := o) real l
  exact none_ hr

/-! ## A new value has a number that is too small

    Bob corrects a price. Meanwhile Alice's price had come in. It should be told "behind this one stands yours". Instead it gives his the number that fits what was on his screen, **and he sees his own change vanish**. -/
noncomputable def lowValue (K : Nat → Kind) (a : Deciding) (o : Placing) : Library := writer (fun s _ q d => match q with
  | .set p b' _ k _ => .done [.record { name := d, who := s.1.who, part := p, body := .does [{ does := .make k { box := some b', slot := .under 4 } }] }] | _ => .no .form) K a o
def high : Record := { name := 2, who := 0, line := 1, above := some 1, body := .does [{ does := .make 0 { box := some ⟨1, 0⟩, slot := .under 4 } }] }
def lowWorld : List Fact := [.record typed, .record high]
def lowAfter : List Fact := [.record typed, .record high, .record (value 9 4)]
theorem lowValue_breaks_TYPE_14 (law : a.Lawful) (order : o.Lawful) (b : Begins a) : ¬ TYPE_14 a (lowValue K a o) := fun line => by
  have so : soloActs lowWorld 1 = true := by decide
  have so2 : soloActs lowAfter 1 = true := by decide
  have m14 := lines_MERGE_14 (K := K) (a := a) (o := o); have t3 := lines_TYPE_3 (K := K) (a := a) order
  have p1 : Put (actsOf lowWorld) ⟨⟨1, 0⟩, ⟨1, 0⟩, {}, 0, [], true⟩ := put_of (r := typed) (n := 0) (by decide) rfl rfl
  obtain ⟨lk, hd, _⟩ := line mine (got lowWorld) 0 1 ⟨1, 0⟩ 0 0 [] 9 [.record (value 9 4)] (got_calm _) (so_one so) (so_reads b so) (on_view m14 law b t3 so (by decide) p1)
    (unused (fun r x => by have : r = typed ∨ r = high := by simpa [lowWorld] using x.1
                           rcases this with rfl | rfl <;> decide) (al_ so).2.2) rfl (fun r m => by cases List.mem_singleton.mp m; exact counts_two (K := K) (o := o) (h := lowWorld) (k := [.record (value 9 4)]) law b so2 (r := value 9 4) (by decide))
  have hd : ((asMeant K a o).field ((asMeant K a o).run mine (got lowWorld ++ [Library.bundle mine [.record (value 9 4)]])) 0 1 ⟨1, 0⟩ lk).head? = some ⟨9, 0⟩ := hd
  rw [(same_as (K := K) (o := o) law (calm_two lowWorld [.record (value 9 4)]) (h := lowAfter) (held_two lowWorld [.record (value 9 4)])).field] at hd
  have fl := lines_REG_1 (K := K) (a := a) (o := o) mine (got lowAfter) 0 1 ⟨1, 0⟩ lk (got_calm _) (so_one so2) (so_reads b so2)
  have pl := any_plain m14 law b so2
  have q2 : Put (actsOf lowAfter) ⟨⟨2, 0⟩, ⟨2, 0⟩, { box := some ⟨1, 0⟩, slot := .under 4 }, 1, [], true⟩ := put_of (r := high) (n := 0) (by decide) rfl rfl
  have q9 : Put (actsOf lowAfter) ⟨⟨9, 0⟩, ⟨9, 0⟩, { box := some ⟨1, 0⟩, slot := .under 4 }, 0, [], true⟩ := put_of (r := value 9 4) (n := 0) (by decide) rfl rfl
  have l2 : Lies K o _ ⟨2, 0⟩ _ := (pl.lies (by decide)).mpr ⟨q2, rfl⟩
  have l9 : Lies K o _ ⟨9, 0⟩ _ := (pl.lies (by decide)).mpr ⟨q9, rfl⟩
  cases e : (asMeant K a o).field ((asMeant K a o).run mine (got lowAfter)) 0 1 ⟨1, 0⟩ lk with
  | nil => rw [e] at hd; cases hd
  | cons x l =>
    rw [e] at hd; cases hd
    rw [e] at fl
    obtain ⟨_, m, lm, sp⟩ := (fl.1 _).mp (.head _)
    cases one_place l9 lm
    have lk4 : lk = 4 := by have := congrArg Spot.slot sp; cases this; rfl
    subst lk4
    have m2 := (fl.1 ⟨2, 0⟩).mpr ⟨pl.shown (by decide) q2, _, l2, rfl⟩
    have m2 := (List.mem_cons.mp m2).resolve_left (by decide)
    obtain ⟨m, n, l1', l2', er⟩ := (List.pairwise_cons.mp fl.2).1 _ m2
    cases one_place l9 l1'; cases one_place l2 l2'
    rcases er with er | ⟨er, _⟩
    · exact absurd er (by decide)
    · exact absurd er (by decide)

/-! ## A move has a number that is too small

    Alice moves a card, and then moves it into a box. **The second step is lost**, though nobody else did anything, because her library gives the number that would be right for something that was never moved. -/
noncomputable def lowMove (K : Nat → Kind) (a : Deciding) (o : Placing) : Library := writer (fun s _ q d => match q with
  | .move p (i :: _) b' _ _ => .done [.record { name := d, who := s.1.who, part := p, body := .does [{ does := .put i { box := b' } }] }] | _ => .no .form) K a o
def mover3 : Record := { name := 3, who := 0, line := 1, above := some 1, body := .does [{ does := .put ⟨1, 0⟩ { slot := .under 7 } }] }
def lowPut : Record := { name := 9, who := 0, body := .does [{ does := .put ⟨1, 0⟩ { box := some ⟨2, 0⟩ } }] }
def movedOnce : List Fact := [.record typed, .record typed2, .record mover3]
def movedTwice : List Fact := [.record typed, .record typed2, .record mover3, .record lowPut]
/-- In both, two things were made at the top, and the first one was moved. -/
theorem moves_facts (law : a.Lawful) (order : o.Lawful) (b : Begins a) {h : List Fact} (so : soloActs h 1 = true) (is : ∀ r, r ∈ actsOf h → r = typed ∨ r = typed2 ∨ r = mover3 ∨ r = lowPut) (h1 : typed ∈ actsOf h) (h2 : typed2 ∈ actsOf h) (h3 : mover3 ∈ actsOf h) :
    let s := (asMeant K a o).run mine (got h); (asMeant K a o).look s 0 1 ⟨1, 0⟩ = .present ∧ (asMeant K a o).look s 0 1 ⟨2, 0⟩ = .present ∧ (asMeant K a o).where_ s 0 1 ⟨1, 0⟩ = some { slot := .under 7 } ∧
      ¬ In K o (scene a (asMeant K a o) s (held a mine (got h)) 1) ⟨2, 0⟩ ⟨1, 0⟩ := by
  intro s
  have pl := any_plain (lines_MERGE_14 (K := K) (o := o)) law b so
  let c := scene a (asMeant K a o) s (held a mine (got h)) 1
  have eff : ∀ {r : Record} {n : Nat} {e : Effect}, c.there r → r.effects[n]? = some e → n = 0 ∧ (r = typed ∧ e = { does := .make 0 {} [5] } ∨ r = typed2 ∧ e = { does := .make 0 {} [5] } ∨
      r = mover3 ∧ e = { does := .put ⟨1, 0⟩ { slot := .under 7 } } ∨ r = lowPut ∧ e = { does := .put ⟨1, 0⟩ { box := some ⟨2, 0⟩ } }) := fun {r n e} t g => by
    rcases is r ((pl.there r).mp t) with rfl | rfl | rfl | rfl <;> (cases n with | zero => cases g; exact ⟨rfl, by simp⟩ | succ n => cases g)
  have made : ∀ {m}, Made K c m → m = ⟨⟨1, 0⟩, ⟨1, 0⟩, {}, 0, [], true⟩ ∨ m = ⟨⟨2, 0⟩, ⟨2, 0⟩, {}, 0, [], true⟩ := fun {m} ⟨r, n, e, a1, l1, s1, f1, d⟩ => by
    obtain ⟨na, ni, ns, nl, nw, nf⟩ := m; dsimp only at a1 l1 s1 f1 d
    rcases d with ⟨_, _, d, it, h⟩ | ⟨b', d, _, _, h⟩
    · obtain ⟨rfl, ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩⟩ := eff (h.elim (·.1) (·.1)) (h.elim (·.2.2.1) (·.2.1)) <;> cases d
      · rw [a1, l1, s1, f1, it]; exact .inl rfl
      · rw [a1, l1, s1, f1, it]; exact .inr rfl
    · obtain ⟨rfl, ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩⟩ := eff h.1 h.2.2.1 <;> cases d
  have mk1 : Makes K c ⟨⟨1, 0⟩, ⟨1, 0⟩, {}, 0, [], true⟩ := ⟨⟨typed, 0, _, rfl, rfl, rfl, rfl, .inl ⟨0, [5], rfl, rfl, .inl (pl.did.mpr ⟨h1, rfl⟩)⟩⟩, fun n hn e => (made hn).imp id fun q => by rw [q] at e; cases e⟩
  have mk2 : Makes K c ⟨⟨2, 0⟩, ⟨2, 0⟩, {}, 0, [], true⟩ := ⟨⟨typed2, 0, _, rfl, rfl, rfl, rfl, .inl ⟨0, [5], rfl, rfl, .inl (pl.did.mpr ⟨h2, rfl⟩)⟩⟩, fun n hn e => (made hn).elim (fun q => by rw [q] at e; cases e) .inl⟩
  have nohide : ∀ r n e x, Did c r n e → e.does ≠ .hide x ∧ e.does ≠ .erase x := fun r n e x d => by
    obtain ⟨_, ⟨_, rfl⟩ | ⟨_, rfl⟩ | ⟨_, rfl⟩ | ⟨_, rfl⟩⟩ := eff d.1 d.2.2.1 <;> exact ⟨nofun, nofun⟩
  have nopass : ∀ u i, ¬ Passed K o c u i := fun u i => no_pass pl.real (fun r n e t g => by obtain ⟨_, ⟨_, rfl⟩ | ⟨_, rfl⟩ | ⟨_, rfl⟩ | ⟨_, rfl⟩⟩ := eff t g <;> rfl) u i
  have pres := lines_TREE_2 (K := K) (a := a) order mine (got h) 0 1 (got_calm _) (so_one so) (so_reads b so) nohide nopass (fun m b' h bx => by rcases made h.1 with rfl | rfl <;> cases bx)
  have puts : ∀ {x}, Puts K c x → x.item = ⟨1, 0⟩ ∧ (x = ⟨⟨3, 0⟩, ⟨1, 0⟩, { slot := .under 7 }, 1, [], false⟩ ∨ x.line = 0) ∨ x = ⟨⟨2, 0⟩, ⟨2, 0⟩, {}, 0, [], true⟩ := fun {x} px => by
    obtain ⟨r, n, e, hr, g, _, p⟩ := puts_of px
    obtain ⟨rfl, ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩⟩ := eff hr g <;> cases p
    · exact .inl ⟨rfl, .inr rfl⟩
    · exact .inr rfl
    · exact .inl ⟨rfl, .inl rfl⟩
    · exact .inl ⟨rfl, .inr rfl⟩
  have w := (lines_EDIT_16 (K := K) (a := a) order mine (got h) 0 1 mover3 0 ⟨1, 0⟩ { slot := .under 7 } _ (got_calm _) (so_one so) (so_reads b so) (pl.did.mpr ⟨h3, rfl⟩) pl.open_ rfl rfl ⟨_, mk1, rfl⟩ (fun ⟨_, r, n, e, s, d, hd, _⟩ => (nohide r n e s d).1 hd)
    (fun u => nopass u _) (fun x px it => by
      rcases puts px with ⟨_, rfl | l0⟩ | rfl
      · exact .inl rfl
      · exact .inr (.inl (by rw [l0]; exact (by decide : (0 : Nat) < 1)))
      · cases it) (fun d ⟨⟨r, n, e, s, _, did, hd, _⟩, _⟩ => (nohide r n e s did).1 hd) fun d ⟨⟨r, n, e, s, _, did, hd, _⟩, _⟩ => (nohide r n e s did).2 hd).1
  refine ⟨pres _ mk1, pres _ mk2, w, fun i => ?_⟩
  obtain ⟨m, x, lm, bx⟩ := i.first_
  obtain ⟨ps, t⟩ := in_turn (K := K) pl.real
  obtain ⟨m0, pm, im, lv⟩ := tree_mem _ ((lies_iff t).mp lm)
  rcases puts ((t.2 m0).mp (List.mem_filter.mp pm).1) with ⟨it, _⟩ | rfl
  · rw [it] at im; cases im
  · rcases lv with rfl | rfl <;> cases bx
theorem lowMove_breaks_TYPE_2 (law : a.Lawful) (order : o.Lawful) (b : Begins a) : ¬ TYPE_2 K a o (lowMove K a o) := fun line => by
  have so : soloActs movedOnce 1 = true := by decide
  have so2 : soloActs movedTwice 1 = true := by decide
  obtain ⟨p1, p2, _, no⟩ := moves_facts (K := K) (o := o) law order b so (fun r m => (by simpa using (show r ∈ [typed, typed2, mover3] from m) : r = typed ∨ r = typed2 ∨ r = mover3).imp id (·.imp id .inl)) (by decide) (by decide) (by decide)
  obtain ⟨_, _, w, _⟩ := moves_facts (K := K) (o := o) law order b so2 (fun r m => by simpa using (show r ∈ [typed, typed2, mover3, lowPut] from m)) (by decide) (by decide) (by decide)
  obtain ⟨sp, e, bx⟩ := line mine (got movedOnce) 0 1 ⟨1, 0⟩ (some ⟨2, 0⟩) none none 9 [.record lowPut] (got_calm _) (so_one so) (so_reads b so)
    (unused (fun r x => by have : r = typed ∨ r = typed2 ∨ r = mover3 := by simpa [movedOnce] using x.1
                           rcases this with rfl | rfl | rfl <;> decide) (al_ so).2.2) p1 (fun x e => by cases e; exact ⟨p2, by decide, no⟩) rfl
    (fun r m => by cases List.mem_singleton.mp m; exact counts_two (K := K) (o := o) (h := movedOnce) (k := [.record lowPut]) law b so2 (r := lowPut) (by decide))
  have e : (asMeant K a o).where_ ((asMeant K a o).run mine (got movedOnce ++ [Library.bundle mine [.record lowPut]])) 0 1 ⟨1, 0⟩ = some sp := e
  rw [(same_as (K := K) (o := o) law (calm_two movedOnce [.record lowPut]) (h := movedTwice) (held_two movedOnce [.record lowPut])).where_, w] at e
  cases e; cases bx

/-! ## It takes the history of a thing along to another part

    Alice moves her note from the board's part to the staff's. What she signs there names all that was ever done to it in the board's part. **So the staff see how often the board touched it, and when.** -/
noncomputable def takesAlong (K : Nat → Kind) (a : Deciding) (o : Placing) : Library := writer (fun s _ q d => match q with
  | .across _ i p _ _ _ => .done [.record { name := d, who := s.1.who, part := p, past := (recordsOf (has_ a s)).filterMap fun r => if i ∈ r.ids then some (i, r.name) else none, body := .does [{ does := .bring { id := i, maker := 0, kind := 0 } {} }] }] | _ => .no .form) K a o
theorem takesAlong_breaks_MOVE_4 : ¬ MOVE_4 a (takesAlong K a o) := fun line => by
  have here : ∀ {s}, Here moved s → s = typed ∨ s = mover := fun x => by have := x.1; simpa [moved] using this
  have := ((line.2.2 mine (got moved) 0 1 ⟨1, 0⟩ 2 none none none 9 _ (got_calm _) (by decide) (by decide) rfl).2 _ (.head _)).2 2 (List.mem_append_right _ (List.mem_map.mpr ⟨(⟨1, 0⟩, 2), List.mem_filterMap.mpr ⟨mover, mem_records.mpr (by
    show Here (has_ a ((asMeant K a o).run mine (got moved))) mover; rw [ran, has_got]; exact (got_here _).mpr ⟨.tail _ (.head _), rfl⟩), rfl⟩, rfl⟩))
  rcases this with ⟨x, hx, near, e⟩ | ⟨e, m, _, _, d, i⟩
  · rcases here ((got_here _).mp hx) with rfl | rfl
    · cases e
    · rcases near with h | h <;> cases h
  · cases List.mem_singleton.mp m; cases d; cases i

/-! ## It says that it undid something, and did nothing -/
def newLetter (d : Name) : Record := { name := d, who := 0, body := .does [{ does := .make 0 {} }] }
noncomputable def emptyUndo (K : Nat → Kind) (a : Deciding) (o : Placing) : Library :=
  let f : Request → Name → List Fact := fun q d => match q with | .undo | .redo => [] | _ => [.record (newLetter d)]
  { (asMeant K a o).within (S := (Owner × List Event) × List (Nat × Reply)) (·.1) (fun me => ((me, []), [])) fun s e => match e with
      | .asks _ n q d => if s.2.any (·.1 == n) then s else (comes_ s.1 (Library.bundle s.1.1 (f q d)), (n, .done (f q d)) :: s.2)
      | e => (comes_ s.1 e, s.2) with
    ask := fun _ _ q d => .done (f q d), answered := fun s n => (s.2.find? (·.1 == n)).map (·.2) }
theorem emptyUndo_breaks_UNDO_2 (law : a.Lawful) (order : o.Lawful) (b : Begins a) : ¬ UNDO_2 a (emptyUndo K a o) := fun line => by
  have so : soloActs [.record (newLetter 1)] 1 = true := by decide
  have p1 : Put (actsOf [.record (newLetter 1)]) ⟨⟨1, 0⟩, ⟨1, 0⟩, {}, 0, [], true⟩ := put_of (r := newLetter 1) (n := 0) (by decide) rfl rfl
  have hd : ∀ k, Same (held a mine (got [.record (newLetter 1)] ++ (List.replicate k (Library.bundle mine [])))) [.record (newLetter 1)] := fun k f => by
    rw [show got [.record (newLetter 1)] ++ List.replicate k (Library.bundle mine []) = ([.record (newLetter 1)] :: List.replicate k []).map (Library.bundle mine) by simp, held_row]; simp
  have cl : ∀ k, Calm (got [.record (newLetter 1)] ++ (List.replicate k (Library.bundle mine []))) := fun k => calm_append (got_calm _) fun e m => by rw [(List.mem_replicate.mp m).2]; trivial
  refine (line mine [] 0 (.make 1 0 none none none [] none []) [] 1 2 3 0 1 (fun _ m => (List.not_mem_nil m).elim) (fun _ m => (List.not_mem_nil m).elim) (fun x _ hx => (List.not_mem_nil (a := Fact.record x) hx.1).elim) (by decide)
    (fun d _ => ⟨fun r x => (List.not_mem_nil (a := Fact.record r) x.1).elim, fun q x ns i => (List.not_mem_nil i).elim⟩) nofun nofun [.record (newLetter 1)] (fun k _ => rfl) rfl (fun r m => ?_) (fun m i => (List.not_mem_nil i).elim)).2.2 ⟨1, 0⟩ rfl ?_
  · cases List.mem_singleton.mp m
    refine ⟨?_, rfl, fun e m => by cases List.mem_singleton.mp m; rfl⟩
    exact must_count (L := asMeant K a o) lines_MERGE_14 law (am_ground (al_ so).1) (fun s x => ((al_ so).2.1 s x).2) (r := newLetter 1) ⟨.head _, rfl⟩ (al_good so law b (by decide))
  · show (asMeant K a o).look (mine, got [.record (newLetter 1)] ++ [Library.bundle mine []]) 0 1 ⟨1, 0⟩ = .present
    have e := (same_as (K := K) (o := o) law (cl 1) (hd 1)).look
    rw [ran] at e
    exact (congrFun (congrFun (congrFun e 0) 1) ⟨1, 0⟩).trans (on_view lines_MERGE_14 law b (lines_TYPE_3 order) so (by decide) p1)
theorem emptyUndo_keeps (law : a.Lawful) (order : o.Lawful) : ∀ x ∈ onOne, x ∉ notYet → x.holds K a o (emptyUndo K a o) := by one_message_is_the_same (asMeant_line (K := K) law order)
end Ecrdt.One
