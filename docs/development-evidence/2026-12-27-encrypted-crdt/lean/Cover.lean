/-! Sealing to exactly the people who are in, by whole branches of a tree. Places are numbered from 0. Branch `i` at height `n` holds the
    places from `i * 2 ^ n` on, `2 ^ n` of them. A real key belongs to each branch, and whoever has a place has the keys of all branches it is in. -/
namespace Ecrdt.Cover

/-- Whether everybody from place `a` on, `k` of them, is in. An empty place counts as out. -/
def full (isIn : Nat → Bool) (a k : Nat) : Bool := (List.range k).all fun j => isIn (a + j)
/-- The largest branches in which everybody is in, below the one of height `n` that begins at place `a`. Each is given by its first place and its height. -/
def cover (isIn : Nat → Bool) : (n a : Nat) → List (Nat × Nat)
  | 0, a => if isIn a then [(a, 0)] else []
  | n + 1, a => if full isIn a (2 ^ (n + 1)) then [(a, n + 1)] else cover isIn n a ++ cover isIn n (a + 2 ^ n)
def Holds (s : Nat) (b : Nat × Nat) : Prop := b.1 ≤ s ∧ s < b.1 + 2 ^ b.2
theorem full_iff {isIn a k} : full isIn a k = true ↔ ∀ s, a ≤ s → s < a + k → isIn s = true := by
  simp only [full, List.all_eq_true, List.mem_range]
  exact ⟨fun h s le lt => by have := h (s - a) (by omega); rwa [Nat.add_sub_cancel' le] at this, fun h j lt => h _ (by omega) (by omega)⟩
/-- Whoever is in can open one of them, and it makes no difference in what order anybody was let in or removed. Whoever is out holds the key of
    none, and so neither do all of them together. That goes for people who come later too, because their places were empty. -/
theorem exact (isIn : Nat → Bool) : ∀ n a s, (∃ b ∈ cover isIn n a, Holds s b) ↔ a ≤ s ∧ s < a + 2 ^ n ∧ isIn s = true := by
  intro n; induction n with
  | zero =>
    intro a s; unfold cover; split
    · next c =>
      simp only [List.mem_singleton, exists_eq_left, Holds, Nat.pow_zero]
      constructor
      · intro h; have : s = a := by omega
        subst this; exact ⟨h.1, h.2, c⟩
      · exact fun h => ⟨h.1, h.2.1⟩
    · next c =>
      constructor
      · rintro ⟨_, m, _⟩; cases m
      · rintro ⟨le, lt, i⟩; have : s = a := by simp only [Nat.pow_zero] at lt; omega
        subst this; exact absurd i c
  | succ n ih =>
    intro a s; unfold cover
    have two : 2 ^ (n + 1) = 2 ^ n + 2 ^ n := by omega
    split
    · next f =>
      simp only [List.mem_singleton, exists_eq_left, Holds]
      exact ⟨fun h => ⟨h.1, h.2, full_iff.mp f s h.1 h.2⟩, fun h => ⟨h.1, h.2.1⟩⟩
    · simp only [List.mem_append, or_and_right, exists_or, ih]
      constructor
      · rintro (h | h) <;> exact ⟨by omega, by omega, h.2.2⟩
      · rintro ⟨le, lt, i⟩
        by_cases c : s < a + 2 ^ n
        · exact .inl ⟨le, c, i⟩
        · exact .inr ⟨by omega, by omega, i⟩
/-- How many places from `a` on, `k` of them, are out. -/
def out (isIn : Nat → Bool) (a k : Nat) : Nat := ((List.range k).filter fun j => !isIn (a + j)).length
theorem out_two (isIn a k) : out isIn a (k + k) = out isIn a k + out isIn (a + k) k := by
  unfold out; rw [List.range_add, List.filter_append, List.length_append, List.filter_map, List.length_map]
  congr 2; apply List.filter_congr; intro x _; simp [Nat.add_assoc]
theorem out_none {isIn a k} (z : out isIn a k = 0) : full isIn a k = true := by
  unfold out at z; rw [List.length_eq_zero_iff, List.filter_eq_nil_iff] at z
  rw [full, List.all_eq_true]; intro j m; simpa using z j m
/-- For each place that is out there is at most one branch at each height. -/
theorem short (isIn : Nat → Bool) : ∀ n a, (cover isIn n a).length ≤ 1 + n * out isIn a (2 ^ n) := by
  intro n; induction n with
  | zero => intro a; unfold cover; split <;> simp
  | succ n ih =>
    intro a; unfold cover
    have two : 2 ^ (n + 1) = 2 ^ n + 2 ^ n := by omega
    split
    · simp
    · next no =>
      rw [List.length_append, two, out_two]
      have l := ih a; have r := ih (a + 2 ^ n)
      have some : 1 ≤ out isIn a (2 ^ n) + out isIn (a + 2 ^ n) (2 ^ n) := by
        rw [← out_two, ← two]; exact Nat.pos_of_ne_zero fun z => no (out_none z)
      rw [Nat.add_mul, Nat.mul_add] at *; omega
end Ecrdt.Cover
