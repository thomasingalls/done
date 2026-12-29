import Breaks24
/-! **What was missing.** Each of these bad libraries kept every line, until one was put in or made stronger because of it. Here is that this line notices. -/
namespace Ecrdt.One
variable {K : Nat → Kind} {a : Deciding} {o : Placing} {L : Library}

/-! ## It does what was asked, and nothing else (EDIT-15)

    The line said that something goes out, and its text that `EDIT_14`, `TYPE_2`, `TYPE_14` and `UNDO_2` say the rest. They do not. -/

/-- Alice deletes one of two letters, and both go. -/
theorem mischief_breaks_EDIT_15 (e15 : EDIT_15 K a o L) (m14 : MERGE_14 a L) (t3 : TYPE_3 K a o L) (r5 : RIGHTS_5 a L) (law : a.Lawful) (b : Begins a) : ¬ EDIT_15 K a o (L.twisted L.mischief) := fun line => by
  have so : soloActs pair 1 = true := by decide
  have cl : clean (actsOf pair) = true := by decide
  have ⟨mm, ma, _⟩ := may_all pair_still b 1
  have p1 : Put (actsOf pair) ⟨⟨1, 0⟩, ⟨1, 0⟩, {}, 0, [], true⟩ := put_of (r := typed) (n := 0) (by decide) rfl rfl
  have p2 : Put (actsOf pair) ⟨⟨2, 0⟩, ⟨2, 0⟩, {}, 0, [], true⟩ := put_of (r := typed2) (n := 0) (by decide) rfl rfl
  have run : (L.twisted L.mischief).run mine (got pair) = L.run mine (got pair) := run_calm mine (got_calm _)
  obtain ⟨f, as_, ⟨r, hr⟩, _⟩ := line.2 mine (got pair) 0 (.delete 1 { these := [⟨1, 0⟩] }) 1 9 (got_calm _) (so_one so) mm ma
    (unused (fun r x => by rcases pair_here x with rfl | rfl <;> decide) (al_ so).2.2) (has_room pair_still b (by decide) 0 1) (fun y c => (none_said law (fun s x => ((al_ so).2.1 s x).1) c).elim)
    ⟨rfl, by decide, fun i m => by
      cases List.mem_singleton.mp (show i ∈ [⟨1, 0⟩] from m); have := (any_plain m14 law b so).shown (K := K) (o := o) cl p1
      rw [show scene a (L.twisted L.mischief) ((L.twisted L.mischief).run mine (got pair)) (held a mine (got pair)) 1 = scene a L (L.run mine (got pair)) (held a mine (got pair)) 1 from by rw [run]; rfl]; exact this⟩
  rw [run] at as_
  -- What was asked, and what the library inside was asked.
  have both : ∃ q q', (q = .delete 1 { these := [⟨1, 0⟩] } ∨ ∃ bs, q = .knowing bs (.delete 1 { these := [⟨1, 0⟩] })) ∧ q' = L.mischief (L.run mine (got pair)) q ∧ L.ask (L.run mine (got pair)) 0 q' 9 = .done f :=
    as_.elim (fun h => ⟨_, _, .inl rfl, rfl, h⟩) fun ⟨bs, _, h⟩ => ⟨_, _, .inr ⟨bs, rfl⟩, rfl, h⟩
  obtain ⟨q, q', hq, rfl, h⟩ := both
  have x := line.1 mine (got pair) 0 q 9 f (got_calm _) (by rw [run]; exact h) r hr
  have y := e15.1 mine (got pair) 0 _ 9 f (got_calm _) h r hr
  let top := topOf (L.may (L.run mine (got pair))) (L.page (L.run mine (got pair))) 1
  have x : ∃ e, r.effects = [e] ∧ e.does = .hide { these := [⟨1, 0⟩] } := by rcases hq with rfl | ⟨_, rfl⟩ <;> exact x.2.2.2
  have y : ∃ e, r.effects = [e] ∧ e.does = .hide { these := [⟨1, 0⟩] ++ top } := by rcases hq with rfl | ⟨_, rfl⟩ <;> exact y.2.2.2
  obtain ⟨e, e1, d1⟩ := x; obtain ⟨e', e2, d2⟩ := y
  rw [e1] at e2; cases e2; rw [d1] at d2
  have none_ : top = [] := by injection d2 with d2; injection d2 with d2; simpa using d2
  -- The page has two letters on it.
  have ex : ∃ w, L.may (L.run mine (got pair)) w 1 .read = true := ⟨0, ((r5 mine (got pair) (got_calm _)).1 0 1 .read).1.mpr (so_reads b so)⟩
  have rd := ((r5 mine (got pair) (got_calm _)).1 _ 1 .read).1.mp ex.choose_spec
  have on_ : (⟨2, 0⟩ : Id) ∈ L.page (L.run mine (got pair)) ex.choose 1 none :=
    (((t3 mine (got pair) ex.choose 1 (got_calm _) (so_one so) rd).2.2 none).2.2 _).mpr ⟨(any_plain m14 law b so).shown cl p2, _, ((any_plain m14 law b so).lies (clean_still cl)).mpr ⟨p2, rfl⟩, rfl⟩
  have : (⟨2, 0⟩ : Id) ∈ top := by show _ ∈ topOf _ _ _; unfold topOf; rw [dite_eq_left ex]; exact on_
  rw [none_] at this; cases this

/-! ## A look at the clock decides nothing (COST-18) -/

theorem midnight_breaks_COST_18 {tw : L.State → Request → Request} (m14 : MERGE_14 a L) (l3 : LOCAL_3 a L) (k5 : KNOW_5 a L) (law : a.Lawful) (b : Begins a) : ¬ COST_18 (L.twisted tw) := fun line => by
  have so : soloActs [.record typed] 1 = true := by decide
  have e := congrFun (line mine (got [.record typed] ++ [.clock 5]) (fun x m => by rcases List.mem_append.mp m with m | m <;> cases List.mem_singleton.mp m <;> trivial)).1 typed
  have e : L.verdict (L.run mine (got [.record typed] ++ [.crash])) typed = L.verdict (L.run mine (got [.record typed])) typed := e
  have x : Alike L (L.run mine (got [.record typed] ++ [.crash])) (L.run mine (remembers (got [.record typed] ++ [.crash]))) :=
    (l3.1 mine (got [.record typed] ++ [.crash]) (fun x m => by rcases List.mem_append.mp m with m | m <;> cases List.mem_singleton.mp m <;> trivial)).2
  rw [x.verdict, show remembers (got [.record typed] ++ [.crash]) = [] from rfl] at e
  have acc : L.verdict (L.run mine (got [.record typed])) typed = .accepted := must_count m14 law (am_ground (al_ so).1) (fun s x => ((al_ so).2.1 s x).2) (r := typed) ⟨.head _, rfl⟩ (al_good so law b (by decide))
  exact (k5 mine [] typed (fun _ m => (List.not_mem_nil m).elim)).2 (fun x => List.not_mem_nil (a := Fact.record typed) x.1) (e.trans acc)

/-! ## Whoever may not read is told just that (SECRET-35) -/

theorem toStrangers_breaks_SECRET_35 (law : a.Lawful) (order : o.Lawful) (b : Begins a) : ¬ SECRET_35 a (toStrangers K a o) := fun line => by
  have so : soloActs [.record typed] 1 = true := by decide
  have p1 : Put (actsOf [.record typed]) ⟨⟨1, 0⟩, ⟨1, 0⟩, {}, 0, [], true⟩ := put_of (r := typed) (n := 0) (by decide) rfl rfl
  have x := ((line mine (got [.record typed]) 5 1 (got_calm _)).1 (b.reads (got_still (am_still (al_ so).1)) 5 1 .read (by decide)) ⟨1, 0⟩).1
  -- It says to a stranger what it says to Alice.
  have y : (toStrangers K a o).look ((toStrangers K a o).run mine (got [.record typed])) 0 1 ⟨1, 0⟩ = .present :=
    (congrFun (stranger_reads (K := K) (o := o) (got_calm _) (so_reads b so)).1 ⟨1, 0⟩).trans (on_view lines_MERGE_14 law b (lines_TYPE_3 order) so (by decide) p1)
  have z : (toStrangers K a o).look ((toStrangers K a o).run mine (got [.record typed])) 5 1 ⟨1, 0⟩ = (toStrangers K a o).look ((toStrangers K a o).run mine (got [.record typed])) 0 1 ⟨1, 0⟩ := rfl
  rw [z, y] at x; cases x

/-! ## Whoever may read gets the words (JOIN-12) -/

theorem noWords_breaks_JOIN_12 (law : a.Lawful) (b : Begins a) : ¬ JOIN_12 a (noWords K a o) := fun line => by
  have so : soloActs written 1 = true := by decide
  have s3 : (asMeant K a o).shows ((asMeant K a o).run mine (got written)) 0 1 ⟨1, 0⟩ 0 = .says 3 := written_shows lines_MERGE_14 lines_CHEAT_7 law b
  have x := (line mine mine (got written) 0 1 ⟨1, 0⟩ 0 (got_calm _) (so_one so) (so_reads b so) 3).mpr s3
  obtain ⟨_, m, _, _, _, salt, _, _, i⟩ := (lines_CHEAT_7 (K := K) (a := a) (o := o) mine _ 0 1 ⟨1, 0⟩ 0 (calm_bundle _ _)).1 3 x
  exact absurd (noWords_mem.mp ((evidence_bundle mine _ _).mp i)).2 nofun

/-! ## Everything that goes out is sealed, and not only the words (SECRET-17, SECRET-1, SECRET-3) -/

/-- It notices wherever anything about some part is ever sent, as long as nobody has a device with Mallory's key. -/
theorem chatty_breaks_SECRET_17 {me : Owner} {l : List Event} {m : Message} {r : Record} (i : m ∈ L.sent (L.run me l)) (hr : .record r ∈ m.facts) (no : ∀ i c y, r.body ≠ .says (.useOf i c y)) (none_ : ∀ w d, ¬ OpensWith a (held a me l) w d mallory) : ¬ SECRET_17 a (chatty L) := fun line => by
  rcases (line me l m.bare (List.mem_append_right _ (List.mem_map.mpr ⟨m, i, rfl⟩))).1 (.record r) (List.mem_filter.mpr ⟨hr, rfl⟩) r.part rfl mallory (.head _) with ⟨d, w, x, _⟩ | ⟨_, i, c, y, e, b⟩
  · exact none_ w d x
  · cases e; exact no i c y b

/-! ## There is a copy, and it is one's own (JOIN-13) -/

theorem chatty_breaks_JOIN_13 : ¬ JOIN_13 a (chatty L) := fun line => nomatch (line.1 mine [] fun _ m => (List.not_mem_nil m).elim).1

/-! ## Two lines that could not both be meant

    `LOCAL_22` says that something that its owner does not want there is gone from their device for good. `LOCAL_2` said of every request that whatever was done for it is as good as a message that came with just that in it. A wish is
    no evidence, so there is nothing to put into such a message. **Then the device goes on showing the words that it no longer has.** Now `LOCAL_2` leaves out wishes (`Request.wish`). -/
theorem still_shown (l22 : LOCAL_22 a L) (m2 : MERGE_2 a L) (m14 : MERGE_14 a L) (c7 : CHEAT_7 K a o L) (law : a.Lawful) (b : Begins a) : let s := L.run mine (got written); let t := L.step s (.asks 0 0 (.forbid ⟨1, 0⟩) 7)
    L.answered s 0 = none → Alike L t (L.step s (Library.bundle mine [])) → L.shows t 0 1 ⟨1, 0⟩ 0 = .says 3 ∧ L.holds t (.content ⟨1, 0⟩ 0 3 2) = false := by
  intro s t an x
  refine ⟨?_, (l22 mine (got written) 0 0 ⟨1, 0⟩ 7 [] (got_calm _) (fun _ m => (List.not_mem_nil m).elim) (by rw [List.append_nil]; exact got_one _ (am_one (by decide : solo written 1 = true))) an).1 0 3 2⟩
  have c : Calm (got written ++ [Library.bundle mine []]) := calm_app.mpr ⟨got_calm _, calm_bundle _ _⟩
  have y : Alike L (L.run mine (got written ++ [Library.bundle mine []])) (L.run mine (got written)) := m2.1 mine mine _ _ c (got_calm _) rfl fun f => by
    refine (held_open (a := a) (fun m i => ?_) f).trans ((show f ∈ written ++ [] ++ [] ↔ f ∈ written by simp).trans (got_same written f).symm)
    have : m = { to := [0], facts := written } ∨ m = { to := [0], facts := [] } := by simpa using (show m ∈ [({ to := [0], facts := written } : Message), { to := [0], facts := [] }] from i)
    rcases this with rfl | rfl <;> exact ⟨.head _, rfl⟩
  have z : L.step s (Library.bundle mine []) = L.run mine (got written ++ [Library.bundle mine []]) := by unfold Library.run; rw [List.foldl_append]; rfl
  rw [x.shows, z, y.shows]; exact written_shows m14 c7 law b
end Ecrdt.One
