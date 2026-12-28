/-! Moving things. Each requirement is followed by one version that keeps it and one that does not. -/
namespace Ecrdt.Trees

def Same {A : Type} (h k : List A) : Prop := ∀ x, x ∈ h ↔ x ∈ k

/-- Somebody puts an item in a place, and says which earlier moves they had seen. Making the item somewhere counts as its first move. -/
structure Move where
  name : Nat
  item : Nat
  to : Nat
  seen : List Nat := []
  deriving DecidableEq, Repr
/-- Which place an item is in, given the moves that count. Where places are themselves items, a move that `TREE_1` skips does not count here. -/
abbrev Placing := List Move → Nat → Nat → Prop
/-- A move of this item that nobody who had seen it followed by another one. -/
def Last (h : List Move) (i : Nat) (m : Move) : Prop := m ∈ h ∧ m.item = i ∧ ∀ o ∈ h, o.item = i → m.name ∉ o.seen
/-- An item is never in two places. If two people moved it at once it is where one of them put it, and it is the same place for everybody,
    in whatever order the moves came. A move made after seeing another one prevails over it. Each move has a name of its own. -/
def MOVE_1 (p : Placing) : Prop := (∀ h k, Same h k → ∀ i a, p h i a ↔ p k i a) ∧ ∀ h, (∀ a ∈ h, ∀ b ∈ h, a.name = b.name → a = b) → ∀ i,
  (∀ a b, p h i a → p h i b → a = b) ∧ (∀ a, p h i a → ∃ m, Last h i m ∧ m.to = a) ∧ ((∃ m, Last h i m) → ∃ a, p h i a)
/-- Of the last moves of an item the one with the greatest name decides. -/
def greatest : Placing := fun h i a => ∃ m, Last h i m ∧ m.to = a ∧ ∀ o, Last h i o → o.name ≤ m.name
theorem MOVE_1_met : MOVE_1 greatest := by
  refine ⟨fun h k s i a => by simp only [greatest, Last, s _], fun h own i => ⟨?_, fun a ⟨m, l, e, _⟩ => ⟨m, l, e⟩, ?_⟩⟩
  · rintro a b ⟨m, l, rfl, x⟩ ⟨n, k, rfl, y⟩
    rw [own m l.1 n k.1 (Nat.le_antisymm (y m l) (x n k))]
  · have top : ∀ t, (∀ m, Last h i m → m.name ≤ t) → (∃ m, Last h i m) → ∃ a, greatest h i a := by
      intro t
      induction t with
      | zero => exact fun u ⟨m, l⟩ => ⟨_, m, l, rfl, fun o k => Nat.le_trans (u o k) (Nat.zero_le _)⟩
      | succ t ih =>
        intro u some
        by_cases e : ∃ m, Last h i m ∧ m.name = t + 1
        · obtain ⟨m, l, e⟩ := e; exact ⟨_, m, l, rfl, fun o k => e ▸ u o k⟩
        · exact ih (fun m l => Nat.le_of_lt_succ (Nat.lt_of_le_of_ne (u m l) fun f => e ⟨m, l, f⟩)) some
    have some : ∃ t, ∀ m ∈ h, m.name ≤ t := by
      clear own top
      induction h with
      | nil => exact ⟨0, by simp⟩
      | cons a h ih => obtain ⟨t, u⟩ := ih; exact ⟨max a.name t, by grind⟩
    exact top some.choose fun m l => some.choose_spec m l.1
/-- A move is a removal here and an addition there. A card moved twice at once shows in both lists. -/
theorem MOVE_1_broken : ¬ MOVE_1 fun h i a => ∃ m ∈ h, m.item = i ∧ m.to = a := fun all =>
  absurd ((all.2 [⟨1, 1, 5, []⟩, ⟨2, 1, 6, []⟩] (by simp) 1).1 5 6 ⟨⟨1, 1, 5, []⟩, by simp⟩ ⟨⟨2, 1, 6, []⟩, by simp⟩) (by decide)

/-- Somebody gives an item a title. `place` is where they saw it. -/
structure Title where (who item place text : Nat) deriving DecidableEq
/-- By itself an edit reaches an item where it is now, `at_`, wherever it was when the edit was made, exactly if its author may change things there.
    Which of several titles shows is for REG-1 to say. Who gets to see it there is for SECRET-37, and what somebody else brings along openly for MOVE-4. -/
def MOVE_2 (reach : (at_ : Nat → Nat) → (may : (who place : Nat) → Bool) → List Title → (item text : Nat) → Prop) : Prop :=
  ∀ at_ may h i t, reach at_ may h i t ↔ ∃ x ∈ h, x.item = i ∧ x.text = t ∧ may x.who (at_ i) = true
theorem MOVE_2_met : MOVE_2 fun at_ may h i t => ∃ x ∈ h, x.item = i ∧ x.text = t ∧ may x.who (at_ i) = true := fun _ _ _ _ _ => Iff.rfl
/-- An edit is sent to a place, and the item has left. The slide that Alice moved has the old title. -/
theorem MOVE_2_broken : ¬ MOVE_2 fun at_ may h i t => ∃ x ∈ h, x.item = i ∧ x.text = t ∧ may x.who (at_ i) = true ∧ x.place = at_ i := fun all => by
  obtain ⟨x, m, _, _, _, e⟩ := (all (fun _ => 6) (fun _ _ => true) [⟨2, 1, 5, 9⟩] 1 9).mpr ⟨⟨2, 1, 5, 9⟩, by simp⟩
  simp at m; subst m; cases e
/-- Asks whether the author might change it where he saw it. Mallory may write among the drafts. His edit follows an item to the front page. -/
theorem MOVE_2_needs_right : ¬ MOVE_2 fun _ may h i t => ∃ x ∈ h, x.item = i ∧ x.text = t ∧ may x.who x.place = true := fun all => by
  obtain ⟨x, m, _, _, e⟩ := (all (fun _ => 6) (fun _ place => place == 5) [⟨2, 1, 5, 9⟩] 1 9).mp ⟨⟨2, 1, 5, 9⟩, by simp⟩
  simp at e

/-- What somebody did in one part, such as correcting a word. `heard` names the news that they had about who may write there, and `before` is their edit
    before it there. -/
structure Work where (name maker text part : Nat) (heard : List Nat := []) (before : Option Nat := none)
/-- An act by `by_` that brings a piece of work into part `into`. `signed` says whether the signature of its maker fits it, which everybody can check.
    `also` is whatever else it says of where the work comes from. -/
structure Bringing where (into by_ work maker text : Nat) (signed : Bool) (also : List Nat := [])
  deriving DecidableEq
/-- The news with this name puts somebody out of a part. `honours` names the work that they had brought there and that still counts. -/
structure News where (name part who : Nat) (honours : List Nat := [])
/-- What a device holds, of one part or of more. -/
structure Holds where (acts : List Bringing) (news : List News)
def Holds.only (d : Holds) (p : Nat) : Holds := ⟨d.acts.filter (·.into == p), d.news.filter (·.part == p)⟩
/-- `writes` is what whoever brings some work signs. `shows` is the work that counts in a part: its name, who made it, and what it says. `pays` says whose
    bound the act uses, and in which part. -/
structure Crossing where
  writes : Work → (into by_ : Nat) → Bringing
  shows : Holds → (part : Nat) → List (Nat × Nat × Nat)
  pays : Bringing → Nat × Nat
/-- Work that comes into another part counts there exactly if its maker signed it and somebody brought it whom nothing there puts out, or whose ending there
    still honours it. News about any other part has no say, nor does anything else that the act says. So somebody who may read only the new part and somebody
    who may read both show the same, and nobody waits for news that they may not be told. It shows who made it. Whether its maker may write there makes no
    difference, because somebody who may has openly brought it in (RIGHTS-36). What is written there tells nothing of the part it comes from, of what its
    maker had heard there or of what else they did. If two devices bring the same work, it is there once. The act uses the bound of whoever did it
    (`COST_5`), and never that of the maker.
    Everybody here may write in every part until news puts them out. Not shown: that the name and the signature do not help somebody who guesses where the
    work comes from (SECRET-8). Left out: that an act over the bound does not count. When a device may bring work along by itself is for GO-24, and who may
    read it there for SECRET-37. -/
def MOVE_4 (c : Crossing) : Prop :=
  (∀ w into v, let b := c.writes w into v
    (b.into, b.by_, b.work, b.maker, b.text, b.signed) = (into, v, w.name, w.maker, w.text, true) ∧
    ∀ part heard before, c.writes { w with part, heard, before } into v = b) ∧
  (∀ b, c.pays b = (b.by_, b.into)) ∧ ∀ d p, c.shows (d.only p) p = c.shows d p ∧ (c.shows d p).Nodup ∧
    ∀ x, x ∈ c.shows d p ↔ ∃ b ∈ d.acts, b.into = p ∧ b.signed = true ∧ x = (b.work, b.maker, b.text) ∧
      ∀ n ∈ d.news, n.part = p → n.who = b.by_ → b.work ∈ n.honours
/-- It came to this part, its maker signed it, and nothing that people there may be told puts out whoever brought it without honouring it. -/
def fair (news : List News) (p : Nat) (b : Bringing) : Bool :=
  b.into == p && b.signed && news.all fun n => n.part != p || n.who != b.by_ || n.honours.contains b.work
def brought (d : Holds) (p : Nat) : List (Nat × Nat × Nat) := (d.acts.filter (fair d.news p)).map fun b => (b.work, b.maker, b.text)
def crossing : Crossing :=
  ⟨fun w into v => ⟨into, v, w.name, w.maker, w.text, true, []⟩, fun d p => (brought d p).foldr List.insert [], fun b => (b.by_, b.into)⟩
theorem MOVE_4_met : MOVE_4 crossing := by
  refine ⟨fun w into v => ⟨rfl, fun _ _ _ => rfl⟩, fun _ => rfl, fun d p => ⟨?_, ?_, fun x => ?_⟩⟩
  · have : brought (d.only p) p = brought d p := by
      simp only [brought, Holds.only, List.filter_filter]; congr 1; refine List.filter_congr fun b _ => ?_
      rw [Bool.eq_iff_iff]; simp only [fair, List.all_filter, Bool.and_eq_true, List.all_eq_true]; grind
    simp only [crossing, this]
  · have : ∀ l : List (Nat × Nat × Nat), (l.foldr List.insert []).Nodup := by intro l; induction l <;> grind [List.insert]
    exact this _
  · have : ∀ l : List (Nat × Nat × Nat), x ∈ l.foldr List.insert [] ↔ x ∈ l := by intro l; induction l <;> simp_all
    simp only [crossing, this, brought, List.mem_map, List.mem_filter, fair, Bool.and_eq_true, List.all_eq_true]; grind
/-- Alice moves a note from the board's part, 1, to the staff's part, 2, and brings Carol's correction along. Carol is 3. The first version judges it by
    the news that Carol had heard on the board. Dana may read only the staff's part. She waits for news 7 for ever, and Alice sees nothing wrong. The
    second writes that news down in the staff's part, and everybody there learns that Carol works with the board. The next shows Carol's words as Alice's.
    In the next, Mallory brings Carol's old notes in until Carol has no room left. In the last, Alice's phone and her laptop both bring Carol's
    correction, and it is there twice. -/
theorem MOVE_4_broken :
    ¬ MOVE_4 { crossing with shows := fun d p => crossing.shows { d with acts := d.acts.filter fun b => b.also.all fun n => d.news.any (·.name == n) } p } ∧
    ¬ MOVE_4 { crossing with writes := fun w into v => { crossing.writes w into v with also := w.heard } } ∧
    ¬ MOVE_4 { crossing with shows := fun d p => crossing.shows { d with acts := d.acts.map fun b => { b with maker := b.by_ } } p } ∧
    ¬ MOVE_4 { crossing with pays := fun b => (b.maker, b.into) } ∧ ¬ MOVE_4 { crossing with shows := brought } :=
  ⟨fun all => absurd (all.2.2 ⟨[⟨2, 1, 5, 3, 9, true, [7]⟩], [⟨7, 1, 4, []⟩]⟩ 2).1 (by decide),
   fun all => absurd ((all.1 ⟨5, 3, 9, 1, [7], none⟩ 2 1).2 1 [] none) (by decide),
   fun all => absurd (((all.2.2 ⟨[⟨2, 1, 5, 3, 9, true, []⟩], []⟩ 2).2.2 (5, 3, 9)).mpr (by simp)) (by decide),
   fun all => absurd (all.2.1 ⟨2, 6, 5, 3, 9, true, []⟩) (by decide),
   fun all => absurd (all.2.2 ⟨[⟨2, 1, 5, 3, 9, true, []⟩, ⟨2, 1, 5, 3, 9, true, []⟩], []⟩ 2).2.1 (by decide)⟩

/-! ## No loops

`p x` is the folder `x` is in, if any. -/

abbrev Tree := Nat → Option Nat
/-- Going up `k` folders. -/
def up (p : Tree) : Nat → Nat → Option Nat
  | 0, x => some x
  | k + 1, x => (p x).bind (up p k)
def NoLoop (p : Tree) : Prop := ∀ x k, up p (k + 1) x ≠ some x
def put (p : Tree) (x y : Nat) : Tree := fun z => if z = x then some y else p z

theorem up_add (p : Tree) : ∀ j k x, up p (j + k) x = (up p j x).bind (up p k) := by
  intro j
  induction j with
  | zero => intro k x; simp [up]
  | succ j ih =>
    intro k x
    rw [Nat.succ_add]
    cases h : p x with
    | none => simp [up, h]
    | some y => simpa [up, h] using ih k y
/-- As long as the way up never passes `x`, moving `x` does not change it. -/
theorem up_put (p : Tree) (x y : Nat) : ∀ k z, (∀ j ≤ k, up p j z ≠ some x) → up (put p x y) k z = up p k z := by
  intro k
  induction k with
  | zero => intros; rfl
  | succ k ih =>
    intro z off
    have nz : z ≠ x := fun e => off 0 (Nat.zero_le _) (by simp [up, e])
    simp only [up, put, ite_eq_right nz]
    cases h : p z with
    | none => rfl
    | some w => exact ih w fun j le e => off (j + 1) (Nat.succ_le_succ le) (by simp [up, h, e])
/-- Putting `x` into `y` makes no loop when `y` is not already somewhere inside `x`. -/
theorem put_safe (p : Tree) (x y : Nat) (none : NoLoop p) (outside : ∀ k, up p k y ≠ some x) : NoLoop (put p x y) := by
  intro z k loop
  by_cases meets : ∃ j ≤ k + 1, up p j z = some x
  · -- The way up from `z` reaches `x`, so `x` is on the loop too, and the loop comes back to `x` from `y`.
    have hits : ∃ j, up (put p x y) j z = some x ∧ j ≤ k + 1 := by
      obtain ⟨j, le, hj⟩ := meets
      -- Take the first time.
      have first : ∃ j, up p j z = some x ∧ ∀ i < j, up p i z ≠ some x := by
        induction j using Nat.strongRecOn with
        | ind j ih =>
          by_cases e : ∃ i < j, up p i z = some x
          · obtain ⟨i, lt, hi⟩ := e; exact ih i lt (Nat.le_trans (Nat.le_of_lt lt) le) hi
          · exact ⟨j, hj, fun i lt hi => e ⟨i, lt, hi⟩⟩
      obtain ⟨i, hi, before⟩ := first
      have le' : i ≤ k + 1 := by
        by_cases c : i ≤ j
        · exact Nat.le_trans c le
        · exact absurd hj (before j (Nat.lt_of_not_le c))
      refine ⟨i, ?_, le'⟩
      cases i with
      | zero => simpa [up] using hi
      | succ i =>
        have same := up_put p x y i z fun j lej => before j (Nat.lt_succ_of_le lej)
        rw [up_add _ i 1, same]
        rw [up_add _ i 1] at hi
        cases w : up p i z with
        | none => rw [w] at hi; cases hi
        | some w' =>
          rw [w] at hi
          have nw : w' ≠ x := fun e => before i (Nat.lt_succ_self _) (e ▸ w)
          simpa [up, put, nw] using hi
    obtain ⟨j, hj, _⟩ := hits
    have around : up (put p x y) (k + 1) x = some x := by
      have a : up (put p x y) (k + 1 + j) z = some x := by rw [up_add, loop]; exact hj
      rw [Nat.add_comm, up_add, hj] at a; exact a
    have fromY : up (put p x y) k y = some x := by simpa [up, put] using around
    rw [up_put p x y k y fun j _ => outside j] at fromY
    exact outside k fromY
  · have off : ∀ j ≤ k + 1, up p j z ≠ some x := fun j le e => meets ⟨j, le, e⟩
    rw [up_put p x y (k + 1) z off] at loop
    exact none z k loop

/-- A way of applying one move after another. -/
abbrev Apply := Tree → Nat → Nat → Tree
def replay (f : Apply) : List (Nat × Nat) → Tree := List.foldl (fun p m => f p m.1 m.2) (fun _ => none)
/-- Whatever moves are accepted, nothing ends up inside itself, and a move that puts nothing inside itself is carried out.
    The moves stand in the order in which they count. Everybody has to agree on that order, whatever order they came in.
    That a move changes nothing else is for TREE_2. -/
def TREE_1 (f : Apply) : Prop := ∀ moves, let p := replay f moves; NoLoop p ∧ ∀ x y, (∀ k, up p k y ≠ some x) → f p x y x = some y
open Classical in
/-- Skips a move that would put something inside itself. -/
noncomputable def careful : Apply := fun p x y => if ∃ k, up p k y = some x then p else put p x y
theorem TREE_1_met : TREE_1 careful := by
  intro moves
  have : ∀ (p : Tree), NoLoop p → NoLoop (moves.foldl (fun p m => careful p m.1 m.2) p) := by
    induction moves with
    | nil => intro p h; exact h
    | cons m rest ih =>
      intro p h
      refine ih _ ?_
      show NoLoop (careful p m.1 m.2)
      unfold careful
      split
      · exact h
      · rename_i c; exact put_safe p m.1 m.2 h fun k e => c ⟨k, e⟩
  exact ⟨this _ fun x k => by simp [up], fun x y no => by simp [careful, no, put]⟩
/-- Does as it is told. -/
theorem TREE_1_broken : ¬ TREE_1 put := fun all => (all [(1, 2), (2, 1)]).1 1 1 (by decide)
/-- Going up from anything ends at the top, so everything can be found from there. -/
def Reachable (p : Tree) : Prop := ∀ z, ∃ k, up p k z = none
/-- After any move everything can still be found from the top, and nothing but the item it names is anywhere else than before.
    That item is where the move puts it, or where it was if that would be inside itself. Here everybody may read every folder, and nothing is deleted.
    What was only moved into something that somebody else deletes goes back to where it was, and that is for TYPE-12. -/
def TREE_2 (f : Apply) : Prop := ∀ p x y, Reachable p → Reachable (f p x y) ∧ (∀ z, z ≠ x → f p x y z = p z) ∧
  ((∀ k, up p k y ≠ some x) → f p x y x = some y) ∧ ((∃ k, up p k y = some x) → f p x y x = p x)
theorem put_reachable (p : Tree) (x y : Nat) (r : Reachable p) (outside : ∀ k, up p k y ≠ some x) : Reachable (put p x y) := by
  -- From `y` the way up never meets `x`, so it is as before. From `x` it goes through `y`.
  have fromY : ∃ k, up (put p x y) k y = none := by
    obtain ⟨k, e⟩ := r y; exact ⟨k, by rw [up_put p x y k y fun j _ => outside j]; exact e⟩
  have fromX : ∃ k, up (put p x y) k x = none := by
    obtain ⟨k, e⟩ := fromY; exact ⟨k + 1, by simpa [up, put] using e⟩
  intro z
  by_cases meets : ∃ j, up p j z = some x
  · obtain ⟨j, hj⟩ := meets
    have first : ∃ j, up p j z = some x ∧ ∀ i < j, up p i z ≠ some x := by
      induction j using Nat.strongRecOn with
      | ind j ih =>
        by_cases e : ∃ i < j, up p i z = some x
        · obtain ⟨i, lt, hi⟩ := e; exact ih i lt hi
        · exact ⟨j, hj, fun i lt hi => e ⟨i, lt, hi⟩⟩
    obtain ⟨i, hi, before⟩ := first
    have there : up (put p x y) i z = some x := by
      cases i with
      | zero => simpa [up] using hi
      | succ i =>
        have same := up_put p x y i z fun j lej => before j (Nat.lt_succ_of_le lej)
        rw [up_add _ i 1, same]
        rw [up_add _ i 1] at hi
        cases w : up p i z with
        | none => rw [w] at hi; cases hi
        | some w' =>
          rw [w] at hi
          have nw : w' ≠ x := fun e => before i (Nat.lt_succ_self _) (e ▸ w)
          simpa [up, put, nw] using hi
    obtain ⟨k, e⟩ := fromX
    exact ⟨i + k, by rw [up_add, there]; exact e⟩
  · obtain ⟨k, e⟩ := r z
    exact ⟨k, by rw [up_put p x y k z fun j _ c => meets ⟨j, c⟩]; exact e⟩
theorem TREE_2_met : TREE_2 careful := by
  intro p x y r
  unfold careful
  split
  · rename_i c; exact ⟨r, fun _ _ => rfl, fun no => absurd c fun ⟨k, e⟩ => no k e, fun _ => rfl⟩
  · rename_i c
    exact ⟨put_reachable p x y r fun k e => c ⟨k, e⟩, fun z h => ite_eq_right h, fun _ => by simp [put], (absurd · c)⟩
/-- Does as it is told. A goes into B while B goes into A, and no outline drawn from the top shows either. -/
theorem TREE_2_broken : ¬ TREE_2 put := fun all => by
  have r : Reachable fun z => if z = 2 then some 1 else none := fun z => ⟨2, by by_cases h : z = 2 <;> simp [up, h]⟩
  obtain ⟨k, e⟩ := (all _ 1 2 r).1 1
  have loop : ∀ k, up (put (fun z => if z = 2 then some 1 else none) 1 2) k 1 ≠ none ∧ up (put (fun z => if z = 2 then some 1 else none) 1 2) k 2 ≠ none := by
    intro k; induction k with
    | zero => simp [up]
    | succ k ih => exact ⟨by simpa [up, put] using ih.2, by simpa [up, put] using ih.1⟩
  exact (loop k).1 e
end Ecrdt.Trees
