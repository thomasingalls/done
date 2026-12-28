import Order
/-! How large a place that never changes has to get, and what the measured method in `../places` does. -/
namespace Ecrdt.Growth
open Order

/-! ## No method keeps every place short

A place is written in bits. `lt` is any order on places at all, and `between` any way of choosing a place between two others. -/

abbrev Bits := List Bool
structure Method where
  lt : Bits → Bits → Prop
  irrefl : ∀ p, ¬ lt p p
  trans : ∀ p q r, lt p q → lt q r → lt p r
  between : Bits → Bits → Bits
  lands : ∀ p q, lt p q → lt p (between p q) ∧ lt (between p q) q
/-- Somebody puts a thing between `p` and `q`, and then each next one directly below the last (`true`) or directly above it (`false`).
    The place of the last one. -/
def Method.follow (m : Method) (p q : Bits) : List Bool → Bits
  | [] => m.between p q
  | true :: rest => m.follow (m.between p q) q rest
  | false :: rest => m.follow p (m.between p q) rest
theorem follow_in (m : Method) : ∀ cs p q, m.lt p q → m.lt p (m.follow p q cs) ∧ m.lt (m.follow p q cs) q
  | [], p, q, h => m.lands p q h
  | true :: cs, p, q, h => by
    have ⟨a, b⟩ := m.lands p q h
    have ⟨c, d⟩ := follow_in m cs _ q b
    exact ⟨m.trans _ _ _ a c, d⟩
  | false :: cs, p, q, h => by
    have ⟨a, b⟩ := m.lands p q h
    have ⟨c, d⟩ := follow_in m cs p _ a
    exact ⟨c, m.trans _ _ _ d b⟩
/-- Different ways of going on end at different places. -/
theorem follow_apart (m : Method) : ∀ cs ds p q, m.lt p q → m.follow p q cs = m.follow p q ds → cs = ds := by
  intro cs
  induction cs with
  | nil =>
    intro ds p q h e
    have ⟨a, b⟩ := m.lands p q h
    match ds with
    | [] => rfl
    | true :: ds => have := (follow_in m ds _ q b).1; rw [show m.follow (m.between p q) q ds = m.between p q from e.symm] at this; exact absurd this (m.irrefl _)
    | false :: ds => have := (follow_in m ds p _ a).2; rw [show m.follow p (m.between p q) ds = m.between p q from e.symm] at this; exact absurd this (m.irrefl _)
  | cons c cs ih =>
    intro ds p q h e
    have ⟨a, b⟩ := m.lands p q h
    match c, ds with
    | true, [] => have := (follow_in m cs _ q b).1; rw [show m.follow (m.between p q) q cs = m.between p q from e] at this; exact absurd this (m.irrefl _)
    | false, [] => have := (follow_in m cs p _ a).2; rw [show m.follow p (m.between p q) cs = m.between p q from e] at this; exact absurd this (m.irrefl _)
    | true, true :: ds => rw [ih ds _ q b e]
    | false, false :: ds => rw [ih ds p _ a e]
    | true, false :: ds =>
      have x := (follow_in m cs _ q b).1; have y := (follow_in m ds p _ a).2
      rw [show m.follow (m.between p q) q cs = m.follow p (m.between p q) ds from e] at x
      exact absurd (m.trans _ _ _ x y) (m.irrefl _)
    | false, true :: ds =>
      have x := (follow_in m cs p _ a).2; have y := (follow_in m ds _ q b).1
      rw [show m.follow p (m.between p q) cs = m.follow (m.between p q) q ds from e] at x
      exact absurd (m.trans _ _ _ y x) (m.irrefl _)
/-- All strings shorter than `n`. There are `2 ^ n - 1`. -/
def shorter : Nat → List Bits
  | 0 => []
  | n + 1 => [] :: ((shorter n).map (true :: ·) ++ (shorter n).map (false :: ·))
theorem shorter_length (n : Nat) : (shorter n).length + 1 = 2 ^ n := by
  induction n with
  | zero => rfl
  | succ n ih => simp only [shorter, List.length_cons, List.length_append, List.length_map, Nat.pow_succ]; omega
theorem mem_shorter {n : Nat} : ∀ {s : Bits}, s ∈ shorter n ↔ s.length < n := by
  induction n with
  | zero => simp [shorter]
  | succ n ih =>
    intro s
    match s with
    | [] => simp [shorter]
    | true :: s | false :: s => simp [shorter, ih]
theorem shorter_nodup (n : Nat) : (shorter n).Nodup := by
  induction n with
  | zero => simp [shorter]
  | succ n ih =>
    refine List.nodup_cons.mpr ⟨by simp, List.nodup_append.mpr ⟨?_, ?_, ?_⟩⟩
    · exact List.Pairwise.map _ (fun _ _ ne e => ne (List.cons.inj e).2) ih
    · exact List.Pairwise.map _ (fun _ _ ne e => ne (List.cons.inj e).2) ih
    · intro a ha b hb e; obtain ⟨_, _, rfl⟩ := List.mem_map.mp ha; obtain ⟨_, _, rfl⟩ := List.mem_map.mp hb; cases e
theorem no_more {A : Type} [DecidableEq A] : ∀ {l m : List A}, l.Nodup → (∀ x ∈ l, x ∈ m) → l.length ≤ m.length
  | [], _, _, _ => Nat.zero_le _
  | a :: l, m, nd, sub => by
    have ⟨no, nd⟩ := List.nodup_cons.mp nd
    have := no_more (l := l) (m := m.erase a) nd fun x hx => (List.mem_erase_of_ne (by intro e; subst e; exact no hx)).mpr (sub x (List.mem_cons_of_mem _ hx))
    rw [List.length_erase_of_mem (sub a List.mem_cons_self)] at this
    have : 0 < m.length := List.length_pos_of_mem (sub a List.mem_cons_self)
    simp only [List.length_cons]; omega
/-- **Whatever the method, `n` insertions can force a place of at least `n - 1` bits.** The same gap is enough, and one person. -/
theorem some_place_is_long (m : Method) (p q : Bits) (h : m.lt p q) (n : Nat) (pos : 0 < n) :
    ∃ cs : List Bool, cs.length < n ∧ n - 1 ≤ (m.follow p q cs).length := by
  apply Classical.byContradiction; intro none
  have all : ∀ s ∈ (shorter n).map (m.follow p q), s ∈ shorter (n - 1) := by
    intro s hs
    obtain ⟨cs, hc, rfl⟩ := List.mem_map.mp hs
    exact mem_shorter.mpr (Nat.lt_of_not_le fun le => none ⟨cs, mem_shorter.mp hc, le⟩)
  have nd : ((shorter n).map (m.follow p q)).Nodup := List.Pairwise.map _ (fun _ _ ne e => ne (follow_apart m _ _ p q h e)) (shorter_nodup n)
  have := no_more nd all
  rw [List.length_map] at this
  have a := shorter_length n; have b := shorter_length (n - 1)
  have c : 2 ^ n = 2 * 2 ^ (n - 1) := by rw [← Nat.pow_succ']; congr 1; omega
  have : 0 < 2 ^ (n - 1) := Nat.two_pow_pos _
  omega

/-! ## The measured method

`paths`, with two differences. A step that is repeated is written once with a count, which changes nothing here.
And once a run has begun it may go on downwards or upwards, and skip numbers that deleted letters had. -/

/-- Wherever a run goes after it has begun, it stays between the two neighbours it began between. -/
theorem run_lands {p q : List Int} (pq : paths.before p q = true) (n : Nat) (t : List Int) :
    paths.before p (hang p q n ++ t) = true ∧ paths.before (hang p q n ++ t) q = true := by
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
  · rw [List.append_assoc, List.append_assoc]
    exact ⟨List.append_left_lt (by simp [List.cons_lt_cons_iff]), below_off h pq _⟩
/-- And the runs of two people who began between the same neighbours stay apart, wherever each of them goes. -/
theorem runs_apart (p q : List Int) {v w : Nat} (ne : v ≠ w) :
    (∀ s t, paths.before (hang p q v ++ s) (hang p q w ++ t) = true) ∨ ∀ s t, paths.before (hang p q w ++ t) (hang p q v ++ s) = true := by
  obtain ⟨g, s, base, off⟩ := hang_apart p q ne
  refine (Int.lt_or_gt_of_ne off).imp (fun h a b => ?_) fun h a b => ?_ <;>
    · rw [base, base]; simp only [decide_eq_true_eq, List.append_assoc]
      exact List.append_left_lt (by simp [List.cons_lt_cons_iff, h])
/-- How many runs a place goes through, one after another. Written with counts, that is how long it is. -/
def runs : List Int → Nat
  | [] => 0
  | [_] => 1
  | a :: b :: l => (if a.natAbs = b.natAbs then 0 else 1) + runs (b :: l)
theorem runs_in (a : Int) : ∀ l : List Int, (∀ b ∈ l, b.natAbs = a.natAbs) → runs (a :: l) = 1
  | [], _ => rfl
  | b :: l, h => by
    have hb := h b (by simp)
    have := runs_in b l fun c hc => (h c (by simp [hc])).trans hb.symm
    simp only [runs, hb, ite_true, this]
theorem runs_append (l : List Int) (a : Int) (t : List Int) (h : ∀ b ∈ t, b.natAbs = a.natAbs) : runs (l ++ a :: t) ≤ runs l + 1 := by
  induction l with
  | nil => simp [runs_in a t h, runs]
  | cons b l ih =>
    cases l with
    | nil => simp only [List.cons_append, List.nil_append, runs, runs_in a t h]; split <;> omega
    | cons c l => simp only [List.cons_append, runs] at *; omega
/-- **One edit lengthens a place by one run at most**, whoever makes it and however far the run has gone. -/
theorem one_run (p q : List Int) (n : Nat) (t : List Int) (own : ∀ b ∈ t, b.natAbs = n + 1) : runs (hang p q n ++ t) ≤ max (runs p) (runs q) + 1 := by
  unfold hang; split <;> rw [List.append_assoc]
  · exact Nat.le_trans (runs_append _ _ _ fun b hb => own b hb) (Nat.succ_le_succ (Nat.le_max_right _ _))
  · exact Nat.le_trans (runs_append _ _ _ fun b hb => own b hb) (Nat.succ_le_succ (Nat.le_max_left _ _))
end Ecrdt.Growth
