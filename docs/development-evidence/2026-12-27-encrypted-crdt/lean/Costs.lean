/-! What a device may be made to keep, what limits may do, and what tidying up must say or leave alone. Costs count what is kept or sent, not seconds.
    Each requirement is followed by one version that keeps it (`_met`) and one that does not (`_broken`). -/
namespace Ecrdt.Costs

/-! ## What is kept -/

/-- One thing somebody wrote. `gone` is the day it was deleted or replaced, if it was. `settled` says that it is settled how the thing now stands, there or
    gone (`FORGET_25`). `chosen` marks what belongs to a point that the application chose to keep, and `disputed` one side of a contradiction. -/
structure Item where
  name : Nat
  author : Nat
  note : Nat := 0
  gone : Option Nat := none
  settled : Bool := false
  chosen : Bool := false
  disputed : Bool := false
  deriving DecidableEq
/-- `away` is the supported absence, for ever unless the application says how long. `undo` is the time in which a deletion can be undone, and in which
    the throwing out of all that somebody did can be taken back. Both are in days. Everything ever written in note `n` has to be kept until day `duty n`.
    No device knows the true day by itself. `today` comes from a source that the application trusts. `people` is everybody who was ever in, also those who
    are out, because the ending of their right can still be needed (FORGET-26). -/
structure Doc where
  today : Nat
  away : Option Nat := none
  undo : Nat := 7
  duty : Nat → Nat := fun _ => 0
  people : List Nat := [1]
  past : List Item
/-- Still there, or gone for no longer than so many days. -/
def recent (d : Doc) (days : Nat) (i : Item) : Bool := i.gone.all fun g => decide (d.today ≤ g + days)
def held (d : Doc) (i : Item) : Bool := decide (d.today < d.duty i.note)
/-- Whatever is shown or waits, belongs to a chosen point, is disputed or is under a duty. Whatever went so lately that it may still come back, because
    somebody undoes the deletion, or because whoever deleted it is thrown out with all they did. And whatever went within the supported absence and is not
    settled, because somebody who has not heard may still change it. An older deletion stands, even if whoever made it is thrown out. -/
def needed (d : Doc) (i : Item) : Bool :=
  i.chosen || i.disputed || held d i || recent d d.undo i || !i.settled && d.away.all fun a => recent d a i
/-- All that, and whatever else is not settled yet. Beyond the absence a device may let go of that, or wait until somebody settles it, so that late work
    meets one fate everywhere (`GO_26`). -/
def counted (d : Doc) : List Item := d.past.filter fun i => needed d i || !i.settled
/-- What a device, a relay or an archive still keeps. -/
abbrev Keeper := Doc → List Item
/-- Tidies up once more than half of what is there can go. -/
def tidy : Keeper := fun d => if d.past.length ≤ 2 * (counted d).length then d.past else counted d
/-- Many things by one person, all gone since day 0, and settled. -/
def many (c : Nat) : Doc :=
  { today := 400, away := some 30, past := (List.range (c + 1)).map fun n => { name := n, author := 1, gone := some 0, settled := true } }

/-- Everything needed is there. The whole stays within a fixed multiple of that, of what is not settled yet, and of everybody who was ever in. The multiple
    has to be published. How large it may be is for measuring. -/
def COST_3 (k : Keeper) : Prop := (∀ d, ∀ i ∈ d.past, needed d i = true → i ∈ k d) ∧
  ∃ c, ∀ d, (k d).length ≤ c * (d.people.length + (counted d).length)
theorem tidy_keeps {d : Doc} {i : Item} (m : i ∈ d.past) (h : needed d i = true) : i ∈ tidy d := by
  unfold tidy; split
  · exact m
  · exact List.mem_filter.mpr ⟨m, by simp [h]⟩
theorem COST_3_met : COST_3 tidy := ⟨fun _ _ => tidy_keeps, 2, fun d => by unfold tidy; split <;> omega⟩
/-- Keeps every letter that Mallory ever deleted, in case she is thrown out one day with all she did and they come back. All that was settled long ago. -/
theorem COST_3_broken : ¬ COST_3 fun d => d.past := fun ⟨_, c, all⟩ => by
  have few := all (many c)
  have none : counted (many c) = [] := by simp [counted, many, needed, recent, held]
  rw [none] at few; simp [many] at few; omega
/-- Keeps what is shown or went lately, and nothing else. -/
def hasty : Keeper := fun d => d.past.filter fun i => recent d d.undo i || d.away.all fun a => recent d a i
/-- The application chose to keep the contract as it stood last year. Since then every sentence has been written anew, and the old ones are gone. -/
theorem COST_3_needs_points : ¬ COST_3 hasty := fun all =>
  let old : Item := { name := 1, author := 1, gone := some 0, chosen := true }
  absurd (all.1 { today := 400, away := some 30, past := [old] } old (by simp) (by decide)) (by decide)

/-- What happens to a document on a device. It tidies up, an item is erased by a right that nothing can overturn any more, or the device's owner takes an
    item off this one device. `elsewhere` says that another honest holder is known to keep that item. -/
inductive Doing where | tidies | erases (name : Nat) | takesOff (name : Nat) (elsewhere : Bool)
/-- What has been under a duty all along is still there, exactly as it was, whatever was tidied up or erased. Only the device's owner can take it off, and
    only while another holder is known. Then it is gone from there. An erasure takes away what is under no duty. Neither touches anything else.
    Whether the other holder really has it is not looked at. -/
def FORGET_22 (left : Doc → Doing → List Item) : Prop := ∀ d,
  (∀ steps : List (Nat × Doing), ∀ i ∈ d.past, (∀ s ∈ steps, s.1 < d.duty i.note ∧ s.2 ≠ .takesOff i.name true) →
    i ∈ steps.foldl (fun past s => left { d with today := s.1, past } s.2) d.past) ∧
  ∀ n i, (i ∈ left d (.takesOff n true) ↔ i ∈ d.past ∧ i.name ≠ n) ∧ (i ∈ left d (.erases n) ↔ i ∈ d.past ∧ (i.name ≠ n ∨ held d i = true))
def dutiful (d : Doc) : Doing → List Item
  | .tidies => tidy d
  | .erases n => d.past.filter fun i => i.name ≠ n || held d i
  | .takesOff n elsewhere => d.past.filter fun i => i.name ≠ n || held d i && !elsewhere
theorem FORGET_22_met : FORGET_22 dutiful := by
  refine fun d => ⟨fun steps => ?_, fun n i => by simp [dutiful]⟩
  induction steps generalizing d with
  | nil => exact fun _ m _ => m
  | cons s steps ih =>
    intro i m h
    have ⟨soon, stays⟩ := h s List.mem_cons_self
    have duty : held { d with today := s.1 } i = true := decide_eq_true soon
    refine ih { d with today := s.1, past := dutiful { d with today := s.1 } s.2 } i ?_ fun t ht => h t (List.mem_cons_of_mem _ ht)
    show i ∈ dutiful _ s.2
    cases e : s.2 with
    | tidies => exact tidy_keeps m (by simp [needed, duty])
    | erases n => exact List.mem_filter.mpr ⟨m, by simp [duty]⟩
    | takesOff n elsewhere => refine List.mem_filter.mpr ⟨m, ?_⟩; cases elsewhere <;> simp [duty]; exact fun same => stays (by rw [e, same])
/-- One tidies up without asking about any duty. The other erases a note under legal hold as soon as it is told to. -/
theorem FORGET_22_broken : ¬ FORGET_22 (fun d x => match x with | .tidies => hasty d | x => dutiful d x) ∧
    ¬ FORGET_22 fun d x => match x with | .erases n => d.past.filter (·.name ≠ n) | x => dutiful d x := by
  let old : Item := { name := 1, author := 1, gone := some 0 }
  have (f) (all : FORGET_22 f) (x) (other : x ≠ .takesOff 1 true) :=
    (all { today := 0, away := some 30, duty := fun _ => 500, past := [old] }).1 [(100, x)] old (by simp) (by simp [other, old])
  exact ⟨fun all => absurd (this _ all .tidies (by simp)) (by decide), fun all => absurd (this _ all (.erases 1) (by simp)) (by decide)⟩
/-- Where the application set no limit, whatever a late edit could be about is still there, however long ago it went, until that is settled. -/
def FORGET_23 (k : Keeper) : Prop := ∀ d, d.away = none → ∀ i ∈ d.past, i.settled = false → i ∈ k d
theorem FORGET_23_met : FORGET_23 tidy := fun d no i m open_ => tidy_keeps m (by simp [needed, no, open_])
/-- Forgets after ninety days when nobody chose anything. -/
theorem FORGET_23_broken : ¬ FORGET_23 fun d => hasty { d with away := some (d.away.getD 90) } := fun all =>
  let note : Item := { name := 1, author := 4, gone := some 0 }
  absurd (all { today := 120, past := [note] } rfl note (by simp) rfl) (by decide)

/-! ## What is settled, and what comes too late -/

/-- Something a person did. They wrote an item, changed the item `on`, or deleted it. Replacing and erasing count as deleting here.
    `saw` is the number of the last point that they knew of. The work says so itself. If there is no such point, it waits like all that names something
    unknown, and that is left out here. -/
structure Work where
  name : Nat
  author : Nat
  saw : Nat
  on : Option Nat := none
  deletes : Bool := false
/-- What a device can hear, in any order: work, the removal of a person with all their work except what is listed, a refusal of one piece of work,
    and the word of `by_` that point `upTo` is settled. That word is about all work whose author did not know of the point, and lists what of it counts.
    It need not spell out names, as long as everybody can tell which are meant. A limit in days works through this too: once a point is older than the
    limit, somebody named settles it. That it is old enough, and that whoever removes or refuses had the right to, is taken as given.
    Bounds, conditions and closings, which can also stop work, are left out, and so is letting somebody back in. -/
inductive Heard where | did (w : Work) | remove (who : Nat) (except : List Nat) | refuse (name : Nat) | settle (by_ upTo : Nat) (lists : List Nat)
/-- Somebody who may settle, as was declared beforehand, lists this work. -/
def listed (named : Nat → Bool) (h : List Heard) (w : Work) : Bool :=
  h.any fun | .settle b upTo l => named b && decide (w.saw < upTo) && l.contains w.name | _ => false
/-- The deletion of item `n` is settled. In this world a deletion that counts stands: nobody undoes it, and nothing done at the same time wins over it. -/
def goneForGood (named : Nat → Bool) (h : List Heard) (n : Nat) : Bool :=
  h.any fun | .did d => d.deletes && d.on == some n && listed named h d | _ => false
/-- A settled point is about this work, or about the deletion of its item, and none lists it. Anybody who holds the same can check that. -/
def tooLate (named : Nat → Bool) (h : List Heard) (w : Work) : Bool := !listed named h w &&
  (w.on.any (goneForGood named h) || h.any fun | .settle b upTo _ => named b && decide (w.saw < upTo) | _ => false)
/-- A removal or a refusal speaks against it. -/
def against (h : List Heard) (w : Work) : Bool :=
  h.any fun | .remove who l => who == w.author && !l.contains w.name | .refuse n => n == w.name | _ => false
/-- `back` means that it does not count, and that its author is told and still has it. -/
inductive Fate where | counts | back | waits
  deriving DecidableEq
/-- `has` says whether this device still has an item. Two devices differ in that when one has tidied up and the other has not. -/
abbrev Judging := (named : Nat → Bool) → (has : Nat → Bool) → List Heard → Work → Fate
/-- Work goes back to its author if it comes too late, or if something speaks against it and no settled point lists it. This is so on every device, whatever
    that device still has. Neither a clock nor who has tidied up plays any part. Everything else counts, unless its item is missing and not known to be gone
    for good. Then it may wait. A member who takes late work in writes it as something new of their own. That is not late, because they know of the point.
    Work that rests on work that went back is left to RIGHTS-9. -/
def GO_26 (judge : Judging) : Prop := ∀ named has h w,
  (judge named has h w = .back ↔ tooLate named h w = true ∨ against h w = true ∧ listed named h w = false) ∧
  (judge named has h w = .waits → ∃ n, w.on = some n ∧ has n = false ∧ goneForGood named h n = false)
def judging : Judging := fun named has h w => if tooLate named h w || against h w && !listed named h w then .back
  else if w.on.all fun n => has n || goneForGood named h n then .counts else .waits
theorem GO_26_met : GO_26 judging := by
  intro named has h w; rcases w with ⟨_, _, _, _ | n, _⟩ <;> simp only [judging] <;> grind
/-- Each device goes by what it still has. Carol's deletion of card 7 is settled. Then Dave's change to the card arrives, forty days late. Alice's laptop,
    which has not tidied up yet, takes it, and Bob's phone waits for ever. Or nothing is settled, and Bob's phone sends back whatever it has no item for.
    Dave's change reached it before the card did. -/
theorem GO_26_broken : ¬ GO_26 (fun named has h w =>
    if against h w && !listed named h w then .back else if w.on.all has then .counts else .waits) ∧
    ¬ GO_26 fun named has h w => if judging named has h w = .waits then .back else judging named has h w :=
  ⟨fun all => absurd ((all (· == 1) (fun _ => true) [.did ⟨5, 3, 0, some 7, true⟩, .settle 1 1 [5]] ⟨6, 4, 0, some 7, false⟩).1.mpr (by decide)) (by decide),
   fun all => absurd ((all (· == 1) (fun _ => false) [] ⟨6, 4, 0, some 7, false⟩).1.mp (by decide)) (by decide)⟩

/-- `lists` is what a device writes when its owner settles a point. `drops` says whether it lets go of the content of item `n`. `stays` are the items that
    it must keep for another reason: a deletion can still be undone, or they are under a duty, disputed, or part of a chosen point (`COST_3`). -/
structure Settling where
  judge : Judging
  lists : (named : Nat → Bool) → List Heard → (upTo : Nat) → List Nat
  drops : (named : Nat → Bool) → List Heard → (stays : Nat → Bool) → (n : Nat) → Bool
/-- What a settled point lists never goes back, whatever was or is said against it. Short of that point removals and refusals take their effect, and the
    word of somebody who was not named settles nothing (`GO_26`). A device that settles a point lists everything older that has arrived there and that
    nothing speaks against. So nobody's work that had arrived is left out. If a cheat leaves it out all the same, it goes back to its author, who is
    told, and another who is named can still list it. If two of them settle apart, what either lists counts.
    Once the deletion of an item is settled, its content goes, unless it has to stay for another reason. Before that it does not go. So a limit in days
    needs somebody named who settles. What has gone stays deleted, whatever comes later. Left out: a change in who is
    named, and that a point has to be older than any absence the application allows. -/
def FORGET_25 (x : Settling) : Prop := GO_26 x.judge ∧ ∀ named h,
  (∀ w, listed named h w = true → ∀ later has, x.judge named has (h ++ later) w ≠ .back) ∧
  (∀ upTo n, n ∈ x.lists named h upTo ↔ ∃ w, .did w ∈ h ∧ w.name = n ∧ w.saw < upTo ∧ x.judge named (fun _ => true) h w = .counts) ∧
  ∀ stays n, (goneForGood named h n = true → stays n = false → x.drops named h stays n = true) ∧
    (x.drops named h stays n = true → stays n = false ∧
      ∀ later has, ∃ d, .did d ∈ h ∧ d.deletes = true ∧ d.on = some n ∧ x.judge named has (h ++ later) d = .counts)
def settling : Settling := ⟨judging,
  fun named h upTo => h.filterMap fun | .did w => if w.saw < upTo ∧ judging named (fun _ => true) h w = .counts then some w.name else none | _ => none,
  fun named h stays n => goneForGood named h n && !stays n⟩
theorem listed_on {named h w} (l : listed named h w = true) (later) : listed named (h ++ later) w = true := by
  unfold listed at *; rw [List.any_append, l, Bool.true_or]
theorem FORGET_25_met : FORGET_25 settling := by
  refine ⟨GO_26_met, fun named h => ⟨fun w l later has => ?_, fun upTo n => ?_, fun stays n => ⟨fun a b => by simp [settling, a, b], fun a => ?_⟩⟩⟩
  · simp only [settling, judging, tooLate, listed_on l]; grind
  · simp only [settling, List.mem_filterMap]
    constructor
    · rintro ⟨x, m, e⟩; cases x <;> simp at e; exact ⟨_, m, e.2, e.1⟩
    · rintro ⟨w, m, e, r⟩; exact ⟨_, m, by simp [r, e]⟩
  · simp only [settling, Bool.and_eq_true, Bool.not_eq_true'] at a
    refine ⟨a.2, fun later has => ?_⟩
    obtain ⟨x, m, a⟩ := List.any_eq_true.mp a.1
    cases x <;> simp at a
    rename_i d
    have gone : goneForGood named (h ++ later) n = true :=
      List.any_eq_true.mpr ⟨_, List.mem_append_left _ m, by simp [a.1.1, a.1.2, listed_on a.2]⟩
    exact ⟨d, m, a.1.1, a.1.2, by simp [settling, judging, tooLate, listed_on a.2, a.1.2, gone]⟩
/-- Lets a removal reach behind the point. Bob erased an address, and that is settled. Then a removal of Bob arrives, which Alice made two years ago
    before she fell silent. It takes back his erasure, and the address is on the page again wherever it is still kept. -/
theorem FORGET_25_broken : ¬ FORGET_25 { settling with judge := fun named has h w => if against h w then .back else judging named has h w } := fun all =>
  absurd ((all.2 (· == 9) [.did ⟨5, 2, 0, some 7, true⟩, .settle 9 1 [5]]).1 ⟨5, 2, 0, some 7, true⟩ (by decide) [.remove 2 []] fun _ => true) (by decide)
/-- Lets anybody settle. Mallory settles a point and lists only her own work. -/
theorem FORGET_25_needs_names : ¬ FORGET_25 { settling with judge := fun _ => judging fun _ => true } := fun all =>
  absurd ((all.1 (· == 9) (fun _ => true) [.settle 6 1 []] ⟨5, 2, 0, none, false⟩).1.mp (by decide)) (by decide)
/-- Settles without listing anything. All that anybody wrote before goes back to its author. -/
theorem FORGET_25_needs_a_list : ¬ FORGET_25 { settling with lists := fun _ _ _ => [] } := fun all =>
  absurd (((all.2 (· == 9) [.did ⟨5, 2, 0, none, false⟩]).2.1 1 5).mpr ⟨⟨5, 2, 0, none, false⟩, by simp, rfl, by decide, by decide⟩) (by simp)

/-- What a device has: a thing somebody wrote, called `n`, with the endings of a right that its author had heard of. The signed ending called `n`. The word
    of `by_` that all on a list is settled, writing and endings alike (`FORGET_25`). Or somebody's word that an ending called `n` was once here. -/
inductive Kept where | thing (n : Nat) (names : List Nat) | ending (n : Nat) | settled (by_ : Nat) (lists : List Nat) | wasHere (by_ n : Nat)
  deriving DecidableEq
/-- Somebody who may settle, as was declared beforehand, has listed it. -/
def isSettled (named : Nat → Bool) (h : List Kept) (n : Nat) : Bool := h.any fun | .settled b l => named b && l.contains n | _ => false
/-- `opens` says whether a device that has `h` opens the thing `n`, which names these endings. `tidy` is what is left there after tidying up. -/
structure Endings where
  opens : (named : Nat → Bool) → List Kept → (n : Nat) → (names : List Nat) → Bool
  tidy : (named : Nat → Bool) → List Kept → List Kept
/-- A thing opens where every ending that it names is here, or where it and that ending are both settled. Nobody else's word does instead. An ending stays
    until it is settled and so is everything here that names it, and then it goes. Everything else stays, also the word that they are settled, and nothing is
    added. So what opened on a device before it tidied up opens afterwards, for a newcomer too who is given only what is left there. The same is true of
    settled things that come later. One that is not settled opens only if whoever brings it brings the ending too. Left out: that whoever settles says who
    is in by then, so that a newcomer need not hear of that ending, and that what is sealed later names this word and not the endings. That news which
    nobody can find is no longer awaited, which is GO_14 in `Managers`. And that an ending may have to stay for its own sake, as one side of a
    contradiction. -/
def FORGET_26 (x : Endings) : Prop := ∀ named h, let left := x.tidy named h
  (∀ n names, x.opens named h n names = true ↔ ∀ m ∈ names, .ending m ∈ h ∨ isSettled named h n = true ∧ isSettled named h m = true) ∧
  (∀ k, k ∈ left ↔ k ∈ h ∧ ∀ m, k = .ending m → isSettled named h m = false ∨ ∃ n names, .thing n names ∈ h ∧ m ∈ names ∧ isSettled named h n = false) ∧
  ∀ n names, .thing n names ∈ h ∨ isSettled named h n = true → x.opens named h n names = true → ∀ more, x.opens named (left ++ more) n names = true
def opening (named : Nat → Bool) (h : List Kept) (n : Nat) (names : List Nat) : Bool :=
  names.all fun m => h.contains (.ending m) || isSettled named h n && isSettled named h m
def endings : Endings := ⟨opening, fun named h => h.filter fun
  | .ending m => !isSettled named h m || h.any fun | .thing n names => names.contains m && !isSettled named h n | _ => false
  | _ => true⟩
theorem FORGET_26_met : FORGET_26 endings := by
  intro named h left
  have opens : ∀ h n names, opening named h n names = true ↔ ∀ m ∈ names, .ending m ∈ h ∨ isSettled named h n = true ∧ isSettled named h m = true := by
    simp [opening]
  have goes : ∀ k, k ∈ left ↔ k ∈ h ∧ ∀ m, k = .ending m → isSettled named h m = false ∨ ∃ n names, .thing n names ∈ h ∧ m ∈ names ∧ isSettled named h n = false := by
    refine fun k => List.mem_filter.trans (and_congr Iff.rfl ?_)
    cases k <;> simp
    refine or_congr Iff.rfl ⟨fun ⟨x, i, e⟩ => ?_, fun ⟨n, names, i, a, b⟩ => ⟨_, i, by simp [a, b]⟩⟩
    cases x <;> simp at e; exact ⟨_, _, i, e.1, e.2⟩
  have still : ∀ {n}, isSettled named h n = true → ∀ more, isSettled named (left ++ more) n = true := fun a more => by
    obtain ⟨x, i, e⟩ := List.any_eq_true.mp a
    exact List.any_eq_true.mpr ⟨x, List.mem_append.mpr (.inl ((goes x).mpr ⟨i, fun m j => by simp [j] at e⟩)), e⟩
  refine ⟨opens h, goes, fun n names i a more => (opens _ n names).mpr fun m mn => ?_⟩
  have stays : .ending m ∈ h → (isSettled named h m = false ∨ isSettled named h n = false) → .ending m ∈ left ++ more := fun e o =>
    List.mem_append.mpr (.inl ((goes _).mpr ⟨e, fun _ j => by cases j; exact o.imp_right fun o => ⟨n, names, i.resolve_right (by simp [o]), mn, o⟩⟩))
  cases sm : isSettled named h m <;> cases sn : isSettled named h n <;> have := (opens h n names).mp a m mn <;> grind
/-- One tidies old endings away and only says that they were here. Dana joins through that phone, and two years of notes stay closed to her. The other
    takes such a word from anybody. Mallory, 6, says that an ending was here which never existed, and Dana alone reads Mallory's note. -/
theorem FORGET_26_broken : ¬ FORGET_26 { endings with tidy := fun _ h => h.map fun | .ending n => .wasHere 1 n | x => x } ∧
    ¬ FORGET_26 { endings with opens := fun named h n names => names.all fun m => opening named h n [m] || h.any fun | .wasHere _ k => k == m | _ => false } :=
  ⟨fun all => absurd (((all (· == 0) [.ending 3]).2.1 (.ending 3)).mpr ⟨by simp, fun m e => by cases e; exact .inl (by decide)⟩) (by simp),
   fun all => absurd (((all (· == 0) [.wasHere 6 3, .thing 4 [3]]).1 4 [3]).mp (by decide)) (by simp [isSettled])⟩
/-- Asks only about the ending. The removal of Bob is settled, and Carol, who was away, has just sent a note that names it. Dana can never open that. -/
theorem FORGET_26_needs_both : ¬ FORGET_26 { endings with tidy := fun named h => h.filter fun | .ending m => !isSettled named h m | _ => true } := fun all =>
  absurd (((all (· == 0) [.ending 3, .settled 0 [3], .thing 4 [3]]).2.1 (.ending 3)).mpr
    ⟨by simp, fun m e => by cases e; exact .inr ⟨4, [3], by simp, by simp, by decide⟩⟩) (by decide)
/-- Tidies the word away as well, as soon as nothing here is about it. The removal of Bob, 3, and Carol's note, 4, are settled. Dave's phone lets go of
    both the removal and the word. Then somebody who was away brings Carol's note, and it never opens there. -/
theorem FORGET_26_needs_the_word : ¬ FORGET_26 { endings with tidy := fun named h => (endings.tidy named h).filter fun
    | .settled _ l => h.any fun | .thing n names => l.contains n || names.any l.contains | _ => false
    | _ => true } := fun all =>
  absurd ((all (· == 0) [.ending 3, .settled 0 [3, 4]]).2.2 4 [3] (.inr (by decide)) (by decide) [.thing 4 [3]]) (by decide)
/-- Keeps every ending for good, whatever is settled. -/
theorem FORGET_26_needs_an_end : ¬ FORGET_26 { endings with tidy := fun _ h => h } := fun all => by
  have := (((all (· == 0) [.ending 3, .settled 0 [3]]).2.1 (.ending 3)).mp (by simp)).2 3 rfl; simp [isSettled] at this

/-! ## What one person can make others keep -/

/-- What may come once all that person `w` did is thrown out: a thing arrives, perhaps not for the first time, and within its author's bound.
    Somebody entitled to took the throwing out back on day `made`, which everybody can check. Or `w` is given a right to write again. -/
inductive Coming where | comes (i : Item) | takenBack (made : Nat) | allowed
/-- What a device has: whether the work of `w` is still out, and the things it keeps. It remembers nothing else. -/
structure After where (out : Bool) (kept : List Item)
/-- `clear` is what a device keeps at first, and `next` what becomes of it when something comes on some day. `last` is the last day for taking it back. -/
structure Clearing where
  clear : (w : Nat) → Doc → List Item
  next : (w last : Nat) → (duty : Nat → Nat) → After → Nat × Coming → After
/-- Somebody took it back by the last day. -/
def inTime (last : Nat) (l : List (Nat × Coming)) : Bool := l.any fun c => match c.2 with | .takenBack made => decide (made ≤ last) | _ => false
/-- All that `w` did is thrown out, except what is settled, which here stands for all that RIGHTS-37 lets stay. Until the last day somebody can take that
    back. Whoever hears of it by then still has everything of theirs that was shown. Whoever hears of it later keeps what of theirs arrives from then on,
    and has to fetch the rest again. If nobody took it back in time, nothing of theirs is left once something comes after the last day, except what is
    still under a duty. Nothing brings it back then: not an old thing that arrives again, not a wish made too late, and not a new right for `w`.
    What is under a duty stays, whoever wrote it. What others wrote stays, and so does what they bring later. So somebody who has a copy can add it as
    something new of their own. Whatever by `w` first arrives after they were let back in is left open.
    This is about what is kept, and not about what shows. -/
def COST_6 (x : Clearing) : Prop := ∀ w d earlier (latest : Nat × Coming), let last := d.today + d.undo; let all := earlier ++ [latest]
  let kept := (all.foldl (x.next w last d.duty) ⟨true, x.clear w d⟩).kept; let out (i : Item) := i.author = w ∧ i.settled = false
  last < latest.1 →
  (inTime last all = false → ∀ i ∈ kept, out i → (i ∈ d.past ∨ ∀ c ∈ all, c.2 ≠ .allowed) → latest.1 < d.duty i.note) ∧
  ∀ i, (i ∈ d.past → (∀ c ∈ all, c.1 < d.duty i.note) → i ∈ kept) ∧
    ∀ before after, all = before ++ after → (i ∈ d.past ∧ (∀ c ∈ before, c.1 ≤ last) ∨ ∃ c ∈ after, c.2 = .comes i) → i.gone = none →
      inTime last before = true ∨ ¬ out i → i ∈ kept
/-- Hides the work until the last day, and then drops it, with whatever more of it arrives. Whoever is let back in gets a new number. -/
def clearing : Clearing := ⟨fun _ => counted, fun w last duty a c =>
  let out := a.out && !inTime last [c]
  let kept := match c.2 with | .comes i => i :: a.kept | _ => a.kept
  ⟨out, if out && decide (last < c.1) then kept.filter fun i => i.author ≠ w || i.settled || decide (c.1 < duty i.note) else kept⟩⟩
theorem stays {w last duty i} : ∀ (l : List (Nat × Coming)) (a : After), i ∈ a.kept ∨ (∃ c ∈ l, c.2 = .comes i) →
    ¬ (i.author = w ∧ i.settled = false) ∨ a.out = false ∨ (∀ c ∈ l, c.1 ≤ last) ∨ (∀ c ∈ l, c.1 < duty i.note) →
    i ∈ (l.foldl (clearing.next w last duty) a).kept := by
  intro l; induction l with
  | nil => simp
  | cons c l ih => intro a m why; refine ih _ ?_ ?_ <;> simp only [clearing] <;> grind
theorem out_after {w last duty} : ∀ (l : List (Nat × Coming)) (a : After), (l.foldl (clearing.next w last duty) a).out = (a.out && !inTime last l) := by
  intro l; induction l with
  | nil => simp [inTime]
  | cons c l ih => intro a; rw [List.foldl_cons, ih]; simp [clearing, inTime, Bool.and_assoc]
theorem COST_6_met : COST_6 clearing := by
  intro w d earlier latest last all kept out after
  refine ⟨fun no i m o _ => ?_, fun i => ⟨fun m duty => ?_, fun before later split there shown why => ?_⟩⟩
  · have still := out_after (w := w) (last := last) (duty := d.duty) all ⟨true, clearing.clear w d⟩
    simp only [kept, all, List.foldl_append, List.foldl_cons, List.foldl_nil] at m still no
    revert m still; generalize earlier.foldl _ _ = a; intro m still
    simp only [clearing, no] at m still; grind
  · have h : held d i = true := decide_eq_true (by have := duty latest (by simp [all]); omega)
    exact stays all _ (.inl (List.mem_filter.mpr ⟨m, by simp [needed, h]⟩)) (.inr (.inr (.inr duty)))
  · have here (m : i ∈ d.past) : i ∈ counted d := List.mem_filter.mpr ⟨m, by simp [needed, recent, shown]⟩
    simp only [kept, split, List.foldl_append]
    refine stays later _ (there.imp_left fun ⟨m, early⟩ => stays before _ (.inl (here m)) (.inr (.inr (.inl early)))) (why.symm.imp id fun back => .inl ?_)
    simp [out_after, back]
/-- One never shows Mallory's ten million comments again, and goes on carrying them. The next drops everything at once. Bob was thrown out by mistake, and
    a minute later nothing of his is left to bring back. The last goes by the day on which it hears of something. Alice took it back on day 6, in time.
    Carol's phone was off and hears of that on day 9. From then on it throws out Bob's work whenever it arrives, and hers is the only page without it. -/
theorem COST_6_broken : ¬ COST_6 { clearing with next := fun _ _ _ a c => match c.2 with | .comes i => { a with kept := i :: a.kept } | _ => a } ∧
    ¬ COST_6 { clearing with clear := fun w d => (counted d).filter fun i => i.author ≠ w || held d i } ∧
    ¬ COST_6 ⟨clearing.clear, fun w last duty a c => clearing.next w last duty a (c.1, match c.2 with | .takenBack _ => .takenBack c.1 | e => e)⟩ := by
  let old : Item := { name := 1, author := 2 }
  have (x) (all : COST_6 x) (l e) := all 2 { today := 0, past := [old] } l e
  exact ⟨fun all => absurd ((this _ all [] (8, .allowed) (by decide)).1 (by decide) old (by decide) (by decide) (.inl (by simp))) (by decide),
    fun all => absurd (((this _ all [(1, .takenBack 1)] (8, .allowed) (by decide)).2 old).2 [(1, .takenBack 1)] _ rfl (.inl (by simp)) rfl (by decide)) (by decide),
    fun all => absurd (((this _ all [(9, .takenBack 6)] (10, .comes old) (by decide)).2 old).2 [(9, .takenBack 6)] _ rfl (.inr (by simp)) rfl (by decide)) (by decide)⟩

/-- Something a participant sent in one part, accepted or waiting. `count` is how many things its author had sent in that part before it. The thing says so
    itself. What somebody brings in from another part is a thing of theirs, whoever made it (`MOVE_4`). -/
structure Sent where (author part count name : Nat)
  deriving DecidableEq
/-- What reached a device: a thing somebody sent, or the word of `by_` that up to `most` things by `who` may be stored in a part. -/
inductive Arrived where | thing (i : Sent) | raise (by_ who part most : Nat)
  deriving DecidableEq
def sentBy (w p : Nat) (h : List Arrived) : List Sent := h.filterMap fun | .thing i => if i.author = w ∧ i.part = p then some i else none | .raise .. => none
/-- The bound for `w` in part `p`: what was declared there for everybody, or the most that somebody who may manage that part has allowed them, if that is more. -/
def bound (manages : (who part : Nat) → Bool) (declared : (part : Nat) → Nat) (h : List Arrived) (w p : Nat) : Nat :=
  h.foldr (fun | .raise v who part most, n => if manages v p && who == w && part == p then max most n else n | .thing _, n => n) (declared p)
/-- `fits` says whether a device stores a thing that reached it, given all that did. What does not fit goes back to its author.
    `warns` says whether an author who has sent `made` things in a part, and has the bound `most` there, is told that it is nearly full. -/
structure Bounding where
  fits : (manages : (who part : Nat) → Bool) → (declared : (part : Nat) → Nat) → List Arrived → Sent → Bool
  warns : (most made : Nat) → Bool
/-- No more of anybody's things fit in a part than their bound there, however those are numbered. If an author numbers one by one, exactly the first ones
    fit, up to the bound. What fits still fits when a bound is raised, when others send anything, when its author sends later things there, and whatever its
    author does in another part. And what fits follows from what its author sent in that part and from their bound there, and from nothing else. So whatever
    came first, somebody who may read one part and somebody who may read two store the same of it, and an edit that others wait for is not shut out by them.
    An author is warned when only one more thing fits, and not while less than half of the bound is used.
    What one person can cost in all is the sum over the parts that they may change. That whoever gives a right gets to see that sum is asked nowhere yet.
    Nothing is tidied up, settled or called final here, so no room becomes free, and who may manage does not change. Two devices of one person that are
    apart can give one number twice, and so can a cheat. Then things of theirs that fitted can be pushed out by others of theirs, the same ones everywhere. -/
def COST_5 (b : Bounding) : Prop :=
  (∀ most made, (most ≤ made + 1 → b.warns most made = true) ∧ (2 * (made + 1) ≤ most → b.warns most made = false)) ∧
  ∀ manages declared h, (∀ w p, ∀ l : List Sent, l.Nodup → (∀ i ∈ l, i ∈ sentBy w p h ∧ b.fits manages declared h i = true) →
      l.length ≤ bound manages declared h w p) ∧
    ∀ i ∈ sentBy i.author i.part h, let most := bound manages declared h i.author i.part
      (i.count < most → ∀ l : List Sent, (∀ j ∈ sentBy i.author i.part h, j ∈ l) → l.length ≤ most → b.fits manages declared h i = true) ∧
      (b.fits manages declared h i = true → i.count < most ∧
        ∀ k, (∀ x ∈ h, x ∈ k) → (∀ j ∈ sentBy i.author i.part k, j ∈ sentBy i.author i.part h ∨ i.count < j.count) →
          b.fits manages declared k i = true) ∧
      ∀ k, (∀ j, j ∈ sentBy i.author i.part h ↔ j ∈ sentBy i.author i.part k) → bound manages declared k i.author i.part = most →
        b.fits manages declared h i = b.fits manages declared k i
/-- The things by the same author in the same part that come before it, each once. Between two with one number the name decides. -/
def ahead (h : List Arrived) (i : Sent) : List Sent :=
  ((sentBy i.author i.part h).foldr List.insert []).filter fun j => j.count < i.count ∨ j.count = i.count ∧ j.name < i.name
def bounding : Bounding := ⟨fun manages declared h i => let most := bound manages declared h i.author i.part; decide (i.count < most ∧ (ahead h i).length < most),
  fun most made => decide (most < 2 * (made + 1))⟩
theorem mem_ahead {h : List Arrived} {i j : Sent} :
    j ∈ ahead h i ↔ j ∈ sentBy i.author i.part h ∧ (j.count < i.count ∨ j.count = i.count ∧ j.name < i.name) := by
  have : ∀ l : List Sent, j ∈ l.foldr List.insert [] ↔ j ∈ l := by intro l; induction l <;> simp_all
  simp [ahead, this]
theorem ahead_once (h : List Arrived) (i : Sent) : (ahead h i).Nodup := by
  have : ∀ l : List Sent, (l.foldr List.insert []).Nodup := by intro l; induction l <;> grind [List.insert]
  exact List.filter_sublist.nodup (this _)
theorem last_of : ∀ l : List Sent, l ≠ [] →
    ∃ m ∈ l, ∀ j ∈ l, j.author = m.author → j.part = m.part → j = m ∨ j.count < m.count ∨ j.count = m.count ∧ j.name < m.name := by
  intro l; induction l with
  | nil => simp
  | cons x l ih =>
    intro _
    by_cases e : l = []
    · subst e; exact ⟨x, by simp, by simp⟩
    · obtain ⟨m, hm, all⟩ := ih e
      by_cases o : x.author = m.author ∧ x.part = m.part ∧ (m.count < x.count ∨ m.count = x.count ∧ m.name < x.name)
      · exact ⟨x, List.mem_cons_self, by grind⟩
      · refine ⟨m, List.mem_cons_of_mem _ hm, fun j hj a p => ?_⟩
        rcases List.mem_cons.mp hj with rfl | hj
        · rcases j with ⟨a1, p1, c1, n1⟩; rcases m with ⟨a2, p2, c2, n2⟩; simp at *; omega
        · exact all j hj a p
theorem bound_grows {manages declared h k w p} (sub : ∀ x ∈ h, x ∈ k) : bound manages declared h w p ≤ bound manages declared k w p := by
  have up : ∀ (l : List Arrived) n, bound manages declared l w p ≤ n ↔
      declared p ≤ n ∧ ∀ v most, .raise v w p most ∈ l → manages v p = true → most ≤ n := by
    intro l n; induction l with
    | nil => simp [bound]
    | cons x l ih => unfold bound at ih ⊢; cases x <;> grind
  have := (up k _).mp (Nat.le_refl _)
  exact (up h _).mpr ⟨this.1, fun v most m => this.2 v most (sub _ m)⟩
theorem COST_5_met : COST_5 bounding := by
  refine ⟨fun most made => ⟨fun le => decide_eq_true (by omega), fun le => decide_eq_false (by omega)⟩,
    fun manages declared h => ⟨fun w p l once all => ?_, fun i m => ⟨?_, ?_, fun k sent same => ?_⟩⟩⟩
  · by_cases e : l = []
    · simp [e]
    have ⟨m, hm, top⟩ := last_of l e
    have mine : ∀ j ∈ l, j.author = w ∧ j.part = p := fun j hj => by have := (all j hj).1; simp [sentBy] at this; grind
    have few := (of_decide_eq_true (all m hm).2).2
    have := (once.erase m).length_le_of_subset (l₂ := ahead h m) fun j hj => by
      have ⟨ne, hj⟩ := once.mem_erase_iff.mp hj
      have ⟨a, b⟩ := mine m hm; have ⟨c, d⟩ := mine j hj
      exact mem_ahead.mpr ⟨by rw [a, b]; exact (all j hj).1, (top j hj (c.trans a.symm) (d.trans b.symm)).resolve_left ne⟩
    rw [List.length_erase_of_mem hm] at this; rw [(mine m hm).1, (mine m hm).2] at few; omega
  · intro low l cover short
    refine decide_eq_true ⟨low, Nat.lt_of_lt_of_le ?_ short⟩
    have : (i :: ahead h i).Nodup := List.nodup_cons.mpr ⟨fun m => by have := (mem_ahead.mp m).2; omega, ahead_once h i⟩
    exact this.length_le_of_subset fun j hj => cover j ((List.mem_cons.mp hj).elim (· ▸ m) fun hj => (mem_ahead.mp hj).1)
  · intro fits
    have ⟨low, few⟩ := of_decide_eq_true fits
    refine ⟨low, fun k sub extra => have up := bound_grows sub
      decide_eq_true ⟨Nat.lt_of_lt_of_le low up, Nat.lt_of_lt_of_le (Nat.lt_of_le_of_lt ?_ few) up⟩⟩
    refine (ahead_once k i).length_le_of_subset fun j hj => ?_
    have ⟨a, b⟩ := mem_ahead.mp hj
    exact mem_ahead.mpr ⟨(extra j a).resolve_right (by omega), b⟩
  · have sent (j) : j ∈ ahead h i ↔ j ∈ ahead k i := by simp only [mem_ahead, sent]
    have : (ahead h i).length = (ahead k i).length := Nat.le_antisymm ((ahead_once h i).length_le_of_subset fun j m => (sent j).mp m)
      ((ahead_once k i).length_le_of_subset fun j m => (sent j).mpr m)
    simp only [bounding, same, this]
/-- Takes what comes first, until the bound is full. -/
def firstCome (manages : (who part : Nat) → Bool) (declared : (part : Nat) → Nat) (h : List Arrived) (i : Sent) : Bool :=
  ((sentBy i.author i.part h).reverse.take (bound manages declared h i.author i.part)).contains i
/-- The same thing, as if it were in part `p`. -/
def Arrived.within (p : Nat) : Arrived → Arrived | .thing i => .thing { i with part := p } | .raise v w _ most => .raise v w p most
/-- One takes whatever is valid, and Mallory's ten million comments all are. With the next, Mallory has room for one more, and sends one comment to
    Alice and another to Bob. Alice keeps the one, Bob keeps the other, and neither ever changes. The last has one count for the whole document. Mallory
    has room for one thing, and gives one number to a thing in each of two parts. Alice may read both parts, and keeps only one of the two. Dana may read
    only the part of the other one, and keeps that. They differ for ever. -/
theorem COST_5_broken : ¬ COST_5 { bounding with fits := fun _ _ _ _ => true } ∧ ¬ COST_5 { bounding with fits := firstCome } ∧
    ¬ COST_5 { bounding with fits := fun manages declared h i => bounding.fits manages declared (h.map (·.within i.part)) i } := by
  let a : Sent := ⟨5, 0, 0, 1⟩
  let b : Sent := ⟨5, 0, 0, 2⟩
  let other : Sent := ⟨5, 1, 0, 1⟩
  have (b) (all : COST_5 b) (h) := all.2 (fun _ _ => false) (fun _ => 1) h
  refine ⟨fun all => absurd ((this _ all [.thing b, .thing a]).1 5 0 [b, a] (by decide) (by decide)) (by decide),
    fun all => absurd (((this _ all [.thing b, .thing a]).2 a (by decide)).2.1 (by decide) |>.2 [.thing a, .thing b] (by decide) (by decide)) (by decide),
    fun all => absurd (((this _ all [.thing b, .thing other]).2 b (by decide)).2.2 [.thing b] (fun _ => Iff.rfl) rfl) (by decide)⟩

/-! ## Size and limits -/

/-- A letter, with the numbers its author sent to say where it goes. All names have the same size. -/
structure Letter where (name : Nat) (place : List Nat)
  deriving DecidableEq
/-- `say x` is what is sent to put a new letter after `x`, and `find` is how others read that. -/
structure Pointing where (say : Letter → List Nat) (find : List Letter → List Nat → Option Letter)
/-- The `k`th letter that others type after `x`, each after the one before. -/
def later (p : Pointing) (x : Letter) : Nat → Letter
  | 0 => x
  | k + 1 => ⟨(later p x k).name + 1, p.say (later p x k)⟩
/-- Others can tell which letter is meant. Whatever the letter `x` is like, each later one takes at most a fixed amount more than it would
    after any other letter `y`. -/
def COST_8 (p : Pointing) : Prop := (∀ doc, (∀ a ∈ doc, ∀ b ∈ doc, a.name = b.name → a = b) → ∀ x ∈ doc, p.find doc (p.say x) = some x) ∧
  ∃ c, ∀ x y k, (p.say (later p x k)).length ≤ (p.say (later p y k)).length + c
theorem COST_8_met : COST_8 ⟨fun x => [x.name], fun doc s => doc.find? fun x => s = [x.name]⟩ := by
  refine ⟨fun doc one x m => ?_, 0, fun _ _ _ => Nat.le_refl _⟩
  show (doc.find? fun y => [x.name] = [y.name]) = some x
  cases h : doc.find? fun y => [x.name] = [y.name] with
  | none => exact absurd (List.find?_eq_none.mp h x m) (by simp)
  | some y => rw [one x m y (List.mem_of_find?_eq_some h) (by simpa using List.find?_some h)]
/-- Repeats the whole place of the letter before. -/
theorem COST_8_broken : ¬ COST_8 ⟨fun x => x.place ++ [x.name], fun doc s => doc.find? fun x => s = x.place ++ [x.name]⟩ := fun ⟨_, c, all⟩ => by
  have := all ⟨1, List.replicate (c + 1) 0⟩ ⟨1, []⟩ 0
  simp [later] at this; omega

inductive Way where | opening | joining | recovering | exporting
/-- An edit is given by its size. Its author is still within their own bound (`COST_5`). `take` says whether one more is added, and `read` gives the
    document, if it can be read. -/
structure Handling where (take : List Nat → Nat → Bool) (read : Way → List Nat → Option (List Nat))
/-- The document after these edits have arrived, the latest first. -/
def grown (v : Handling) : List Nat → List Nat
  | [] => []
  | e :: before => if v.take (grown v before) e then e :: grown v before else grown v before
/-- Whatever has arrived, the document can be read in every way, and an edit of size 1 is still taken. Nothing is said about age. -/
def COST_11 (v : Handling) : Prop := ∀ arrived, (∀ way, v.read way (grown v arrived) = some (grown v arrived)) ∧ v.take (grown v arrived) 1 = true
/-- Takes edits up to 100, and reads any document made of such edits. -/
def piecemeal : Handling := ⟨fun _ e => decide (e ≤ 100), fun _ doc => if ∀ e ∈ doc, e ≤ 100 then some doc else none⟩
theorem COST_11_met : COST_11 piecemeal := by
  refine fun arrived => ⟨fun _ => ite_eq_left ?_, rfl⟩
  induction arrived with
  | nil => simp [grown]
  | cons a before ih =>
    unfold grown; split
    · exact List.forall_mem_cons.mpr ⟨of_decide_eq_true ‹_›, ih⟩
    · exact ih
/-- Takes edits up to 100, and reads no document over 150. -/
theorem COST_11_broken : ¬ COST_11 ⟨fun _ e => decide (e ≤ 100), fun _ doc => if doc.sum ≤ 150 then some doc else none⟩ := fun all =>
  absurd ((all [100, 100]).1 .opening) (by decide)

/-- What an edit is measured by. -/
inductive Measure where | letters | names | depth
  deriving DecidableEq
/-- `memory` is the device's own. The answer is `none`, or a limit and how far the edit is over it. -/
abbrev Gate := (limits : Measure → Nat) → (memory : Nat) → (edit : Measure → Nat) → Option (Measure × Nat)
def gate : Gate := fun limits _ edit => [.letters, .names, .depth].findSome? fun m => if limits m < edit m then some (m, edit m - limits m) else none
/-- Two devices give the same answer. They take what is within every limit and nothing else, and what they say of a limit is true. -/
def COST_12 (g : Gate) : Prop := ∀ limits edit phone laptop, g limits phone edit = g limits laptop edit ∧
  (g limits phone edit = none ↔ ∀ m, edit m ≤ limits m) ∧ ∀ m over, g limits phone edit = some (m, over) → 0 < over ∧ edit m = limits m + over
theorem COST_12_met : COST_12 gate := by
  refine fun limits edit _ _ => ⟨rfl, ⟨fun h m => ?_, fun h => List.findSome?_eq_none_iff.mpr fun m _ => ite_eq_right (Nat.not_lt.mpr (h m))⟩, fun m over h => ?_⟩
  · have := List.findSome?_eq_none_iff.mp h m (by cases m <;> simp)
    exact Nat.not_lt.mp fun c => by simp [c] at this
  · obtain ⟨n, _, e⟩ := List.exists_of_findSome?_eq_some h
    split at e <;> cases e; omega
/-- A device with less memory allows less. -/
theorem COST_12_broken : ¬ COST_12 fun limits memory edit => gate (fun m => min (limits m) memory) memory edit := fun all =>
  absurd (all (fun _ => 10) (fun _ => 6) 4 100).1 (by decide)

/-! ## Clocks and old forms -/

/-- Something that may be shown or accepted from one day on, and perhaps only until another. -/
structure Timed where (first : Nat := 0) (last : Option Nat := none)
def Timed.due (x : Timed) (day : Nat) : Bool := decide (x.first ≤ day) && x.last.all fun l => decide (day ≤ l)
/-- `source` is the day according to a source of time that the application trusts, if it answered. `own` says that this is about showing something,
    and that the application lets the device go by its own clock for that, while the source is silent. -/
abbrev Timing := (own : Bool) → (clock : Nat) → (source : Option Nat) → Timed → Bool
/-- With the source, the answer is that of a right clock. Without it, whatever is accepted would be accepted under a right clock too, and something
    without any days always is. So nothing that has a last day is accepted until the source answers, and nothing is shown either, unless the
    application said that the device may go by its own clock. Then a teacher on a plane can read notes that have months to go. -/
def COST_18 (t : Timing) : Prop := ∀ clock today x, (∀ own, t own clock (some today) x = x.due today) ∧
  (t false clock none x = true → x.due today = true) ∧ t false clock none {} = true ∧ t true clock none x = x.due clock
theorem COST_18_met : COST_18 fun own clock source x => match source with
    | some day => x.due day
    | none => if own then x.due clock else x.first == 0 && x.last.isNone :=
  fun _ today x => ⟨fun _ => rfl, fun h => by simp at h; simp [Timed.due, h.1, h.2], rfl, rfl⟩
/-- Always goes by the device's clock. -/
theorem COST_18_broken : ¬ COST_18 fun _ clock _ x => x.due clock := fun all => absurd ((all 400 35 { first := 40 }).2.1 (by decide)) (by decide)

/-- One look at the time: what the device's own clock says, and the day according to a source of time that the application trusts, if it answered. -/
structure Look where (clock : Nat) (source : Option Nat)
/-- The days that the source gave. -/
def said (looks : List Look) : List Nat := looks.filterMap (·.source)
inductive Left where | shown | hidden | gone
  deriving DecidableEq
/-- What is left of some content on a device after these looks at the time, the latest first. The content should last no longer than day `last`, and a
    duty keeps it until day `duty`. The device goes by nothing else, because it has heard from nobody. -/
abbrev Lasting := (last duty : Nat) → List Look → Left
/-- Once the source gives a day on which the time is up and no duty is left, the content is gone for good. Until then it is never destroyed, whatever
    the device's own clock says. Once the source has said that its time is up, it is not shown again, even while a duty keeps it. While the source is
    silent, it is not shown if the device's own clock says that its time is up. While the source says that there is time, it is shown.
    No device knows the true time. If the source never answers, the content stays on the device and is hidden.
    When the source is silent and the device's own clock says that there is time, whether it is shown is for the application to say (`COST_18`).
    All of this goes for its author's device as well. It is about the content. That there was an item, and where, may stay. -/
def FORGET_24 (v : Lasting) : Prop := ∀ last duty looks,
  (v last duty looks = .gone ↔ ∃ today ∈ said looks, last < today ∧ duty ≤ today) ∧
  (v last duty looks = .shown → ∀ today ∈ said looks, today ≤ last) ∧
  ∀ clock, (last < clock → v last duty (⟨clock, none⟩ :: looks) ≠ .shown) ∧
    ∀ today, (∀ day ∈ today :: said looks, day ≤ last) → v last duty (⟨clock, some today⟩ :: looks) = .shown
/-- Without an answer it goes by its own clock, and only hides. -/
def lasting : Lasting := fun last duty looks =>
  if ∃ today ∈ said looks, last < today ∧ duty ≤ today then .gone
  else if (∃ today ∈ said looks, last < today) ∨ ∃ l ∈ looks.head?, l.source = none ∧ last < l.clock then .hidden else .shown
theorem FORGET_24_met : FORGET_24 lasting := by
  intro last duty looks
  refine ⟨?_, ?_, fun clock => ⟨fun late => ?_, fun today inside => ?_⟩⟩
  · unfold lasting; split
    · exact ⟨fun _ => ‹_›, fun _ => rfl⟩
    · refine ⟨fun h => ?_, fun h => absurd h ‹_›⟩
      split at h <;> cases h
  · intro h today m
    refine Nat.not_lt.mp fun over => ?_
    unfold lasting at h; split at h
    · cases h
    · rw [ite_eq_left (.inl ⟨today, m, over⟩)] at h; cases h
  · unfold lasting; split
    · simp
    · rw [ite_eq_left (.inr ⟨_, rfl, rfl, late⟩)]; simp
  · have : ¬ ∃ day ∈ said (⟨clock, some today⟩ :: looks), last < day := fun ⟨day, m, over⟩ => Nat.not_lt.mpr (inside day m) over
    unfold lasting; rw [ite_eq_right fun ⟨day, m, over, _⟩ => this ⟨day, m, over⟩, ite_eq_right (by simpa using this)]
/-- Stops showing it, and leaves it to the teacher to erase it. She has left. -/
theorem FORGET_24_broken : ¬ FORGET_24 fun last duty looks => if lasting last duty looks = .shown then .shown else .hidden := fun all =>
  absurd ((all 365 0 [⟨3285, some 3285⟩]).1.mpr ⟨3285, by decide⟩) (by decide)

/-- The forms of writing and sealing that a device still understands, and those it has retired. -/
structure Device where (knows retired : Nat → Bool)
/-- `use` is the form a device uses, given those it was told of: by the label on an item, or as what the other device is said to offer.
    `reopen` is what comes of opening a person's own stored copy in some form with their own secret: `none` if it cannot be opened, and otherwise
    whether it is reported as old. -/
structure Forms where
  use : Device → (told : List Nat) → Option Nat
  reopen : Device → (form : Nat) → Option Bool
/-- Whatever each of two devices is told, they never both use a form that both have retired. A device that is told of a form it knows and has not
    retired does use one it knows and was told of. A person's own copy opens in every form that their device knows or has retired, and is reported as
    old exactly when the form is retired. That the copy and the secret are their own is taken as given. -/
def EVOLVE_8 (f : Forms) : Prop :=
  (∀ a b told other m, f.use a told = some m → f.use b other = some m → ¬ (a.retired m = true ∧ b.retired m = true)) ∧
  (∀ d told, (∃ m ∈ told, d.knows m = true ∧ d.retired m = false) → ∃ m ∈ told, d.knows m = true ∧ f.use d told = some m) ∧
  ∀ d m, d.knows m = true ∨ d.retired m = true → f.reopen d m = some (d.retired m)
def forms : Forms := ⟨fun d told => told.find? fun m => d.knows m && !d.retired m, fun d m => if d.knows m || d.retired m then some (d.retired m) else none⟩
theorem EVOLVE_8_met : EVOLVE_8 forms := by
  refine ⟨fun a _ told _ m h _ both => ?_, fun d told ⟨m, hm, k, r⟩ => ?_, fun d m h => ite_eq_left (by simpa using h)⟩
  · have := List.find?_some h; simp [both.1] at this
  · cases h : told.find? fun m => d.knows m && !d.retired m with
    | none => exact absurd (List.find?_eq_none.mp h m hm) (by simp [k, r])
    | some u => have := List.find?_some h; simp at this; exact ⟨u, List.mem_of_find?_eq_some h, this.1, h⟩
/-- Uses the first form it still understands. -/
theorem EVOLVE_8_broken : ¬ EVOLVE_8 { forms with use := fun d told => told.find? d.knows } := fun all =>
  all.1 ⟨fun _ => true, (· == 1)⟩ ⟨fun _ => true, (· == 1)⟩ [1] [1] 1 (by decide) (by decide) (by decide)

/-! ## What tidying up must say or leave alone -/

/-- A sealed copy of something, and the keys that open it. -/
structure Copy where (thing : Nat) (openedBy : List Nat)
/-- The newest key comes first. -/
structure Shelf where (copies : List Copy) (keys : List Nat)
def Opens (s : Shelf) (c : Copy) : Prop := c ∈ s.copies ∧ ∃ k ∈ s.keys, k ∈ c.openedBy
/-- `may n` says that somebody may still read thing `n`. Take any copy of such a thing that could be opened. If that copy is kept it can still be
    opened, even if every other copy proves damaged. If it is not kept, another copy of the same thing can be opened. -/
def FORGET_12 (keep : (may : Nat → Bool) → Shelf → Shelf) : Prop := ∀ may s c, may c.thing = true → Opens s c →
  (c ∈ (keep may s).copies → Opens (keep may s) c) ∧ ∃ other, other.thing = c.thing ∧ Opens (keep may s) other
/-- Lets go of what nobody may read, and of keys that open nothing else. -/
def wanted (may : Nat → Bool) (s : Shelf) : Shelf :=
  ⟨s.copies.filter fun c => may c.thing, s.keys.filter fun k => s.copies.any fun c => may c.thing && c.openedBy.contains k⟩
theorem FORGET_12_met : FORGET_12 wanted := fun may s c ok ⟨m, k, hk, o⟩ =>
  have still : Opens (wanted may s) c :=
    ⟨List.mem_filter.mpr ⟨m, ok⟩, k, List.mem_filter.mpr ⟨hk, List.any_eq_true.mpr ⟨c, m, by simp [ok, o]⟩⟩, o⟩
  ⟨fun _ => still, c, rfl, still⟩
/-- Keeps every copy and only the newest key. -/
theorem FORGET_12_broken : ¬ FORGET_12 fun _ s => { s with keys := s.keys.take 1 } := fun all => by
  obtain ⟨_, k, hk, o⟩ := (all (fun _ => true) ⟨[⟨1, [5]⟩, ⟨1, [6]⟩], [6, 5]⟩ ⟨1, [5]⟩ rfl ⟨by simp, 5, by simp, by simp⟩).1 (by simp)
  simp at hk o; omega

/-- What can be kept about an item. -/
inductive Part where | place | words | deletion
  deriving DecidableEq
/-- What a late edit may do to an item: be written beside it, change it, or bring it back. -/
inductive Kind where | beside | change | restore
  deriving DecidableEq
def needs : Kind → List Part | .beside => [.place] | .change => [.place, .words] | .restore => [.words, .deletion]
def decided (kept : List (Part × Nat)) (k : Kind) (n : Nat) : Bool := (needs k).all fun p => kept.contains (p, n)
/-- Told what is kept now and what would be left, and asked before anything goes. -/
abbrev Warning := (now left : List (Part × Nat)) → List Kind
/-- Names exactly the kinds of late edit that can be decided now for some item, and then no longer could. -/
def FORGET_13 (w : Warning) : Prop := ∀ now left k, k ∈ w now left ↔ ∃ n, decided now k n = true ∧ decided left k n = false
def warn (about : Nat → Bool) (now left : List (Part × Nat)) : List Kind :=
  [.beside, .change, .restore].filter fun k => now.any fun f => about f.2 && (decided now k f.2 && !decided left k f.2)
theorem FORGET_13_met : FORGET_13 (warn fun _ => true) := by
  intro now left k
  simp only [warn, List.mem_filter, List.any_eq_true, Bool.true_and, Bool.and_eq_true, Bool.not_eq_true']
  refine ⟨fun ⟨_, f, _, h⟩ => ⟨f.2, h⟩, fun ⟨n, a, b⟩ => ⟨by cases k <;> simp, ?_⟩⟩
  have ⟨p, m⟩ : ∃ p, (p, n) ∈ now := by cases k <;> simp [decided, needs] at a <;> first | exact ⟨_, a⟩ | exact ⟨_, a.1⟩
  exact ⟨(p, n), m, a, b⟩
/-- Speaks only of items that are still shown. -/
theorem FORGET_13_broken : ¬ FORGET_13 fun now left => warn (fun n => !now.contains (.deletion, n)) now left := fun all =>
  absurd ((all [(.place, 1), (.deletion, 1)] [] .beside).mpr ⟨1, by decide⟩) (by decide)

inductive State where | shared | unsent | refused | unsettled
  deriving DecidableEq
/-- Told what a device holds and what a smaller copy holds, says what is missing. An edit is given by its name and its state. -/
abbrev Missing := (whole small : List (Nat × State)) → List (Nat × State)
/-- Reports every unsent, refused or unsettled edit that the smaller copy lacks or has only in another state, and nothing that is there. -/
def FORGET_14 (r : Missing) : Prop := ∀ whole small, (∀ e ∈ whole, e.2 ≠ .shared → e ∉ small → e ∈ r whole small) ∧
  ∀ e ∈ r whole small, e ∈ whole ∧ e ∉ small
theorem FORGET_14_met : FORGET_14 fun whole small => whole.filter fun e => !small.contains e :=
  fun _ _ => ⟨fun _ m _ no => List.mem_filter.mpr ⟨m, by simpa using no⟩, fun _ m => by simpa using m⟩
/-- Checks only that everything shared came along. -/
theorem FORGET_14_broken : ¬ FORGET_14 fun whole small => whole.filter fun e => e.2 == .shared && !small.contains e := fun all =>
  absurd ((all [(1, .shared), (2, .unsent)] [(1, .shared)]).1 (2, .unsent) (by simp) (by simp) (by simp)) (by decide)

structure Placed where (name place : Nat) (deleted : Bool)
/-- `people` are those within the supported absence. Nobody else is waited for, or one person who never answers would stop all forgetting.
    `said w n` is whether person `w` says they received the deletion of letter `n`. It may be false.
    `put` gives the place for something typed after letter `n`, or `none` when that is not known here. Then it waits, or comes too late (`GO_26`). -/
structure Receipts where
  keep : (people : List Nat) → (said : Nat → Nat → Bool) → List Placed → List Placed
  put : List Placed → (n : Nat) → Option Nat
/-- Whatever anybody says they received, a later edit gets the place of the letter it names, or none. It does get one if that letter is shown,
    or if somebody has not confirmed its deletion. -/
def FORGET_17 (r : Receipts) : Prop := ∀ people said letters,
  (∀ n p, r.put (r.keep people said letters) n = some p → ∃ l ∈ letters, l.name = n ∧ l.place = p) ∧
  ∀ l ∈ letters, (l.deleted = false ∨ ∃ w ∈ people, said w l.name = false) → r.put (r.keep people said letters) l.name ≠ none
def confirmed (people : List Nat) (said : Nat → Nat → Bool) (letters : List Placed) : List Placed :=
  letters.filter fun l => !l.deleted || people.any fun w => !said w l.name
def place (letters : List Placed) (n : Nat) : Option Nat := (letters.find? (·.name = n)).map (·.place)
theorem FORGET_17_met : FORGET_17 ⟨confirmed, place⟩ := by
  refine fun people said letters => ⟨fun n p h => ?_, fun l m why none => ?_⟩
  · obtain ⟨l, f, e⟩ := Option.map_eq_some_iff.mp h
    exact ⟨l, (List.mem_filter.mp (List.mem_of_find?_eq_some f)).1, by simpa using List.find?_some f, e⟩
  · have kept : l ∈ confirmed people said letters := List.mem_filter.mpr ⟨m, by simpa using why⟩
    exact absurd (List.find?_eq_none.mp (Option.map_eq_none_iff.mp none) l kept) (by simp)
/-- Puts whatever it cannot place at the front. -/
theorem FORGET_17_broken : ¬ FORGET_17 ⟨confirmed, fun letters n => some ((place letters n).getD 0)⟩ := fun all => by
  obtain ⟨l, m, _, e⟩ := (all [1] (fun _ _ => true) [⟨7, 5, true⟩]).1 7 0 (by decide)
  simp at m; subst m; cases e
end Ecrdt.Costs
