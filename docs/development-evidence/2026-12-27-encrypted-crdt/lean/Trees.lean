/-! Moving things. Each requirement is followed by one version that keeps it and one that does not. -/
namespace Ecrdt.Trees

structure Move where
  item : Nat
  to : Nat
  rank : Nat
  deriving DecidableEq, Repr
/-- Which place an item is in, given the moves that count. Where places are themselves items, a move that `TREE_1` skips does not count here. -/
abbrev Placing := List Move → Nat → Nat → Prop
def Distinct (h : List Move) : Prop := ∀ a ∈ h, ∀ b ∈ h, a.rank = b.rank → a = b
/-- An item moved to two places at once is in exactly one, and it is one that somebody moved it to. -/
def MOVE_1 (p : Placing) : Prop := ∀ h, Distinct h → ∀ i, (∀ a b, p h i a → p h i b → a = b) ∧
  ((∃ m ∈ h, m.item = i) → ∃ m ∈ h, m.item = i ∧ p h i m.to)
/-- The highest-ranked move of an item decides. -/
def ranked : Placing := fun h i to => ∃ m ∈ h, m.item = i ∧ m.to = to ∧ ∀ o ∈ h, o.item = i → o.rank ≤ m.rank
theorem MOVE_1_met : MOVE_1 ranked := by
  refine fun h d i => ⟨?_, ?_⟩
  · rintro a b ⟨m, hm, mi, rfl, mr⟩ ⟨n, hn, ni, rfl, nr⟩
    rw [d m hm n hn (Nat.le_antisymm (nr m hm mi) (mr n hn ni))]
  · clear d
    induction h with
    | nil => rintro ⟨m, hm, _⟩; cases hm
    | cons a h ih =>
      rintro ⟨m, hm, mi⟩
      -- The best of the rest, if there is one, against the newest.
      by_cases rest : ∃ m ∈ h, m.item = i
      · obtain ⟨b, hb, bi, c, hc, ci, ct, cr⟩ := ih rest
        by_cases new : a.item = i ∧ c.rank < a.rank
        · refine ⟨a, by simp, new.1, a, by simp, new.1, rfl, fun o ho oi => ?_⟩
          rcases List.mem_cons.mp ho with rfl | ho
          · exact Nat.le_refl _
          · exact Nat.le_of_lt (Nat.lt_of_le_of_lt (cr o ho oi) new.2)
        · refine ⟨b, by simp [hb], bi, c, by simp [hc], ci, ct, fun o ho oi => ?_⟩
          rcases List.mem_cons.mp ho with rfl | ho
          · exact Nat.le_of_not_lt fun lt => new ⟨oi, lt⟩
          · exact cr o ho oi
      · have : m = a := (List.mem_cons.mp hm).resolve_right fun q => rest ⟨m, q, mi⟩
        subst this
        refine ⟨m, by simp, mi, m, by simp, mi, rfl, fun o ho oi => ?_⟩
        rcases List.mem_cons.mp ho with rfl | ho
        · exact Nat.le_refl _
        · exact absurd ⟨o, ho, oi⟩ rest
/-- A move is a removal here and an addition there. -/
theorem MOVE_1_broken : ¬ MOVE_1 fun h i to => ∃ m ∈ h, m.item = i ∧ m.to = to := fun all =>
  absurd ((all [⟨1, 5, 1⟩, ⟨1, 6, 2⟩] (by simp [Distinct]) 1).1 5 6 ⟨⟨1, 5, 1⟩, by simp⟩ ⟨⟨1, 6, 2⟩, by simp⟩) (by decide)

inductive Step where | move (m : Move) | title (item place : Nat) (text : Nat)
  deriving DecidableEq, Repr
/-- An edit to an item reaches it, whether somebody moved it before or after or both. -/
def MOVE_2 (titled : List Step → Nat → Nat → Prop) : Prop := ∀ h i t, titled h i t ↔ ∃ p, .title i p t ∈ h
theorem MOVE_2_met : MOVE_2 fun h i t => ∃ p, .title i p t ∈ h := fun _ _ _ => Iff.rfl
/-- An edit is sent to a place, and the item has left. -/
theorem MOVE_2_broken : ¬ MOVE_2 fun h i t => ∃ p, .title i p t ∈ h ∧ ∀ m, .move m ∈ h → m.item = i → m.to = p := fun all => by
  obtain ⟨p, m, q⟩ := (all [.move ⟨1, 6, 1⟩, .title 1 5 9] 1 9).mpr ⟨5, by simp⟩
  simp at m; subst m
  exact absurd (q ⟨1, 6, 1⟩ (by simp) rfl) (by decide)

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
/-- Whatever moves are accepted, in whatever ranking, nothing ends up inside itself. -/
def TREE_1 (f : Apply) : Prop := ∀ moves, NoLoop (replay f moves)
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
  exact this _ fun x k => by simp [up]
/-- Does as it is told. -/
theorem TREE_1_broken : ¬ TREE_1 put := fun all => all [(1, 2), (2, 1)] 1 1 (by decide)
/-- Going up from anything ends at the top, so everything can be found from there. -/
def Reachable (p : Tree) : Prop := ∀ z, ∃ k, up p k z = none
/-- After any move everything can still be found from the top, and nothing but the item it names is anywhere else than before.
    A move that puts nothing inside itself does what it says. -/
def TREE_2 (f : Apply) : Prop := ∀ p x y, Reachable p → Reachable (f p x y) ∧ (∀ z, z ≠ x → f p x y z = p z) ∧ (p x ≠ none → f p x y x ≠ none) ∧
  ((∀ k, up p k y ≠ some x) → f p x y x = some y)
theorem up_ends {p : Tree} {z k : Nat} (e : up p k z = none) : ∀ j, up p (k + j) z = none := fun j => by rw [up_add, e]; rfl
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
  · rename_i c; exact ⟨r, fun _ _ => rfl, id, fun no => absurd c fun ⟨k, e⟩ => no k e⟩
  · rename_i c
    exact ⟨put_reachable p x y r fun k e => c ⟨k, e⟩, fun z h => ite_eq_right h, fun _ => by simp [put], fun _ => by simp [put]⟩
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
