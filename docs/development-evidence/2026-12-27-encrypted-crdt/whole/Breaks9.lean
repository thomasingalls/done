import Breaks8
/-! Bad answers about marks, totals, moves and words, and about what one more act may change. -/
namespace Ecrdt.One
variable {K : Nat → Kind} {a : Deciding} {o : Placing} {L : Library}

/-! ## A mark covers whatever is on view

    Alice makes one word bold and leaves the next one out. **Both are bold**, because the library goes by the whole passage. -/
def paintsAll (L : Library) : Library := L.re { L.answers with marked := fun s w p _ x => decide (L.look s w p x = .present) }
def bold : Record := { name := 3, who := 0, line := 1, above := some 2, body := .does [{ does := .make 4 { slot := .over [⟨1, 0⟩] none none }, saw := [⟨1, 0⟩, ⟨2, 0⟩] }] }
def boldWorld : List Fact := [.record (line_ 1 none), .record (line_ 2 none), .record bold]
theorem paintsAll_breaks_MARK_2 (m14 : MERGE_14 a L) (t3 : TYPE_3 K a o L) (law : a.Lawful) (b : Begins a) : ¬ MARK_2 K a o (paintsAll L) := fun line => by
  have so : soloActs boldWorld 1 = true := by decide
  have cl : clean (actsOf boldWorld) = true := by decide
  have p2 : L.look (L.run mine (got boldWorld)) 0 1 ⟨2, 0⟩ = .present := on_view m14 law b t3 so cl (line_put (n := 2) (u := none) (by decide))
  have pm : Put (actsOf boldWorld) ⟨⟨3, 0⟩, ⟨3, 0⟩, { slot := .over [⟨1, 0⟩] none none }, 1, [⟨1, 0⟩, ⟨2, 0⟩], true⟩ := put_of (r := bold) (n := 0) (by decide) rfl rfl
  have := (line mine (got boldWorld) 0 1 ⟨3, 0⟩ ⟨2, 0⟩ (got_calm _) (so_reads b so)).2 _ _ _ _ (decide_eq_true p2) (((any_plain m14 law b so).lies (clean_still cl)).mpr ⟨pm, rfl⟩) rfl (.tail _ (.head _))
  cases List.mem_singleton.mp this
theorem paintsAll_keeps {but : List Line} (e : KeepsBut K a o but L) : KeepsBut K a o ([.mark_2, .merge_12, .secret_35, .sum_1] ++ but) (paintsAll L) :=
  keeps_re ⟨fun s t e => by alike_from e else (funext w p m x; show decide _ = decide _; rw [e.look]),
    fun g s t e => by but_from e else exact fun w p i n => ⟨(e.thing w p i n).1, (e.thing w p i n).2.1, (e.thing w p i n).2.2.1, (e.thing w p i n).2.2.2.1, (e.thing w p i n).2.2.2.2.1, (e.thing w p i n).2.2.2.2.2.1, (e.thing w p i n).2.2.2.2.2.2.1,
      (e.thing w p i n).2.2.2.2.2.2.2.1, fun j h => (by show decide _ = decide _; rw [(e.thing w p j h).1])⟩,
    fun s t e => by common_from e else (funext w p m x; show decide _ = decide _; rw [e.2.2.2.1]), rfl⟩ e _ (by the_rest_is_the_same)

/-! ## A total always says that it is whole

    One of the amounts has not come, or its reader may not see it. **"Forty dollars", it says, and nothing of the rest.** -/
def wholeOf : View → View | .thing b k s (.number n _) m => .thing b k s (.number n true) m | v => v
def alwaysWhole (L : Library) : Library := L.re { L.answers with view := fun s w p i => wholeOf (L.view s w p i) }
def amount : Record := { name := 2, who := 0, body := .does [{ does := .make 0 { box := some ⟨1, 0⟩ } [5] }] }
def account : List Fact := [.record typed, .record amount]
theorem alwaysWhole_breaks_SUM_1 (m14 : MERGE_14 a L) (t3 : TYPE_3 (fun _ => ledger) a o L) (c7 : CHEAT_7 (fun _ => ledger) a o L) (s1 : SUM_1 (fun _ => ledger) a o L) (law : a.Lawful) (b : Begins a) :
    ¬ SUM_1 (fun _ => ledger) a o (alwaysWhole L) := fun line => by
  have so : soloActs account 1 = true := by decide
  have cl : clean (actsOf account) = true := by decide
  have pl := any_plain m14 law b so
  have p1 : Put (actsOf account) ⟨⟨1, 0⟩, ⟨1, 0⟩, {}, 0, [], true⟩ := put_of (r := typed) (n := 0) (by decide) rfl rfl
  have p2 : Put (actsOf account) ⟨⟨2, 0⟩, ⟨2, 0⟩, { box := some ⟨1, 0⟩ }, 0, [], true⟩ := put_of (r := amount) (n := 0) (by decide) rfl rfl
  have pres := on_view m14 law b t3 so cl p1
  have kd : KindOf (scene a L (L.run mine (got account)) (held a mine (got account)) 1) ⟨1, 0⟩ 0 := ⟨0, typed, 0, _, (pl.there _).mpr (by decide), rfl, .inl ⟨_, _, rfl, rfl, rfl⟩⟩
  -- The amount lies there, and nobody has its words.
  have hid : ∀ x, L.shows (L.run mine (got account)) 0 1 ⟨2, 0⟩ 0 ≠ .says x := fun x e => by
    obtain ⟨m, _, _, _, _, _, _, i⟩ := ((c7 mine (got account) 0 1 ⟨2, 0⟩ 0 (got_calm _)).1 x e).2
    have := (got_same _ _).mp i; simp [account] at this
  have lacking : ∀ ts : List Shown, ts.map (·.id) = L.page (L.run mine (got account)) 0 1 (some ⟨1, 0⟩) → (∀ t ∈ ts, ∀ n, t.says n = L.shows (L.run mine (got account)) 0 1 t.id n) → (ts.all fun t => (t.says 0).known) = false := fun ts e all => by
    have m : (⟨2, 0⟩ : Id) ∈ ts.map (·.id) := e ▸ (on_page_ m14 law b t3 so cl (some ⟨1, 0⟩) ⟨2, 0⟩).mpr ⟨_, p2, rfl, rfl⟩
    obtain ⟨t, mt, it⟩ := List.mem_map.mp m
    refine List.all_eq_false.mpr ⟨t, mt, ?_⟩
    rw [all t mt 0, it]
    cases w : L.shows (L.run mine (got account)) 0 1 ⟨2, 0⟩ 0 with | says x => exact absurd w (hid x) | _ => decide
  have thing : OneThing (At (held a mine (got account)) 1) := one_thing (fun x y hx hy => so_one so x y hx.1 hy.1) fun r hr e m b s d => by
    have hr := (pl.there r).mp hr
    have : ∀ r ∈ actsOf account, ∀ e ∈ r.effects, (match e.does with | .bring .. => false | _ => true) = true := by decide
    have := this r hr e m; rw [d] at this; cases this
  obtain ⟨ts, e1, sh, _, all⟩ := s1 mine (got account) 0 1 ⟨1, 0⟩ 0 (got_calm _) (so_one so) thing (so_reads b so) pres kd
  obtain ⟨says, marks, v⟩ := all rfl
  obtain ⟨ts', e1', sh', _, all'⟩ := line mine (got account) 0 1 ⟨1, 0⟩ 0 (got_calm _) (so_one so) thing (so_reads b so) pres kd
  obtain ⟨says', marks', v'⟩ := all' rfl
  rw [lacking ts e1 fun t m => (sh t m).2.2.2.2.1] at v
  rw [lacking ts' e1' fun t m => (sh' t m).2.2.2.2.1] at v'
  exact nomatch (show true = false from congrArg (fun | .thing _ _ _ (.number _ w) _ => w | _ => false : View → Bool) ((congrArg wholeOf v).symm.trans v'))
theorem alwaysWhole_keeps {but : List Line} (e : KeepsBut K a o but L) : KeepsBut K a o ([.sum_1] ++ but) (alwaysWhole L) :=
  keeps_re ⟨fun s t e => by alike_from e else (funext w p i; exact congrArg wholeOf (congrFun (congrFun (congrFun e.view w) p) i)),
    fun g s t e => by but_from e else exact fun w p i n => ⟨(e.thing w p i n).1, (e.thing w p i n).2.1, (e.thing w p i n).2.2.1, congrArg wholeOf (e.thing w p i n).2.2.2.1, (e.thing w p i n).2.2.2.2⟩,
    fun s t e => by common_from e else (funext w p i; exact congrArg wholeOf (congrFun (congrFun (congrFun e.2.2.2.2.2.2.2.2.2.1 w) p) i)), rfl⟩ e _ (by the_rest_is_the_same)

/-! ## It says of everything that it lies at the top -/
def atTop (L : Library) : Library := L.re { L.answers with where_ := fun s w p i => (L.where_ s w p i).map fun _ => {} }
/-- Where nothing says that it had seen anything, no value took the place of another. -/
theorem no_pass {c : Scene} (real : c.Real) (sa : ∀ (r : Record) (n : Nat) (e : Effect), c.there r → r.effects[n]? = some e → e.saw = []) (u v : Id) : ¬ Passed K o c u v := by
  have one : ∀ c' : Scene, c'.there = c.there → ∀ seen, ¬ Replaces K o c' seen u v := fun c' t seen ⟨_, m, _, _, l, _, _, _, mv⟩ => by
    have real' : c'.Real := ⟨t ▸ real.few, fun a b x y => real.own a b (t ▸ x) (t ▸ y)⟩
    obtain ⟨ps, it⟩ := in_turn (K := K) real'
    obtain ⟨m0, pm, _, lv⟩ := tree_mem _ ((lies_iff it).mp l)
    obtain ⟨r, n, e, hr, g, _, p⟩ := puts_of ((it.2 m0).mp (List.mem_filter.mp pm).1)
    have s0 : m0.saw = e.saw := by cases d : e.does <;> simp only [puttingOf, d, Option.some.injEq, reduceCtorEq] at p <;> subst p <;> rfl
    have : m.saw = m0.saw := by rcases lv with rfl | rfl <;> rfl
    rw [this, s0, sa r n e (t ▸ hr) g] at mv; cases mv
  exact fun h => h.elim (one c rfl _) (one (c.readers u) rfl _)
def moved : List Fact := [.record typed, .record mover]
/-- After one move the thing is where that put it. -/
theorem moved_there (m14 : MERGE_14 a L) (e16 : EDIT_16 K a o L) (t3 : TYPE_3 K a o L) (law : a.Lawful) (b : Begins a) : let c := scene a L (L.run mine (got moved)) (held a mine (got moved)) 1
    L.where_ (L.run mine (got moved)) 0 1 ⟨1, 0⟩ = some { slot := .under 7 } ∧ L.look (L.run mine (got moved)) 0 1 ⟨1, 0⟩ = .present ∧ Puts K c ⟨⟨2, 0⟩, ⟨1, 0⟩, { slot := .under 7 }, 0, [], false⟩ ∧
    (∀ m, ¬ Undone c m) ∧ ∀ x, Puts K c x → x.item = ⟨1, 0⟩ → x = ⟨⟨2, 0⟩, ⟨1, 0⟩, { slot := .under 7 }, 0, [], false⟩ ∨ Earlier (x.line, x.at_) (0, ⟨2, 0⟩) := by
  have so : soloActs moved 1 = true := by decide
  have pl := any_plain m14 law b so
  intro c
  have here : ∀ {r}, c.there r → r = typed ∨ r = mover := fun t => by simpa using (show _ ∈ [typed, mover] from (pl.there _).mp t)
  have eff : ∀ {r : Record} {n : Nat} {e : Effect}, c.there r → r.effects[n]? = some e → r = typed ∧ n = 0 ∧ e = { does := .make 0 {} [5] } ∨ r = mover ∧ n = 0 ∧ e = { does := .put ⟨1, 0⟩ { slot := .under 7 } } := fun {r n e} t g => by
    rcases here t with rfl | rfl <;> (cases n with | zero => cases g; (first | exact .inl ⟨rfl, rfl, rfl⟩ | exact .inr ⟨rfl, rfl, rfl⟩) | succ n => cases g)
  have did1 : Did c typed 0 { does := .make 0 {} [5] } := pl.did.mpr ⟨by decide, rfl⟩
  have did2 : Did c mover 0 { does := .put ⟨1, 0⟩ { slot := .under 7 } } := pl.did.mpr ⟨by decide, rfl⟩
  have made1 : ∀ {m}, Made K c m → m = ⟨⟨1, 0⟩, ⟨1, 0⟩, {}, 0, [], true⟩ := fun {m} ⟨r, n, e, a1, l1, s1, f1, d⟩ => by
    obtain ⟨na, ni, ns, nl, nw, nf⟩ := m; dsimp only at a1 l1 s1 f1 d
    rcases d with ⟨_, _, d, it, h⟩ | ⟨b', d, _, _, h⟩
    · rcases eff (h.elim (·.1) (·.1)) (h.elim (·.2.2.1) (·.2.1)) with ⟨rfl, rfl, rfl⟩ | ⟨rfl, rfl, rfl⟩
      · cases d; rw [a1, l1, s1, f1, it]; rfl
      · cases d
    · rcases eff h.1 h.2.2.1 with ⟨rfl, rfl, rfl⟩ | ⟨rfl, rfl, rfl⟩ <;> cases d
  have mk : Makes K c ⟨⟨1, 0⟩, ⟨1, 0⟩, {}, 0, [], true⟩ := ⟨⟨typed, 0, _, rfl, rfl, rfl, rfl, .inl ⟨0, [5], rfl, rfl, .inl did1⟩⟩, fun n hn _ => .inl (made1 hn)⟩
  have none_ : ∀ m, ¬ Undone c m := fun m ⟨_, r, n, e, s, d, hd, _⟩ => by rcases eff d.1 d.2.2.1 with ⟨rfl, rfl, rfl⟩ | ⟨rfl, rfl, rfl⟩ <;> cases hd
  have last : ∀ x, Puts K c x → x.item = ⟨1, 0⟩ → x = ⟨⟨2, 0⟩, ⟨1, 0⟩, { slot := .under 7 }, 0, [], false⟩ ∨ Earlier (x.line, x.at_) (0, ⟨2, 0⟩) := fun x px _ => by
    rcases px with h | ⟨⟨r, n, e, a1, l1, s1, f1, d, did⟩, _⟩
    · rw [made1 h.1]; exact .inr (.inr ⟨rfl, .inl (Nat.lt_succ_self 1)⟩)
    · obtain ⟨na, ni, ns, nl, nw, nf⟩ := x; dsimp only at a1 l1 s1 f1 d
      rcases eff did.1 did.2.2.1 with ⟨rfl, rfl, rfl⟩ | ⟨rfl, rfl, rfl⟩ <;> cases d
      rw [a1, l1, s1, f1]; exact .inl rfl
  have hide : ∀ {how d i}, (∀ s, how s ≠ .make 0 {} [5] ∧ how s ≠ .put ⟨1, 0⟩ { slot := .under 7 }) → ¬ Covers K o c how d i := fun ne ⟨r, n, e, s, _, did, d, _⟩ => by
    rcases eff did.1 did.2.2.1 with ⟨rfl, rfl, rfl⟩ | ⟨rfl, rfl, rfl⟩
    · exact (ne s).1 d.symm
    · exact (ne s).2 d.symm
  have pm : Puts K c ⟨⟨2, 0⟩, ⟨1, 0⟩, { slot := .under 7 }, 0, [], false⟩ := .inr ⟨⟨mover, 0, _, rfl, rfl, rfl, rfl, rfl, did2⟩, _, mk, rfl⟩
  have w := (e16 mine (got moved) 0 1 mover 0 ⟨1, 0⟩ { slot := .under 7 } _ (got_calm _) (so_one so) (so_reads b so) did2 pl.open_ rfl rfl ⟨_, mk, rfl⟩ (none_ _)
    (fun u => no_pass pl.real (fun r n e t g => by rcases eff t g with ⟨rfl, rfl, rfl⟩ | ⟨rfl, rfl, rfl⟩ <;> rfl) u _) (fun x px it => (last x px it).imp (fun e => congrArg Putting.at_ e) id)
    (fun d h => hide (how := .hide) (fun s => ⟨nofun, nofun⟩) h.1) fun d h => hide (how := .erase) (fun s => ⟨nofun, nofun⟩) h.1).1
  have shows := t3 mine (got moved) 0 1 (got_calm _) (so_one so) (so_reads b so)
  exact ⟨w, (shows.1 _).mpr ((shows.2.1 _ _).mp w).1, pm, none_, last⟩
theorem atTop_breaks_MOVE_1 (m14 : MERGE_14 a L) (e16 : EDIT_16 K a o L) (t3 : TYPE_3 K a o L) (law : a.Lawful) (b : Begins a) : ¬ MOVE_1 K a o (atTop L) := fun line => by
  have so : soloActs moved 1 = true := by decide
  obtain ⟨w, pres, pm, un, last⟩ := moved_there m14 e16 t3 law b
  rcases line mine (got moved) 0 1 ⟨1, 0⟩ _ (got_calm _) (so_one so) (so_reads b so) pres pm (un _) rfl (fun n pn _ it => last n pn it) with e | ⟨_, h | ⟨_, _, _, bx, _⟩⟩
  · exact absurd ((congrArg (Option.map fun _ => ({} : Spot)) w).symm.trans e) (by decide)
  · obtain ⟨_, _, e⟩ := h.moved; cases e
  · cases bx
theorem atTop_keeps {but : List Line} (e : KeepsBut K a o but L) : KeepsBut K a o (asksWhere ++ but) (atTop L) :=
  let F : Option Spot → Option Spot := Option.map fun _ => {}
  keeps_re ⟨fun s t e => by alike_from e else (funext w p i; exact congrArg F (congrFun (congrFun (congrFun e.where_ w) p) i)),
    fun g s t e => by but_from e else exact fun w p i n => ⟨(e.thing w p i n).1, congrArg F (e.thing w p i n).2.1, (e.thing w p i n).2.2⟩,
    fun s t e => by common_from e else (funext w p i; exact congrArg F (congrFun (congrFun (congrFun e.2.2.2.2.2.2.1 w) p) i)), rfl⟩ e _ (by the_rest_is_the_same)

/-! ## It shows the words as whoever began the document would see them

    Whoever asks. **So somebody who may not read there reads it all.** -/
def othersEyes (L : Library) : Library := L.re { L.answers with shows := fun s _ p i n => L.shows s 0 p i n }
def written : List Fact := [.record typed, .content ⟨1, 0⟩ 0 3 2]
/-- Whoever began the document reads what is written there. -/
theorem written_shows (m14 : MERGE_14 a L) (c7 : CHEAT_7 K a o L) (law : a.Lawful) (b : Begins a) : L.shows (L.run mine (got written)) 0 1 ⟨1, 0⟩ 0 = .says 3 := by
  have so : soloActs written 1 = true := by decide
  have cl : clean (actsOf written) = true := by decide
  have pl := any_plain m14 law b so
  have p1 : Put (actsOf written) ⟨⟨1, 0⟩, ⟨1, 0⟩, {}, 0, [], true⟩ := put_of (r := typed) (n := 0) (by decide) rfl rfl
  have eff : ∀ {r : Record} {n : Nat} {e : Effect}, Did (scene a L (L.run mine (got written)) (held a mine (got written)) 1) r n e → r = typed ∧ e = { does := .make 0 {} [5] } := fun {r n e} d => by
    have ⟨mr, g⟩ := pl.did.mp d; cases List.mem_singleton.mp (show r ∈ [typed] from mr)
    cases n with | zero => cases g; exact ⟨rfl, rfl⟩ | succ n => cases g
  have one : ∀ x, ContentOf K (scene a L (L.run mine (got written)) (held a mine (got written)) 1) (held a mine (got written)) ⟨1, 0⟩ 0 x → x = 3 := fun x ⟨m, mk, it, _, _, _, _, i⟩ => by
    have := (got_same _ _).mp i; simp [written] at this; exact this.2.1
  obtain ⟨x, e⟩ := (c7 mine (got written) 0 1 ⟨1, 0⟩ 0 (got_calm _)).2 ⟨so_reads b so, .inl ⟨pl.shown cl p1, fun ⟨_, ⟨_, _, _, _, _, d, h, _⟩, _⟩ => (by rw [(eff d).2] at h; cases h)⟩,
    fun h => h.elim (fun ⟨_, _, _, d, h⟩ => (by rw [(eff d).2] at h; cases h)) fun ⟨_, _, _, _, _, _, d, h, _⟩ => (by rw [(eff d).2] at h; cases h)⟩
    ⟨3, _, (pl.makes (clean_still cl)).mpr p1, rfl, 5, 2, ⟨typed, _, (pl.there _).mpr (by decide), rfl, rfl, .inl ⟨_, _, _, rfl, rfl⟩⟩, by decide, (got_same _ _).mpr (.tail _ (.head _))⟩
  rw [e, one x ((c7 mine (got written) 0 1 ⟨1, 0⟩ 0 (got_calm _)).1 x e).2]
theorem othersEyes_breaks_CHEAT_7 (m14 : MERGE_14 a L) (c7 : CHEAT_7 K a o L) (law : a.Lawful) (b : Begins a) : ¬ CHEAT_7 K a o (othersEyes L) := fun line => by
  have so : soloActs written 1 = true := by decide
  exact b.reads (got_still (am_still (al_ so).1)) 5 1 .read (by decide) ((line mine (got written) 5 1 ⟨1, 0⟩ 0 (got_calm _)).1 3 (written_shows m14 c7 law b)).1.1
theorem othersEyes_keeps {but : List Line} (e : KeepsBut K a o but L) : KeepsBut K a o (asksShows ++ but) (othersEyes L) :=
  keeps_re ⟨fun s t e => by alike_from e else (funext w p i n; exact congrFun (congrFun (congrFun (congrFun e.shows 0) p) i) n),
    fun g s t e => by but_from e else exact fun w p i n => ⟨(e.thing w p i n).1, (e.thing w p i n).2.1, funext fun m => congrFun (e.thing 0 p i n).2.2.1 m, (e.thing w p i n).2.2.2⟩,
    fun s t e => by common_from e else (funext w p i n; exact congrFun (congrFun (congrFun (congrFun e.2.2.2.2.1 0) p) i) n), rfl⟩ e _ (by the_rest_is_the_same)
end Ecrdt.One
