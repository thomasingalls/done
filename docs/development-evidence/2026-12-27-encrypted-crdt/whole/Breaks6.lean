import Seen
/-! **Bad answers about rights, messages, and how sure something is.** Each changes one answer of whatever library, so what is said here holds of any library that makes the mistake. After each stands which lines ask for that answer
    at all. All others are kept if the library kept them before. -/
namespace Ecrdt.One
variable {K : Nat → Kind} {a : Deciding} {o : Placing} {L : Library}

/-! ## It tells everybody that they may do anything -/
def anyMay (L : Library) : Library := L.re { L.answers with may := fun _ _ _ _ => true }
theorem anyMay_breaks_RIGHTS_5 (b : Begins a) : ¬ RIGHTS_5 a (anyMay L) := fun line =>
  have st : Still (held a mine []) := fun _ _ x _ => nomatch x.1
  b.reads st 5 1 .read (by decide) (((line mine [] fun _ m => nomatch m).1 5 1 .read).1.mp rfl)
/-- And somebody whom nobody ever let in. -/
theorem outsider (l : List Who) : ∃ w, w ∉ l := by
  have : ∀ l : List Who, ∃ m, ∀ n ∈ l, Nat.lt n m := fun l => by
    induction l with
    | nil => exact ⟨0, fun _ m => nomatch m⟩
    | cons n l ih =>
      obtain ⟨m, h⟩ := ih
      refine ⟨Nat.succ (Nat.add n m), fun k mk => (List.mem_cons.mp mk).elim (fun e => e ▸ Nat.lt_succ_of_le (Nat.le_add_right _ _)) fun mk => Nat.lt_of_lt_of_le (h k mk) (Nat.le_succ_of_le (Nat.le_add_left _ _))⟩
  obtain ⟨m, h⟩ := this l; exact ⟨m, fun i => Nat.lt_irrefl _ (h m i)⟩
theorem anyMay_breaks_RIGHTS_2 : ¬ RIGHTS_2 a (anyMay L) := fun line => by
  obtain ⟨w, no⟩ := outsider a.first
  cases ((line mine [] (· = w) (fun _ m => nomatch m) (fun v e => by subst e; exact no) fun r _ x => nomatch x.1).1 w 1 rfl).1 .add nofun
theorem anyMay_keeps {but : List Line} (e : KeepsBut K a o but L) : KeepsBut K a o ([.rights_2, .rights_5, .rights_14, .rights_3, .cost_18] ++ but) (anyMay L) :=
  keeps_re ⟨fun s t e => by alike_from e else rfl, fun g s t e => by but_from e else exact ⟨e.people.1, rfl, e.people.2.2⟩, fun s t e => by common_from e else rfl, rfl⟩ e _ (by the_rest_is_the_same)

/-! ## Two managers put each other out, and it says that nobody manages

    RIGHTS_14 follows from RIGHTS_5 for every lawful way of deciding. So it says nothing that is new about a library, and whatever breaks it breaks both. -/
def nobodyManages (L : Library) : Library := L.re { L.answers with may := fun s w p x => L.may s w p x && x != .manage }
theorem nobodyManages_breaks_RIGHTS_14 : ¬ RIGHTS_14 (nobodyManages L) := fun line => by
  obtain ⟨w, e⟩ := line mine [] fun _ m => nomatch m
  have : (L.may (L.run mine []) w everywhere .manage && false) = true := e
  rw [Bool.and_false] at this; cases this
theorem nobodyManages_keeps {but : List Line} (e : KeepsBut K a o but L) : KeepsBut K a o ([.rights_2, .rights_5, .rights_14, .rights_3, .cost_18] ++ but) (nobodyManages L) :=
  keeps_re ⟨fun s t e => by alike_from e else (funext w p x; exact congrArg (· && _) (congrFun (congrFun (congrFun e.may w) p) x)),
    fun g s t e => by but_from e else exact ⟨e.people.1, funext fun w => funext fun p => funext fun x => congrArg (· && _) (congrFun (congrFun (congrFun e.people.2.1 w) p) x), e.people.2.2⟩,
    fun s t e => by common_from e else (funext w p x; exact congrArg (· && _) (congrFun (congrFun (congrFun e.2.2.2.2.2.2.2.2.2.2.2.1 w) p) x)), rfl⟩ e _ (by the_rest_is_the_same)
theorem RIGHTS_14_follows (law : a.Lawful) (r5 : RIGHTS_5 a L) : RIGHTS_14 L := fun me l c => by
  obtain ⟨w, h⟩ := law.somebody (held a me l); exact ⟨w, ((r5 me l c).1 w everywhere .manage).1.mpr h⟩

/-! ## It seals to everybody that it has ever heard of -/
def sealsToAll (L : Library) : Library := L.re { L.answers with sealsTo := fun _ _ _ _ => true }
theorem sealsToAll_breaks_SECRET_26 (law : a.Lawful) (b : Begins a) : ¬ SECRET_26 a (sealsToAll L) := fun line =>
  have st : Still (held a mine []) := fun _ _ x _ => nomatch x.1
  b.reads st 5 1 .read (by decide) (law.readers.1 ((line mine [] 1 0 5 fun _ m => nomatch m).mp rfl).1)
theorem sealsToAll_keeps {but : List Line} (e : KeepsBut K a o but L) : KeepsBut K a o ([.rights_2, .secret_26, .secret_17] ++ but) (sealsToAll L) :=
  keeps_re ⟨fun s t e => by alike_from e else rfl, fun g s t e => by but_from e else exact ⟨e.people.1, e.people.2.1, e.people.2.2.1, rfl, e.people.2.2.2.2⟩, fun s t e => by common_from e else rfl, rfl⟩ e _ (by the_rest_is_the_same)

/-! ## It opens a message once any ending is here

    "Something of what it names has come, so all is well." **Then whoever was put out reads on**, as long as one other removal has reached them. -/
def opensSoon (L : Library) : Library := L.re { L.answers with opens := fun s m => L.opens s m || m.names.any fun n => L.opens s { m with names := [n] } }
/-- Of two endings one is here. -/
def OpensSoon.message : Message := { to := [0], names := [1, 9], facts := [] }
theorem opensSoon_breaks_SECRET_40 (law : a.Lawful) (s40 : SECRET_40 a L) : ¬ SECRET_40 a (opensSoon L) := fun line => by
  have open_ := (s40 mine (got [.record typed]) { OpensSoon.message with names := [1] } (got_calm _)).1.mpr ⟨⟨0, .head _, .inl (.head _)⟩, fun n m => .inl (by
    cases List.mem_singleton.mp m; exact ⟨typed, (got_here _).mpr ⟨.head _, rfl⟩, rfl⟩)⟩
  have := (line mine (got [.record typed]) OpensSoon.message (got_calm _)).1.mp (Bool.or_eq_true _ _ |>.mpr (.inr (List.any_eq_true.mpr ⟨1, .head _, open_⟩)))
  have here : ∀ {s}, Here (held a mine (got [.record typed])) s → s = typed := fun x => by have := ((got_here _).mp x).1; simpa using this
  have word : ∀ {s}, ¬ a.counts (held a mine (got [.record typed])) s := fun c => by obtain ⟨x, ⟨_, w⟩⟩ := law.here c; rw [here x] at w; cases w
  rcases this.2 9 (.tail _ (.head _)) with ⟨r, x, e⟩ | ⟨r, m, _⟩ | ⟨s, c, _⟩ | ⟨⟨s, _, _, c, _⟩, _⟩
  · rw [here x] at e; cases e
  · cases m
  · exact word c
  · exact word c
theorem opensSoon_keeps {but : List Line} (e : KeepsBut K a o but L) : KeepsBut K a o ([.secret_40] ++ but) (opensSoon L) :=
  keeps_re ⟨fun s t e => by alike_from e else rfl, fun g s t e => by but_from e else rfl, fun s t e => by common_from e else rfl, rfl⟩ e _ (by the_rest_is_the_same)

/-! ## It keeps a message shut that holds the very news that it names

    Bob is told that Dana is out. The message that says so names the ending, and he has not heard of it, so it stays shut, **and he never hears of it**. -/
def shutTight (L : Library) : Library := L.re { L.answers with opens := fun s m => L.opens s { m with facts := [] } }
def ShutTight.message : Message := { to := [0], names := [1], facts := [.record typed] }
theorem shutTight_breaks_SECRET_40 (law : a.Lawful) (s40 : SECRET_40 a L) : ¬ SECRET_40 a (shutTight L) := fun line => by
  have h0 : ∀ {s}, ¬ Here (held a mine []) s := fun x => nomatch x.1
  have open_ := (line mine [] ShutTight.message fun _ m => nomatch m).1.mpr ⟨⟨0, .head _, .inl (.head _)⟩, fun n m => .inr (.inl (by cases List.mem_singleton.mp m; exact ⟨typed, .head _, rfl, rfl⟩))⟩
  have := (s40 mine [] { ShutTight.message with facts := [] } fun _ m => nomatch m).1.mp open_
  rcases this.2 1 (.head _) with ⟨r, x, _⟩ | ⟨r, m, _⟩ | ⟨s, c, _⟩ | ⟨⟨s, _, _, c, _⟩, _⟩
  · exact h0 x
  · cases m
  · exact h0 (law.here c).1
  · exact h0 (law.here c).1
theorem shutTight_keeps {but : List Line} (e : KeepsBut K a o but L) : KeepsBut K a o ([.secret_40] ++ but) (shutTight L) :=
  keeps_re ⟨fun s t e => by alike_from e else rfl, fun g s t e => by but_from e else rfl, fun s t e => by common_from e else rfl, rfl⟩ e _ (by the_rest_is_the_same)

/-! ## It calls final whatever it has accepted -/
def nowFinal (L : Library) : Library := L.re { L.answers with final := fun s r => decide (L.verdict s r = .accepted) }
/-- Alice's letter counts, and is called final. Then it turns out that somebody had settled all up to a point that she did not know of. -/
theorem nowFinal_breaks_KNOW_7 (law : a.Lawful) (b : Begins a) (m14 : MERGE_14 a L) (f25 : FORGET_25 a L) : ¬ KNOW_7 a (nowFinal L) := fun line => by
  have so : soloActs [.record typed] 1 = true := by decide
  have ac : Acc L (L.run mine (got [.record typed])) typed := must_count m14 law (am_ground (al_ so).1) (fun s x => ((al_ so).2.1 s x).2) (r := typed) ⟨.head _, rfl⟩ (al_good so law b (by decide))
  let news : List Fact := [.record { name := 2, who := 0, body := .says (.point []) }, .record { name := 3, who := 0, heard := [2], body := .says (.settle (some 2) []) }]
  have := (line mine (got [.record typed]) typed (got_calm _) ((got_here _).mpr ⟨.head _, rfl⟩) (decide_eq_true ac) (got news) (got_calm _)).2.1
  have hd : Same (held a mine (got [.record typed] ++ got news)) ([.record typed] ++ news) := by
    rw [show got [.record typed] ++ got news = [[.record typed], news].map (Library.bundle mine) from rfl, held_row]; intro f; simp
  have so2 : solo ([.record typed] ++ news) 1 = true := by decide
  have here2 : ∀ {s}, Here ([.record typed] ++ news) s → s = typed ∨ s.name = 2 ∧ s.body = .says (.point []) ∨ s.name = 3 ∧ s.body = .says (.settle (some 2) []) := fun x => by
    have m := all_of (h := [.record typed] ++ news) rfl x
    simp only [news, List.cons_append, List.nil_append, recordsOf, List.filterMap_cons, List.filterMap_nil, typed, ite_true, List.mem_cons, List.not_mem_nil, or_false] at m
    rcases m with rfl | rfl | rfl
    · exact .inl rfl
    · exact .inr (.inl ⟨rfl, rfl⟩)
    · exact .inr (.inr ⟨rfl, rfl⟩)
  have st : stage a (held a mine (got [.record typed] ++ got news)) 1 = stage a ([.record typed] ++ news) 1 := stage_eq law (hd.agree 1)
  have bad := (f25 mine (got [.record typed] ++ got news) typed typed_made (calm_append (got_calm _) (got_calm _)) ⟨(hd _).mpr (.head _), rfl⟩).2 (by
    rw [show typed.part = 1 from rfl, st]
    exact ⟨{ name := 3, who := 0, heard := [2], body := .says (.settle (some 2) []) }, 2, [], says_0 b so2 ⟨.tail _ (.tail _ (.head _)), rfl⟩ rfl rfl (.inl rfl), rfl, by decide,
      { name := 2, who := 0, body := .says (.point []) }, [], says_0 b so2 ⟨.tail _ (.head _), rfl⟩ rfl rfl (.inl rfl), rfl, rfl⟩) (by
    rw [show typed.part = 1 from rfl, st]
    rintro ⟨s, q, l, c, bd, i⟩
    rcases here2 (law.here c.1).1 with rfl | ⟨_, e⟩ | ⟨_, e⟩
    · cases bd
    · rw [e] at bd; cases bd
    · rw [e] at bd; cases bd; cases i)
  unfold Ref at bad; rw [show L.verdict (L.run mine (got [.record typed] ++ got news)) typed = .accepted from this] at bad; cases bad
theorem nowFinal_keeps {but : List Line} (e : KeepsBut K a o but L) : KeepsBut K a o ([.know_6, .know_7, .claim_7, .cost_18] ++ but) (nowFinal L) :=
  keeps_re ⟨fun s t e => by alike_from e else (funext r; exact congrArg (fun v => decide (v = Verdict.accepted)) (congrFun e.verdict r)),
    fun g s t e => by but_from e else exact fun r n => ⟨(e.verdict r n).1, congrArg (fun v => decide (v = Verdict.accepted)) (e.verdict r n).1⟩,
    fun s t e => by common_from e else (funext r; exact congrArg (fun v => decide (v = Verdict.accepted)) (congrFun e.1 r)), rfl⟩ e _ (by the_rest_is_the_same)

/-! ## It never says that anything is lacking

    Bob opens one note of a thousand. Mallory's last three edits of it were kept from him. **He sees a note that looks whole.** -/
def sureOfAll (L : Library) : Library := L.re { L.answers with lacks := fun _ _ _ _ => false }
/-- What record 1 says of the thing 9: record 2 had changed it. Record 2 is not here. -/
def SureOfAll.word : List Fact := [.extract 1 5 1 (.trail ⟨9, 0⟩ [2] [2])]
def SureOfAll.later : Record := { name := 2, who := 5, body := .does [{ does := .hide { these := [⟨9, 0⟩] } }] }
theorem sureOfAll_breaks_KNOW_19 (law : a.Lawful) : ¬ KNOW_19 a (sureOfAll L) := fun line => by
  have none_ : ∀ {s}, ¬ Here (held a mine (got SureOfAll.word)) s := fun x => by have := ((got_here _).mp x).1; simp [SureOfAll.word] at this
  have only : ∀ {s}, Here (held a mine (got SureOfAll.word) ++ [.record SureOfAll.later]) s → s = SureOfAll.later := fun x => by
    rcases List.mem_append.mp x.1 with m | m
    · exact (none_ ⟨m, x.2⟩).elim
    · simpa using m
  have := (line mine (got SureOfAll.word) 1 ⟨9, 0⟩ 5 (got_calm _) fun _ _ x => (none_ x).elim).mpr ⟨[.record SureOfAll.later], 2, (fun s m => by cases List.mem_singleton.mp m; exact fun ⟨_, e⟩ => nomatch e),
    fun x y hx hy _ => (only hx).trans (only hy).symm, ⟨⟨SureOfAll.later, ⟨List.mem_append_right _ (.head _), rfl⟩, rfl, rfl, rfl, .head _⟩, (fun s v ns c _ _ _ => by
      obtain ⟨x, ⟨_, w⟩⟩ := law.here c; rw [only x] at w; cases w)⟩, fun ⟨⟨_, x, _⟩, _⟩ => none_ x, .inr ⟨1, .inl (.inl ⟨[2], [2], (got_same _ _).mpr (.head _), .head _⟩)⟩⟩
  cases this
theorem sureOfAll_keeps {but : List Line} (e : KeepsBut K a o but L) : KeepsBut K a o ([.know_19, .know_20] ++ but) (sureOfAll L) :=
  keeps_re ⟨fun s t e => by alike_from e else rfl, fun g s t e => by but_from e else exact fun w p i n => ⟨(e.thing w p i n).1, (e.thing w p i n).2.1, (e.thing w p i n).2.2.1, (e.thing w p i n).2.2.2.1, (e.thing w p i n).2.2.2.2.1, (e.thing w p i n).2.2.2.2.2.1, rfl,
    (e.thing w p i n).2.2.2.2.2.2.2⟩, fun s t e => by common_from e else rfl, rfl⟩ e _ (by the_rest_is_the_same)

/-! ## It looks for contradictions only among what came before

    It compares each word with those that have a smaller name. **So it notices half of them**, and tells one of two people who ask. -/
def looksBack (L : Library) : Library := L.re { L.answers with clashes := fun s n m => L.clashes s n m && Nat.blt m n }
def LooksBack.lets (n : Name) (w : Who) : Record := { name := n, who := 0, body := .says (.admit 9 w) }
theorem looksBack_breaks_CHEAT_1 : ¬ CHEAT_1 a (looksBack L) := fun line => by
  have := (line mine (got [.record (LooksBack.lets 1 5), .record (LooksBack.lets 2 6)]) 1 2 (got_calm _)).mpr ⟨LooksBack.lets 1 5, LooksBack.lets 2 6, (got_here _).mpr ⟨.head _, rfl⟩, (got_here _).mpr ⟨.tail _ (.head _), rfl⟩, rfl, rfl,
    rfl, rfl, by decide, by decide, _, _, rfl, rfl, .inl (by decide)⟩
  have : (L.clashes _ 1 2 && Nat.blt 2 1) = true := this
  simp at this
theorem looksBack_keeps {but : List Line} (e : KeepsBut K a o but L) : KeepsBut K a o ([.cheat_1] ++ but) (looksBack L) :=
  keeps_re ⟨fun s t e => by alike_from e else (funext n m; exact congrArg (· && _) (congrFun (congrFun e.clashes n) m)),
    fun g s t e => by but_from e else exact fun n h => ⟨(e.names n h).1, fun m h' => congrArg (· && _) ((e.names n h).2 m h')⟩, fun s t e => by common_from e else rfl, rfl⟩ e _ (by the_rest_is_the_same)
end Ecrdt.One
