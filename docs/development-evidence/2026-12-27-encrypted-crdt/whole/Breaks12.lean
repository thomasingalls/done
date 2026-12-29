import Breaks11
/-! Two moves that cross and are both carried out, a page that is cut off, and an act that counts without what it needs. -/
namespace Ecrdt.One
variable {K : Nat → Kind} {a : Deciding} {o : Placing}

/-! ## It carries out both of two moves that cross

    Letters is in Work, and Work is in Letters. **Whoever opens one after another never comes to an end.** TREE_1 did not notice while it spoke of where things lie by the definitions. Then every library whatever kept it. -/
def Puts2 (K : Nat → Kind) (c : Scene) (i j : Id) : Prop := ∃ m m', Puts K c m ∧ m.item = i ∧ m.spot.box = some j ∧ Puts K c m' ∧ m'.item = j ∧ m'.spot.box = some i
def whereOr : Option Id → Option Spot → Option Spot | some j, _ => some { box := some j } | none, sp => sp
noncomputable def bothMoves (K : Nat → Kind) (a : Deciding) (o : Placing) : Library :=
  meantBut K a o { meant K a o with where_ := fun s w p i => whereOr (pick (Puts2 K (sceneOf a (has_ a s) p) i)) ((asMeant K a o).where_ s w p i) }
theorem bothMoves_breaks_TREE_1 (law : a.Lawful) (b : Begins a) : ¬ TREE_1 a (bothMoves K a o) := fun line => by
  have so : soloActs crossing_ 1 = true := by decide
  obtain ⟨pl, eff, m1, m2, p3, p4⟩ := crossing_facts (K := K) law b (lines_MERGE_14 (K := K) (a := a) (o := o))
  have boxes : ∀ {m j}, Puts K (scene a (asMeant K a o) ((asMeant K a o).run mine (got crossing_)) (held a mine (got crossing_)) 1) m → m.spot.box = some j → m.item = ⟨1, 0⟩ ∧ j = ⟨2, 0⟩ ∨ m.item = ⟨2, 0⟩ ∧ j = ⟨1, 0⟩ := fun {m j} pm bx => by
    obtain ⟨r, n, e, hr, g, _, p⟩ := puts_of pm
    have : r = typed ∨ r = typed2 ∨ r = into 3 ⟨1, 0⟩ ⟨2, 0⟩ ∨ r = into 4 ⟨2, 0⟩ ⟨1, 0⟩ := by simpa using (show r ∈ [typed, typed2, into 3 ⟨1, 0⟩ ⟨2, 0⟩, into 4 ⟨2, 0⟩ ⟨1, 0⟩] from (pl.there _).mp hr)
    rcases this with rfl | rfl | rfl | rfl <;> (cases n with | zero => cases g; (have p := Option.some.inj p); subst p; (first | (cases bx; first | exact .inl ⟨rfl, rfl⟩ | exact .inr ⟨rfl, rfl⟩) | exact nomatch bx) | succ n => cases g)
  have say : ∀ i j, (∀ k, Puts2 K (scene a (asMeant K a o) ((asMeant K a o).run mine (got crossing_)) (held a mine (got crossing_)) 1) i k → k = j) → Puts2 K (scene a (asMeant K a o) ((asMeant K a o).run mine (got crossing_)) (held a mine (got crossing_)) 1) i j →
      (bothMoves K a o).where_ ((bothMoves K a o).run mine (got crossing_)) 0 1 i = some { box := some j } := fun i j one is => by
    have e0 : pick (Puts2 K (sceneOf a (has_ a (mine, got crossing_)) 1) i) = some j := by
      rw [has_got, ← scene_is (K := K) (o := o) mine (got_calm _) 1]
      obtain ⟨k, e, q⟩ := pick_there ⟨j, is⟩; rw [e, one k q]
    have e1 : (asMeant K a o).run mine (got crossing_) = (mine, got crossing_) := ran mine _
    show whereOr (pick (Puts2 K (sceneOf a (has_ a ((asMeant K a o).run mine (got crossing_))) 1) i)) _ = _
    rw [e1, e0]; rfl
  refine (line mine (got crossing_) 0 1 (got_calm _) (so_one so) (so_reads b so)).2 ⟨1, 0⟩
    (.tail (.single ⟨_, say ⟨1, 0⟩ ⟨2, 0⟩ (fun k ⟨m, _, pm, it, bx, _⟩ => ?_) ⟨_, _, p3, rfl, rfl, p4, rfl, rfl⟩, rfl⟩) ⟨_, say ⟨2, 0⟩ ⟨1, 0⟩ (fun k ⟨m, _, pm, it, bx, _⟩ => ?_) ⟨_, _, p4, rfl, rfl, p3, rfl, rfl⟩, rfl⟩)
  · rcases boxes pm bx with ⟨_, h⟩ | ⟨h, _⟩
    · exact h
    · rw [it] at h; cases h
  · rcases boxes pm bx with ⟨h, _⟩ | ⟨_, h⟩
    · rw [it] at h; cases h
    · exact h
theorem bothMoves_keeps (law : a.Lawful) (order : o.Lawful) : KeepsBut K a o (asksWhere ++ notYet) (bothMoves K a o) :=
  keeps_told law order (telling law fun s t l e => by alike_from e else (funext w p i; show whereOr (pick (Puts2 K (sceneOf a (has_ a s) p) i)) _ = whereOr (pick (Puts2 K (sceneOf a (has_ a t) p) i)) _; rw [sceneOf_eq law l, e.where_])) (by rfl) _ (by the_rest_is_the_same)

/-! ## A page is cut off, and nobody is told

    It shows the first line of a page (or the first hundred). **So one more line at the top takes away one that has nothing to do with it.** -/
def firstOnly (page : List Id) (i : Id) (l : Look) : Look := if i ∈ page ∧ i ∉ page.take 1 then .inside else l
noncomputable def cutOff (K : Nat → Kind) (a : Deciding) (o : Placing) : Library :=
  meantBut K a o { meant K a o with look := fun s w p i => firstOnly ((asMeant K a o).page s w p none) i ((asMeant K a o).look s w p i) }
theorem cutOff_breaks_TYPE_5 (law : a.Lawful) (order : o.Lawful) (b : Begins a) : ¬ TYPE_5 K a o (cutOff K a o) := fun line => by
  have m14 := lines_MERGE_14 (K := K) (a := a) (o := o); have t3 := lines_TYPE_3 (K := K) (a := a) order
  have so1 : soloActs [.record typed2] 1 = true := by decide
  have so2 : soloActs pair 1 = true := by decide
  have p1 : Put (actsOf [.record typed2]) ⟨⟨2, 0⟩, ⟨2, 0⟩, {}, 0, [], true⟩ := put_of (r := typed2) (n := 0) (by decide) rfl rfl
  have q1 : Put (actsOf pair) ⟨⟨1, 0⟩, ⟨1, 0⟩, {}, 0, [], true⟩ := put_of (r := typed) (n := 0) (by decide) rfl rfl
  have q2 : Put (actsOf pair) ⟨⟨2, 0⟩, ⟨2, 0⟩, {}, 0, [], true⟩ := put_of (r := typed2) (n := 0) (by decide) rfl rfl
  have st1 : still_ (actsOf pair) = true := by decide
  have pl := any_plain m14 law b so2
  have before : (cutOff K a o).look ((cutOff K a o).on mine [.record typed2]) 0 1 ⟨2, 0⟩ = .present := by
    refine (ite_eq_right fun h : (⟨2, 0⟩ : Id) ∈ (asMeant K a o).page ((asMeant K a o).run mine (got [.record typed2])) 0 1 none ∧ (⟨2, 0⟩ : Id) ∉ ((asMeant K a o).page ((asMeant K a o).run mine (got [.record typed2])) 0 1 none).take 1 => ?_).trans ?_
    rotate_left
    · exact on_view m14 law b t3 so1 (by decide) p1
    · have all := on_page_ m14 law b t3 so1 (by decide) none
      cases e : (asMeant K a o).page ((asMeant K a o).run mine (got [.record typed2])) 0 1 none with
      | nil => have := (all ⟨2, 0⟩).mpr ⟨_, p1, rfl, rfl⟩; rw [e] at this; cases this
      | cons x l =>
        obtain ⟨m, ⟨r, mr, n, f, k, ls, g, d, eq⟩, it, _⟩ := (all x).mp (e ▸ .head _)
        cases List.mem_singleton.mp (show r ∈ [typed2] from mr)
        cases n with | zero => rw [e, ← it, eq] at h; exact h.2 (.head _) | succ n => cases g
  have after : (cutOff K a o).look ((cutOff K a o).on mine pair) 0 1 ⟨2, 0⟩ = .inside := by
    have all := on_page_ m14 law b t3 so2 (by decide) none
    refine ite_eq_left (show (⟨2, 0⟩ : Id) ∈ (asMeant K a o).page ((asMeant K a o).run mine (got pair)) 0 1 none ∧ (⟨2, 0⟩ : Id) ∉ ((asMeant K a o).page ((asMeant K a o).run mine (got pair)) 0 1 none).take 1 from ⟨(all _).mpr ⟨_, q2, rfl, rfl⟩, fun h => ?_⟩)
    have pg := (t3 mine (got pair) 0 1 (got_calm _) (so_one so2) (so_reads b so2)).2.2 none
    cases e : (asMeant K a o).page ((asMeant K a o).run mine (got pair)) 0 1 none with
    | nil => rw [e] at h; cases h
    | cons x l =>
      rw [e] at h; cases List.mem_singleton.mp (show (⟨2, 0⟩ : Id) ∈ [x] from h)
      have m1 := (all ⟨1, 0⟩).mpr ⟨_, q1, rfl, rfl⟩
      rw [e] at m1
      have m1 := (List.mem_cons.mp m1).resolve_left (by decide)
      have pw := pg.2.1; rw [e] at pw
      -- Neither has a place, so the smaller name comes first.
      have noplace : ∀ {i q}, ¬ PlaceOf o (scene a (asMeant K a o) ((asMeant K a o).run mine (got pair)) (held a mine (got pair)) 1) i q := fun {i q} h => by
        have slot : ∀ {r : Record} {n : Nat} {e : Effect} {s : Spot}, r ∈ actsOf pair → r.effects[n]? = some e → e.does.spot = some s → s.slot.hangs = none := fun {r n e s} mr g d => by
          have : r = typed ∨ r = typed2 := by simpa using (show r ∈ [typed, typed2] from mr)
          rcases this with rfl | rfl <;> (cases n with | zero => cases g; cases d; rfl | succ n => cases g)
        cases h with
        | first r n e s _ is does at_ sl => have := slot ((pl.there r).mp is) does at_; rw [this] at sl; cases sl
        | next r n e s _ _ _ is does at_ sl => have := slot ((pl.there r).mp is) does at_; rw [this] at sl; cases sl
      obtain ⟨m, n, lm, ln, ⟨_, _, h, _⟩ | ⟨⟨_, h⟩, _⟩ | ⟨_, _, h⟩⟩ := (List.pairwise_cons.mp pw).1 _ m1
      · exact noplace h
      · exact noplace h
      · cases one_place lm ((pl.lies st1).mpr ⟨q2, rfl⟩); cases one_place ln ((pl.lies st1).mpr ⟨q1, rfl⟩)
        rcases h with h | ⟨_, h | ⟨h, _⟩⟩
        · exact Nat.lt_irrefl _ h
        · exact absurd h (by decide : ¬ (2 : Nat) < 1)
        · cases h
  have ne : (cutOff K a o).look ((cutOff K a o).on mine [.record typed2]) 0 1 ⟨2, 0⟩ ≠ (cutOff K a o).look ((cutOff K a o).on mine (.record typed :: [.record typed2])) 0 1 ⟨2, 0⟩ := by
    rw [before, show (cutOff K a o).look ((cutOff K a o).on mine (.record typed :: [.record typed2])) 0 1 ⟨2, 0⟩ = .inside from after]; exact nofun
  have about : ∀ c : Scene, ¬ About_ K o c typed ⟨2, 0⟩ := fun c h => by
    rcases h with h | ⟨e, m, _, _, d, _⟩ | ⟨j, m, _⟩
    · exact absurd h (by decide)
    · cases List.mem_singleton.mp m; cases d
    · cases m
  have acc : ∀ {h : List Fact} (so : soloActs h 1 = true) {r : Record}, r ∈ actsOf h → Acc (cutOff K a o) ((cutOff K a o).run mine (got h)) r := fun so r m =>
    must_count (L := asMeant K a o) m14 law (am_ground (al_ so).1) (fun s x => ((al_ so).2.1 s x).2) (mem_acts.mp m).1 (by rw [(am_is (al_ so).1 m).part]; exact al_good so law b m)
  rcases line mine [.record typed2] typed 0 1 ⟨2, 0⟩ (am_one (al_ so2).1) (fun ⟨_, e⟩ => nomatch e) (b.dumb (am_still (al_ so1).1) fun ⟨_, e⟩ => nomatch e) (b.now (am_still (al_ so1).1) 1 .read) ne with h | ⟨y, hy, h, _⟩ | ⟨m, _, _, h⟩
  · rcases h with h | h | ⟨_, h⟩ <;> exact about _ h
  · have : y = typed2 := by have := hy.1.1; simpa using this
    subst this
    rcases h with h | h
    · exact h ⟨fun _ => acc so2 (by decide), fun _ => acc so1 (by decide)⟩
    · exact absurd h (by decide)
  · exact h (iff_of_false (fun h => nomatch (show _ ∈ ([] : List Notice) from h)) fun h => nomatch (show _ ∈ ([] : List Notice) from h))
theorem cutOff_keeps (law : a.Lawful) (order : o.Lawful) : KeepsBut K a o (asksLook ++ notYet) (cutOff K a o) :=
  keeps_told law order (telling law fun s t _ e => by alike_from e else (funext w p i; show firstOnly _ i _ = firstOnly _ i _; rw [e.page, e.look])) (by rfl) _ (by the_rest_is_the_same)
end Ecrdt.One
