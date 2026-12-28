/-! The order of a text or a list, and deleting a stretch of it. Each requirement is followed by one version that keeps it and one that does not.
    One and the same way of giving places, `paths`, keeps the statements SEQ_1 to SEQ_5 and SEQ_7 below together. For line SEQ-4 that is less than the
    line asks: where people did not start between the same two neighbours it can mix items although some order would not.
    `paths_grow` is its price: whoever types a long run in one go gives every letter a place one step longer than the last.
    Sent in full, that breaks COST-8. `../places` measures what it costs in real editing, and how to say places briefly. -/
namespace Ecrdt.Order

/-- Where things go. `between p q n` is the place of thing `n`, put between two neighbours. -/
structure Order where
  Place : Type
  before : Place → Place → Bool
  between : Place → Place → Nat → Place
/-- The `k`th thing in a run between `p` and `q`, each directly above the last, or each directly below. `w` names the first, and says whose run it is. -/
def Order.run (o : Order) (up : Bool) (p q : o.Place) (w : Nat) : Nat → o.Place
  | 0 => o.between p q w
  | k + 1 => if up then o.between p (o.run up p q w k) w else o.between (o.run up p q w k) q w
/-- A place is a path. A new thing hangs below its upper neighbour, or above the lower one if that already hangs from the upper one.
    What hangs above is negative, so a path that stops is read as if 0 came next. -/
def hang (p q : List Int) (w : Nat) : List Int := if p <+: q then q ++ [Int.negSucc w] else p ++ [Int.ofNat w + 1]
abbrev paths : Order := ⟨List Int, fun p q => decide (p ++ [0] < q ++ [0]), hang⟩
/-- If `p` is above `q`, and `q` does not hang from `p`, everything that hangs from `p` is above `q`. -/
theorem below_off : ∀ {p q : List Int}, ¬ p <+: q → p ++ [0] < q ++ [0] → ∀ s, p ++ s < q ++ [0]
  | [], _, no, _, _ => absurd List.nil_prefix no
  | a :: p, [], _, h, s => by simp [List.cons_lt_cons_iff] at h ⊢; omega
  | a :: p, b :: q, no, h, s => by
    simp only [List.cons_append, List.cons_lt_cons_iff] at h ⊢
    exact h.imp id fun h => ⟨h.1, below_off (fun g => no (List.cons_prefix_cons.mpr ⟨h.1, g⟩)) h.2 s⟩
/-- Everything in a run hangs from its first thing. -/
theorem run_hangs (up : Bool) (p q : List Int) (w : Nat) : ∀ k, ∃ r, paths.run up p q w k = hang p q w ++ r
  | 0 => ⟨[], (List.append_nil _).symm⟩
  | k + 1 => by
    obtain ⟨r, e⟩ := run_hangs up p q w k
    have base : p <+: hang p q w ∧ ¬ hang p q w <+: q := by
      unfold hang; split <;> rename_i h
      · exact ⟨h.trans (List.prefix_append _ _), fun h => by have := h.length_le; simp at this; omega⟩
      · exact ⟨List.prefix_append _ _, fun g => h ((List.prefix_append _ _).trans g)⟩
    cases up
    · refine ⟨r ++ [Int.ofNat w + 1], ?_⟩
      show hang (paths.run false p q w k) q w = _
      rw [e, ← List.append_assoc]; exact ite_eq_right fun h => base.2 ((List.prefix_append _ _).trans h)
    · refine ⟨r ++ [Int.negSucc w], ?_⟩
      show hang p (paths.run true p q w k) w = _
      rw [e, ← List.append_assoc]; exact ite_eq_left (base.1.trans (List.prefix_append _ _))
/-- A place is a fraction between its neighbours', and only a tie is settled by who it was. Three of hers and three of his alternate. -/
def fractions : Order where
  Place := Nat × Nat × Nat
  before a b := decide (a.1 * b.2.1 < b.1 * a.2.1 ∨ a.1 * b.2.1 = b.1 * a.2.1 ∧ a.2.2 < b.2.2)
  between p q w := (p.1 + q.1, p.2.1 + q.2.1, w)

/-! ## One order -/

/-- Which of two things comes first, given everything a reader has. A thing is its name and its place. -/
abbrev View (P : Type) := List (Nat × P) → Nat × P → Nat × P → Prop
/-- Of two things that have places of their own exactly one comes first, without going round in circles,
    and it is the same one for a reader who has other things besides, or has lost some. -/
def SEQ_1 {P : Type} (v : View P) : Prop := ∀ h, (∀ a ∈ h, ∀ b ∈ h, a ≠ b → a.2 ≠ b.2) →
  (∀ a ∈ h, ∀ b ∈ h, a ≠ b → (v h a b ∧ ¬ v h b a) ∨ (v h b a ∧ ¬ v h a b)) ∧
  (∀ a ∈ h, ∀ b ∈ h, ∀ c ∈ h, v h a b → v h b c → v h a c) ∧
  ∀ k, ∀ a ∈ h, ∀ b ∈ h, a ∈ k → b ∈ k → (v h a b ↔ v k a b)
theorem before_trans {p q r : List Int} (a : paths.before p q = true) (b : paths.before q r = true) : paths.before p r = true :=
  decide_eq_true (List.lt_trans (of_decide_eq_true a) (of_decide_eq_true b))
theorem before_asymm {p q : List Int} (a : paths.before p q = true) : paths.before q p = false :=
  decide_eq_false (List.lt_asymm (of_decide_eq_true a))
theorem before_total {p q : List Int} (ne : p ≠ q) : paths.before p q = true ∨ paths.before q p = true := by
  apply Classical.byContradiction; intro no
  simp only [not_or, decide_eq_true_eq, List.not_lt] at no
  exact ne (List.append_cancel_right (List.le_antisymm no.2 no.1))
theorem SEQ_1_met : SEQ_1 fun _ a b => paths.before a.2 b.2 = true := fun _ apart =>
  ⟨fun a ha b hb ne => (before_total (apart a ha b hb ne)).imp (fun x => ⟨x, fun y => Bool.noConfusion ((before_asymm x).symm.trans y)⟩) fun x => ⟨x, fun y => Bool.noConfusion ((before_asymm x).symm.trans y)⟩,
   fun _ _ _ _ _ _ => before_trans, fun _ _ _ _ _ _ _ => Iff.rfl⟩
/-- Goes by order of arrival. -/
theorem SEQ_1_broken : ¬ SEQ_1 fun (h : List (Nat × Nat)) a b => h.idxOf a < h.idxOf b := fun all =>
  absurd (((all [(1, 5), (2, 6)] (by simp)).2.2 [(2, 6), (1, 5)] (1, 5) (by simp) (2, 6) (by simp) (by simp) (by simp)).mp (by decide)) (by decide)

/-! ## Putting things somewhere -/

/-- The places are in one order. A thing lands between the two neighbours its author saw. And no two things ever get one place,
    whatever their authors saw. -/
def SEQ_2 (o : Order) : Prop := SEQ_1 (fun _ a b => o.before a.2 b.2 = true) ∧
  (∀ p q, o.before p q = true → ∀ v, o.before p (o.between p q v) = true ∧ o.before (o.between p q v) q = true) ∧
  ∀ p q p' q' v w, v ≠ w → o.between p q v ≠ o.between p' q' w
theorem hang_lands {p q : List Int} (pq : paths.before p q = true) (w : Nat) : paths.before p (hang p q w) = true ∧ paths.before (hang p q w) q = true := by
  replace pq := of_decide_eq_true pq
  simp only [decide_eq_true_eq]
  unfold hang; split <;> rename_i h
  · obtain ⟨r, rfl⟩ := h
    simp only [List.append_assoc]
    refine ⟨List.append_left_lt ?_, List.append_left_lt (List.append_left_lt (by simp [List.cons_lt_cons_iff]))⟩
    rw [List.append_assoc] at pq
    cases r with
    | nil => exact absurd pq (List.lt_irrefl _)
    | cons z r =>
      have : ¬ z < 0 := fun h => List.lt_asymm pq (List.append_left_lt (by simp [List.cons_lt_cons_iff, h]))
      rcases Int.lt_or_eq_of_le (Int.not_lt.mp this) with h | rfl <;> cases r <;> simp [List.cons_lt_cons_iff, *]
  · rw [List.append_assoc]; exact ⟨List.append_left_lt (by simp [List.cons_lt_cons_iff]), below_off h pq _⟩
theorem hang_apart (p q : List Int) {v w : Nat} (ne : v ≠ w) : ∃ g, ∃ s : Nat → Int, (∀ w, hang p q w = g ++ [s w]) ∧ s v ≠ s w := by
  by_cases h : p <+: q
  · exact ⟨q, Int.negSucc, fun w => ite_eq_left h, fun h => ne (Int.negSucc.inj h)⟩
  · exact ⟨p, (Int.ofNat · + 1), fun w => ite_eq_right h, fun h => by simp at h; omega⟩
/-- The last number of a place gives the name of the thing. -/
theorem hang_last (p q : List Int) (w : Nat) : (hang p q w).getLast? = some (Int.negSucc w) ∨ (hang p q w).getLast? = some (Int.ofNat w + 1) := by
  unfold hang; split <;> simp
theorem SEQ_2_met : SEQ_2 paths := ⟨SEQ_1_met, fun _ _ pq v => hang_lands pq v, fun p q p' q' v w ne e => by
  have e : hang p q v = hang p' q' w := e
  have a := hang_last p q v; have b := hang_last p' q' w
  rw [e] at a
  rcases a with a | a <;> rcases b with b | b <;> rw [a] at b <;> simp at b <;> omega⟩
/-- Takes the middle and forgets whose it is. Two people who type at one spot get one place, and nothing can ever go between their letters. -/
theorem SEQ_2_broken : ¬ SEQ_2 { fractions with between := fun p q _ => fractions.between p q 0 } := fun all =>
  absurd rfl (all.2.2 (0, 1, 0) (1, 1, 0) (0, 1, 0) (1, 1, 0) 1 2 (by decide))
/-- What is put between two things still lands between the surviving neighbours, whether the one above it, the one below it or both
    were deleted meanwhile. `now` is what is left. -/
def SEQ_5 (put : (now : List (List Int)) → (l r : List Int) → Nat → List Int) : Prop := ∀ now p l r q n, p ∈ now → q ∈ now →
  (p = l ∨ paths.before p l = true) → paths.before l r = true → (r = q ∨ paths.before r q = true) →
  paths.before p (put now l r n) = true ∧ paths.before (put now l r n) q = true
theorem SEQ_5_met : SEQ_5 fun _ => paths.between := fun _ _ _ _ _ n _ _ a lr b => by
  have c := hang_lands lr n
  exact ⟨a.elim (fun e => e ▸ c.1) (before_trans · c.1), b.elim (fun e => e ▸ c.2) (before_trans c.2)⟩
/-- With the deleted letter forgotten, goes to the front. -/
theorem SEQ_5_broken : ¬ SEQ_5 fun now x q n => if x ∈ now then paths.between x q n else [Int.negSucc 9] := fun all =>
  absurd (all [[1], [3]] [1] [2] [3] [3] 0 (by simp) (by simp) (by decide) (by decide) (by decide)).1 (by decide)

/-- Somebody deletes `d`, which stands between `p` and `q`, and puts something in its place. That stands in front of whatever others,
    who had not heard, put behind `d` meanwhile. -/
def SEQ_7 (put : (p d q : List Int) → Nat → List Int) : Prop := ∀ p d q n, paths.before p d = true → paths.before d q = true →
  paths.before p (put p d q n) = true ∧ paths.before (put p d q n) q = true ∧ ∀ y, paths.before d y = true → paths.before (put p d q n) y = true
/-- Puts it directly above what it replaces, which the device has not yet forgotten. -/
theorem SEQ_7_met : SEQ_7 fun p d _ n => paths.between p d n := fun _ _ _ n a b =>
  have c := hang_lands a n
  ⟨c.1, before_trans c.2 b, fun _ => before_trans c.2⟩
/-- Forgets the deleted letter first. A full stop becomes a comma while somebody types "The" behind it, and the page reads "The,". -/
theorem SEQ_7_broken : ¬ SEQ_7 fun p _ q n => paths.between p q n := fun all =>
  absurd ((all [1] [1, 1] [2] 7 (by decide) (by decide)).2.2 [1, 1, 5] (by decide)) (by decide)

/-! ## Runs -/

/-- When two people work between the same neighbours, neither having seen the other's things, all of one's are above all of the other's. -/
def Unmixed (o : Order) (d e : Bool) : Prop := ∀ p q, o.before p q = true → ∀ v w, v ≠ w →
  (∀ i k, o.before (o.run d p q v i) (o.run e p q w k) = true) ∨ ∀ i k, o.before (o.run e p q w k) (o.run d p q v i) = true
/-- What people type forwards at one place stays whole, and in the order they typed it. For more than two people take them in pairs. -/
def SEQ_3 (o : Order) : Prop := Unmixed o false false ∧ ∀ p q, o.before p q = true → ∀ w k, o.before (o.run false p q w k) (o.run false p q w (k + 1)) = true
/-- The same for things put one above another, and between somebody who works upwards and somebody who works downwards.
    Some order always allows that here. This says nothing of people who started between different neighbours, or who saw some of the others' things. -/
def SEQ_4 (o : Order) : Prop := (∀ d e, Unmixed o d e) ∧ ∀ p q, o.before p q = true → ∀ w k, o.before (o.run true p q w (k + 1)) (o.run true p q w k) = true
theorem unmixed (d e : Bool) : Unmixed paths d e := by
  intro p q _ v w ne
  obtain ⟨g, s, base, off⟩ := hang_apart p q ne
  have key (d e v w) (lt : s v < s w) (i k) : paths.before (paths.run d p q v i) (paths.run e p q w k) = true := by
    obtain ⟨r, hr⟩ := run_hangs d p q v i; obtain ⟨t, ht⟩ := run_hangs e p q w k
    rw [hr, ht, base, base]; simp only [decide_eq_true_eq, List.append_assoc]
    exact List.append_left_lt (by simp [List.cons_lt_cons_iff, lt])
  exact (Int.lt_or_gt_of_ne off).imp (key d e v w) fun h i k => key e d w v h k i
theorem run_in {p q : List Int} (pq : paths.before p q = true) (up : Bool) (w : Nat) : ∀ k, paths.before p (paths.run up p q w k) = true ∧ paths.before (paths.run up p q w k) q = true
  | 0 => hang_lands pq w
  | k + 1 => by
    obtain ⟨a, b⟩ := run_in pq up w k
    cases up
    · exact ⟨before_trans a (hang_lands b w).1, (hang_lands b w).2⟩
    · exact ⟨(hang_lands a w).1, before_trans (hang_lands a w).2 b⟩
theorem SEQ_3_met : SEQ_3 paths := ⟨unmixed false false, fun _ _ pq w k => (hang_lands (run_in pq false w k).2 w).1⟩
theorem SEQ_4_met : SEQ_4 paths := ⟨unmixed, fun _ _ pq w k => (hang_lands (run_in pq true w k).1 w).2⟩
/-- The `k`th letter typed in a row has a place `k` steps longer than the first. -/
theorem paths_grow (w : Nat) : ∀ k, (paths.run false [0] [1] w k : List Int).length = k + 2 := by
  have all : ∀ k, (paths.run false [0] [1] w k : List Int) = 0 :: List.replicate (k + 1) (Int.ofNat w + 1) := by
    intro k
    induction k with
    | zero => simp [Order.run, hang]
    | succ k ih =>
      show hang (paths.run false [0] [1] w k) [1] w = _
      rw [ih]; simp [hang, List.replicate_succ', List.append_assoc]
  intro k; rw [all]; simp
/-- "milk" and "eggs" become "meiglgks". -/
theorem SEQ_3_broken : ¬ SEQ_3 fractions := fun all => by
  rcases all.1 (0, 1, 0) (1, 1, 0) (by decide) 1 2 (by decide) with h | h
  · exact absurd (h 1 0) (by decide)
  · exact absurd (h 0 0) (by decide)
/-- Three of hers and three of his alternate. -/
theorem SEQ_4_broken : ¬ SEQ_4 fractions := fun all => by
  rcases all.1 true true (0, 1, 0) (1, 1, 0) (by decide) 1 2 (by decide) with h | h
  · exact absurd (h 0 1) (by decide)
  · exact absurd (h 0 0) (by decide)
/-- Limit 30: `a`, `b` and `c` were added apart, and `x` was put between `a` and `c` by someone who had not seen `b`.
    As long as `b` keeps its place, it stands between `x` and one of its neighbours. -/
theorem SEQ_4_limit (a b c x : Nat) (_ : a < b) (_ : b < c) (_ : x ≠ b) : (a < b ∧ b < x) ∨ (x < b ∧ b < c) := by omega

/-! ## Deleting a stretch -/

/-- Exactly what somebody listed when deleting goes, however much arrives in between. -/
def SEQ_6 (gone : List (List Nat) → Nat → Prop) : Prop := ∀ deletions n, gone deletions n ↔ ∃ d ∈ deletions, n ∈ d
theorem SEQ_6_met : SEQ_6 fun deletions n => n ∈ deletions.flatten := fun _ _ => List.mem_flatten
/-- Deletes everything from the first to the last. -/
theorem SEQ_6_broken : ¬ SEQ_6 fun deletions n => ∃ d ∈ deletions, ∃ a ∈ d, ∃ b ∈ d, a ≤ n ∧ n ≤ b := fun all =>
  absurd ((all [[1, 3]] 2).mp ⟨[1, 3], by simp, 1, by simp, 3, by simp, by decide, by decide⟩) (by simp)
end Ecrdt.Order
