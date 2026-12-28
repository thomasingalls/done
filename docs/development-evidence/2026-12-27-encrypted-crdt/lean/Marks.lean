/-! Formatting, whole characters, moving a passage, undo and saved places.
    Each requirement is followed by one version that keeps it and one that does not.
    A letter or an item is known by its place, a number that nothing else ever gets, even after
    it has gone. Smaller is nearer the top. -/
namespace Ecrdt.Marks

/-- At or between some of these letters. -/
def Within (l : List Nat) (x : Nat) : Prop := (∃ a ∈ l, a ≤ x) ∧ ∃ b ∈ l, x ≤ b
instance (l : List Nat) (x : Nat) : Decidable (Within l x) := inferInstanceAs (Decidable (_ ∧ _))

/-! ## Formatting, whole characters and moved passages -/

/-- The text is what typing and deleting left: places and characters. A mark holds the letters its author saw and marked.
    The page is the characters shown, and whether each is bold. -/
abbrev Page := (text : List (Nat × Char)) → (marks : List (List (Nat × Char))) → List (Char × Bool)
/-- Whatever the marks say, the characters are those of the text, and a marked letter that is still there is bold where it stands. -/
def MARK_1 (p : Page) : Prop := ∀ text marks, (p text marks).map (·.1) = text.map (·.2) ∧
  ∀ (i : Nat) (l : Nat × Char), text[i]? = some l → (∃ m ∈ marks, l ∈ m) → (p text marks)[i]? = some (l.2, true)
theorem MARK_1_met : MARK_1 fun text marks => text.map fun l => (l.2, marks.any (·.contains l)) := fun text marks =>
  ⟨by simp [Function.comp_def], fun i l at_ ⟨m, hm, hl⟩ => by
    have : marks.any (·.contains l) = true := List.any_eq_true.mpr ⟨m, hm, List.contains_iff_mem.mpr hl⟩
    rw [List.getElem?_map, at_, Option.map_some, this]⟩
/-- Takes the word out and puts a bold copy in. Bob has corrected "cat" to "cut", and the page reads "ucat". -/
theorem MARK_1_broken : ¬ MARK_1 fun text marks => (text.filter fun l => !marks.any (·.contains l)).map (fun l => (l.2, false)) ++
    marks.flatten.map fun l => (l.2, true) := fun all =>
  absurd (all [(1, 'c'), (4, 'u'), (3, 't')] [[(1, 'c'), (2, 'a'), (3, 't')]]).1 (by decide)

/-- Typing a character after one part of another, or first. Deleting names parts of a character. -/
inductive Key where
  | type (name : Nat) (after : Option (Nat × Nat))
  | delete (name : Nat) (parts : List Nat)
def Key.name : Key → Nat | .type n _ | .delete n _ => n
/-- Character `n` is made of `size n` parts. The answer is the parts shown, in order, each with its character's name. -/
abbrev Text := (size : Nat → Nat) → List Key → List (Nat × Nat)
def parts (size : Nat → Nat) (n : Nat) : List (Nat × Nat) := (List.range (size n)).map (n, ·)
/-- The history is in the order in which the acts count, whatever order they came in.
    Whatever was typed or deleted, what shows is whole characters one after another. Typing a new one shows it. Typing keeps the others.
    Deleting some or all parts of one keeps the others too, and deleting all of them takes it away. -/
def TEXT_1 (t : Text) : Prop := ∀ size h, (∃ whole : List Nat, t size h = whole.flatMap (parts size)) ∧
  (∀ n after u, u ∈ t size h ∨ u ∈ parts size n ∧ (∀ k ∈ h, k.name ≠ n) → u ∈ t size (h ++ [.type n after])) ∧
  (∀ n ps u, u.1 ≠ n → (u ∈ t size (h ++ [.delete n ps]) ↔ u ∈ t size h)) ∧
  ∀ n u, u ∈ t size (h ++ [.delete n (List.range (size n))]) → u.1 ≠ n
/-- Keeps characters whole. A deletion of any part takes the character, and typing inside one goes after it. -/
def chars (cs : List Nat) : Key → List Nat
  | .type n (some (m, _)) => if m ∈ cs then cs.flatMap fun c => if c = m then [c, n] else [c] else n :: cs
  | .type n none => n :: cs
  | .delete n _ => cs.filter (· ≠ n)
theorem chars_type (cs : List Nat) (n : Nat) (after) (c : Nat) (h : c ∈ cs ∨ c = n) : c ∈ chars cs (.type n after) := by
  have front : c ∈ n :: cs := h.elim (List.mem_cons_of_mem _) fun e => e ▸ List.mem_cons_self
  match after with
  | none => exact front
  | some (m, _) =>
    show c ∈ if _ then _ else _
    split
    · rename_i i; exact List.mem_flatMap.mpr (h.elim (fun h => ⟨c, h, by split <;> simp⟩) fun e => ⟨m, i, by simp [e]⟩)
    · exact front
theorem TEXT_1_met : TEXT_1 fun size h => (h.foldl chars []).flatMap (parts size) := by
  have own {size c} {u : Nat × Nat} (h : u ∈ parts size c) : u.1 = c := by obtain ⟨_, _, rfl⟩ := List.mem_map.mp h; rfl
  refine fun size h => ⟨⟨_, rfl⟩, fun n after u hu => ?_, fun n ps u ne => ?_, fun n u => ?_⟩ <;>
    simp only [List.foldl_append, List.foldl_cons, List.foldl_nil, List.mem_flatMap] at *
  · exact hu.elim (fun ⟨c, hc, uc⟩ => ⟨c, chars_type _ n after c (.inl hc), uc⟩) fun ⟨un, _⟩ => ⟨n, chars_type _ n after n (.inr rfl), un⟩
  · simp only [chars, List.mem_filter, decide_eq_true_eq]
    exact ⟨fun ⟨c, ⟨hc, _⟩, uc⟩ => ⟨c, hc, uc⟩, fun ⟨c, hc, uc⟩ => ⟨c, ⟨hc, own uc ▸ ne⟩, uc⟩⟩
  · simp only [chars, List.mem_filter, decide_eq_true_eq]
    exact fun ⟨c, ⟨_, ne⟩, uc⟩ => own uc ▸ ne
/-- Works on parts. Half an emoji can be deleted, and a letter can be typed between its halves. -/
def byParts : Text := fun size h => h.foldl (fun us k => match k with
  | .type n (some a) => if a ∈ us then us.flatMap fun u => if u = a then u :: parts size n else [u] else parts size n ++ us
  | .type n none => parts size n ++ us
  | .delete n gone => us.filter fun u => !(u.1 == n && gone.contains u.2)) []
theorem TEXT_1_broken : ¬ TEXT_1 byParts := fun all => by
  obtain ⟨whole, e⟩ := (all (fun _ => 2) [.type 1 none, .delete 1 [1]]).1
  rw [show byParts (fun _ => 2) [.type 1 none, .delete 1 [1]] = [(1, 0)] by decide] at e
  cases whole with
  | nil => cases e
  | cons a _ => have : (a, 1) ∈ [(1, 0)] := e ▸ by simp [parts]
                simp at this

/-- What somebody saw when marking: the letters marked, and those before and after them. -/
structure Choice where
  left : List Nat
  inside : List Nat
  right : List Nat
/-- Something was marked, and the letters stand in that order. -/
def Choice.Real (c : Choice) : Prop := c.inside ≠ [] ∧ (∀ a ∈ c.left, ∀ b ∈ c.inside, a < b) ∧ ∀ a ∈ c.inside, ∀ b ∈ c.right, a < b
/-- As far out as a letter the author saw and left out. -/
def Choice.Beyond (c : Choice) (x : Nat) : Prop := (∃ a ∈ c.left, x ≤ a) ∨ ∃ b ∈ c.right, b ≤ x
/-- What a kind of mark declares: whether text typed right before or right after joins, and whether two can share a letter. -/
structure Rule where
  before : Bool
  after : Bool
  both : Bool
/-- `keep` is what is recorded when a mark is made. `on rule held marks x n` says whether mark `n` shows on letter `x`,
    given the letters still held and the marks of one kind, each with its name. -/
structure Marking where
  Kept : Type
  keep : Choice → Kept
  on : Rule → (held : List Nat) → List (Nat × Kept) → Nat → Nat → Bool

/-- The places at both ends and next to them, kept whether or not the letters are. -/
structure Ends where
  outer : Option Nat
  first : Option Nat
  last : Option Nat
  next : Option Nat
def Ends.reach (r : Rule) (k : Ends) (x : Nat) : Bool :=
  (k.first.any (· ≤ x) || r.before && !k.outer.any (x ≤ ·)) && (k.last.any (x ≤ ·) || r.after && !k.next.any (· ≤ x))
/-- Where marks cannot share a letter, the one with the greatest name has it. -/
def ends : Marking where
  Kept := Ends
  keep c := ⟨c.left.max?, c.inside.min?, c.inside.max?, c.right.min?⟩
  on r _ marks x n := marks.any fun m => m.1 == n && m.2.reach r x && (r.both || marks.all fun o => !o.2.reach r x || decide (o.1 ≤ n))

theorem low (l : List Nat) (x : Nat) : l.min?.any (· ≤ x) = true ↔ ∃ a ∈ l, a ≤ x := by
  cases e : l.min? with
  | none => simp [List.min?_eq_none_iff.mp e]
  | some m => have := List.min?_eq_some_iff.mp e; simp; exact ⟨fun h => ⟨m, this.1, h⟩, fun ⟨a, ha, h⟩ => Nat.le_trans (this.2 a ha) h⟩
theorem high (l : List Nat) (x : Nat) : l.max?.any (x ≤ ·) = true ↔ ∃ a ∈ l, x ≤ a := by
  cases e : l.max? with
  | none => simp [List.max?_eq_none_iff.mp e]
  | some m => have := List.max?_eq_some_iff.mp e; simp; exact ⟨fun h => ⟨m, this.1, h⟩, fun ⟨a, ha, h⟩ => Nat.le_trans h (this.2 a ha)⟩
theorem reach_iff (r : Rule) (c : Choice) (x : Nat) : (ends.keep c).reach r x = true ↔
    ((∃ a ∈ c.inside, a ≤ x) ∨ r.before = true ∧ ∀ a ∈ c.left, a < x) ∧ ((∃ b ∈ c.inside, x ≤ b) ∨ r.after = true ∧ ∀ b ∈ c.right, x < b) := by
  have a := high c.left x; have b := low c.right x
  simp only [ends, Ends.reach, Bool.and_eq_true, Bool.or_eq_true, low, high, Bool.not_eq_true', ← Bool.not_eq_true, a, b]
  simp only [not_exists, not_and, Nat.not_le]
theorem reach_in {r : Rule} {c : Choice} {x : Nat} (w : Within c.inside x) : (ends.keep c).reach r x = true :=
  (reach_iff r c x).mpr ⟨.inl w.1, .inl w.2⟩
theorem reach_out {r : Rule} {c : Choice} {x : Nat} (real : c.Real) (o : c.Beyond x) : (ends.keep c).reach r x = false := by
  rw [← Bool.not_eq_true, reach_iff]
  rintro ⟨a, b⟩
  rcases o with ⟨l, hl, le⟩ | ⟨l, hl, le⟩
  · rcases a with ⟨a, ha, h⟩ | ⟨_, h⟩
    · have := real.2.1 l hl a ha; omega
    · have := h l hl; omega
  · rcases b with ⟨a, ha, h⟩ | ⟨_, h⟩
    · have := real.2.2 a ha l hl; omega
    · have := h l hl; omega

/-- A mark reaches everything between two letters it was put on, whichever letters are left,
    and no letter its author saw and left out. -/
def MARK_2 (m : Marking) : Prop := ∀ rule held n (c : Choice) x, c.Real →
  (Within c.inside x → m.on rule held [(n, m.keep c)] x n = true) ∧ (c.Beyond x → m.on rule held [(n, m.keep c)] x n = false)
theorem alone (r : Rule) (held : List Nat) (n : Nat) (k : Ends) (x : Nat) : ends.on r held [(n, k)] x n = k.reach r x := by simp [ends]
theorem MARK_2_met : MARK_2 ends := fun rule held n _ x real =>
  ⟨fun w => (alone rule held n _ x).trans (reach_in w), fun o => (alone rule held n _ x).trans (reach_out real o)⟩
/-- Marks the letters it names, so "brown" stays plain. -/
def named : Marking := ⟨List Nat, (·.inside), fun _ _ marks x n => marks.any fun m => m.1 == n && m.2.contains x⟩
/-- Goes by the marked letters that are still there. -/
def neighbours : Marking := ⟨List Nat, (·.inside), fun _ held marks x n => marks.any fun m => m.1 == n && decide (Within (m.2.filter held.contains) x)⟩
theorem MARK_2_broken : ¬ MARK_2 named ∧ ¬ MARK_2 neighbours :=
  ⟨fun all => absurd ((all ⟨false, false, true⟩ [1, 2, 3] 7 ⟨[], [1, 3], []⟩ 2 (by simp [Choice.Real])).1 (by decide)) (by decide),
   fun all => absurd ((all ⟨false, false, true⟩ [2] 7 ⟨[], [1, 3], []⟩ 2 (by simp [Choice.Real])).1 (by decide)) (by decide)⟩
/-- A letter typed after every marked letter and before the next one the author saw joins exactly when the kind says so.
    The same holds at the other edge. -/
def MARK_3 (m : Marking) : Prop := ∀ rule held n (c : Choice) x, c.Real →
  ((∀ a ∈ c.inside, a < x) → (∀ b ∈ c.right, x < b) → m.on rule held [(n, m.keep c)] x n = rule.after) ∧
  ((∀ b ∈ c.inside, x < b) → (∀ a ∈ c.left, a < x) → m.on rule held [(n, m.keep c)] x n = rule.before)
theorem MARK_3_met : MARK_3 ends := by
  intro rule held n c x real
  obtain ⟨i, hi⟩ := List.exists_mem_of_ne_nil _ real.1
  rw [show ends.on rule held [(n, ends.keep c)] x n = _ from alone rule held n _ x]
  constructor <;> intro h g <;> rw [Bool.eq_iff_iff, reach_iff]
  · exact ⟨fun ⟨_, b⟩ => b.elim (fun ⟨a, ha, le⟩ => absurd (h a ha) (Nat.not_lt.mpr le)) (·.1),
      fun e => ⟨.inl ⟨i, hi, Nat.le_of_lt (h i hi)⟩, .inr ⟨e, g⟩⟩⟩
  · exact ⟨fun ⟨b, _⟩ => b.elim (fun ⟨a, ha, le⟩ => absurd (h a ha) (Nat.not_lt.mpr le)) (·.1),
      fun e => ⟨.inr ⟨e, g⟩, .inl ⟨i, hi, Nat.le_of_lt (h i hi)⟩⟩⟩
/-- Lets every mark grow at its end, links included. -/
theorem MARK_3_broken : ¬ MARK_3 { ends with on := fun r => ends.on { r with after := true } } := fun all =>
  absurd ((all ⟨false, false, false⟩ [1, 2] 7 ⟨[], [1], []⟩ 2 (by simp [Choice.Real])).1 (by simp) (by simp)) (by decide)
/-- On a letter that two marks of one kind cover, at least one shows, and both do exactly when the kind allows it. -/
def MARK_4 (m : Marking) : Prop := ∀ rule held a b (c d : Choice) x, c.Real → d.Real → a ≠ b → Within c.inside x → Within d.inside x →
  let shown := m.on rule held [(a, m.keep c), (b, m.keep d)] x
  (shown a || shown b) = true ∧ (shown a && shown b) = rule.both
theorem both_on (rule : Rule) (held : List Nat) (a b : Nat) (c d : Choice) (x : Nat) (ne : a ≠ b) :
    let shown := ends.on rule held [(a, ends.keep c), (b, ends.keep d)] x
    let l := (ends.keep c).reach rule x; let r := (ends.keep d).reach rule x
    shown a = (l && (rule.both || !r || decide (b ≤ a))) ∧ shown b = (r && (rule.both || !l || decide (a ≤ b))) := by
  have ab : (a == b) = false := by simpa using ne
  have ba : (b == a) = false := by simpa using Ne.symm ne
  simp only [ends, List.any_cons, List.any_nil, List.all_cons, List.all_nil, ab, ba, beq_self_eq_true, Nat.le_refl]
  constructor <;> cases Ends.reach rule _ x <;> cases Ends.reach rule _ x <;> cases rule.both <;> simp
theorem MARK_4_met : MARK_4 ends := by
  intro rule held a b c d x _ _ ne wc wd
  have t := both_on rule held a b c d x ne
  simp only [reach_in wc, reach_in wd] at t
  simp only [t]
  cases rule.both <;> simp <;> omega
/-- Treats comments like colours: the later one replaces the other. -/
theorem MARK_4_broken : ¬ MARK_4 { ends with on := fun r => ends.on { r with both := false } } := fun all =>
  absurd (all ⟨false, false, true⟩ [1] 7 8 ⟨[], [1], []⟩ ⟨[], [1], []⟩ 1 (by simp [Choice.Real]) (by simp [Choice.Real]) (by decide) (by decide) (by decide)).2 (by decide)
/-- Of two marks of one kind each shows on the part of its range that lies beyond the other, whether or not they can share a letter.
    If they cannot, exactly one of them shows where they overlap. -/
def MARK_5 (m : Marking) : Prop := ∀ rule held a b (c d : Choice) x, c.Real → d.Real → a ≠ b →
  let shown := m.on rule held [(a, m.keep c), (b, m.keep d)] x
  (rule.both = false → Within c.inside x → Within d.inside x → shown a = !shown b) ∧
  (Within c.inside x → d.Beyond x → shown a = true) ∧ (c.Beyond x → Within d.inside x → shown b = true)
theorem MARK_5_met : MARK_5 ends := by
  intro rule held a b c d x rc rd ne
  have t := both_on rule held a b c d x ne
  refine ⟨fun no wc wd => ?_, fun wc od => ?_, fun oc wd => ?_⟩
  · simp only [reach_in wc, reach_in wd, no] at t; simp only [t]; rw [Bool.eq_iff_iff]; simp; omega
  · simp only [reach_in wc, reach_out rd od] at t; simp [t]
  · simp only [reach_out rc oc, reach_in wd] at t; simp [t]
/-- When two colours meet, the later one replaces the whole of the other. "The fox" is 1 2, "fox jumped" is 2 3, and 1 is not red. -/
def replaces : Marking := ⟨List Nat, (·.inside), fun _ _ marks x n => marks.any fun m => m.1 == n && m.2.contains x &&
  marks.all fun o => decide (o.1 ≤ n) || !o.2.any m.2.contains⟩
theorem MARK_5_broken : ¬ MARK_5 replaces := fun all =>
  absurd ((all ⟨false, false, false⟩ [1, 2, 3] 7 8 ⟨[], [1, 2], [3]⟩ ⟨[1], [2, 3], []⟩ 1 (by simp [Choice.Real]) (by simp [Choice.Real]) (by decide)).2.1
    (by decide) (.inl (by simp))) (by decide)
/-- Somebody moves the letters `inside`, and `now` is what stands in the text when that is merged.
    The answer is the passage in its new place, and the letters the application is told stayed behind. -/
abbrev Mover := (inside now : List Nat) → List Nat × List Nat
/-- What was moved arrives, in the order it had. Everything typed inside arrives or is reported. Nothing that arrived is reported,
    and nothing from outside comes along. -/
def MOVE_3 (m : Mover) : Prop := ∀ inside now, let (arrived, told) := m inside now
  (∀ x ∈ inside, x ∈ now → x ∈ arrived) ∧ (∀ x ∈ now, Within inside x → x ∈ arrived ∨ x ∈ told) ∧
  (∀ x ∈ told, x ∈ now ∧ x ∉ arrived) ∧ arrived.Sublist now ∧ ∀ x ∈ arrived, Within inside x
/-- One version takes such letters along. Another leaves them and says so. -/
theorem MOVE_3_met : (MOVE_3 fun inside now => (now.filter (Within inside ·), [])) ∧
    MOVE_3 fun inside now => (now.filter (· ∈ inside), now.filter fun x => Within inside x ∧ x ∉ inside) := by
  have own {l : List Nat} {x} (m : x ∈ l) : Within l x := ⟨⟨_, m, Nat.le_refl _⟩, _, m, Nat.le_refl _⟩
  constructor <;> intro inside now <;> simp only [List.mem_filter, decide_eq_true_eq]
  · exact ⟨fun x i n => ⟨n, own i⟩, fun x n w => .inl ⟨n, w⟩, by simp, List.filter_sublist, fun _ h => h.2⟩
  · exact ⟨fun x i n => ⟨n, i⟩, fun x n w => (Decidable.em (x ∈ inside)).imp (⟨n, ·⟩) (⟨n, w, ·⟩), fun x h => ⟨h.1, fun g => h.2.2 g.2⟩,
      List.filter_sublist, fun x h => own h.2⟩
/-- Moves the letters it names and says nothing. -/
theorem MOVE_3_broken : ¬ MOVE_3 fun inside now => (now.filter (· ∈ inside), []) := fun all =>
  absurd ((all [1, 3] [1, 2, 3]).2.1 2 (by simp) (by decide)) (by decide)

/-! ## Undo and saved places -/

/-- What happens on Alice's device: she sets a thing, or presses undo or redo. Or somebody else's setting arrives, and what shows is now that.
    One that arrives and does not change what shows is left out. -/
inductive Press where
  | set (thing value : Nat)
  | heard (thing value : Nat)
  | undo
  | redo
/-- `shows` is the value a thing has. -/
structure Desk where
  State : Type
  start : State
  step : State → Press → State
  shows : State → Nat → Nat
def Desk.after (d : Desk) (h : List Press) : Nat → Nat := d.shows (h.foldl d.step d.start)
def sets (l : List (Nat × Nat)) : List Press := l.map fun s => .set s.1 s.2
def arrivals (l : List (Nat × Nat)) : List Press := l.map fun s => .heard s.1 s.2
/-- A setting shows. After anything at all Alice takes some steps and undoes them all, and a thing has the value it had before them.
    She redoes as many, and it has the value it had after them. Settings of other things may arrive before she undoes and before she redoes. -/
def UNDO_2 (d : Desk) : Prop := (∀ h t v, d.after (h ++ [.set t v]) t = v ∧ d.after (h ++ [.heard t v]) t = v) ∧
  ∀ earlier mine others more t, (∀ o ∈ others ++ more, o.1 ≠ t) →
    let back := earlier ++ sets mine ++ arrivals others ++ List.replicate mine.length .undo
    d.after back t = d.after earlier t ∧
    d.after (back ++ arrivals more ++ List.replicate mine.length .redo) t = d.after (earlier ++ sets mine) t
/-- The values now, the steps that can be undone and those that can be redone. -/
structure Memory where
  now : Nat → Nat
  /-- Thing, value before, value after. -/
  past : List (Nat × Nat × Nat)
  future : List (Nat × Nat × Nat)
def put (f : Nat → Nat) (t v : Nat) : Nat → Nat := fun u => if u = t then v else f u
def press (s : Memory) : Press → Memory
  | .set t v => ⟨put s.now t v, (t, s.now t, v) :: s.past, []⟩
  | .heard t v => { s with now := put s.now t v }
  | .undo => match s.past with | [] => s | (t, a, b) :: past => ⟨put s.now t a, past, (t, a, b) :: s.future⟩
  | .redo => match s.future with | [] => s | (t, a, b) :: future => ⟨put s.now t b, (t, a, b) :: s.past, future⟩
/-- Remembers both values of each step. -/
abbrev both : Desk := ⟨Memory, ⟨fun _ => 0, [], []⟩, press, Memory.now⟩
theorem there_and_back (t : Nat) (mine : List (Nat × Nat)) : ∀ s r : Memory, let made := (sets mine).foldl press s
    r.past = made.past → r.now t = made.now t → let back := (List.replicate mine.length .undo).foldl press r
    back.past = s.past ∧ back.now t = s.now t ∧ ∀ r : Memory, r.future = back.future → r.now t = s.now t →
      ((List.replicate mine.length .redo).foldl press r).now t = made.now t := by
  induction mine with
  | nil => exact fun s r p n => ⟨p, n, fun r _ e => e⟩
  | cons m mine ih =>
    intro s r; dsimp only; intro p n
    obtain ⟨a, b, c⟩ := ih (press s (.set m.1 m.2)) r p n
    rw [List.length_cons, List.replicate_succ', List.foldl_append]
    generalize (List.replicate mine.length Press.undo).foldl press r = u at *
    have undone : press u .undo = ⟨put u.now m.1 (s.now m.1), s.past, (m.1, s.now m.1, m.2) :: u.future⟩ := by
      simp only [press] at a ⊢; rw [a]
    simp only [List.foldl_cons, List.foldl_nil, undone]
    refine ⟨trivial, ?_, fun r hr e => ?_⟩
    · simp only [press, put] at b ⊢; split <;> simp_all
    · exact c (press r .redo) (by simp only [press, hr]) (by simp only [press, hr, put, e])
theorem UNDO_2_met : UNDO_2 both := by
  refine ⟨fun h t v => by simp [Desk.after, List.foldl_append, press, put], fun earlier mine others more t off => ?_⟩
  have far : ∀ (l : List (Nat × Nat)) (s : Memory), (∀ o ∈ l, o.1 ≠ t) →
      let r := (arrivals l).foldl press s; r.past = s.past ∧ r.future = s.future ∧ r.now t = s.now t := by
    intro l
    induction l with
    | nil => exact fun _ _ => ⟨rfl, rfl, rfl⟩
    | cons o l ih =>
      intro s off
      have i := ih (press s (.heard o.1 o.2)) fun x hx => off x (List.mem_cons_of_mem _ hx)
      exact ⟨i.1, i.2.1, i.2.2.trans (ite_eq_right (Ne.symm (off o List.mem_cons_self)))⟩
  have one := far others ((sets mine).foldl press (earlier.foldl press both.start)) fun o h => off o (List.mem_append.mpr (.inl h))
  have h := there_and_back t mine _ _ one.1 one.2.2
  have again := fun s => far more s fun o h => off o (List.mem_append.mpr (.inr h))
  simp only [Desk.after, List.foldl_append]
  exact ⟨h.2.1, h.2.2 _ (again _).2.1 ((again _).2.2.trans h.2.1)⟩
/-- Redo asks what the value now showing had replaced, and goes back to that. Red, blue, green, undo, redo gives red. -/
theorem UNDO_2_broken : ¬ UNDO_2 { both with step := fun s p => both.step s (match p with | .redo => .undo | p => p) } := fun all =>
  absurd (all.2 [.set 1 5, .set 1 6] [(1, 7)] [] [] 1 (by simp)).2 (by decide)

/-- `keep seen y` is what is remembered when Alice types `y` and sees `seen`. `gone` are the letters that somebody else has deleted or erased by now. -/
structure Back where
  Kept : Type
  keep : (seen : List Nat) → Nat → Kept
  undo : Kept → (now : List Nat) → List Nat
  redo : Kept → (gone now : List Nat) → List Nat
/-- Whatever has happened to the text since, undo takes away that letter, and redo returns it, unless somebody else has deleted or erased it.
    Neither touches any other. -/
def UNDO_3 (b : Back) : Prop := ∀ seen y now gone, y ∈ seen → (∀ x ∈ now, x ∉ gone) → ∀ x,
  (x ∈ b.undo (b.keep seen y) now ↔ x ∈ now ∧ x ≠ y) ∧ (x ∈ b.redo (b.keep seen y) gone now ↔ x ∈ now ∨ x = y ∧ y ∉ gone)
theorem UNDO_3_met : UNDO_3 ⟨Nat, fun _ y => y, fun y now => now.filter (· ≠ y), fun y gone now => if y ∈ now ∨ y ∈ gone then now else y :: now⟩ := by
  intro seen y now gone _ off x
  refine ⟨by simp, ?_⟩
  dsimp only; split <;> grind
/-- One remembers how many letters stood before it. The other brings the letter back although Bob, meanwhile, deleted it himself. -/
theorem UNDO_3_broken : ¬ UNDO_3 ⟨Nat × Nat, fun seen y => (seen.idxOf y, y), fun k now => now.eraseIdx k.1, fun k _ now => now.insertIdx k.1 k.2⟩ ∧
    ¬ UNDO_3 ⟨Nat, fun _ y => y, fun y now => now.filter (· ≠ y), fun y _ now => if y ∈ now then now else y :: now⟩ :=
  ⟨fun all => absurd ((all [5] 5 [2, 5] [] (by simp) (by simp) 2).1.mpr (by decide)) (by decide),
   fun all => absurd ((all [5] 5 [] [5] (by simp) (by simp) 5).2.mp (by simp)) (by simp)⟩

/-- A value somebody wrote, such as a password. -/
structure Value where (name author : Nat) deriving DecidableEq
/-- Somebody writes a value over the one that is there, deletes it, which is `none`, or asks for an earlier one back. -/
inductive Does where | set (v : Option Value) | back (v : Value)
structure Turn where (day who thing : Nat) (does : Does)
/-- Somebody wrote this value there. -/
def Wrote (h : List Turn) (thing : Nat) (v : Value) : Prop := ∃ x ∈ h, x.thing = thing ∧ x.does = .set (some v)
/-- The value a thing has after these, oldest first. `within` is the declared time in days, and `may` says who may change things.
    Whoever wrote or deleted here was allowed to, and the days are taken as true. -/
abbrev Values := (within : Nat) → (may : Nat → Bool) → List Turn → Nat → Option Value
/-- A value that is written shows, and one that is deleted does not. Whatever value a thing had when somebody took a turn there, whoever that was,
    comes back if somebody who may change things asks within the time from then, whatever was done since. It is the same value by the same author.
    Asking changes no other thing. It changes nothing at all if the person may not change things, or if nobody ever wrote that value there.
    What happens when somebody asks later is left open. -/
def UNDO_7 (s : Values) : Prop := ∀ within may h t, let has := s within may
  (∀ d w v, has (h ++ [⟨d, w, t, .set v⟩]) t = v) ∧
  (∀ v x later d w, has h t = some v → x.thing = t → d ≤ x.day + within → may w = true →
    has (h ++ x :: later ++ [⟨d, w, t, .back v⟩]) t = some v) ∧
  ∀ d w v u, u ≠ t ∨ may w = false ∨ ¬ Wrote h t v → has (h ++ [⟨d, w, t, .back v⟩]) u = has h u
/-- The values now, and those that were there before, each with the day of the turn that found it there. -/
structure Drawer where
  now : Nat → Option Value
  old : List (Nat × Nat × Value)
/-- `keeps` says after which turns the value that was there goes into the drawer. -/
def turn (keeps : Does → Bool) (within : Nat) (may : Nat → Bool) (s : Drawer) (x : Turn) : Drawer where
  now u := if u = x.thing then match x.does with
      | .set v => v
      | .back v => if may x.who && s.old.any (fun k => k.2 == (u, v) && decide (x.day ≤ k.1 + within)) then some v else s.now u
    else s.now u
  old := (if keeps x.does then (s.now x.thing).toList.map (x.day, x.thing, ·) else []) ++ s.old
def drawer (keeps : Does → Bool) : Values := fun within may h => (h.foldl (turn keeps within may) ⟨fun _ => none, []⟩).now
theorem UNDO_7_met : UNDO_7 (drawer fun _ => true) := by
  intro within may h t
  have stays : ∀ (l : List Turn) (s : Drawer), ∀ k ∈ s.old, k ∈ (l.foldl (turn (fun _ => true) within may) s).old := by
    intro l; induction l with
    | nil => exact fun _ _ m => m
    | cons x l ih => exact fun s k m => ih _ k (List.mem_append.mpr (.inr m))
  have known : ∀ (l : List Turn) (s : Drawer), (∀ y ∈ l, y ∈ h) → ((∀ u v, s.now u = some v → Wrote h u v) ∧ ∀ k ∈ s.old, Wrote h k.2.1 k.2.2) →
      let r := l.foldl (turn (fun _ => true) within may) s; (∀ u v, r.now u = some v → Wrote h u v) ∧ ∀ k ∈ r.old, Wrote h k.2.1 k.2.2 := by
    intro l; induction l with
    | nil => exact fun _ _ i => i
    | cons x l ih =>
      refine fun s sub i => ih _ (fun y m => sub y (List.mem_cons_of_mem _ m)) ?_
      have := sub x List.mem_cons_self
      constructor <;> grind [turn, Wrote]
  refine ⟨fun d w v => by simp [drawer, turn], fun v x later d w had on_ soon ok => ?_, fun d w v u no => ?_⟩
  · have kept := stays later (turn (fun _ => true) within may (h.foldl (turn (fun _ => true) within may) ⟨fun _ => none, []⟩) x) (x.day, t, v) (by
      subst on_; simp only [drawer] at had; simp [turn, had])
    simp only [drawer, List.foldl_append, List.foldl_cons, List.foldl_nil]
    simp only [turn, ite_true, ok, Bool.true_and]
    exact ite_eq_left (List.any_eq_true.mpr ⟨_, kept, by simp [soon]⟩)
  · have all := known h ⟨fun _ => none, []⟩ (fun _ m => m) (by simp)
    simp only [drawer, List.foldl_append, List.foldl_cons, List.foldl_nil]
    grind [turn]
/-- Keeps what was deleted, and nothing of what was written over. Forty passwords now read x. -/
theorem UNDO_7_broken : ¬ UNDO_7 (drawer fun | .set none => true | _ => false) := fun all =>
  absurd ((all 30 (· != 6) [⟨1, 1, 0, .set (some ⟨5, 1⟩)⟩] 0).2.1 ⟨5, 1⟩ ⟨2, 6, 0, .set (some ⟨8, 6⟩)⟩ [] 3 2 (by decide) rfl (by decide) (by decide)) (by decide)

/-- `find` says how many rows down the thing referred to is now, or that it was deleted. -/
structure Reference where
  Kept : Type
  keep : (seen : List Nat) → Nat → Kept
  find : Kept → List Nat → Option Nat
/-- What is referred to is found while it is there, and reported as deleted when it is not. -/
def UNDO_8 (r : Reference) : Prop := ∀ seen x now, x ∈ seen →
  (x ∈ now → ∃ i, r.find (r.keep seen x) now = some i ∧ now[i]? = some x) ∧ (x ∉ now → r.find (r.keep seen x) now = none)
theorem UNDO_8_met : UNDO_8 ⟨Nat, fun _ x => x, fun x now => if x ∈ now then some (now.idxOf x) else none⟩ := fun seen x now _ =>
  ⟨fun h => ⟨_, ite_eq_left h, by rw [List.getElem?_eq_getElem (List.idxOf_lt_length_iff.mpr h), List.getElem_idxOf]⟩, fun h => ite_eq_right h⟩
/-- Remembers the row number. -/
theorem UNDO_8_broken : ¬ UNDO_8 ⟨Nat, fun seen x => seen.idxOf x, fun i now => if i < now.length then some i else none⟩ := fun all => by
  obtain ⟨i, e, h⟩ := (all [7] 7 [3, 7] (by simp)).1 (by simp)
  simp at e; subst e; simp at h

/-- A cursor between `above` and `below`. `split` parts a later page into the letters above the cursor and those below. -/
structure Cursor where
  Kept : Type
  keep : (above below : List Nat) → Kept
  split : Kept → List Nat → List Nat × List Nat
/-- Whatever has gone and come since, the cursor is at one place in the page,
    and the letters left from above it are still above it and those left from below still below. -/
def UNDO_9 (c : Cursor) : Prop := ∀ above below now, (∀ a ∈ above, ∀ b ∈ below, a < b) → let s := c.split (c.keep above below) now
  (∀ x, x ∈ now ↔ x ∈ s.1 ∨ x ∈ s.2) ∧ (∀ a ∈ s.1, ∀ b ∈ s.2, a < b) ∧ (∀ x ∈ above, x ∉ s.2) ∧ ∀ x ∈ below, x ∉ s.1
/-- Keeps the place of the letter above it, whether or not the letter is still there. -/
theorem UNDO_9_met : UNDO_9 ⟨Option Nat, fun above _ => above.max?, fun k now =>
    (now.filter fun x => k.any (x ≤ ·), now.filter fun x => !k.any (x ≤ ·))⟩ := by
  intro above below now apart
  simp only [List.mem_filter, high, Bool.not_eq_true', ← Bool.not_eq_true]
  refine ⟨fun x => ⟨fun h => (Classical.em _).imp (⟨h, ·⟩) (⟨h, ·⟩), fun h => h.elim (·.1) (·.1)⟩, fun a ⟨_, c, hc, le⟩ b ⟨_, no⟩ => ?_,
    fun x hx h => h.2 ⟨x, hx, Nat.le_refl _⟩, fun x hx ⟨_, a, ha, le⟩ => Nat.not_lt.mpr le (apart a ha x hx)⟩
  exact Nat.lt_of_not_le fun h => no ⟨c, hc, Nat.le_trans h le⟩
/-- Remembers the letter it follows, and goes to the end when that letter has gone. -/
theorem UNDO_9_broken : ¬ UNDO_9 ⟨Option Nat, fun above _ => above.max?, fun k now => match k with
    | none => ([], now)
    | some k => if k ∈ now then (now.filter (· ≤ k), now.filter (k < ·)) else (now, [])⟩ := fun all =>
  absurd ((all [1] [2] [2] (by simp)).2.2.2 2 (by simp)) (by decide)
end Ecrdt.Marks
