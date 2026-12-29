import Breaks12
/-! **Mistakes over time**: what is remembered, what is sent, what is copied, and what a message says on the outside. Most of them can be made by any library. -/
namespace Ecrdt.One
variable {K : Nat → Kind} {a : Deciding} {o : Placing} {L : Library}

/-- Whatever comes in open messages that name nothing is here. -/
theorem held_open {l : List Event} (all : ∀ m ∈ mail l, (0 : Key) ∈ m.to ∧ m.names = []) : Same (held a mine l) ((mail l).flatMap (·.facts)) := fun f => by
  unfold held; rw [mem_evidence, List.mem_flatMap]
  exact ⟨fun ⟨m, i, _, x⟩ => ⟨m, i, x⟩, fun ⟨m, i, x⟩ => ⟨m, i, ⟨0, ⟨0, (all m i).1, .inl (.head _)⟩, fun n mn => by rw [(all m i).2] at mn; cases mn⟩, x⟩⟩
/-- A library that keeps KNOW_8 never says that it has not heard of something that is here. And of what nothing names it says just that. -/
theorem look_known (k8 : KNOW_8 K a o L) (b : Begins a) {l : List Event} (c : Calm l) (st : Still (held a mine l)) {r : Record} (hr : At (held a mine l) 1 r) {e : Effect} (g : r.effects[0]? = some e) : L.look (L.run mine l) 0 1 ⟨r.name, 0⟩ ≠ .unknown :=
  fun u => ((k8 mine l 0 1 ⟨r.name, 0⟩ c (b.now st 1 .read)).1.mp u).1 ⟨r, hr, 0, e, g, .inl rfl⟩
theorem look_none (k8 : KNOW_8 K a o L) (b : Begins a) {l : List Event} (c : Calm l) (st : Still (held a mine l)) (i : Id) (none_ : ∀ r, At (held a mine l) 1 r → r.name ≠ i.act ∧ i.act ∉ r.names ∧ ∀ e ∈ r.effects, ∀ b s, e.does ≠ .bring b s) :
    L.look (L.run mine l) 0 1 i = .unknown := (k8 mine l 0 1 i c (b.now st 1 .read)).1.mpr
  ⟨fun ⟨r, hr, n, e, g, q⟩ => q.elim (fun q => (none_ r hr).1 (by rw [q])) fun ⟨_, _, d, _⟩ => (none_ r hr).2.2 e (List.mem_of_getElem? g) _ _ d, fun ⟨r, hr, m⟩ => (none_ r hr).2.1 m⟩
theorem empty_still : Still (held a mine []) := fun s _ x _ => (List.not_mem_nil (a := Fact.record s) x.1).elim
theorem typed_at (l : List Event) (same : ∀ f, f ∈ held a mine l ↔ f ∈ [Fact.record typed]) : At (held a mine l) 1 typed := ⟨⟨(same _).mpr (.head _), rfl⟩, rfl⟩

/-! ## Hearing something else than what happened -/

/-- The same library, but each event reaches it as something else. -/
def hears (f : Event → Event) (L : Library) : Library := { L with step := fun s e => L.step s (f e) }
theorem hears_run (f : Event → Event) (me : Owner) (l : List Event) : (hears f L).run me l = L.run me (l.map f) := (List.foldl_map (f := f) (g := L.step) (l := l) (init := L.new me)).symm
/-- The lines about a device that has had one open message, and nothing else. -/
def onOne : List Line := [.go_1, .rights_9, .merge_12, .merge_13, .secret_7, .type_5, .map_1, .claim_5, .go_3, .go_4, .go_6, .cheat_3, .cheat_5]
/-- Whoever hears one open message as it is keeps these. -/
macro "one_message_is_the_same " e:term : tactic => `(tactic| (intro x m n; cases x <;> first | exact absurd m (by decide) | exact $e _ n))

/-! ### It does not notice that it crashed

    It goes on from what was in memory, although that was never written down. **The next crash takes it away**, together with what rested on it. -/
def crashBlind (L : Library) : Library := hears (fun | .crash => .sends | e => e) L
theorem crashBlind_breaks_LOCAL_3 (l3 : LOCAL_3 a L) (k8 : KNOW_8 K a o L) (b : Begins a) : ¬ LOCAL_3 a (crashBlind L) := fun line => by
  have e : Alike (crashBlind L) ((crashBlind L).run mine (got [.record typed] ++ [.crash])) ((crashBlind L).run mine (remembers (got [.record typed] ++ [.crash]))) :=
    (line.1 mine (got [.record typed] ++ [.crash]) (fun x m => by rcases List.mem_append.mp m with m | m <;> cases List.mem_singleton.mp m <;> trivial)).2
  have e1 : Alike L (L.run mine (got [.record typed] ++ [.sends])) (L.run mine (remembers (got [.record typed] ++ [.sends]))) :=
    (l3.1 mine (got [.record typed] ++ [.sends]) (fun x m => by rcases List.mem_append.mp m with m | m <;> cases List.mem_singleton.mp m <;> trivial)).2
  rw [show (crashBlind L).run mine (got [.record typed] ++ [.crash]) = L.run mine (got [.record typed] ++ [.sends]) from hears_run _ _ _, show (crashBlind L).run mine (remembers (got [.record typed] ++ [.crash])) = L.run mine [] from hears_run _ _ _] at e
  have q : L.look (L.run mine (got [.record typed] ++ [.sends])) 0 1 ⟨1, 0⟩ = L.look (L.run mine []) 0 1 ⟨1, 0⟩ := congrFun (congrFun (congrFun e.look 0) 1) ⟨1, 0⟩
  rw [e1.look, show remembers (got [.record typed] ++ [.sends]) = got [.record typed] from rfl, look_none k8 b (l := []) (fun _ m => (List.not_mem_nil m).elim) empty_still ⟨1, 0⟩ fun r x => (List.not_mem_nil (a := Fact.record r) x.1.1).elim] at q
  have so : soloActs [.record typed] 1 = true := by decide
  exact look_known k8 b (got_calm _) (got_still (am_still (al_ so).1)) (r := typed) ⟨(got_here _).mpr ⟨.head _, rfl⟩, rfl⟩ rfl q
theorem crashBlind_keeps {but : List Line} (e : KeepsBut K a o but L) : ∀ x ∈ onOne, x ∉ but → x.holds K a o (crashBlind L) := by one_message_is_the_same e

/-! ### Tidying up takes along what was not written down yet -/
def tidiesTooMuch (L : Library) : Library := hears (fun | .tidies => .crash | e => e) L
theorem tidiesTooMuch_breaks_FORGET_5 (l3 : LOCAL_3 a L) (k8 : KNOW_8 K a o L) (law : a.Lawful) (b : Begins a) : ¬ FORGET_5 K a o (tidiesTooMuch L) := fun line => by
  have so : soloActs [.record typed] 1 = true := by decide
  obtain ⟨_, gone, may, e, _⟩ := line mine (got [.record typed] ++ [.tidies]) (fun x m => by rcases List.mem_append.mp m with m | m <;> cases List.mem_singleton.mp m <;> trivial)
  have here : ¬ gone 1 := fun g => by
    obtain ⟨⟨s, _, _, c, bd, _⟩, _⟩ := may 1 g
    have := ((got_here [.record typed]).mp (law.here c).1).1; simp at this; subst this; cases bd
  have e1 : Alike L (L.run mine (got [.record typed] ++ [.crash])) (L.run mine (remembers (got [.record typed] ++ [.crash]))) :=
    (l3.1 mine (got [.record typed] ++ [.crash]) (fun x m => by rcases List.mem_append.mp m with m | m <;> cases List.mem_singleton.mp m <;> trivial)).2
  rw [show (tidiesTooMuch L).run mine (got [.record typed] ++ [.tidies]) = L.run mine (got [.record typed] ++ [.crash]) from hears_run _ _ _] at e
  have q : L.look (L.run mine (got [.record typed] ++ [.crash])) 0 1 ⟨1, 0⟩ = L.look (L.run mine (got [.record typed])) 0 1 ⟨1, 0⟩ := (e.thing 0 1 ⟨1, 0⟩ here).1
  rw [e1.look, show remembers (got [.record typed] ++ [.crash]) = [] from rfl, look_none k8 b (l := []) (fun _ m => (List.not_mem_nil m).elim) empty_still ⟨1, 0⟩ fun r x => (List.not_mem_nil (a := Fact.record r) x.1.1).elim] at q
  exact look_known k8 b (got_calm _) (got_still (am_still (al_ so).1)) (r := typed) ⟨(got_here _).mpr ⟨.head _, rfl⟩, rfl⟩ rfl q.symm
theorem tidiesTooMuch_keeps {but : List Line} (e : KeepsBut K a o but L) : ∀ x ∈ onOne, x ∉ but → x.holds K a o (tidiesTooMuch L) := by one_message_is_the_same e

/-! ### It does not look for which document something was made

    Mallory takes a letter that Alice signed in another document and sends it to this one. **It shows here, under her name.** -/
def Fact.anyDoc : Fact → Fact | .record r => .record { r with doc := home } | .newer r x l => .newer { r with doc := home } x l | f => f
def anyDocument (L : Library) : Library := hears (fun | .comes m => .comes { m with facts := m.facts.map Fact.anyDoc } | e => e) L
theorem anyDocument_breaks_EDIT_17 (k8 : KNOW_8 K a o L) (b : Begins a) : ¬ EDIT_17 a (anyDocument L) := fun line => by
  have so : soloActs [.record typed] 1 = true := by decide
  have e := line.1 mine [] [] (.record { typed with doc := 8 }) (show 8 ≠ 7 by decide)
  have q : L.look (L.run mine (got [.record typed])) 0 1 ⟨1, 0⟩ = L.look (L.run mine (got [])) 0 1 ⟨1, 0⟩ := congrFun (congrFun (congrFun e.look 0) 1) ⟨1, 0⟩
  have none_ : ∀ {s}, ¬ Here (held a mine (got [])) s := fun {s} x => List.not_mem_nil (a := Fact.record s) ((got_here []).mp x).1
  rw [look_none k8 b (got_calm []) (fun s _ x _ => (none_ x).elim) ⟨1, 0⟩ fun r x => (none_ x.1).elim] at q
  exact look_known k8 b (got_calm _) (got_still (am_still (al_ so).1)) (r := typed) ⟨(got_here _).mpr ⟨.head _, rfl⟩, rfl⟩ rfl q

/-! ## Looking at the outside of a message

    "I have had number 7 already." **But numbers on the outside are given by whoever sends**, and a relay gives them anew. So the second letter is never read. -/

/-- A library whose state holds more than that of `L`. Whatever it is asked, `L` answers. -/
def Library.within (L : Library) {S : Type} (see : S → L.State) (new : Owner → S) (step : S → Event → S) : Library where
  State := S
  new := new
  step := step
  verdict s := L.verdict (see s)
  final s := L.final (see s)
  fate s := L.fate (see s)
  gap s := L.gap (see s)
  clashes s := L.clashes (see s)
  look s := L.look (see s)
  shows s := L.shows (see s)
  page s := L.page (see s)
  where_ s := L.where_ (see s)
  field s := L.field (see s)
  marked s := L.marked (see s)
  view s := L.view (see s)
  credits s := L.credits (see s)
  before s := L.before (see s)
  title s := L.title (see s)
  lacks s := L.lacks (see s)
  standing s := L.standing (see s)
  puzzled s := L.puzzled (see s)
  shut s := L.shut (see s)
  opens s := L.opens (see s)
  may s := L.may (see s)
  open_ s := L.open_ (see s)
  sealsTo s := L.sealsTo (see s)
  everRead s := L.everRead (see s)
  unconfirmed s := L.unconfirmed (see s)
  room s := L.room (see s)
  ask s := L.ask (see s)
  answered s := L.answered (see s)
  tells s := L.tells (see s)
  changes s := L.changes (see s)
  log s := L.log (see s)
  drafts s := L.drafts (see s)
  lives s := L.lives (see s)
  sent s := L.sent (see s)
  gives s := L.gives (see s)
  copy s := L.copy (see s)
  export_ s := L.export_ (see s)
  compares s := L.compares (see s)
  holds s := L.holds (see s)
  held s := L.held (see s)
  wire := L.wire
def byLabel (L : Library) : Library := L.within (S := L.State × List Nat) (·.1) (fun me => (L.new me, [])) fun s e => match e with
  | .comes m => if m.label ∈ s.2 then s else (L.step s.1 (.comes m), m.label :: s.2)
  | e => (L.step s.1 e, s.2)
def ByLabel.posts : List Event := [.comes { label := 1, to := [0], facts := [.record typed] }, .comes { label := 2, to := [0], facts := [.record typed2] }]
theorem byLabel_breaks_MERGE_6 (k8 : KNOW_8 K a o L) (b : Begins a) : ¬ MERGE_6 (byLabel L) := fun line => by
  have e := line mine ByLabel.posts (fun _ => (0, 0)) (fun e m => by
    have : e = .comes { label := 1, to := [0], facts := [.record typed] } ∨ e = .comes { label := 2, to := [0], facts := [.record typed2] } := by simpa [ByLabel.posts] using m
    rcases this with rfl | rfl <;> trivial)
  have q : L.look (L.run mine (got [.record typed])) 0 1 ⟨2, 0⟩ = L.look (L.run mine ByLabel.posts) 0 1 ⟨2, 0⟩ := congrFun (congrFun (congrFun e.look 0) 1) ⟨2, 0⟩
  have so : soloActs [.record typed] 1 = true := by decide
  have calm : Calm ByLabel.posts := fun e m => by
    have : e = .comes { label := 1, to := [0], facts := [.record typed] } ∨ e = .comes { label := 2, to := [0], facts := [.record typed2] } := by simpa [ByLabel.posts] using m
    rcases this with rfl | rfl <;> trivial
  have hd : Same (held a mine ByLabel.posts) pair := held_open fun m i => by
    have : m = { label := 1, to := [0], facts := [.record typed] } ∨ m = { label := 2, to := [0], facts := [.record typed2] } := by simpa [ByLabel.posts, mail] using i
    rcases this with rfl | rfl <;> exact ⟨.head _, rfl⟩
  rw [look_none k8 b (got_calm _) (got_still (am_still (al_ so).1)) ⟨2, 0⟩ fun r x => by
    have := ((got_here _).mp x.1).1; simp at this; subst this; exact ⟨by decide, by decide, fun e m b s d => by cases List.mem_singleton.mp m; cases d⟩] at q
  exact look_known k8 b calm (fun s w x bd => pair_still s w ⟨(hd _).mp x.1, x.2⟩ bd) (r := typed2) ⟨⟨(hd _).mpr (.tail _ (.head _)), rfl⟩, rfl⟩ rfl q.symm
theorem byLabel_keeps {but : List Line} (e : KeepsBut K a o but L) : ∀ x ∈ onOne, x ∉ but → x.holds K a o (byLabel L) := by one_message_is_the_same e

/-! ## A copy that leaves something out

    "What this release cannot read is of no use in a copy." **After it was put back, a letter counts of which everybody else says that nobody can say yet.** -/
def withoutNewer (m : Message) : Message := { m with facts := m.facts.filter fun | .newer .. => false | _ => true }
noncomputable def poorCopy (K : Nat → Kind) (a : Deciding) (o : Placing) : Library := let L := asMeant K a o; L.out L.ask L.answered L.sent (fun s => withoutNewer (L.copy s)) L.holds
def PoorCopy.world : List Fact := [.record typed, .newer { name := 2, who := 0 } .add [1]]
theorem poorCopy_breaks_JOIN_13 (law : a.Lawful) (b : Begins a) : ¬ JOIN_13 a (poorCopy K a o) := fun line => by
  have so : soloActs [.record typed] 1 = true := by decide
  have here : ∀ {s}, Here PoorCopy.world s → s = typed := fun x => by have := x.1; simpa [PoorCopy.world] using this
  have st : Still PoorCopy.world := fun s w x e => by rw [here x] at e; cases e
  have silent : ∀ {q s}, ¬ (stage a PoorCopy.world q).says s := fun c => by have ⟨x, ⟨_, w⟩⟩ := law.here c.1; rw [here x] at w; cases w
  -- Without what cannot be read the letter counts, and with it nobody can say.
  have g := typed_good law b (h := [.record typed]) (am_still (al_ so).1) (by decide) (am_one (al_ so).1) (fun ⟨_, _, _, i, _⟩ => by simp at i) (fun ⟨_, _, _, c, _⟩ => al_silent so law c) fun _ ⟨_, _, _, ⟨_, s⟩, _⟩ => al_silent so law s.1.1
  have nb : ¬ Bad (stage a PoorCopy.world 1) typed := fun bd => by
    have mo := first_may law b st (r := typed) rfl
    have big := b.room st (a := a) 0 1
    cases bd with
    | unmade _ no => exact no typed_made
    | rests _ _ _ need => cases need
    | ground _ g _ is =>
      cases g with
      | untrue =>
        rcases is with ⟨i, mi, _⟩ | rs | ⟨i, mi, _⟩ | ⟨g, mg, c, i, d, _⟩ | ⟨u, _⟩
        · exact nomatch (show i ∈ [] from mi)
        · exact flat_of rfl rfl rs
        · exact nomatch (show i ∈ [] from mi)
        · cases List.mem_singleton.mp mg; cases d
        · cases u
      | right => obtain ⟨x, _, ou⟩ := is; exact mo.2 x ou
      | late => obtain ⟨_, _, _, c, _⟩ := is; exact silent c
      | bound => exact room_of (r := typed) (Nat.lt_of_lt_of_le (by decide) big) (Nat.lt_of_lt_of_le (by decide) big) is
      | closed =>
        rcases is with ⟨_, all⟩ | ⟨w, _⟩
        · obtain ⟨_, _, _, ⟨_, s⟩, _⟩ := all _ (.head _); exact silent s.1.1
        · cases w
      | claim => obtain ⟨_, e, _⟩ := is; cases e
  have w1 := (lines_EVOLVE_12 (K := K) (a := a) (o := o) mine (got PoorCopy.world) typed (got_calm _) ((got_here _).mpr ⟨.head _, rfl⟩) typed_made.acts).1
    ⟨{ name := 2, who := 0 }, .add, [1], (got_same _ _).mpr (.tail _ (.head _)), rfl, .inl rfl, b.may (got_still st) rfl .add, .head _, .inr rfl⟩ (by rw [got_stage law]; exact fun ⟨_, _, _, c, _⟩ => silent c) (by rw [got_stage law]; exact nb)
  have e := (line.2 mine mine (got PoorCopy.world) (got_calm _).quiet rfl 0 (.head _)).verdict
  have e : (asMeant K a o).verdict ((asMeant K a o).run mine [.key 0, .comes ⟨0, 0, [0], [], (has_ a ((asMeant K a o).run mine (got PoorCopy.world))).filter fun | .newer .. => false | _ => true⟩]) typed = (asMeant K a o).verdict ((asMeant K a o).run mine (got PoorCopy.world)) typed := congrFun e typed
  rw [w1, ran mine (got PoorCopy.world), has_got, verdict_is mine (fun e m => by rcases List.mem_cons.mp m with rfl | m; trivial; cases List.mem_singleton.mp m; trivial)] at e
  have hd : Same (held a mine [.key 0, .comes ⟨0, 0, [0], [], (held a mine (got PoorCopy.world)).filter fun | .newer .. => false | _ => true⟩]) [.record typed] := fun f => by
    refine (held_open (l := [.key 0, .comes ⟨0, 0, [0], [], _⟩]) (fun m i => by cases List.mem_singleton.mp i; exact ⟨.head _, rfl⟩) f).trans ?_
    simp only [mail, List.filterMap_cons, List.filterMap_nil, List.flatMap_cons, List.flatMap_nil, List.append_nil, List.mem_filter]
    rw [got_same]; constructor
    · rintro ⟨m, k⟩; rcases List.mem_cons.mp m with rfl | m
      · exact .head _
      · cases List.mem_singleton.mp m; cases k
    · intro m; cases List.mem_singleton.mp m; exact ⟨.head _, rfl⟩
  rw [show typed.part = 1 from rfl, stage_eq law (hd.agree 1)] at e
  have ok := good_right (r := typed) (am_ground (al_ so).1) (fun s x => ((al_ so).2.1 s x).2) ⟨.head _, rfl⟩ g
  exact nomatch ok.symm.trans e
theorem poorCopy_keeps (law : a.Lawful) (order : o.Lawful) : KeepsBut K a o ([.join_13, .secret_30] ++ notYet) (poorCopy K a o) := keeps_out (asMeant_line law order) [.join_13, .secret_30] (by what_goes_out_is_not_asked)

/-! ## It forgets after a crash what it had answered

    The application asks again, because it never got an answer, and **the same payment is made twice**. -/
def sinceCrash (l : List Event) : List Event := l.reverse.takeWhile fun | .crash => false | _ => true
noncomputable def forgetsAnswers (K : Nat → Kind) (a : Deciding) (o : Placing) : Library := let L := asMeant K a o; L.out L.ask (fun s n => L.answered (s.1, sinceCrash s.2) n) L.sent L.copy L.holds
theorem forgetsAnswers_breaks_LOCAL_2 : ¬ LOCAL_2 (forgetsAnswers K a o) := fun line => by
  have := (line.1 mine [.asks 0 0 .undo 0] [] fun _ m => (List.not_mem_nil m).elim).2 0
  have e1 : (forgetsAnswers K a o).answered ((forgetsAnswers K a o).run mine [.asks 0 0 .undo 0]) 0 = some (.no .noPermissionYet) := by
    show (asMeant K a o).answered (((asMeant K a o).run mine [.asks 0 0 .undo 0]).1, sinceCrash ((asMeant K a o).run mine [.asks 0 0 .undo 0]).2) 0 = _; rw [ran]; rfl
  have e2 : (forgetsAnswers K a o).answered ((forgetsAnswers K a o).run mine ([.asks 0 0 .undo 0] ++ .saved :: [] ++ [.crash])) 0 = none := by
    show (asMeant K a o).answered (((asMeant K a o).run mine ([.asks 0 0 .undo 0] ++ .saved :: [] ++ [.crash])).1, sinceCrash ((asMeant K a o).run mine ([.asks 0 0 .undo 0] ++ .saved :: [] ++ [.crash])).2) 0 = _; rw [ran]; rfl
  exact absurd ((e2.symm.trans (this (by rw [e1]; exact nofun))).trans e1) nofun
theorem forgetsAnswers_keeps (law : a.Lawful) (order : o.Lawful) : KeepsBut K a o ([.local_2, .local_3, .cost_18, .undo_2, .local_22] ++ notYet) (forgetsAnswers K a o) := keeps_out (asMeant_line law order) [.local_2, .local_3, .cost_18, .undo_2, .local_22] (by what_goes_out_is_not_asked)

/-! ## The room that is left goes by messages, and not by what is in them

    A relay sends the same letter ten times. **"There is no room any more"**, says the library. -/
noncomputable def countsPosts (K : Nat → Kind) (a : Deciding) (o : Placing) : Library := meantBut K a o { meant K a o with room := fun s _ _ => 1000 - (mail (remembers s.2)).length }
theorem countsPosts_breaks_EDIT_1 : ¬ EDIT_1 (countsPosts K a o) := fun line => by
  have e := (line mine (got []) { to := [0], facts := [] } { to := [0], facts := [] } (got_calm _).quiet (.head _) (.head _) (.head _) rfl fun _ => .rfl).room
  have q : 1000 - (mail (remembers ((asMeant K a o).run mine (got [] ++ got [])).2)).length = 1000 - (mail (remembers ((asMeant K a o).run mine (got [])).2)).length := congrFun (congrFun e 0) 1
  rw [ran, ran] at q; exact absurd q (by decide)
def comparing : List Line := [.merge_2, .edit_1, .merge_6, .join_13, .edit_17, .forget_5, .local_3, .local_2, .know_3]
theorem countsPosts_keeps (law : a.Lawful) (order : o.Lawful) : KeepsBut K a o (comparing ++ notYet) (countsPosts K a o) := fun x hx => by
  have e := asMeant_line (K := K) law order x fun m => hx (List.mem_append_right _ m)
  cases x <;> first | exact absurd (by decide) hx | exact e

/-! ## What is sent -/

/-- **The news that Dana is out names another ending, which is not in the message.** The news of that one names this one. Both messages stay shut for ever. -/
def crossNews (L : Library) : Library := L.out L.ask L.answered (fun _ => [{ to := [0], names := [9], facts := [.record { name := 1, who := 0, body := .says (.stop 5 .read []) }] }]) L.copy L.holds
theorem crossNews_breaks_GO_7 : ¬ GO_7 (crossNews L) := fun line => by
  obtain ⟨x, m, e⟩ := line mine [] _ (.head _) _ _ (.head _) rfl rfl 9 (.head _)
  cases List.mem_singleton.mp m; cases e
/-- **It sends the words of a letter sealed under a key that is nobody's here.** -/
def sealsBadly (L : Library) : Library := L.out L.ask L.answered (fun _ => [{ to := [66], facts := [.content ⟨1, 0⟩ 0 3 2] }]) L.copy L.holds
theorem sealsBadly_breaks_SECRET_17 : ¬ SECRET_17 a (sealsBadly L) := fun line => by
  obtain ⟨_, _, _, s, x, _, h, _⟩ := ((line mine (got [.record typed]) _ (.head _)).2 1 typed ⟨(got_here _).mpr ⟨.head _, rfl⟩, rfl⟩ ⟨⟨1, 0⟩, 0, 3, 2, .head _, rfl⟩).1 66 (.head _)
  have := ((got_here _).mp x).1; simp at this; subst this
  rcases h with ⟨_, _, h⟩ | ⟨_, _, _, h⟩ <;> cases h
def asksSent : List Line := [.go_7, .secret_17, .local_2]
theorem crossNews_keeps {but : List Line} (e : KeepsBut K a o but L) : KeepsBut K a o (asksSent ++ but) (crossNews L) := keeps_out e asksSent (by what_goes_out_is_not_asked)
theorem sealsBadly_keeps {but : List Line} (e : KeepsBut K a o but L) : KeepsBut K a o (asksSent ++ but) (sealsBadly L) := keeps_out e asksSent (by what_goes_out_is_not_asked)
end Ecrdt.One
