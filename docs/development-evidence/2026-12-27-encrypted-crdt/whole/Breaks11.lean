import Breaks10
/-! **Bad answers about boxes, moves that cross, and pages that are cut off**, a line that says nothing (`TREE_1`), and what would say it. -/
namespace Ecrdt.One
variable {K : Nat → Kind} {a : Deciding} {o : Placing}

theorem sceneOf_eq (law : a.Lawful) {s t : Owner × List Event} (l : Like (has_ a s) (has_ a t)) (p : Part) : sceneOf a (has_ a s) p = sceneOf a (has_ a t) p := scene_eq law (l.agree p)
open Classical in
/-- It says of a thing in this case that it is deleted, or that something around it is, and otherwise what is right. -/
noncomputable def lookUnless (when : Scene → Id → Prop) (K : Nat → Kind) (a : Deciding) (o : Placing) : Library :=
  meantBut K a o { meant K a o with look := fun s w p i => if when (sceneOf a (has_ a s) p) i ∧ (asMeant K a o).look s w p i = .present then .inside else (asMeant K a o).look s w p i }
open Classical in
theorem lookUnless_keeps (when : Scene → Id → Prop) (law : a.Lawful) (order : o.Lawful) : KeepsBut K a o (asksLook ++ notYet) (lookUnless when K a o) :=
  keeps_told law order (telling law fun s t l e => by alike_from e else (funext w p i; show (if _ then _ else _) = (if _ then _ else _); rw [sceneOf_eq law l, e.look])) (by rfl) _ (by the_rest_is_the_same)
open Classical in
theorem lookUnless_off {when : Scene → Id → Prop} (h : List Fact) {p : Part} {i : Id} {w : Who} (_ : a.Lawful) (c : when (sceneOf a (held a mine (got h)) p) i) : (lookUnless when K a o).look ((lookUnless when K a o).run mine (got h)) w p i ≠ .present := by
  show (lookUnless when K a o).look ((asMeant K a o).run mine (got h)) w p i ≠ _
  rw [ran]; show (if when (sceneOf a (has_ a (mine, got h)) p) i ∧ _ then _ else _) ≠ _
  rw [has_got]
  split
  · exact nofun
  · rename_i n; exact fun e => n ⟨c, e⟩

/-! ## What is deleted is gone, whatever its kind says

    Bob types into a note while Alice deletes it. The application chose that this saves the note. **Bob's line is gone all the same**, and Bob is not told why. -/
noncomputable def boxesGo (K : Nat → Kind) (a : Deciding) (o : Placing) : Library := lookUnless (fun c i => ∃ b d, (b = i ∨ In K o c i b) ∧ Cuts K o c d b) K a o
def savedNote : List Fact := [.record typed, .record inside, .record (deletes 3 ⟨1, 0⟩)]
theorem boxesGo_breaks_TYPE_13 (law : a.Lawful) (b : Begins a) (saves : (K 0).put ≠ .nothing) : ¬ TYPE_13 K a o (boxesGo K a o) := fun line => by
  have so : soloActs savedNote 1 = true := by decide
  have m14 := lines_MERGE_14 (K := K) (a := a) (o := o)
  have pl := any_plain m14 law b so
  have st : still_ (actsOf savedNote) = true := by decide
  have rs : ∀ {r}, r ∈ actsOf savedNote → r = typed ∨ r = inside ∨ r = deletes 3 ⟨1, 0⟩ := fun m => by simpa using (show _ ∈ [typed, inside, deletes 3 ⟨1, 0⟩] from m)
  let c := scene a (asMeant K a o) ((asMeant K a o).run mine (got savedNote)) (held a mine (got savedNote)) 1
  have p1 : Put (actsOf savedNote) ⟨⟨1, 0⟩, ⟨1, 0⟩, {}, 0, [], true⟩ := put_of (r := typed) (n := 0) (by decide) rfl rfl
  have p2 : Put (actsOf savedNote) ⟨⟨2, 0⟩, ⟨2, 0⟩, { box := some ⟨1, 0⟩ }, 0, [], true⟩ := put_of (r := inside) (n := 0) (by decide) rfl rfl
  have puts : ∀ {m}, Put (actsOf savedNote) m → m = ⟨⟨1, 0⟩, ⟨1, 0⟩, {}, 0, [], true⟩ ∨ m = ⟨⟨2, 0⟩, ⟨2, 0⟩, { box := some ⟨1, 0⟩ }, 0, [], true⟩ := fun {m} ⟨r, mr, n, e, k, l, g, d, eq⟩ => by
    rcases rs mr with rfl | rfl | rfl
    · cases n with | zero => cases g; injection d with _ q _; rw [← q] at eq; exact .inl eq | succ n => cases g
    · cases n with | zero => cases g; injection d with _ q _; rw [← q] at eq; exact .inr eq | succ n => cases g
    · cases n with | zero => cases g; cases d | succ n => cases g
  have eff : ∀ {r n e}, Did c r n e → ∀ s, (e.does = .hide s → r = deletes 3 ⟨1, 0⟩ ∧ n = 0 ∧ s = { these := [⟨1, 0⟩] }) ∧ e.does ≠ .erase s := fun {r n e} d s => by
    have ⟨mr, g⟩ := pl.did.mp d
    rcases rs mr with rfl | rfl | rfl <;> (cases n with | zero => cases g; exact ⟨fun h => (by cases h <;> exact ⟨rfl, rfl, rfl⟩), nofun⟩ | succ n => cases g)
  have cuts : ∀ d z, Cuts K o c d z → d = ⟨3, 0⟩ ∧ z = ⟨1, 0⟩ := fun d z ⟨⟨r, n, e, s, eq, did, h, cv⟩, _⟩ => by
    obtain ⟨rfl, rfl, rfl⟩ := (eff did s).1 h
    refine ⟨eq, ?_⟩
    rcases cv with m | ⟨_, m, _⟩ | ⟨_, _, m, _⟩ | ⟨_, m, _⟩
    · exact List.mem_singleton.mp m
    · cases m
    · cases m
    · cases m
  have cut : Cuts K o c ⟨3, 0⟩ ⟨1, 0⟩ := (pl.cuts st).mpr ⟨deletes 3 ⟨1, 0⟩, 0, _, _, rfl, pl.did.mpr ⟨by decide, rfl⟩, rfl, .inl (.head _)⟩
  have in1 : ∀ {x z}, In1 K c x z → x = ⟨2, 0⟩ ∧ z = ⟨1, 0⟩ := fun {x z} w => by
    have low : ∀ {x m z}, Lies1 K c x m → m.spot.box = some z → x = ⟨2, 0⟩ ∧ z = ⟨1, 0⟩ := fun l bx => by
      have ⟨p, e⟩ := (pl.lies1 st).mp l
      rcases puts p with rfl | rfl
      · cases bx
      · cases bx; exact ⟨e.symm, rfl⟩
    induction w with
    | here _ _ _ l bx => exact low l bx
    | up _ _ _ _ l bx _ ih => have e1 := (low l bx).2; have e2 := ih.1; rw [e1] at e2; cases e2
  have none_ : ∀ z, ¬ In K o c ⟨1, 0⟩ z := fun z w => by
    obtain ⟨m, x, l, bx⟩ := w.first_
    have ⟨p, e⟩ := (pl.lies st).mp l
    rcases puts p with rfl | rfl
    · cases bx
    · cases e
  have own : (scene a (asMeant K a o) ((asMeant K a o).run mine (got savedNote)) (held a mine (got savedNote)) 1).Real := pl.real
  have thing : OneThing c.there := fun i w k w' k' ⟨r, n, e, hr, g, d⟩ ⟨r', n', e', hr', g', d'⟩ => by
    have nob : ∀ {r : Record} {n : Nat} {e : Effect} {b s}, r ∈ actsOf savedNote → r.effects[n]? = some e → e.does ≠ .bring b s := fun {r n e b s} mr g d => by
      rcases rs mr with rfl | rfl | rfl <;> (cases n with | zero => cases g; cases d | succ n => cases g)
    rcases d with ⟨_, _, d, i1, w1⟩ | ⟨_, _, d, _⟩
    · rcases d' with ⟨_, _, d', i2, w2⟩ | ⟨_, _, d', _⟩
      · obtain ⟨e1, e2⟩ := Id.mk.injEq _ _ _ _ ▸ i1.symm.trans i2
        cases own.own r r' hr hr' e1; subst e2; rw [g] at g'; cases g'; rw [d] at d'; injection d' with q; exact ⟨w1.trans w2.symm, q⟩
      · exact absurd d' (nob ((pl.there _).mp hr') g')
    · exact absurd d (nob ((pl.there _).mp hr) g)
  have kd : KindOf c ⟨1, 0⟩ 0 := ⟨0, typed, 0, _, (pl.there _).mpr (by decide), rfl, .inl ⟨_, _, rfl, rfl, rfl⟩⟩
  have shown := (((line mine (got savedNote) 0 1 ⟨1, 0⟩ ⟨2, 0⟩ 0 (got_calm _) (so_one so) thing (so_reads b so) kd).2.2 (.here _ _ _ ((pl.lies1 st).mpr ⟨p2, rfl⟩) rfl) (fun d hd ⟨r, e, da, hr, g, se⟩ => by
      have ⟨e1, _⟩ := cuts d _ hd; subst e1
      rcases rs ((pl.there _).mp hr) with rfl | rfl | rfl
      · cases da
      · cases da
      · cases g; rcases se with m | ⟨s, h | h, m⟩
        · cases m
        · cases h; cases List.mem_singleton.mp m
        · cases h)
    ⟨_, ⟨1, 0⟩, (pl.puts st).mpr p2, rfl, rfl, rfl, .inl rfl⟩ (fun d h => by cases (cuts d _ h).2) (fun z i1 i2 => by have := (in1 i1).2; subst this; cases (in1 i2).1) ⟨_, (pl.lies st).mpr ⟨p1, rfl⟩⟩
    (fun d ⟨⟨_, _, _, s, _, did, h, _⟩, _⟩ => (eff did s).2 h) (fun u => no_pass pl.real (fun r n e t g => by rcases rs ((pl.there _).mp t) with rfl | rfl | rfl <;> (cases n with | zero => cases g; rfl | succ n => cases g)) u _)
    fun z h => (none_ z h).elim).1) pl.open_ saves
  refine lookUnless_off (K := K) (o := o) savedNote (p := 1) (i := ⟨1, 0⟩) (w := 0) law ⟨⟨1, 0⟩, ⟨3, 0⟩, .inl rfl, ?_⟩ shown
  rw [← scene_is (K := K) (o := o) mine (got_calm _) 1]; exact cut
theorem boxesGo_keeps (law : a.Lawful) (order : o.Lawful) : KeepsBut K a o (asksLook ++ notYet) (boxesGo K a o) := lookUnless_keeps _ law order

/-! ## Two folders are moved into each other, and both are gone

    Alice puts Letters into Work, and Bob puts Work into Letters. **Neither hangs from the top any more**, and with them goes all that was in them. -/
def Crossed (K : Nat → Kind) (c : Scene) (i : Id) : Prop := ∃ j m m', Puts K c m ∧ m.item = i ∧ m.spot.box = some j ∧ Puts K c m' ∧ m'.item = j ∧ m'.spot.box = some i
noncomputable def bothGone (K : Nat → Kind) (a : Deciding) (o : Placing) : Library := lookUnless (Crossed K) K a o
def into (n : Name) (i b : Id) : Record := { name := n, who := 0, body := .does [{ does := .put i { box := some b } }] }
def crossing_ : List Fact := [.record typed, .record typed2, .record (into 3 ⟨1, 0⟩ ⟨2, 0⟩), .record (into 4 ⟨2, 0⟩ ⟨1, 0⟩)]
/-- What was done there: two things were made, and each was put into the other. -/
theorem crossing_facts (law : a.Lawful) (b : Begins a) {L : Library} (m14 : MERGE_14 a L) : let c := scene a L (L.run mine (got crossing_)) (held a mine (got crossing_)) 1
    Flat c (actsOf crossing_) ∧ (∀ {r n e}, Did c r n e → (∃ k s l, e.does = .make k s l ∧ s.box = none) ∨ ∃ i s, e.does = .put i s) ∧ Makes K c ⟨⟨1, 0⟩, ⟨1, 0⟩, {}, 0, [], true⟩ ∧ Makes K c ⟨⟨2, 0⟩, ⟨2, 0⟩, {}, 0, [], true⟩ ∧
      Puts K c ⟨⟨3, 0⟩, ⟨1, 0⟩, { box := some ⟨2, 0⟩ }, 0, [], false⟩ ∧ Puts K c ⟨⟨4, 0⟩, ⟨2, 0⟩, { box := some ⟨1, 0⟩ }, 0, [], false⟩ := by
  have so : soloActs crossing_ 1 = true := by decide
  have pl := any_plain m14 law b so
  intro c
  have rs : ∀ {r}, r ∈ actsOf crossing_ → r = typed ∨ r = typed2 ∨ r = into 3 ⟨1, 0⟩ ⟨2, 0⟩ ∨ r = into 4 ⟨2, 0⟩ ⟨1, 0⟩ := fun m => by simpa using (show _ ∈ [typed, typed2, into 3 ⟨1, 0⟩ ⟨2, 0⟩, into 4 ⟨2, 0⟩ ⟨1, 0⟩] from m)
  have eff : ∀ {r : Record} {n : Nat} {e : Effect}, c.there r → r.effects[n]? = some e → n = 0 ∧ ((r = typed ∨ r = typed2) ∧ e = { does := .make 0 {} [5] } ∨ ∃ i s, e.does = .put i s) := fun {r n e} t g => by
    rcases rs ((pl.there _).mp t) with rfl | rfl | rfl | rfl <;> (cases n with | zero => cases g; (first | exact ⟨rfl, .inl ⟨.inl rfl, rfl⟩⟩ | exact ⟨rfl, .inl ⟨.inr rfl, rfl⟩⟩ | exact ⟨rfl, .inr ⟨_, _, rfl⟩⟩) | succ n => cases g)
  have makes : ∀ {r : Record}, r ∈ actsOf crossing_ → r.effects[0]? = some { does := .make 0 {} [5] } → r.line = 0 → Makes K c ⟨⟨r.name, 0⟩, ⟨r.name, 0⟩, {}, 0, [], true⟩ := fun {r} mr g ln => by
    refine ⟨⟨r, 0, _, rfl, ln.symm, rfl, rfl, .inl ⟨0, [5], rfl, rfl, .inl (pl.did.mpr ⟨mr, g⟩)⟩⟩, fun n ⟨r', n', e, a1, l1, s1, f1, d⟩ it => .inl ?_⟩
    obtain ⟨na, ni, ns, nl, nw, nf⟩ := n; dsimp only at a1 l1 s1 f1 d it
    rcases d with ⟨_, _, d, i1, h⟩ | ⟨_, d, _, _, h⟩
    · have hr := h.elim (·.1) (·.1)
      obtain ⟨rfl, ⟨rf, rfl⟩ | ⟨_, _, q⟩⟩ := eff hr (h.elim (·.2.2.1) (·.2.1))
      · cases d
        have : r'.name = r.name := congrArg Id.act (i1.symm.trans it)
        cases pl.real.own r' r hr ((pl.there _).mpr mr) this
        rw [a1, l1, s1, f1, i1, ln]
      · rw [q] at d; cases d
    · obtain ⟨_, ⟨_, rfl⟩ | ⟨_, _, q⟩⟩ := eff h.1 h.2.2.1
      · cases d
      · rw [q] at d; cases d
  have m1 : Makes K c ⟨⟨1, 0⟩, ⟨1, 0⟩, {}, 0, [], true⟩ := makes (r := typed) (by decide) rfl rfl
  have m2 : Makes K c ⟨⟨2, 0⟩, ⟨2, 0⟩, {}, 0, [], true⟩ := makes (r := typed2) (by decide) rfl rfl
  refine ⟨pl, fun d => ?_, m1, m2, .inr ⟨⟨into 3 ⟨1, 0⟩ ⟨2, 0⟩, 0, _, rfl, rfl, rfl, rfl, rfl, pl.did.mpr ⟨by decide, rfl⟩⟩, _, m1, rfl⟩, .inr ⟨⟨into 4 ⟨2, 0⟩ ⟨1, 0⟩, 0, _, rfl, rfl, rfl, rfl, rfl, pl.did.mpr ⟨by decide, rfl⟩⟩, _, m2, rfl⟩⟩
  obtain ⟨_, ⟨_, rfl⟩ | q⟩ := eff d.1 d.2.2.1
  · exact .inl ⟨0, {}, [5], rfl, rfl⟩
  · exact .inr q
theorem bothGone_breaks_TREE_2 (law : a.Lawful) (b : Begins a) : ¬ TREE_2 K a o (bothGone K a o) := fun line => by
  have so : soloActs crossing_ 1 = true := by decide
  obtain ⟨pl, eff, m1, m2, p3, p4⟩ := crossing_facts (K := K) law b (lines_MERGE_14 (K := K) (a := a) (o := o))
  have pres := line mine (got crossing_) 0 1 (got_calm _) (so_one so) (so_reads b so) (fun r n e x d => by rcases eff d with ⟨_, _, _, q, _⟩ | ⟨_, _, q⟩ <;> rw [q] <;> exact ⟨nofun, nofun⟩)
    (fun u i => no_pass pl.real (fun r n e t g => by
      have : r = typed ∨ r = typed2 ∨ r = into 3 ⟨1, 0⟩ ⟨2, 0⟩ ∨ r = into 4 ⟨2, 0⟩ ⟨1, 0⟩ := by simpa using (show r ∈ [typed, typed2, into 3 ⟨1, 0⟩ ⟨2, 0⟩, into 4 ⟨2, 0⟩ ⟨1, 0⟩] from (pl.there _).mp t)
      rcases this with rfl | rfl | rfl | rfl <;> (cases n with | zero => cases g; rfl | succ n => cases g)) u i)
    (fun m b' h bx => by
      obtain ⟨⟨r, n, e, _, _, _, _, ⟨k, l, d, _, did | ⟨t, g, _⟩⟩ | ⟨_, d, _, _, did⟩⟩, _⟩ := h
      · rcases eff did with ⟨_, _, _, q, z⟩ | ⟨_, _, q⟩
        · rw [q] at d; injection d with _ e2 _; rw [e2] at z; rw [z] at bx; cases bx
        · rw [q] at d; cases d
      · rcases eff (pl.did.mpr ⟨(pl.there _).mp t, g⟩) with ⟨_, _, _, q, z⟩ | ⟨_, _, q⟩
        · rw [q] at d; injection d with _ e2 _; rw [e2] at z; rw [z] at bx; cases bx
        · rw [q] at d; cases d
      · rcases eff did with ⟨_, _, _, q, _⟩ | ⟨_, _, q⟩ <;> rw [q] at d <;> cases d) _ m1
  refine lookUnless_off (K := K) (o := o) crossing_ (p := 1) (i := ⟨1, 0⟩) (w := 0) law ⟨⟨2, 0⟩, ⟨⟨3, 0⟩, ⟨1, 0⟩, { box := some ⟨2, 0⟩ }, 0, [], false⟩, ⟨⟨4, 0⟩, ⟨2, 0⟩, { box := some ⟨1, 0⟩ }, 0, [], false⟩, ?_, rfl, rfl, ?_, rfl, rfl⟩ pres
  · rw [← scene_is (K := K) (o := o) mine (got_calm _) 1]; exact p3
  · rw [← scene_is (K := K) (o := o) mine (got_calm _) 1]; exact p4
theorem bothGone_keeps (law : a.Lawful) (order : o.Lawful) : KeepsBut K a o (asksLook ++ notYet) (bothGone K a o) := lookUnless_keeps _ law order
end Ecrdt.One
