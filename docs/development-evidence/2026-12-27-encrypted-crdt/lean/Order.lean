/-! The order of a text, a list or a chat, and deleting a stretch of it. Each requirement is followed by one version that keeps it and one that does not.
    One and the same way of giving places, `paths`, keeps the statements SEQ_1 to SEQ_5 and SEQ_7 below together. For line SEQ-4 that is less than the
    line asks: when somebody goes on upwards from a thing that others have seen, it can mix items although some order would not.
    `paths_grow` is its price: whoever types a long run in one go gives every letter a place one step longer than the last.
    Sent in full, that breaks COST-8. `../places` measures what it costs in real editing, and how to say places briefly. -/
namespace Ecrdt.Order

/-- Where things go. `between p q n` is the place of thing `n`, put between two neighbours. -/
structure Order where
  Place : Type
  before : Place → Place → Bool
  between : Place → Place → Nat → Place
/-- The `k`th thing in a run between `p` and `q`, each directly above the last, or each directly below. `w` gives their names. -/
def Order.run (o : Order) (up : Bool) (p q : o.Place) (w : Nat → Nat) : Nat → o.Place
  | 0 => o.between p q (w 0)
  | k + 1 => if up then o.between p (o.run up p q w k) (w (k + 1)) else o.between (o.run up p q w k) q (w (k + 1))
/-- Every place there can be between `t` and `b` if only things with these names are ever put anywhere, by anybody, one after another. -/
inductive Order.Made (o : Order) (t b : o.Place) (names : Nat → Prop) : o.Place → Prop
  | top : o.Made t b names t
  | bottom : o.Made t b names b
  | put {p q n} : o.Made t b names p → o.Made t b names q → o.before p q = true → names n → o.Made t b names (o.between p q n)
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
/-- If `p` is above `q` and does not hang from it, `p` is above everything that hangs from `q`. -/
theorem above_off : ∀ {p q : List Int}, ¬ q <+: p → p ++ [0] < q ++ [0] → ∀ s, p ++ [0] < q ++ (s ++ [0])
  | _, [], no, _, _ => absurd List.nil_prefix no
  | [], b :: q, _, h, s => by
    simp only [List.nil_append, List.cons_append, List.cons_lt_cons_iff] at h ⊢
    exact h.imp id fun h => ⟨h.1, by cases q <;> cases s <;> simp⟩
  | a :: p, b :: q, no, h, s => by
    simp only [List.cons_append, List.cons_lt_cons_iff] at h ⊢
    exact h.imp id fun h => ⟨h.1, above_off (fun g => no (List.cons_prefix_cons.mpr ⟨h.1.symm, g⟩)) h.2 s⟩
theorem hang_off (p q : List Int) (w : Nat) : p <+: hang p q w ∧ ¬ hang p q w <+: q ∧ ¬ hang p q w <+: p := by
  unfold hang; split <;> rename_i h
  · have := h.length_le
    exact ⟨h.trans (List.prefix_append _ _), fun h => by have := h.length_le; simp at this; omega, fun h => by have := h.length_le; simp at this; omega⟩
  · exact ⟨List.prefix_append _ _, fun g => h ((List.prefix_append _ _).trans g), fun h => by have := h.length_le; simp at this; omega⟩
/-- Everything in a run hangs from its first thing. -/
theorem run_hangs (up : Bool) (p q : List Int) (w : Nat → Nat) : ∀ k, ∃ r, paths.run up p q w k = hang p q (w 0) ++ r
  | 0 => ⟨[], (List.append_nil _).symm⟩
  | k + 1 => by
    obtain ⟨r, e⟩ := run_hangs up p q w k
    have base := hang_off p q (w 0)
    cases up
    · refine ⟨r ++ [Int.ofNat (w (k + 1)) + 1], ?_⟩
      show hang (paths.run false p q w k) q _ = _
      rw [e, ← List.append_assoc]; exact ite_eq_right fun h => base.2.1 ((List.prefix_append _ _).trans h)
    · refine ⟨r ++ [Int.negSucc (w (k + 1))], ?_⟩
      show hang p (paths.run true p q w k) _ = _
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
    and it is the same one for a reader who has other things besides, or has lost some, in whatever order they came.
    Deleted things keep their places. Nothing is moved here. A thing that was moved counts with the place it was moved to. -/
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
  have one {p q} (x : paths.before p q = true) : paths.before p q = true ∧ ¬ paths.before q p = true := ⟨x, fun y => by rw [before_asymm x] at y; cases y⟩
  ⟨fun a ha b hb ne => (before_total (apart a ha b hb ne)).imp one one,
   fun _ _ _ _ _ _ => before_trans, fun _ _ _ _ _ _ _ => Iff.rfl⟩
/-- Goes by order of arrival. -/
theorem SEQ_1_broken : ¬ SEQ_1 fun (h : List (Nat × Nat)) a b => h.idxOf a < h.idxOf b := fun all =>
  absurd (((all [(1, 5), (2, 6)] (by simp)).2.2 [(2, 6), (1, 5)] (1, 5) (by simp) (2, 6) (by simp) (by simp) (by simp)).mp (by decide)) (by decide)

/-! ## Putting things somewhere -/

/-- The places are in one order. A thing lands between the two neighbours its author saw. And no two things ever get one place,
    whatever their authors saw. That somebody may move one of them later is left out. -/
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
    were deleted meanwhile. `now` is what is left on the device that works out the place. Every device finds the same one,
    whatever it has left, and no two things get one place. -/
def SEQ_5 (put : (now : List (List Int)) → (l r : List Int) → Nat → List Int) : Prop :=
  (∀ now now' l r l' r' v w, put now l r v = put now' l r v ∧ (v ≠ w → put now l r v ≠ put now l' r' w)) ∧
  ∀ now p l r q n, p ∈ now → q ∈ now → (p = l ∨ paths.before p l = true) → paths.before l r = true → (r = q ∨ paths.before r q = true) →
    paths.before p (put now l r n) = true ∧ paths.before (put now l r n) q = true
theorem SEQ_5_met : SEQ_5 fun _ => paths.between := by
  refine ⟨fun _ _ l r l' r' v w => ⟨rfl, SEQ_2_met.2.2 l r l' r' v w⟩, fun _ _ _ _ _ n _ _ a lr b => ?_⟩
  have c := hang_lands lr n
  exact ⟨a.elim (fun e => e ▸ c.1) (before_trans · c.1), b.elim (fun e => e ▸ c.2) (before_trans c.2)⟩
/-- With the deleted letter forgotten, goes to the front. The text was a x b, and the ! that Carol typed after x appears before a. -/
theorem SEQ_5_broken : ¬ SEQ_5 fun now x q n => if x ∈ now then paths.between x q n else [Int.negSucc 9] := fun all =>
  absurd (all.2 [[1], [3]] [1] [2] [3] [3] 0 (by simp) (by simp) (by decide) (by decide) (by decide)).1 (by decide)

/-- Somebody deletes `d`, which stands between `p` and `q`, and puts something in its place. That stands in front of whatever others,
    who had not heard, put behind `d` meanwhile. When several people replace `d`, each thing gets a place of its own.
    What others put in front of `d` meanwhile may end up on either side of it. -/
def SEQ_7 (put : (p d q : List Int) → Nat → List Int) : Prop := (∀ p d q p' d' q' v w, v ≠ w → put p d q v ≠ put p' d' q' w) ∧
  ∀ p d q n, paths.before p d = true → paths.before d q = true →
    paths.before p (put p d q n) = true ∧ paths.before (put p d q n) q = true ∧ ∀ y, paths.before d y = true → paths.before (put p d q n) y = true
/-- Puts it directly above what it replaces, which the device has not yet forgotten. -/
theorem SEQ_7_met : SEQ_7 fun p d _ n => paths.between p d n := ⟨fun p d _ p' d' _ => SEQ_2_met.2.2 p d p' d', fun _ _ _ n a b =>
  have c := hang_lands a n
  ⟨c.1, before_trans c.2 b, fun _ => before_trans c.2⟩⟩
/-- Forgets the deleted letter first. A full stop becomes a comma while somebody types "The" behind it, and the page reads "The,". -/
theorem SEQ_7_broken : ¬ SEQ_7 fun p _ q n => paths.between p q n := fun all =>
  absurd ((all.2 [1] [1, 1] [2] 7 (by decide) (by decide)).2.2 [1, 1, 5] (by decide)) (by decide)
/-- Puts it exactly where the other stood. Alice and Bob both correct one full stop, and their two letters get one place. -/
theorem SEQ_7_needs_own_place : ¬ SEQ_7 fun _ d _ _ => d := fun all => all.1 [] [] [] [] [] [] 1 2 (by decide) rfl

/-! ## Runs -/

/-- Alice makes a run between any two neighbours, downwards or upwards. Whatever others put anywhere, as long as nobody among them
    had seen any of it, stands wholly above it or wholly below it. So any number of runs made apart stay whole, wherever each was begun. -/
def Whole (o : Order) (up : Bool) : Prop := ∀ t b, o.before t b = true → ∀ w : Nat → Nat, let others := o.Made t b fun n => ∀ k, n ≠ w k
  ∀ p q, others p → others q → o.before p q = true → ∀ x, others x →
    (∀ k, o.before x (o.run up p q w k) = true) ∨ ∀ k, o.before (o.run up p q w k) x = true
/-- For things placed by hand. Runs typed forwards stay whole. That each keeps the order in which it was typed follows from SEQ_2.
    Things ordered by time are for SEQ_8. -/
def SEQ_3 (o : Order) : Prop := SEQ_2 o ∧ Whole o false
/-- And so do things put one above another, whatever others do beside them, upwards or downwards. This says nothing of what happens
    once somebody else's thing has arrived between two of hers and she goes on there. -/
def SEQ_4 (o : Order) : Prop := SEQ_3 o ∧ Whole o true
/-- Nothing that others put anywhere hangs from a thing they have not seen. -/
theorem made_off {t b : List Int} {names : Nat → Prop} (tb : paths.before t b = true) {p q : List Int} {n : Nat} (new : ¬ names n)
    (hp : paths.Made t b names p) (hq : paths.Made t b names q) (pq : paths.before p q = true) : ∀ {x}, paths.Made t b names x → ¬ hang p q n <+: x := by
  have ends {x} (h : paths.Made t b names x) : paths.before x t = false ∧ paths.before b x = false := by
    have self (p : List Int) : paths.before p p = false := decide_eq_false (List.lt_irrefl _)
    have : (x = t ∨ paths.before t x = true) ∧ (x = b ∨ paths.before x b = true) := by
      induction h with
      | top => exact ⟨.inl rfl, .inr tb⟩
      | bottom => exact ⟨.inr tb, .inl rfl⟩
      | @put _ _ m _ _ lt _ l r =>
        have ⟨c, d⟩ := hang_lands lt m
        exact ⟨.inr (l.1.elim (fun e => e ▸ c) (before_trans · c)), .inr (r.2.elim (fun e => e ▸ d) (before_trans d))⟩
    exact ⟨this.1.elim (fun e => e ▸ self x) before_asymm, this.2.elim (fun e => e ▸ self x) before_asymm⟩
  have ⟨c, d⟩ := hang_lands pq n
  have ⟨_, offq, offp⟩ := hang_off p q n
  intro x h
  induction h with
  | top =>
    rintro ⟨r, e⟩
    have := decide_eq_true (above_off offp (of_decide_eq_true c) r)
    rw [← List.append_assoc, e, show decide _ = false from (ends hp).1] at this; cases this
  | bottom =>
    rintro ⟨r, e⟩
    have := decide_eq_true (below_off offq (of_decide_eq_true d) (r ++ [0]))
    rw [← List.append_assoc, e, show decide _ = false from (ends hq).2] at this; cases this
  | @put p' q' m _ _ _ hm l r =>
    have ⟨g, s, on_, e⟩ : ∃ g s, (g = p' ∨ g = q') ∧ hang p' q' m = g ++ [s] := by
      unfold hang; split
      · exact ⟨q', _, .inr rfl, rfl⟩
      · exact ⟨p', _, .inl rfl, rfl⟩
    intro (h : hang p q n <+: hang p' q' m)
    rcases List.prefix_concat_iff.mp (e ▸ h) with h | h
    · exact SEQ_2_met.2.2 p q p' q' n m (fun e => new (e ▸ hm)) (h.trans e.symm)
    · exact on_.elim (fun e => l (e ▸ h)) fun e => r (e ▸ h)
theorem whole (up : Bool) : Whole paths up := by
  intro t b tb w _ p q hp hq pq x hx
  have off := made_off tb (n := w 0) (fun h => h 0 rfl) hp hq pq hx
  have ne : x ≠ hang p q (w 0) := fun e => off (e ▸ List.prefix_refl _)
  refine (before_total ne).imp (fun lt k => ?_) fun lt k => ?_ <;> obtain ⟨r, e⟩ := run_hangs up p q w k <;> rw [e] <;>
    refine decide_eq_true ?_ <;> rw [List.append_assoc]
  · exact above_off off (of_decide_eq_true lt) r
  · exact below_off off (of_decide_eq_true lt) _
theorem SEQ_3_met : SEQ_3 paths := ⟨SEQ_2_met, whole false⟩
theorem SEQ_4_met : SEQ_4 paths := ⟨SEQ_3_met, whole true⟩
/-- The `k`th letter typed in a row has a place `k` steps longer than the first. -/
theorem paths_grow (w : Nat → Nat) (k : Nat) : (paths.run false [0] [1] w k : List Int).length = k + 2 := by
  have all : ∃ r : List Int, paths.run false [0] [1] w k = 0 :: r ∧ r.length = k + 1 := by
    induction k with
    | zero => exact ⟨_, by simp [Order.run, hang]; rfl, rfl⟩
    | succ k ih =>
      obtain ⟨r, e, l⟩ := ih
      refine ⟨r ++ [Int.ofNat (w (k + 1)) + 1], ?_, by simp [l]⟩
      show hang (paths.run false [0] [1] w k) [1] _ = _
      rw [e]; simp [hang]
  obtain ⟨r, e, l⟩ := all; rw [e, List.length_cons, l]
/-- "milk" and "eggs" become "meiglgks". -/
theorem SEQ_3_broken : ¬ SEQ_3 fractions := fun all => by
  rcases all.2 (0, 1, 0) (1, 1, 0) (by decide) (fun _ => 1) _ _ .top .bottom (by decide) _ (.put .top .bottom (by decide) (n := 2) (by simp)) with h | h
  · exact absurd (h 0) (by decide)
  · exact absurd (h 1) (by decide)
/-- Three of hers and three of his alternate. -/
theorem SEQ_4_broken : ¬ SEQ_4 fractions := fun all => by
  rcases all.2 (0, 1, 0) (1, 1, 0) (by decide) (fun _ => 2) _ _ .top .bottom (by decide) _ (.put .top .bottom (by decide) (n := 1) (by simp)) with h | h
  · exact absurd (h 1) (by decide)
  · exact absurd (h 0) (by decide)
/-- Limit 30: `a`, `b` and `c` were added apart, and `x` was put between `a` and `c` by someone who had not seen `b`.
    As long as `b` keeps its place, it stands between `x` and one of its neighbours. -/
theorem SEQ_4_limit (a b c x : Nat) (_ : a < b) (_ : b < c) (_ : x ≠ b) : (a < b ∧ b < x) ∨ (x < b ∧ b < c) := by omega

/-! ## Deleting a stretch -/

/-- A deletion lists what its author had seen and deleted. -/
structure Cut where
  name : Nat
  listed : List Nat
  /-- Whether it openly covers what others add to the stretch meanwhile. -/
  more : Bool
/-- What it takes away: what is on its list. If it openly covers more, then also what stands inside the stretch and was put there by somebody
    who had not seen the deletion. `knew` are the deletions which that person had seen. -/
def Cut.takes (d : Cut) (knew : List Nat) (n : Nat) : Prop :=
  n ∈ d.listed ∨ d.more = true ∧ d.name ∉ knew ∧ ∃ a ∈ d.listed, ∃ b ∈ d.listed, a ≤ n ∧ n ≤ b
/-- Exactly what some deletion takes goes, however much arrives in between and in whatever order. `cuts` are the deletions that count now.
    Clearing a whole collection is for TYPE-19. -/
def SEQ_6 (gone : (knew : Nat → List Nat) → List Cut → Nat → Prop) : Prop := ∀ knew cuts n, gone knew cuts n ↔ ∃ d ∈ cuts, d.takes (knew n) n
theorem SEQ_6_met : SEQ_6 fun knew cuts n => ∃ d ∈ cuts, d.takes (knew n) n := fun _ _ _ => Iff.rfl
/-- Deletes everything from the first to the last, whatever was declared. Alice deletes a line, and the word Bob typed inside it goes too. -/
theorem SEQ_6_broken : ¬ SEQ_6 fun _ cuts n => ∃ d ∈ cuts, ∃ a ∈ d.listed, ∃ b ∈ d.listed, a ≤ n ∧ n ≤ b := fun all =>
  absurd ((all (fun _ => []) [⟨1, [1, 3], false⟩] 2).mp ⟨_, .head _, 1, by simp, 3, by simp, by decide, by decide⟩) (by simp [Cut.takes])

/-! ## Order by time -/

/-- A message in a chat, or an entry in a diary. -/
structure Post where
  name : Nat
  /-- What its author says the time was. -/
  time : Nat
  /-- What its author says they had seen: the names of all of it, and of everything the authors of those had seen. -/
  seen : List Nat := []
/-- Posts in the order in which they were made, newest first. No device knows that order.
    No name is used twice, and nobody has seen what was not there yet. -/
def Real : List Post → Prop
  | [] => True
  | p :: older => Real older ∧ p.name ∉ p.seen ∧ ∀ a ∈ older, a.name ≠ p.name ∧ p.name ∉ a.seen ∧ (a.name ∈ p.seen → ∀ n ∈ a.seen, n ∈ p.seen)
/-- `place` is what goes out with a post, given the places of everything its author had seen, the time it states and its name.
    `above` says which of two posts stands above the other, given everything a reader has. -/
structure Timeline where
  Place : Type
  place : (seen : List Place) → (time name : Nat) → Place
  above : View Place
def Timeline.all (t : Timeline) : List Post → List (Post × t.Place)
  | [] => []
  | p :: older => (p, t.place (((t.all older).filter (·.1.name ∈ p.seen)).map (·.2)) p.time p.name) :: t.all older
/-- Every post has a place of its own, which follows from what its author had seen, in whatever order they had heard it. There is one order
    for everybody, in whatever order things arrive, and a late arrival never turns round two that are there.
    Nothing stands above something its author had seen, however wrong anybody's clock is.
    Otherwise the earlier time stands above the later one. The only excuse is that its author had seen something that states a time
    as late as the later one, or later, and that the author of the later one had not seen. So if nobody states a time that contradicts
    what they had seen, the order is simply that of the times. Both wishes cannot always be met, as `SEQ_8_limit` shows, and what was
    seen comes first. Equal times may stand either way round. Whether a stated time is true is for KNOW-17. -/
def SEQ_8 (t : Timeline) : Prop := SEQ_1 t.above ∧ (∀ s s' time name, (∀ p, p ∈ s ↔ p ∈ s') → t.place s time name = t.place s' time name) ∧
  ∀ posts, Real posts → let all := t.all posts
  let here := all.map fun x => (x.1.name, x.2)
  (∀ x ∈ here, ∀ y ∈ here, x ≠ y → x.2 ≠ y.2) ∧ ∀ a ∈ all, ∀ b ∈ all,
    a.1.name ∈ b.1.seen ∨ a.1.time < b.1.time ∧ (∀ s ∈ posts, s.name ∈ a.1.seen → s.name ∉ b.1.seen → s.time < b.1.time) →
    t.above here (a.1.name, a.2) (b.1.name, b.2)
/-- Of the places seen, the one furthest down, without the times at its end that are earlier than this one. Then this time. -/
def under (seen : List (List Nat)) (t : Nat) : List Nat := (seen.max?.getD []).takeWhile (t ≤ ·) ++ [t]
/-- A place is a row of times, and the name settles a tie. Somebody whose time is earlier than what they answer writes it behind the time of that. -/
def byTime : Timeline where
  Place := List Nat × Nat
  place seen t n := (under (seen.map (·.1)) t, n)
  above _ a b := a.2.1 < b.2.1 ∨ a.2.1 = b.2.1 ∧ a.2.2 < b.2.2
theorem cut_after (t : Nat) (p : List Nat) : p < p.takeWhile (t ≤ ·) ++ [t] := by
  induction p with
  | nil => simp
  | cons a p ih => rw [List.takeWhile_cons]; split <;> simp_all [List.cons_lt_cons_iff]
theorem under_after {seen : List (List Nat)} (t : Nat) {p : List Nat} (h : p ∈ seen) : p < under seen t := by
  have := cut_after t (seen.max?.getD [])
  cases e : seen.max? with
  | none => simp [List.max?_eq_none_iff.mp e] at h
  | some m => have := (List.max?_eq_some_iff.mp e).2 p h; unfold under; simp only [e, Option.getD_some] at *; grind
theorem cut_before {t : Nat} : ∀ {p b : List Nat}, p < b → (∀ x ∈ b, t < x) → p.takeWhile (t ≤ ·) ++ [t] < b
  | _, [], h, _ => absurd h (List.not_lt_nil _)
  | [], b :: bs, _, all => by simp [List.cons_lt_cons_iff, all]
  | a :: p, b :: bs, h, all => by
    have ih := fun h => cut_before (p := p) (b := bs) h fun x hx => all x (.tail _ hx)
    have := all b (.head _)
    rw [List.takeWhile_cons]
    simp only [List.cons_lt_cons_iff] at h
    split <;> simp_all [List.cons_lt_cons_iff] <;> grind
theorem under_late {seen : List (List Nat)} {t : Nat} : ∀ s ∈ under seen t, t ≤ s := fun s h => (List.mem_append.mp h).elim
  (fun h => of_decide_eq_true (List.all_eq_true.mp List.all_takeWhile s h)) fun h => by simp at h; omega
theorem posted {t : Timeline} : ∀ {l : List Post} {x}, x ∈ t.all l → x.1 ∈ l
  | _ :: _, _, h => (List.mem_cons.mp h).elim (· ▸ .head _) fun h => .tail _ (posted h)
/-- Whoever has seen a post has seen what its author had seen. -/
theorem closed : ∀ {l : List Post}, Real l → ∀ a ∈ l, ∀ s ∈ l, s.name = a.name ∨ s.name ∈ a.seen → ∀ n ∈ s.seen, n ∈ a.seen
  | p :: l, r, a, ha, s, hs, h, n, hn => by
    rcases List.mem_cons.mp ha with rfl | ha' <;> rcases List.mem_cons.mp hs with rfl | hs'
    · exact hn
    · exact (r.2.2 s hs').2.2 (h.resolve_left (r.2.2 s hs').1) n hn
    · exact absurd h (not_or.mpr ⟨fun e => (r.2.2 a ha').1 e.symm, (r.2.2 a ha').2.1⟩)
    · exact closed r.1 a ha' s hs' h n hn
/-- What a place looks like, that a post has one place, and that it stands under everything its author had seen. -/
theorem own : ∀ {l : List Post}, Real l → ∀ x ∈ byTime.all l, x.2.2 = x.1.name ∧ (∃ q, x.2.1 = under q x.1.time) ∧
    ∀ y ∈ byTime.all l, (x.1.name = y.1.name → x = y) ∧ (x.1.name ∈ y.1.seen → x.2.1 < y.2.1)
  | p :: l, r, x, hx => by
    have other {z} (h : z ∈ byTime.all l) := r.2.2 z.1 (posted h)
    rcases List.mem_cons.mp hx with rfl | hx
    · refine ⟨rfl, ⟨_, rfl⟩, fun y hy => ?_⟩
      rcases List.mem_cons.mp hy with rfl | hy
      · exact ⟨fun _ => rfl, fun h => absurd h r.2.1⟩
      · exact ⟨fun h => absurd h.symm (other hy).1, fun h => absurd h (other hy).2.1⟩
    · have ⟨a, b, c⟩ := own r.1 x hx
      refine ⟨a, b, fun y hy => ?_⟩
      rcases List.mem_cons.mp hy with rfl | hy
      · exact ⟨fun h => absurd h (other hx).1, fun h => under_after _ (List.mem_map.mpr
          ⟨x.2, List.mem_map.mpr ⟨x, List.mem_filter.mpr ⟨hx, by simpa using h⟩, rfl⟩, rfl⟩)⟩
      · exact c y hy
/-- Take some posts together with everything their authors had seen. If each of them stands above `b` or states an earlier time
    than all the times in `b`, they all stand above it. -/
theorem all_above (b : List Nat) (some : [] < b) (who : Nat → Prop) : ∀ l, (∀ s ∈ l, who s.name → ∀ n ∈ s.seen, who n) →
    (∀ x ∈ byTime.all l, who x.1.name → x.2.1 < b ∨ ∀ t ∈ b, x.1.time < t) → ∀ x ∈ byTime.all l, who x.1.name → x.2.1 < b
  | p :: l, cl, all, x, hx, w => by
    have ih := all_above b some who l (fun s hs => cl s (.tail _ hs)) fun x hx => all x (.tail _ hx)
    rcases List.mem_cons.mp hx with rfl | h
    · refine (all _ hx w).elim id fun early => cut_before ?_ early
      cases e : List.max? (α := List Nat) _ with
      | none => exact some
      | some m =>
        obtain ⟨_, hq, rfl⟩ := List.mem_map.mp (List.max?_mem e)
        obtain ⟨z, hz, rfl⟩ := List.mem_map.mp hq
        have hz := List.mem_filter.mp hz
        exact ih z hz.1 (cl p (.head _) w _ (by simpa using hz.2))
    · exact ih x h w
theorem SEQ_8_met : SEQ_8 byTime := by
  refine ⟨fun h apart => ⟨fun a ha b hb ne => ?_, fun a _ b _ c _ x y => ?_, fun _ _ _ _ _ _ _ => Iff.rfl⟩, fun s s' time name same => ?_,
    fun posts r => ⟨?_, fun a ha b hb => ?_⟩⟩
  · have := apart a ha b hb ne; obtain ⟨_, p, n⟩ := a; obtain ⟨_, q, m⟩ := b; simp only [byTime] at *; grind
  · simp only [byTime] at *; grind
  · have same p : p ∈ s.map (·.1) ↔ p ∈ s'.map (·.1) := by simp only [List.mem_map, same]
    have : (s.map (·.1)).max? = (s'.map (·.1)).max? := by
      cases e : (s.map (·.1)).max? with
      | none => rw [List.max?_eq_none_iff] at e; exact (List.max?_eq_none_iff.mpr (List.eq_nil_iff_forall_not_mem.mpr fun p h => by simp [← same p, e] at h)).symm
      | some m => simp only [List.max?_eq_some_iff, same] at e; exact (List.max?_eq_some_iff.mpr e).symm
    exact congrArg (fun m => ((m.getD []).takeWhile (time ≤ ·) ++ [time], name)) this
  · simp only [List.mem_map]
    rintro _ ⟨x, hx, rfl⟩ _ ⟨y, hy, rfl⟩ ne e
    have ⟨a, _, c⟩ := own r x hx
    have e : x.2 = y.2 := e
    exact ne (by rw [(c y hy).1 (by rw [← a, ← (own r y hy).1, e])])
  · rintro (h | ⟨early, no⟩)
    · exact .inl (((own r a ha).2.2 b hb).2 h)
    · obtain ⟨_, ⟨q, e⟩, _⟩ := own r b hb
      have late : ∀ t ∈ b.2.1, b.1.time ≤ t := by rw [e]; exact under_late
      refine .inl (all_above b.2.1 (by rw [e]; cases h : under q b.1.time <;> simp_all [under]) (fun n => n = a.1.name ∨ n ∈ a.1.seen) posts
        (fun s hs w n hn => .inr (closed r _ (posted ha) s hs w n hn)) (fun x hx w => ?_) a ha (.inl rfl))
      by_cases m : x.1.name ∈ b.1.seen
      · exact .inl (((own r x hx).2.2 b hb).2 m)
      · have : x.1.time < b.1.time := w.elim (fun e => ((own r x hx).2.2 a ha).1 e ▸ early) fun h => no x.1 (posted hx) h m
        exact .inr fun t ht => Nat.lt_of_lt_of_le this (late t ht)
/-- Goes by the stated time alone. Bob's phone is slow, and his "Yes, do it" stands above Alice's question. -/
theorem SEQ_8_broken : ¬ SEQ_8 { byTime with place := fun _ t n => ([t], n) } := fun all => by
  have := (all.2.2 [⟨2, 830, [1]⟩, ⟨1, 900, []⟩] (by simp [Real])).2 _ (.tail _ (.head _)) _ (.head _) (.inl (by decide))
  simp [byTime, List.cons_lt_cons_iff] at this
/-- States one more than the latest time seen. Mallory once writes at 9999. Everybody reads it, and from then on nobody's time counts any more:
    what Bob says at 9:06 stands below what Carol, apart from him, says at 9:30. -/
theorem SEQ_8_needs_times : ¬ SEQ_8 { byTime with place := fun seen t n => ([max t (((seen.map (·.1.headD 0)).max?.getD 0) + 1)], n) } := fun all => by
  have := (all.2.2 [⟨4, 930, [1]⟩, ⟨3, 906, [1, 2]⟩, ⟨2, 905, [1]⟩, ⟨1, 9999, []⟩] (by simp [Real])).2 _ (.tail _ (.head _)) _ (.head _)
    (.inr (by simp))
  simp [byTime, List.cons_lt_cons_iff, Timeline.all] at this
/-- Limit 37: Alice's clock is fast, and she writes at 10:00. Bob reads that and answers at 9:05. Carol, apart from both, writes at 9:30.
    No order puts each thing above its answers and also puts whatever was made apart in the order of its times. -/
theorem SEQ_8_limit (above : Post → Post → Prop) (on : ∀ a b c, above a b → above b c → above a c) (no : ∀ a, ¬ above a a) :
    let all : List Post := [⟨1, 1000, []⟩, ⟨2, 905, [1]⟩, ⟨3, 930, []⟩]
    ¬ ∀ a ∈ all, ∀ b ∈ all, a.name ∈ b.seen ∨ b.name ∉ a.seen ∧ a.time < b.time → above a b := fun h => by
  simp at h
  exact no _ (on _ _ _ h.1 (on _ _ _ h.2.1 h.2.2))
end Ecrdt.Order
