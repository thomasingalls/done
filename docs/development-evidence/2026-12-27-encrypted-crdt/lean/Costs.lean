/-! What a device may be made to keep, what limits may do, and what tidying up must say or leave alone. Costs count what is kept or sent, not seconds.
    Each requirement is followed by one version that keeps it (`_met`) and one that does not (`_broken`). -/
namespace Ecrdt.Costs

/-! ## What is kept -/

/-- One thing somebody wrote. `gone` is the day it was deleted or replaced, if it was. -/
structure Item where
  name : Nat
  author : Nat
  note : Nat := 0
  gone : Option Nat := none
  settled : Bool := true
  deriving DecidableEq
/-- `away` is the supported absence, for ever unless the application says how long, and `undo` how long a deletion can be undone, both in days.
    Everything ever written in note `n` has to be kept until day `duty n`. -/
structure Doc where
  today : Nat
  away : Option Nat := none
  undo : Nat := 7
  duty : Nat → Nat := fun _ => 0
  people : List Nat := [1]
  past : List Item
/-- Still shown, or gone for no longer than so many days. -/
def recent (d : Doc) (days : Nat) (i : Item) : Bool := i.gone.all fun g => decide (d.today ≤ g + days)
def held (d : Doc) (i : Item) : Bool := decide (d.today < d.duty i.note)
/-- Unsettled, or shown, or gone so lately that someone within the supported absence may not know. -/
def needed (d : Doc) (i : Item) : Bool := !i.settled || d.away.all fun a => recent d a i
def counted (d : Doc) : List Item := d.past.filter fun i => needed d i || recent d d.undo i || held d i
/-- What a device, a relay or an archive still keeps. -/
abbrev Keeper := Doc → List Item
/-- Tidies up once more than half of what is there can go. -/
def tidy : Keeper := fun d => if d.past.length ≤ 2 * (counted d).length then d.past else counted d
/-- Tidies up without asking about any duty. -/
def hasty : Keeper := fun d => d.past.filter (needed d)
/-- Many things by one person, all still shown or all gone since the same day. -/
def many (c : Nat) (gone : Option Nat) : Doc := { today := 400, away := some 30, past := (List.range (c + 1)).map fun n => { name := n, author := 1, gone } }

/-- Everything needed is there. The whole stays within a fixed multiple of the people and of what is shown, unsettled, recent, undoable or under a duty. -/
def COST_3 (k : Keeper) : Prop := (∀ d, ∀ i ∈ d.past, needed d i = true → i ∈ k d) ∧
  ∃ c, ∀ d, (k d).length ≤ c * (d.people.length + (counted d).length)
theorem tidy_keeps {d : Doc} {i : Item} (m : i ∈ d.past) (h : (needed d i || recent d d.undo i || held d i) = true) : i ∈ tidy d := by
  unfold tidy; split
  · exact m
  · exact List.mem_filter.mpr ⟨m, h⟩
theorem COST_3_met : COST_3 tidy := ⟨fun d i m h => tidy_keeps m (by simp [h]), 2, fun d => by unfold tidy; split <;> omega⟩
/-- Keeps something for every letter ever typed and deleted. -/
theorem COST_3_broken : ¬ COST_3 fun d => d.past := fun ⟨_, c, all⟩ => by
  have few := all (many c (some 0))
  have none : counted (many c (some 0)) = [] := by simp [counted, many, needed, recent, held]
  rw [none] at few; simp [many] at few; omega
/-- What has been under a duty at every tidying so far is still there, exactly as it was. -/
def FORGET_22 (k : Keeper) : Prop := ∀ (d : Doc) (days : List Nat), ∀ i ∈ d.past, (∀ day ∈ days, day < d.duty i.note) →
  i ∈ days.foldl (fun past day => k { d with today := day, past := past }) d.past
theorem FORGET_22_met : FORGET_22 tidy := by
  intro d days
  induction days generalizing d with
  | nil => exact fun _ m _ => m
  | cons day days ih =>
    intro i m h
    refine ih { d with today := day, past := tidy { d with today := day } } i (tidy_keeps m ?_) fun t ht => h t (List.mem_cons_of_mem _ ht)
    simp [held, h day List.mem_cons_self]
theorem FORGET_22_broken : ¬ FORGET_22 hasty := fun all =>
  let old : Item := { name := 1, author := 1, gone := some 0 }
  absurd (all { today := 0, away := some 30, duty := fun _ => 500, past := [old] } [100] old (by simp) (by simp)) (by decide)
/-- Where the application set no limit, whatever a late edit could be about is still there, however long ago it went. -/
def FORGET_23 (k : Keeper) : Prop := ∀ d, d.away = none → ∀ i ∈ d.past, i ∈ k d
theorem FORGET_23_met : FORGET_23 tidy := fun d no i m => tidy_keeps m (by simp [needed, no])
/-- Forgets after ninety days when nobody chose anything. -/
theorem FORGET_23_broken : ¬ FORGET_23 fun d => tidy { d with away := some (d.away.getD 90) } := fun all =>
  let note (n : Nat) : Item := { name := n, author := 4, gone := some 0 }
  absurd (all { today := 120, past := [note 1, note 2, note 3] } rfl (note 1) (by simp)) (by decide)
def wrote (w : Nat) (l : List Item) : List Item := l.filter (·.author = w)
/-- Those who remain clear out what a removed person wrote. A fixed number of things may stay, besides what is under a duty. Of what others wrote,
    everything needed or under a duty stays. -/
def COST_6 (clear : Nat → Keeper) : Prop := (∃ c, ∀ w d, (wrote w (clear w d)).length ≤ c + ((wrote w d.past).filter (held d)).length) ∧
  ∀ w d, ∀ i ∈ d.past, i.author ≠ w → (needed d i || held d i) = true → i ∈ clear w d
theorem COST_6_met : COST_6 fun w d => (counted d).filter fun i => i.author ≠ w || held d i := by
  refine ⟨⟨0, fun w d => ?_⟩, fun w d i m other h => List.mem_filter.mpr ⟨List.mem_filter.mpr ⟨m, ?_⟩, by simp [other]⟩⟩
  · have : wrote w ((counted d).filter fun i => i.author ≠ w || held d i) = (wrote w (counted d)).filter (held d) := by
      unfold wrote; rw [List.filter_filter, List.filter_filter]
      exact List.filter_congr fun i _ => by by_cases e : i.author = w <;> simp [e]
    rw [this, Nat.zero_add]; exact ((List.filter_sublist.filter _).filter _).length_le
  · rcases (Bool.or_eq_true ..).mp h with h | h <;> simp [h]
/-- Stops her from writing more, and leaves what she wrote. -/
theorem COST_6_broken : ¬ COST_6 fun _ => hasty := fun ⟨⟨c, all⟩, _⟩ => by
  have few := all 1 (many c none)
  have a : wrote 1 (hasty (many c none)) = (many c none).past := by simp [wrote, hasty, many, needed, recent]
  have b : (wrote 1 (many c none).past).filter (held (many c none)) = [] := by simp [wrote, many, held]
  rw [a, b] at few; simp [many] at few; omega
/-- What a device stores of what reached it from each person, under a limit for each that was declared beforehand. -/
abbrev Store := (limit : Nat) → (arrived : Nat → List Item) → Nat → List Item
/-- No more of anybody's work is stored than the limit, settled or waiting. Whoever stays within it has everything stored, whatever others send. -/
def COST_5 (s : Store) : Prop := ∀ limit arrived w, (s limit arrived w).length ≤ limit ∧
  ((arrived w).length ≤ limit → ∀ i ∈ arrived w, i ∈ s limit arrived w)
theorem COST_5_met : COST_5 fun limit arrived w => (arrived w).take limit := fun limit arrived w =>
  ⟨List.length_take_le .., fun le i m => by simpa [List.take_of_length_le le] using m⟩
/-- Limits only what is waiting. -/
theorem COST_5_broken : ¬ COST_5 fun limit arrived w => (arrived w).filter (·.settled) ++ ((arrived w).filter (!·.settled)).take limit := fun all =>
  absurd (all 1 (fun _ => [{ name := 1, author := 5 }, { name := 2, author := 5 }]) 5).1 (by decide)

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
/-- An edit is given by its size. `take` says whether one more is added, and `read` gives the document, if it can be read. -/
structure Handling where (take : List Nat → Nat → Bool) (read : Way → List Nat → Option (List Nat))
/-- The document after these edits have arrived, the latest first. -/
def grown (v : Handling) : List Nat → List Nat
  | [] => []
  | e :: before => if v.take (grown v before) e then e :: grown v before else grown v before
/-- Whatever has arrived, the document can be read in every way, and an edit of size 1 is still taken. -/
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
/-- `source` is the day according to a source of time that the application trusts, if it answered. -/
abbrev Timing := (clock : Nat) → (source : Option Nat) → Timed → Bool
/-- The device's clock may say anything. Without the source, whatever is shown or accepted would be under a right clock too, and something without
    any days always is. With the source, the answer is that of a right clock. -/
def COST_18 (t : Timing) : Prop := ∀ clock today x, (t clock none x = true → x.due today = true) ∧ t clock none {} = true ∧
  t clock (some today) x = x.due today
theorem COST_18_met : COST_18 fun _ source x => match source with | some day => x.due day | none => x.first == 0 && x.last.isNone :=
  fun _ today x => ⟨fun h => by simp at h; simp [Timed.due, h.1, h.2], rfl, rfl⟩
/-- Goes by the device's clock. -/
theorem COST_18_broken : ¬ COST_18 fun clock _ x => x.due clock := fun all => absurd ((all 400 35 { first := 40 }).1 (by decide)) (by decide)

/-- The forms of writing and sealing that a device still understands, and those it has retired. -/
structure Device where (knows retired : Nat → Bool)
/-- Which form a device uses, given those it was told of: by the label on an item, or as what the other device is said to offer. -/
abbrev Choice := Device → (told : List Nat) → Option Nat
/-- Whatever each of two devices is told, they never both use a form that both have retired. A device that is told of a form it knows and has not
    retired does use one it knows and was told of. -/
def EVOLVE_8 (c : Choice) : Prop :=
  (∀ a b told other m, c a told = some m → c b other = some m → ¬ (a.retired m = true ∧ b.retired m = true)) ∧
  ∀ d told, (∃ m ∈ told, d.knows m = true ∧ d.retired m = false) → ∃ m ∈ told, d.knows m = true ∧ c d told = some m
theorem EVOLVE_8_met : EVOLVE_8 fun d told => told.find? fun m => d.knows m && !d.retired m := by
  refine ⟨fun a _ told _ m h _ both => ?_, fun d told ⟨m, hm, k, r⟩ => ?_⟩
  · have := List.find?_some h; simp [both.1] at this
  · cases h : told.find? fun m => d.knows m && !d.retired m with
    | none => exact absurd (List.find?_eq_none.mp h m hm) (by simp [k, r])
    | some u => have := List.find?_some h; simp at this; exact ⟨u, List.mem_of_find?_eq_some h, this.1, h⟩
/-- Uses the first form it still understands. -/
theorem EVOLVE_8_broken : ¬ EVOLVE_8 fun d told => told.find? d.knows := fun all =>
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
    `put` gives the place for something typed after letter `n`, or `none` when it has to wait. -/
structure Receipts where
  keep : (people : List Nat) → (said : Nat → Nat → Bool) → List Placed → List Placed
  put : List Placed → (n : Nat) → Option Nat
/-- Whatever anybody says they received, a later edit gets the place of the letter it names, or waits. It does not wait if that letter is shown,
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
