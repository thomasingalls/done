import Breaks30
import RanksSure
/-! **What the definitions had asked of every library, and nobody wanted.** Whoever attacked the first layer found that here the library was good and the definitions were wrong. For each it is shown what holds now, or what still has to be answered. More of these
    stories are told to the judge (`run/Stories.lean`). -/
namespace Ecrdt.One
variable {K : Nat → Kind} {a : Deciding} {o : Placing} {g : Grouping} {L : Library}

/-! ## No word is ever called final

    A settled award, a removal, a list of what is settled: it never says of any of them that nothing can change it. `KNOW_6` spoke of acts only. -/
def unsure (L : Library) : Library := L.re { L.answers with final := fun s r => L.final s r && !decide r.isWord }
theorem never_sure (s : L.State) (r : Record) (w : r.isWord) : (unsure L).final s r = false := by show (L.final s r && !decide r.isWord) = false; rw [decide_eq_true w]; simp
/-- Alice settles something, and that is for good, whoever decides. -/
theorem unsure_breaks_KNOW_6 (law : a.Lawful) (b : Begins a) : ¬ KNOW_6 a (unsure L) := fun line => by
  let s : Record := { name := 1, who := 0, body := .says (.settle none []) }
  have only : ∀ r, Here [.record s] r → r = s := fun r x => by have := x.1; simpa using this
  have st : Still [.record s] := fun r w x e => by rw [only r x] at e; cases e; rfl
  have c : a.counts [.record s] s := b.says st ⟨.head _, rfl⟩ rfl rfl
  have ev := evidence_bundle (a := a) mine [.record s]
  have c' : a.counts (held a mine (got [.record s])) s := ((law.near (ev.agree 1)).1 s (.inl rfl)).mpr c
  have := (line.2 mine (got [.record s]) s (got_calm _) (law.here c').1 ⟨_, rfl⟩).mpr fun more => law.settled rfl c' more
  exact absurd ((never_sure (L := L) _ s ⟨_, rfl⟩).symm.trans this) (by decide)
theorem unsure_keeps {but : List Line} (e : KeepsBut K a o but L) (n1 : .know_6 ∉ but) (n2 : .know_7 ∉ but) (n3 : .merge_14 ∉ but) : KeepsBut K a o (.know_6 :: but) (unsure L) := fun x hx => by
  have old := e x fun m => hx (.tail _ m)
  have down : ∀ {s r}, (unsure L).final s r = true → L.final s r = true := fun h => (Bool.and_eq_true _ _ |>.mp h).1
  by_cases sp : x ∈ [Line.know_6, .know_7, .claim_7, .cost_18]
  · simp only [List.mem_cons, List.not_mem_nil, or_false] at sp
    rcases sp with rfl | rfl | rfl | rfl
    · exact absurd (.head _) hx
    · intro me l r c he f more c2
      have ⟨x, y, z⟩ := old me l r c he (down f) more c2
      exact ⟨x, y, Bool.and_eq_true _ _ |>.mpr ⟨z, (Bool.and_eq_true _ _ |>.mp f).2⟩⟩
    · intro me l r h S s c he f
      have ⟨x, y⟩ := old me l r c he (down f)
      refine ⟨fun act => ?_, y⟩
      have ⟨x1, x2, x3⟩ := x act
      refine ⟨x1, fun n m => ?_, x3⟩
      -- What it needs is final as well, and is an act.
      have made := (((e .merge_14 n3 : MERGE_14 a L) me l r c he act).1 ((e .know_7 n2 : KNOW_7 a L) me l r c he (down f) [] (fun _ i => (List.not_mem_nil i).elim)).1).made
      have firm := ((e .know_6 n1 : KNOW_6 a L).1 me l r c he made).mp (down f)
      cases firm with | mk _ _ _ _ _ found here rest =>
      have t := here n m
      have made2 : (found n).WellMade := by cases rest n m with | mk _ made => exact made
      have part : (found n).part = r.part := t.1.2
      have fi : L.final (L.run me l) (found n) = true := ((e .know_6 n1 : KNOW_6 a L).1 me l (found n) c t.1.1 made2).mpr (by rw [part]; exact rest n m)
      exact ⟨found n, t.1, t.2, Bool.and_eq_true _ _ |>.mpr ⟨fi, by rw [decide_eq_false made2.acts]; rfl⟩⟩
    · intro me l d
      have ⟨x1, x2, x3⟩ := old me l d
      exact ⟨x1, funext fun r => congrArg (· && !decide r.isWord) (congrFun x2 r), x3⟩
  · refine keeps_re (but := but) ⟨fun s t e => by alike_from e else (show (fun r => L.final s r && _) = fun r => L.final t r && _; rw [e.final]), fun g s t e => ?_, fun s t e => ?_, rfl⟩ e [.know_6, .know_7, .claim_7, .cost_18] (by the_rest_is_the_same) x
      fun m => (List.mem_append.mp m).elim sp fun m => hx (.tail _ m)
    · exact ⟨fun r n => ⟨(e.verdict r n).1, by show (L.final s r && _) = (L.final t r && _); rw [(e.verdict r n).2]⟩, e.fate, e.names, e.thing, e.page, e.people, e.gives⟩
    · exact ⟨e.1, by show (fun r => L.final s r && _) = fun r => L.final t r && _; rw [e.2.1], e.2.2⟩

/-! ## Alice waits for a permission that nobody can give

    She began the document and may do everything. She puts Bob out, and states a wrong height. That never counts. **Every library had to tell her "no permission yet", for ever.** Now it tells her that what she says is never so. -/
def wrongHeight : Record := { name := 5, who := 0, place := [1], body := .says (.stop 1 .add []) }
theorem says_so (k5 : KNOW_5 (ranks g) L) (me : Owner) : L.verdict (L.on me [.record wrongHeight]) wrongHeight = .refused (.ground .untrue) := by
  have ev := evidence_bundle (a := ranks g) me [.record wrongHeight]
  have never : ∀ h, ¬ (ranks g).counts h wrongHeight := (Ranks.never_iff ⟨_, rfl⟩ rfl).mpr (by
    show if Ranks.aboutRight wrongHeight then _ else _
    exact .inl fun _ _ ab => absurd (ab.2.2.1 rfl) (by decide))
  have x := ((k5 me _ wrongHeight (calm_bundle _ _)).1 ⟨(ev _).mpr (.head _), rfl⟩).2 ⟨_, rfl⟩
  have may_ : ∀ {h}, ¬ Denied (stage (ranks g) h wrongHeight.part) wrongHeight := fun ⟨_, _, b, t, _, n⟩ => by cases b; cases t; exact n.2 (.inl rfl)
  show L.verdict (L.run me _) wrongHeight = _
  cases e : L.verdict (L.run me [Library.bundle me [.record wrongHeight]]) wrongHeight <;> rw [e] at x
  · exact absurd x.1 (never _)
  · rcases x with ⟨_, d⟩ | ⟨rfl, _⟩
    · exact absurd d may_
    · rfl
  · exact absurd never x.2.2.2

/-! ## Dana, who may only read or add, stops nobody -/
theorem reader_stops_nobody (e12 : EVOLVE_12 a L) {me : Owner} {l : List Event} (c : Calm l) {r : Record} (he : Here (held a me l) r) (act : ¬ r.isWord)
    (only : ∀ q x ns, .newer q x ns ∈ held a me l → x.reaches = false ∧ q.who ≠ r.who) : L.verdict (L.run me l) r ≠ .waiting .newer := fun e => by
  obtain ⟨q, x, ns, i, _, _, _, _, z⟩ := (e12 me l r c he act).2 e
  have ⟨y1, y2⟩ := only q x ns i
  exact z.elim (fun z => by rw [y1] at z; cases z) y2

/-! ## Whatever is destroyed was shown to nobody any more

    Mallory may only add things. He erases his own list, having seen Carol's milk on it. The milk stays, with its words, and whoever may read it is given them. `SECRET_30` had every device destroy them all the same, once that was settled. No library could do both. Now it
    goes by what the erasure takes away, and what it takes away nobody is shown. -/
theorem took_away_unseen (c7 : CHEAT_7 K a o L) {me : Owner} {l : List Event} (c : Calm l) {p : Part} {d i : Id} {e : Effect} (gone : TookAway K o (scene a L (L.run me l) (held a me l) p) d e i) (w : Who) (n : Nat) (x : Content) :
    L.shows (L.run me l) w p i n ≠ .says x := fun s => by
  have ⟨⟨_, on, no⟩, _⟩ := (c7 me l w p i n c).1 x s
  rcases gone with cv | ⟨_, b, iv, wi⟩
  · exact no (.inr ⟨d, cv⟩)
  · rcases on with on | on
    · exact (on.1.1.1.2 b (.inr iv)).2.1 d wi
    · exact on.2.1 ⟨b, d, .inr iv, wi⟩

/-! ## A stranger's key is a stranger's

    Mallory, whom nobody let in, signs "I let in device 13, and this is its key". Everything for Alice could be sealed for that key. And he signs that Alice's key is old, and nobody could send her anything. Now only she can say either. -/
theorem no_key_of_hers {h : List Fact} {alice : Who} {d : Device} {k : Key} (no : ∀ s, Here h s → s.who = alice → (∀ e, s.body ≠ .says (.letIn e k)) ∧ ∀ i c, s.body ≠ .says (.useOf i c k)) : ¬ OpensWith a h alice d k := fun ⟨s, hs, w, b, _⟩ =>
  b.elim (fun b => (no s hs w).1 _ b.2.2) fun ⟨_, i, c, b⟩ => (no s hs w).2 i c b

/-! ## Carol came in by Bob, and Bob is thrown out

    The word that did it says "Bob". Nobody was allowed to tell Carol. Now it is one on which her place rested. -/
def bobIn_ : Record := { name := 1, who := 0, body := .says (.give 1 .manage [] [0, 1]) }
def carolIn_ : Record := { name := 2, who := 1, under := [1], heard := [1], place := [1], body := .says (.give 2 .read [] [1, 2]) }
def bobOutAll : Record := { name := 3, who := 0, heard := [1, 2], body := .says (.stop 1 .manage []) }
theorem carol_may_know : Bears [.record bobIn_, .record carolIn_, .record bobOutAll] 2 bobOutAll :=
  .by_ 2 carolIn_ _ _ (.own 2 _ _ ⟨.tail _ (.head _), rfl⟩ rfl (.inl (.inl rfl))) ⟨.tail _ (.tail _ (.head _)), rfl⟩ (.inl rfl) rfl (.inr ⟨.manage, [], rfl⟩)

/-! ## Mallory signs as Alice

    A record names the device that signed it, and for whom. **Ranks and equals by themselves never ask whether that device is one of theirs.** `Deciding.Owned` is the law that asks. With `devices` in front of them it is kept, and Mallory is nobody. -/
def forged_ : Record := { name := 3, device := 13, who := 0, body := .does [{ does := .make 0 {} [5] }] }
/-- Alice's own device is number 1, and nobody ever let another one in. Without devices every library that keeps `MERGE_14` counts what device 13 signs for her, as long as she began the document. -/
theorem anybody_is_alice (law : a.Lawful) (b : Begins a) (m14 : MERGE_14 a L) : Acc L (L.on { device := 1, who := 0, key := 1 } [.record forged_]) forged_ := by
  have so : soloActs [.record forged_] 1 = true := by decide
  let me : Owner := { device := 1, who := 0, key := 1 }
  have ev := evidence_bundle (a := a) me [.record forged_]
  have only : ∀ r, Here (held a me [Library.bundle me [.record forged_]]) r → r = forged_ := fun r x => by have := (ev _).mp x.1; simp at this; exact this
  refine (m14 me _ forged_ (calm_bundle _ _) ⟨(ev _).mpr (.head _), rfl⟩ (fun ⟨_, e⟩ => by cases e)).2.2.2 ⟨id, fun r x n m => by rw [only r x] at m; cases m⟩ (fun y u => ?_) (by rw [stage_eq law (ev.agree _)]; exact al_good (p := 1) so law b (by decide))
  have : y = forged_ := by cases u with | self => rfl | more _ _ _ is _ => exact only _ is.1
  rw [this]; rfl
/-- By themselves neither kind of managers keeps the law, whatever is said to be somebody's secret. Every device is everybody's. -/
theorem nobody_asks_whose_device (g : Grouping) (c : Equals.Choice) (named : Who → Device → Prop) (code : List Fact → Who → Key → Prop) (no : ¬ named 0 13) : ¬ (ranks g).Owned named code ∧ ¬ (Equals.equal c).Owned named code := by
  have never : ∀ {d}, Came named code [] 0 d → d ≠ 13 := fun {d} x e => by
    subst e
    generalize q : 13 = d at x
    cases x with
    | first _ is => subst q; exact no is
    | letIn _ _ _ here => exact nomatch here.1
    | again _ _ _ here => exact nomatch here.1
  exact ⟨fun own => never (own.1 (h := []) (w := 0) (d := 13) trivial) rfl, fun own => never (own.1 (h := []) (w := 0) (d := 13) trivial) rfl⟩
/-- **With devices no library that keeps `MERGE_14` counts it**, whoever decides behind them. Nor is it refused, because Alice may still say that this device is hers. -/
theorem mallory_is_not_alice (I : a.Inner) {named : Who → Device → Prop} {secret : Who → Key} (no : ¬ named 0 13) (m14 : MERGE_14 (devices named secret a) L) (me : Owner) : ¬ Acc L (L.on me [.record forged_]) forged_ := fun yes => by
  have dl := (devices_inner named secret I).1
  have ev := evidence_bundle (a := devices named secret a) me [.record forged_]
  have only : ∀ {r}, Here [.record forged_] r → r = forged_ := fun {r} x => by have := x.1; simpa using this
  have act : ¬ forged_.isWord := fun ⟨_, e⟩ => by cases e
  have no_word : ∀ {s}, ¬ (devices named secret a).counts [.record forged_] s := fun c => by have ⟨x, w⟩ := dl.here c; rw [only x] at w; exact act w
  have good := (m14 me _ forged_ (calm_bundle _ _) ⟨(ev _).mpr (.head _), rfl⟩ act).1 yes
  rw [stage_eq dl (ev.agree _)] at good
  cases good with
  | settled _ _ li => obtain ⟨s, _, _, c, _⟩ := li; exact no_word c.1
  | fit _ _ clr =>
    rcases (devices_owned (named := named) (secret := secret) I.lawful I.free).2.1 (clr.1 .add trivial).2 with own | ⟨⟨ru, _⟩, _⟩ | ⟨s, _, _, _, _, c, _⟩
    · have two : ∀ {r}, Here (.record forged_ :: [.record forged_]) r → r = forged_ := fun {r} x => by have := x.1; simpa using this
      generalize q : forged_.device = d at own
      cases own with
      | first _ is => subst q; exact no is
      | letIn s _ _ here _ _ b => rw [two here.1] at b; cases b
      | again s _ _ here _ b => rw [two here.1] at b; cases b
    · exact ru rfl
    · exact no_word c
/-- Alice says on her first device that 13 is hers as well. -/
def herWord (k : Key) : Record := { name := 9, device := 1, who := 0, part := everywhere, body := .says (.letIn 13 k) }
/-- And she can let it in: on her first device, before she has said anything else about them, one word is enough. (`Layer4d` says it in general.) -/
theorem hers_now {named : Who → Device → Prop} {secret : Who → Key} (is : named 0 1) (k : Key) : (devices named secret a).acts [.record (herWord k)] 0 13 := by
  have only : ∀ {r}, Here [.record (herWord k)] r → r = herWord k := fun {r} x => by have := x.1; simpa using this
  have none_ : ¬ ∃ b, Mine.Begun named secret [.record (herWord k)] 0 b := fun ⟨b, t, _, _, e, _⟩ => by rw [only t.1.1] at e; cases e
  have here : At [.record (herWord k)] everywhere (herWord k) := ⟨⟨.head _, rfl⟩, rfl⟩
  have rd : Mine.Read named secret [.record (herWord k)] 0 (herWord k) := ⟨⟨⟨here, rfl, ⟨rfl, _, rfl, rfl⟩, Mine.real_on (.first 1 is) rfl⟩, fun ⟨_, _, b⟩ => by cases b⟩, .inl none_⟩
  have clean : ∀ {d n g s}, ¬ Mine.Hits (Mine.Read named secret [.record (herWord k)] 0) (Mine.Last named secret [.record (herWord k)] 0) (Mine.Theirs named secret [.record (herWord k)] 0 everywhere) d n g s := fun x => by
    have p := x.2.1; rw [only x.1.1.1.1.1] at p; rcases p with ⟨_, b⟩ | ⟨_, _, b⟩ <;> cases b
  have one : Mine.Says named secret [.record (herWord k)] 0 (Mine.Theirs named secret [.record (herWord k)] 0 everywhere) true [] 1 (some (herWord k)) none :=
    .yes [] 1 _ none ⟨none_, is⟩ (fun _ e => nomatch e) (fun s x => absurd x clean) fun s x => absurd x clean
  exact ⟨.yes [] 13 none (some (herWord k)) (.inl ⟨rd, fun l => none_ ⟨_, l.1⟩, ⟨k, rfl⟩, none_some⟩) (fun t e _ => by cases e; exact one) (fun s x => absurd x clean) fun s x => absurd x clean, fun l g => by
    obtain ⟨th, _, _, _, b, _⟩ := g; rw [only th.1.1] at b; cases b⟩
end Ecrdt.One
