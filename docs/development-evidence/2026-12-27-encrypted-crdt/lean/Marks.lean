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
/-- Whatever the marks say, the characters are those of the text, and a marked letter that is still there is bold where it stands.
    Where nothing is marked, nothing is bold. How far a mark reaches beyond the letters it was put on is for MARK_2 and MARK_3. -/
def MARK_1 (p : Page) : Prop := ∀ text marks, (p text marks).map (·.1) = text.map (·.2) ∧ (∀ x ∈ p text [], x.2 = false) ∧
  ∀ (i : Nat) (l : Nat × Char), text[i]? = some l → (∃ m ∈ marks, l ∈ m) → (p text marks)[i]? = some (l.2, true)
theorem MARK_1_met : MARK_1 fun text marks => text.map fun l => (l.2, marks.any (·.contains l)) := fun text marks =>
  ⟨by simp [Function.comp_def], by simp, fun i l at_ ⟨m, hm, hl⟩ => by
    have : marks.any (·.contains l) = true := List.any_eq_true.mpr ⟨m, hm, List.contains_iff_mem.mpr hl⟩
    rw [List.getElem?_map, at_, Option.map_some, this]⟩
/-- Takes the word out and puts a bold copy in. Bob has corrected "cat" to "cut" meanwhile, and the page reads "ucat". -/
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
/-- The history is in the order in which the acts count, whatever order they came in. A character here is what somebody typed at once.
    Whatever was typed or deleted, what shows is whole characters, none of them twice, even if its typing came twice.
    Typing a new one shows it, and leaves the others there in their order. Deleting some or all parts of one leaves the others too,
    and deleting all of them takes it away. Where a new one goes is for SEQ-2 to say. What looks like one character but was made
    by two edits may come apart: Bob typed a hand, Alice gave it a colour, and he deletes the hand. -/
def TEXT_1 (t : Text) : Prop := ∀ size h, (∃ whole : List Nat, whole.Nodup ∧ t size h = whole.flatMap (parts size)) ∧
  (∀ n after, (t size h).Sublist (t size (h ++ [.type n after])) ∧
    ((∀ k ∈ h, k.name ≠ n) → ∀ u ∈ parts size n, u ∈ t size (h ++ [.type n after]))) ∧
  (∀ n ps, (t size (h ++ [.delete n ps])).Sublist (t size h) ∧ ∀ u ∈ t size h, u.1 ≠ n → u ∈ t size (h ++ [.delete n ps])) ∧
  ∀ n, ∀ u ∈ t size (h ++ [.delete n (List.range (size n))]), u.1 ≠ n
/-- Keeps characters whole. A deletion of any part takes the character, and typing inside one goes after it. -/
def chars (cs : List Nat) : Key → List Nat
  | .type n after => if n ∈ cs then cs else cs.insertIdx (after.elim 0 fun a => if a.1 ∈ cs then cs.idxOf a.1 + 1 else 0) n
  | .delete n _ => cs.filter (· ≠ n)
theorem in_front (n : Nat) : ∀ (l : List Nat) i, l.Sublist (l.insertIdx i n)
  | l, 0 => List.sublist_cons_self n l
  | [], _ + 1 => List.nil_sublist _
  | a :: l, i + 1 => .cons_cons a (in_front n l i)
theorem chars_type (cs : List Nat) (n : Nat) (after) : cs.Sublist (chars cs (.type n after)) ∧ n ∈ chars cs (.type n after) ∧
    (cs.Nodup → (chars cs (.type n after)).Nodup) := by
  unfold chars; dsimp only; split <;> rename_i new
  · exact ⟨List.Sublist.refl _, new, id⟩
  · generalize e : after.elim 0 _ = i
    have ok : i ≤ cs.length := by
      subst e; cases after with
      | none => exact Nat.zero_le _
      | some a => dsimp only [Option.elim]; split <;> rename_i h
                  · exact List.idxOf_lt_length_iff.mpr h
                  · exact Nat.zero_le _
    have p := List.perm_insertIdx n cs ok
    exact ⟨in_front n cs i, p.mem_iff.mpr (.head _), fun nd => p.nodup_iff.mpr (List.nodup_cons.mpr ⟨new, nd⟩)⟩
theorem TEXT_1_met : TEXT_1 fun size h => (h.foldl chars []).flatMap (parts size) := by
  have own {size c} {u : Nat × Nat} (h : u ∈ parts size c) : u.1 = c := by obtain ⟨_, _, rfl⟩ := List.mem_map.mp h; rfl
  have once : ∀ (h : List Key) cs, cs.Nodup → (h.foldl chars cs).Nodup := by
    intro h; induction h with
    | nil => exact fun _ => id
    | cons k h ih => exact fun cs nd => ih _ (match k with | .type n after => (chars_type cs n after).2.2 nd | .delete .. => nd.sublist List.filter_sublist)
  have flat {size} {a b : List Nat} (s : a.Sublist b) : (a.flatMap (parts size)).Sublist (b.flatMap (parts size)) := by
    induction s with
    | slnil => exact .slnil
    | cons c _ ih => exact ih.trans (List.sublist_append_right _ _)
    | cons_cons c _ ih => exact (List.Sublist.refl _).append ih
  refine fun size h => ⟨⟨_, once h [] .nil, rfl⟩, fun n after => ?_, fun n ps => ?_, fun n u => ?_⟩ <;>
    simp only [List.foldl_append, List.foldl_cons, List.foldl_nil]
  · have ⟨a, b, _⟩ := chars_type (h.foldl chars []) n after
    exact ⟨flat a, fun _ u hu => List.mem_flatMap.mpr ⟨n, b, hu⟩⟩
  · refine ⟨flat List.filter_sublist, fun u hu ne => ?_⟩
    obtain ⟨c, hc, uc⟩ := List.mem_flatMap.mp hu
    exact List.mem_flatMap.mpr ⟨c, List.mem_filter.mpr ⟨hc, by simpa using own uc ▸ ne⟩, uc⟩
  · simp only [chars, List.mem_flatMap, List.mem_filter, decide_eq_true_eq]
    exact fun ⟨c, ⟨_, ne⟩, uc⟩ => own uc ▸ ne
/-- Works on parts. Half an emoji can be deleted, and a letter can be typed between its halves. -/
def byParts : Text := fun size h => h.foldl (fun us k => match k with
  | .type n (some a) => if a ∈ us then us.flatMap fun u => if u = a then u :: parts size n else [u] else parts size n ++ us
  | .type n none => parts size n ++ us
  | .delete n gone => us.filter fun u => !(u.1 == n && gone.contains u.2)) []
theorem TEXT_1_broken : ¬ TEXT_1 byParts := fun all => by
  obtain ⟨whole, _, e⟩ := (all (fun _ => 2) [.type 1 none, .delete 1 [1]]).1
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
/-- What a kind of mark declares: whether it also covers text that others put inside it, whether text typed right before or right after joins,
    and whether two can share a letter. -/
structure Rule where
  inside : Bool
  before : Bool
  after : Bool
  both : Bool
/-- A mark covers what it was put on, and what stands between that if its kind says so. -/
def Choice.Covers (c : Choice) (r : Rule) (x : Nat) : Prop := x ∈ c.inside ∨ r.inside = true ∧ Within c.inside x
/-- It leaves out what its author saw and left out, and, unless its kind covers that, whatever others put inside. -/
def Choice.Spares (c : Choice) (r : Rule) (x : Nat) : Prop := c.Beyond x ∨ Within c.inside x ∧ ¬ c.Covers r x
/-- `keep` is what is recorded when a mark is made. `on rule held marks x n` says whether mark `n` shows on letter `x`,
    given the letters still held and the marks of one kind, each with its name. -/
structure Marking where
  Kept : Type
  keep : Choice → Kept
  on : Rule → (held : List Nat) → List (Nat × Kept) → Nat → Nat → Bool

/-- The places at both ends and next to them, kept whether or not the letters are. And the names of the letters marked. -/
structure Ends where
  outer : Option Nat
  first : Option Nat
  last : Option Nat
  next : Option Nat
  marked : List Nat
def Ends.reach (r : Rule) (k : Ends) (x : Nat) : Bool :=
  (k.first.any (· ≤ x) || r.before && !k.outer.any (x ≤ ·)) && (k.last.any (x ≤ ·) || r.after && !k.next.any (· ≤ x)) &&
    (!(k.first.any (· ≤ x) && k.last.any (x ≤ ·)) || r.inside || k.marked.contains x)
/-- Where marks cannot share a letter, the one with the greatest name has it. -/
def ends : Marking where
  Kept := Ends
  keep c := ⟨c.left.max?, c.inside.min?, c.inside.max?, c.right.min?, c.inside⟩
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
    (((∃ a ∈ c.inside, a ≤ x) ∨ r.before = true ∧ ∀ a ∈ c.left, a < x) ∧
      ((∃ b ∈ c.inside, x ≤ b) ∨ r.after = true ∧ ∀ b ∈ c.right, x < b)) ∧ (Within c.inside x → r.inside = true ∨ x ∈ c.inside) := by
  have a := high c.left x; have b := low c.right x; have d := low c.inside x; have e := high c.inside x
  simp only [ends, Ends.reach, Bool.and_eq_true, Bool.or_eq_true, d, e, Bool.not_eq_true', ← Bool.not_eq_true, a, b, List.contains_iff_mem, Within]
  simp only [not_exists, not_and, Nat.not_le, or_assoc, Decidable.imp_iff_not_or]
theorem reach_in {r : Rule} {c : Choice} {x : Nat} (h : c.Covers r x) : (ends.keep c).reach r x = true := by
  have w : Within c.inside x := h.elim (fun h => ⟨⟨x, h, Nat.le_refl _⟩, x, h, Nat.le_refl _⟩) (·.2)
  exact (reach_iff r c x).mpr ⟨⟨.inl w.1, .inl w.2⟩, fun _ => h.symm.imp (·.1) id⟩
theorem reach_out {r : Rule} {c : Choice} {x : Nat} (real : c.Real) (o : c.Spares r x) : (ends.keep c).reach r x = false := by
  rw [← Bool.not_eq_true, reach_iff]
  rintro ⟨⟨a, b⟩, i⟩
  rcases o with (⟨l, hl, le⟩ | ⟨l, hl, le⟩) | ⟨w, no⟩
  · rcases a with ⟨a, ha, h⟩ | ⟨_, h⟩
    · have := real.2.1 l hl a ha; omega
    · have := h l hl; omega
  · rcases b with ⟨a, ha, h⟩ | ⟨_, h⟩
    · have := real.2.2 a ha l hl; omega
    · have := h l hl; omega
  · exact no ((i w).symm.imp id (⟨·, w⟩))

/-- A mark is on every letter it was put on, whichever letters are left, and on no letter its author saw and left out.
    What others put strictly inside it, then or later, is covered too, unless its kind says that it covers only what its author saw.
    This is about one mark on a text. Several are for MARK_4 and MARK_5. -/
def MARK_2 (m : Marking) : Prop := ∀ rule held n (c : Choice) x, c.Real →
  (c.Covers rule x → m.on rule held [(n, m.keep c)] x n = true) ∧ (c.Spares rule x → m.on rule held [(n, m.keep c)] x n = false)
theorem alone (r : Rule) (held : List Nat) (n : Nat) (k : Ends) (x : Nat) : ends.on r held [(n, k)] x n = k.reach r x := by simp [ends]
theorem MARK_2_met : MARK_2 ends := fun rule held n _ x real =>
  ⟨fun w => (alone rule held n _ x).trans (reach_in w), fun o => (alone rule held n _ x).trans (reach_out real o)⟩
/-- Marks the letters it names, so "brown" stays plain. -/
def named : Marking := ⟨List Nat, (·.inside), fun _ _ marks x n => marks.any fun m => m.1 == n && m.2.contains x⟩
/-- Goes by the marked letters that are still there. -/
def neighbours : Marking := ⟨List Nat, (·.inside), fun _ held marks x n => marks.any fun m => m.1 == n && decide (Within (m.2.filter held.contains) x)⟩
theorem MARK_2_broken : ¬ MARK_2 named ∧ ¬ MARK_2 neighbours :=
  ⟨fun all => absurd ((all ⟨true, false, false, true⟩ [1, 2, 3] 7 ⟨[], [1, 3], []⟩ 2 (by simp [Choice.Real])).1 (.inr (by decide))) (by decide),
   fun all => absurd ((all ⟨true, false, false, true⟩ [2] 7 ⟨[], [1, 3], []⟩ 2 (by simp [Choice.Real])).1 (.inr (by decide))) (by decide)⟩
/-- Covers whatever stands inside, whatever its kind says. Alice marks "Dana may sign" as approved, Bob puts in "not",
    and the page says that she approved that. -/
theorem MARK_2_needs_kind : ¬ MARK_2 { ends with on := fun r => ends.on { r with inside := true } } := fun all =>
  absurd ((all ⟨false, false, false, true⟩ [1, 2, 3] 7 ⟨[], [1, 3], []⟩ 2 (by simp [Choice.Real])).2 (.inr ⟨by decide, by simp [Choice.Covers]⟩)) (by decide)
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
  · have no : ¬ ∃ a ∈ c.inside, x ≤ a := fun ⟨a, ha, le⟩ => absurd (h a ha) (Nat.not_lt.mpr le)
    exact ⟨fun ⟨⟨_, b⟩, _⟩ => (b.resolve_left no).1, fun e => ⟨⟨.inl ⟨i, hi, Nat.le_of_lt (h i hi)⟩, .inr ⟨e, g⟩⟩, fun w => absurd w.2 no⟩⟩
  · have no : ¬ ∃ a ∈ c.inside, a ≤ x := fun ⟨a, ha, le⟩ => absurd (h a ha) (Nat.not_lt.mpr le)
    exact ⟨fun ⟨⟨b, _⟩, _⟩ => (b.resolve_left no).1, fun e => ⟨⟨.inr ⟨e, g⟩, .inl ⟨i, hi, Nat.le_of_lt (h i hi)⟩⟩, fun w => absurd w.1 no⟩⟩
/-- Lets every mark grow at its end, links included. -/
theorem MARK_3_broken : ¬ MARK_3 { ends with on := fun r => ends.on { r with after := true } } := fun all =>
  absurd ((all ⟨true, false, false, false⟩ [1, 2] 7 ⟨[], [1], []⟩ 2 (by simp [Choice.Real])).1 (by simp) (by simp)) (by decide)
/-- Whether mark `n` shows on letter `x` when a text has these marks. -/
def Marking.shows (m : Marking) (r : Rule) (held : List Nat) (l : List (Nat × Choice)) (x n : Nat) : Bool := m.on r held (l.map fun p => (p.1, m.keep p.2)) x n
/-- However many marks of one kind are on a text, each with a name of its own: if the kind allows it, each shows wherever it would show if it were
    the only one. If not, exactly one shows on a letter where any of them would.
    What shows where is the same for everybody who has the same marks, in whatever order they came and whichever letters are left. -/
def MARK_4 (m : Marking) : Prop := MARK_2 m ∧ (∀ rule held held' l k, (∀ x, x ∈ l ↔ x ∈ k) → ∀ x n, m.on rule held l x n = m.on rule held' k x n) ∧
  ∀ rule held l x, (l.map (·.1)).Nodup → let shown := m.shows rule held l x; ∀ p ∈ l, m.shows rule held [p] x p.1 = true →
    (rule.both = true → shown p.1 = true) ∧ (rule.both = false → ∃ q ∈ l, shown q.1 = true ∧ ∀ o ∈ l, shown o.1 = true → o = q)
theorem same_name {l : List (Nat × Choice)} (own : (l.map (·.1)).Nodup) : ∀ p ∈ l, ∀ q ∈ l, p.1 = q.1 → p = q := by induction l <;> grind
theorem greatest (P : Nat × Choice → Prop) (l : List (Nat × Choice)) (h : ∃ p ∈ l, P p) : ∃ q ∈ l, P q ∧ ∀ o ∈ l, P o → o.1 ≤ q.1 := by
  induction l with
  | nil => simp at h
  | cons a l ih => by_cases r : ∃ p ∈ l, P p <;> by_cases P a <;> grind
theorem shows_iff (r : Rule) (held : List Nat) {l : List (Nat × Choice)} (x : Nat) (own : (l.map (·.1)).Nodup) {p : Nat × Choice} (hp : p ∈ l) :
    ends.shows r held l x p.1 = true ↔
      ends.shows r held [p] x p.1 = true ∧ (r.both = true ∨ ∀ o ∈ l, ends.shows r held [o] x o.1 = true → o.1 ≤ p.1) := by
  have one (o : Nat × Choice) : ends.shows r held [o] x o.1 = (ends.keep o.2).reach r x := alone ..
  simp only [one]
  simp only [Marking.shows, ends, List.any_map, List.all_map, List.any_eq_true, List.all_eq_true, Bool.and_eq_true, Bool.or_eq_true, Function.comp_apply,
    beq_iff_eq, decide_eq_true_eq, Bool.not_eq_true', ← Bool.not_eq_true, Decidable.imp_iff_not_or]
  exact ⟨fun ⟨q, hq, ⟨e, a⟩, b⟩ => by cases same_name own q hq p hp e; exact ⟨a, b⟩, fun ⟨a, b⟩ => ⟨p, hp, ⟨rfl, a⟩, b⟩⟩
theorem MARK_4_met : MARK_4 ends := by
  refine ⟨MARK_2_met, fun rule held held' (l k : List (Nat × Ends)) s x n => ?_, fun rule held l x own p hp on_ => ⟨fun yes => ?_, fun no => ?_⟩⟩
  · replace s : ∀ x : Nat × Ends, x ∈ l ↔ x ∈ k := s
    rw [Bool.eq_iff_iff]; simp only [ends, List.any_eq_true, List.all_eq_true, Bool.and_eq_true, Bool.or_eq_true, s _]
  · exact (shows_iff rule held x own hp).mpr ⟨on_, .inl yes⟩
  · have ⟨q, hq, on_, most⟩ := greatest (fun p => ends.shows rule held [p] x p.1 = true) l ⟨p, hp, on_⟩
    refine ⟨q, hq, (shows_iff rule held x own hq).mpr ⟨on_, .inr most⟩, fun o ho sh => ?_⟩
    have ⟨a, b⟩ := (shows_iff rule held x own ho).mp sh
    exact same_name own o ho q hq (Nat.le_antisymm (most o ho a) ((b.resolve_left (by simp [no])) q hq on_))
/-- Treats comments like colours: the later one replaces the other. -/
theorem MARK_4_broken : ¬ MARK_4 { ends with on := fun r => ends.on { r with both := false } } := fun all =>
  absurd ((all.2.2 ⟨true, false, false, true⟩ [1] [(7, ⟨[], [1], []⟩), (8, ⟨[], [1], []⟩)] 1 (by simp) _ (.head _) (by decide)).1 rfl) (by decide)
/-- Of several marks of one kind none shows where it would not show if it were the only one, and each shows where none of the others would,
    whether or not two can share a letter. Which of them show where they overlap is for MARK_4. -/
def MARK_5 (m : Marking) : Prop := MARK_2 m ∧ ∀ rule held l x, (l.map (·.1)).Nodup → ∀ p ∈ l, let alone p := m.shows rule held [p] x p.1
  (alone p = false → m.shows rule held l x p.1 = false) ∧ (alone p = true → (∀ q ∈ l, q ≠ p → alone q = false) → m.shows rule held l x p.1 = true)
theorem MARK_5_met : MARK_5 ends := by
  refine ⟨MARK_2_met, fun rule held l x own p hp => ?_⟩
  dsimp only; rw [← Bool.not_eq_true, ← Bool.not_eq_true, shows_iff rule held x own hp]
  refine ⟨fun out h => out h.1, fun on_ rest => ⟨on_, .inr fun o ho h => ?_⟩⟩
  by_cases e : o = p
  · exact e ▸ Nat.le_refl _
  · rw [rest o ho e] at h; cases h
/-- When two colours meet, the later one replaces the whole of the other. "The fox" is 1 2, "fox jumped" is 2 3, and 1 is not red. -/
def replaces : Marking := { ends with on := fun r held l x n => ends.on r held l x n && l.all fun o => decide (o.1 ≤ n) || !(l.any fun m => m.1 == n &&
  o.2.marked.any m.2.marked.contains) }
theorem MARK_5_broken : ¬ MARK_5 replaces := fun all =>
  absurd ((all.2 ⟨true, false, false, false⟩ [1, 2, 3] [(7, ⟨[], [1, 2], [3]⟩), (8, ⟨[1], [2, 3], []⟩)] 1 (by simp) _ (.head _)).2 (by decide)
    (by simp; decide)) (by decide)
/-- Somebody moves the letters `inside`, and `now` is what stands in the text when that is merged.
    The answer is the passage in its new place, and the letters the application is told stayed behind. -/
abbrev Mover := (inside now : List Nat) → List Nat × List Nat
/-- What was moved arrives, in the order it had. Everything typed inside arrives or is reported. Nothing from outside comes along,
    and nothing is reported that arrived or never stood inside. What is typed there after the move is known is left out. -/
def MOVE_3 (m : Mover) : Prop := ∀ inside now, let (arrived, told) := m inside now
  (∀ x ∈ inside, x ∈ now → x ∈ arrived) ∧ (∀ x ∈ now, Within inside x → x ∈ arrived ∨ x ∈ told) ∧
  (∀ x ∈ told, x ∈ now ∧ x ∉ arrived ∧ Within inside x) ∧ arrived.Sublist now ∧ ∀ x ∈ arrived, Within inside x
/-- One version takes such letters along. Another leaves them and says so. -/
theorem MOVE_3_met : (MOVE_3 fun inside now => (now.filter (Within inside ·), [])) ∧
    MOVE_3 fun inside now => (now.filter (· ∈ inside), now.filter fun x => Within inside x ∧ x ∉ inside) := by
  have own {l : List Nat} {x} (m : x ∈ l) : Within l x := ⟨⟨_, m, Nat.le_refl _⟩, _, m, Nat.le_refl _⟩
  constructor <;> intro inside now <;> simp only [List.mem_filter, decide_eq_true_eq]
  · exact ⟨fun x i n => ⟨n, own i⟩, fun x n w => .inl ⟨n, w⟩, by simp, List.filter_sublist, fun _ h => h.2⟩
  · exact ⟨fun x i n => ⟨n, i⟩, fun x n w => (Decidable.em (x ∈ inside)).imp (⟨n, ·⟩) (⟨n, w, ·⟩), fun x h => ⟨h.1, fun g => h.2.2 g.2, h.2.1⟩,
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
/-- What Alice sets and what arrives, in the order in which it happens on her device. `true` marks what is hers. -/
def steps (l : List (Bool × Nat × Nat)) : List Press := l.map fun s => if s.1 then .set s.2.1 s.2.2 else .heard s.2.1 s.2.2
def put (f : Nat → Nat) (t v : Nat) : Nat → Nat := fun u => if u = t then v else f u
/-- A setting shows, and changes nothing else. Undo and redo never change a thing that Alice never set.
    After anything at all Alice takes some steps and then more, and other people's settings arrive in between. She undoes all of hers.
    A thing that nobody else touched has the value it had before them. More arrives, and she redoes as many as she had taken first.
    That thing now has the value it had after those. A thing that she did not touch stays as others left it, all the time.
    What becomes of a thing that both have touched is left open. UNDO-6 leaves that to the type. So is redo after yet another step of hers. -/
def UNDO_2 (d : Desk) : Prop :=
  (∀ h t v, d.after (h ++ [.set t v]) = put (d.after h) t v ∧ d.after (h ++ [.heard t v]) = put (d.after h) t v) ∧
  (∀ h t, (∀ v, .set t v ∉ h) → d.after (h ++ [.undo]) t = d.after h t ∧ d.after (h ++ [.redo]) t = d.after h t) ∧
  ∀ earlier first later more t, (∀ s ∈ more, s.1 = false) → let n := first.countP (·.1)
    let made := earlier ++ steps first; let all := made ++ steps later
    let back := all ++ List.replicate (later.countP (·.1) + n) .undo; let again := back ++ steps more ++ List.replicate n .redo
    ((∀ s ∈ first ++ later ++ more, s.1 = false → s.2.1 ≠ t) → d.after back t = d.after earlier t ∧ d.after again t = d.after made t) ∧
    ((∀ s ∈ first ++ later, s.1 = true → s.2.1 ≠ t) → d.after back t = d.after all t ∧ d.after again t = d.after (all ++ steps more) t)
/-- The values now, the steps that can be undone and those that can be redone. -/
structure Memory where
  now : Nat → Nat
  /-- Thing, value before, value after. -/
  past : List (Nat × Nat × Nat)
  future : List (Nat × Nat × Nat)
def press (s : Memory) : Press → Memory
  | .set t v => ⟨put s.now t v, (t, s.now t, v) :: s.past, []⟩
  | .heard t v => { s with now := put s.now t v }
  | .undo => match s.past with | [] => s | (t, a, b) :: past => ⟨put s.now t a, past, (t, a, b) :: s.future⟩
  | .redo => match s.future with | [] => s | (t, a, b) :: future => ⟨put s.now t b, (t, a, b) :: s.past, future⟩
/-- Remembers both values of each step. -/
abbrev both : Desk := ⟨Memory, ⟨fun _ => 0, [], []⟩, press, Memory.now⟩
/-- Alice's steps `l`, all undone and all redone. `alone` says that nobody else touched `t`, and `spared` that she did not. -/
theorem there_and_back (t : Nat) (l : List (Bool × Nat × Nat)) : ∀ s r : Memory, let made := (steps l).foldl press s; let n := l.countP (·.1)
    let alone := ∀ x ∈ l, x.1 = false → x.2.1 ≠ t; let spared := ∀ x ∈ l, x.1 = true → x.2.1 ≠ t
    r.past = made.past → let back := (List.replicate n .undo).foldl press r
    back.past = s.past ∧ (alone → r.now t = made.now t → back.now t = s.now t) ∧ (spared → back.now t = r.now t) ∧
    ∀ r : Memory, r.future = back.future → let again := (List.replicate n .redo).foldl press r
      (alone → r.now t = s.now t → again.now t = made.now t) ∧ (spared → again.now t = r.now t) := by
  induction l with
  | nil => exact fun s r p => ⟨p, fun _ => id, fun _ => rfl, fun r _ => ⟨fun _ => id, fun _ => rfl⟩⟩
  | cons m l ih =>
    intro s r; obtain ⟨mine, u, v⟩ := m; dsimp only; intro p
    have rest {P : Bool × Nat × Nat → Prop} (h : ∀ x ∈ (mine, u, v) :: l, P x) : ∀ x ∈ l, P x := fun x m => h x (.tail _ m)
    cases mine with
    | false =>
      obtain ⟨a, b, c, d⟩ := ih (press s (.heard u v)) r p
      rw [List.countP_cons_of_neg (by simp)]
      have same (h : ∀ x ∈ (false, u, v) :: l, x.1 = false → x.2.1 ≠ t) : (press s (.heard u v)).now t = s.now t :=
        ite_eq_right (Ne.symm (h _ (.head _) rfl))
      exact ⟨a, fun h e => (b (rest h) e).trans (same h), fun h => c (rest h), fun r' f =>
        ⟨fun h e => (d r' f).1 (rest h) (e.trans (same h).symm), fun h => (d r' f).2 (rest h)⟩⟩
    | true =>
      obtain ⟨a, b, c, d⟩ := ih (press s (.set u v)) r p
      rw [List.countP_cons_of_pos rfl, List.replicate_succ', List.foldl_append]
      generalize (List.replicate (l.countP (·.1)) Press.undo).foldl press r = w at *
      have undone : press w .undo = ⟨put w.now u (s.now u), s.past, (u, s.now u, v) :: w.future⟩ := by
        simp only [press] at a ⊢; rw [a]
      simp only [List.foldl_cons, List.foldl_nil, undone]
      have off (h : ∀ x ∈ (true, u, v) :: l, x.1 = true → x.2.1 ≠ t) (f : Nat → Nat) (a : Nat) : put f u a t = f t :=
        ite_eq_right (Ne.symm (h _ (.head _) rfl))
      refine ⟨trivial, fun h e => ?_, fun h => (off h _ _).trans (c (rest h)), fun r' f => ?_⟩
      · have := b (rest h) e
        simp only [press, put] at this ⊢; split <;> simp_all
      · have := d (press r' .redo) (by simp only [press, f])
        rw [List.replicate_succ, List.foldl_cons]
        refine ⟨fun h e => this.1 (rest h) (by simp only [press, f, put, e]), fun h => (this.2 (rest h)).trans ?_⟩
        simp only [press, f]; exact off h _ _
theorem UNDO_2_met : UNDO_2 both := by
  have never : ∀ (h : List Press) (s : Memory) t, (∀ v, .set t v ∉ h) → ((∀ x ∈ s.past, x.1 ≠ t) ∧ ∀ x ∈ s.future, x.1 ≠ t) →
      (∀ x ∈ (h.foldl press s).past, x.1 ≠ t) ∧ ∀ x ∈ (h.foldl press s).future, x.1 ≠ t := by
    intro h; induction h with
    | nil => exact fun _ _ _ i => i
    | cons p h ih =>
      refine fun s t no i => ih _ t (fun v m => no v (.tail _ m)) ?_
      obtain ⟨now, past, future⟩ := s
      cases p with
      | set u v => exact ⟨fun x m => (List.mem_cons.mp m).elim (fun e f => no v (by rw [← f, e]; exact .head _)) (i.1 x), nofun⟩
      | heard => exact i
      | undo => cases past with
        | nil => exact i
        | cons x past => exact ⟨fun y m => i.1 y (.tail _ m), fun y m => (List.mem_cons.mp m).elim (· ▸ i.1 x (.head _)) (i.2 y)⟩
      | redo => cases future with
        | nil => exact i
        | cons x future => exact ⟨fun y m => (List.mem_cons.mp m).elim (· ▸ i.2 x (.head _)) (i.1 y), fun y m => i.2 y (.tail _ m)⟩
  have far : ∀ (l : List (Bool × Nat × Nat)) (s : Memory) t, (∀ x ∈ l, x.1 = false) → let r := (steps l).foldl press s
      r.past = s.past ∧ r.future = s.future ∧ (∀ s' : Memory, s'.now t = s.now t → ((steps l).foldl press s').now t = r.now t) ∧
      ((∀ x ∈ l, x.2.1 ≠ t) → r.now t = s.now t) := by
    intro l; induction l with
    | nil => exact fun _ _ _ => ⟨rfl, rfl, fun _ e => e, fun _ => rfl⟩
    | cons m l ih =>
      intro s t theirs; obtain ⟨mine, u, v⟩ := m
      cases (theirs _ (.head _) : mine = false)
      obtain ⟨a, b, c, d⟩ := ih (press s (.heard u v)) t fun x m => theirs x (.tail _ m)
      exact ⟨a, b, fun s' e => c (press s' (.heard u v)) (by simp only [press, put, e]),
        fun h => (d fun x m => h x (.tail _ m)).trans (ite_eq_right (Ne.symm (h _ (.head _))))⟩
  refine ⟨fun h t v => by simp [Desk.after, List.foldl_append, press], fun h t no => ?_, fun earlier first later more t theirs => ?_⟩
  · have := never h both.start t no (by simp)
    simp only [Desk.after, List.foldl_append, List.foldl_cons, List.foldl_nil]
    generalize h.foldl press both.start = s at this ⊢
    obtain ⟨now, past, future⟩ := s
    constructor
    · cases past with | nil => rfl | cons x past => exact ite_eq_right (Ne.symm (this.1 x (.head _)))
    · cases future with | nil => rfl | cons x future => exact ite_eq_right (Ne.symm (this.2 x (.head _)))
  · simp only [Desk.after, List.foldl_append, ← List.replicate_append_replicate]
    generalize earlier.foldl press both.start = s
    have ⟨a, b, c, _⟩ := there_and_back t later ((steps first).foldl press s) _ rfl
    have ⟨_, b', c', d⟩ := there_and_back t first s _ a
    generalize (List.replicate (first.countP (·.1)) Press.undo).foldl press _ = back at *
    have ⟨_, f, g, k⟩ := far more back t theirs
    refine ⟨fun h => ?_, fun h => ?_⟩
    · have on := b' (fun x m => h x (by simp [m])) (b (fun x m => h x (by simp [m])) rfl)
      exact ⟨on, (d _ f).1 (fun x m => h x (by simp [m])) ((k fun x m => h x (by simp [m]) (theirs x m)).trans on)⟩
    · have off := (c' fun x m => h x (by simp [m])).trans (c fun x m => h x (by simp [m]))
      exact ⟨off, ((d _ f).2 fun x m => h x (by simp [m])).trans (g _ off.symm).symm⟩
/-- Redo asks what the value now showing had replaced, and goes back to that. Red, blue, green, undo, redo gives red. -/
theorem UNDO_2_broken : ¬ UNDO_2 { both with step := fun s p => both.step s (match p with | .redo => .undo | p => p) } := fun all =>
  absurd ((all.2.2 [.set 1 5, .set 1 6] [(true, 1, 7)] [] [] 1 (by simp)).1 (by simp)).2 (by decide)
/-- Undo puts the whole desk back as it was. Alice colours a box, Bob writes a title, she presses undo, and his title is gone. -/
theorem UNDO_2_needs_others : ¬ UNDO_2 ⟨(Nat → Nat) × List (Nat → Nat), (fun _ => 0, []), fun s p => match p, s.2 with
    | .set t v, past => (put s.1 t v, s.1 :: past) | .heard t v, past => (put s.1 t v, past) | .undo, a :: past => (a, past) | _, _ => s, (·.1)⟩ := fun all =>
  absurd ((all.2.2 [] [(true, 1, 5), (false, 2, 8)] [] [] 2 (by simp)).2 (by simp)).1 (by decide)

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
/-- One remembers how many letters stood before it, and takes away a letter of Bob's that arrived since.
    The other brings the letter back although Bob, meanwhile, deleted it himself. -/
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
/-- The value a thing has after these turns, in the order in which they count. `within` is the declared time in days, `may` says who may change
    things, and `reads` who may read which value. That is known from the invitation, so nobody has to see the value to judge it.
    Whoever wrote or deleted here was allowed to, and the days are taken as true. -/
abbrev Values := (within : Nat) → (may : Nat → Bool) → (reads : Nat → Value → Bool) → List Turn → Nat → Option Value
/-- A value that is written shows, one that is deleted does not, and no other thing changes. Whatever value a thing had when somebody took
    a turn there, whoever that was, comes back if somebody who may change things and may read that value asks within the time from then,
    whatever was done since. It is the same value by the same author. Asking brings back that value or changes nothing, and it never changes
    another thing. It changes nothing if the person may not change things or may not read the value, or if nobody ever wrote it there.
    Whether it does when somebody asks too late is left open. Nothing is erased here. What is erased never comes back, and that is for SECRET-30. -/
def UNDO_7 (s : Values) : Prop := ∀ within may reads h t, let has := s within may reads
  (∀ d w v u, has (h ++ [⟨d, w, t, .set v⟩]) u = if u = t then v else has h u) ∧
  (∀ v x later d w, has h t = some v → x.thing = t → d ≤ x.day + within → may w = true → reads w v = true →
    has (h ++ x :: later ++ [⟨d, w, t, .back v⟩]) t = some v) ∧
  ∀ d w v u, let after := has (h ++ [⟨d, w, t, .back v⟩])
    (after t = some v ∨ after t = has h t) ∧ (u ≠ t ∨ may w = false ∨ reads w v = false ∨ ¬ Wrote h t v → after u = has h u)
/-- The values now, and those that were there before, each with the day of the turn that found it there. -/
structure Drawer where
  now : Nat → Option Value
  old : List (Nat × Nat × Value)
/-- `keeps` says after which turns the value that was there goes into the drawer. -/
def turn (keeps : Does → Bool) (within : Nat) (may : Nat → Bool) (reads : Nat → Value → Bool) (s : Drawer) (x : Turn) : Drawer where
  now u := if u = x.thing then match x.does with
      | .set v => v
      | .back v => if may x.who && reads x.who v && s.old.any (fun k => k.2 == (u, v) && decide (x.day ≤ k.1 + within)) then some v else s.now u
    else s.now u
  old := (if keeps x.does then (s.now x.thing).toList.map (x.day, x.thing, ·) else []) ++ s.old
def drawer (keeps : Does → Bool) : Values := fun within may reads h => (h.foldl (turn keeps within may reads) ⟨fun _ => none, []⟩).now
theorem UNDO_7_met : UNDO_7 (drawer fun _ => true) := by
  intro within may reads h t
  have stays : ∀ (l : List Turn) (s : Drawer), ∀ k ∈ s.old, k ∈ (l.foldl (turn (fun _ => true) within may reads) s).old := by
    intro l; induction l with
    | nil => exact fun _ _ m => m
    | cons x l ih => exact fun s k m => ih _ k (List.mem_append.mpr (.inr m))
  have known : ∀ (l : List Turn) (s : Drawer), (∀ y ∈ l, y ∈ h) → ((∀ u v, s.now u = some v → Wrote h u v) ∧ ∀ k ∈ s.old, Wrote h k.2.1 k.2.2) →
      let r := l.foldl (turn (fun _ => true) within may reads) s; (∀ u v, r.now u = some v → Wrote h u v) ∧ ∀ k ∈ r.old, Wrote h k.2.1 k.2.2 := by
    intro l; induction l with
    | nil => exact fun _ _ i => i
    | cons x l ih =>
      refine fun s sub i => ih _ (fun y m => sub y (List.mem_cons_of_mem _ m)) ?_
      have := sub x List.mem_cons_self
      constructor <;> grind [turn, Wrote]
  refine ⟨fun d w v u => by simp [drawer, turn], fun v x later d w had on_ soon ok sees => ?_, fun d w v u => ?_⟩
  · have kept := stays later (turn (fun _ => true) within may reads (h.foldl (turn (fun _ => true) within may reads) ⟨fun _ => none, []⟩) x) (x.day, t, v) (by
      subst on_; simp only [drawer] at had; simp [turn, had])
    simp only [drawer, List.foldl_append, List.foldl_cons, List.foldl_nil]
    simp only [turn, ite_true, ok, sees, Bool.true_and]
    exact ite_eq_left (List.any_eq_true.mpr ⟨_, kept, by simp [soon]⟩)
  · have all := known h ⟨fun _ => none, []⟩ (fun _ m => m) (by simp)
    simp only [drawer, List.foldl_append, List.foldl_cons, List.foldl_nil]
    constructor <;> grind [turn]
/-- Keeps what was deleted, and nothing of what was written over. Forty passwords now read x. -/
theorem UNDO_7_broken : ¬ UNDO_7 (drawer fun | .set none => true | _ => false) := fun all =>
  absurd ((all 30 (· != 6) (fun _ _ => true) [⟨1, 1, 0, .set (some ⟨5, 1⟩)⟩] 0).2.1 ⟨5, 1⟩ ⟨2, 6, 0, .set (some ⟨8, 6⟩)⟩ [] 3 2
    (by decide) rfl (by decide) (by decide) rfl) (by decide)
/-- Never asks who may read it. Alice deletes "the new editor is a bore". Dana, admitted without the past, brings it back and reads it. -/
theorem UNDO_7_needs_reader : ¬ UNDO_7 fun within may _ => drawer (fun _ => true) within may fun _ _ => true := fun all =>
  absurd (((all 30 (fun _ => true) (fun w _ => w != 4) [⟨1, 1, 0, .set (some ⟨5, 1⟩)⟩, ⟨2, 1, 0, .set none⟩] 0).2.2 3 4 ⟨5, 1⟩ 0).2
    (.inr (.inr (.inl rfl)))) (by decide)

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
