import Survive
/-! Rows of the table of limits, each with the condition it needs. A row number is the row in `1042-limits.md`. -/
namespace Ecrdt.Limits

/-- Most rows are this. Whoever must act sees the same in two situations that need different actions. -/
theorem two_worlds {World Sight Act : Type} (see : World → Sight) (act : Sight → Act) (right : World → Act → Prop)
    (a b : World) (same : see a = see b) (clash : ∀ x, ¬ (right a x ∧ right b x)) : ¬ ∀ w, right w (act (see w)) :=
  fun all => clash _ ⟨all a, same ▸ all b⟩

/-- 2. In one world `x` is live. In the other somebody unreachable has deleted it.
    Whoever admits a reader sees the same, and must show it in one and not in the other. -/
theorem prompt_and_private {Sight : Type} (see : Bool → Sight) (same : see true = see false) (show_ : Sight → Bool) :
    ¬ ∀ live, show_ (see live) = live := two_worlds see show_ (fun live s => s = live) true false same (by rintro _ ⟨rfl, h⟩; cases h)
/-- 4. The same late edit was written before the removal in one world and after it in the other. -/
theorem late_or_backdated {Sight : Type} (see : Bool → Sight) (same : see true = see false) (accept : Sight → Bool) :
    ¬ ∀ honest, accept (see honest) = honest := prompt_and_private see same accept
/-- 10 and 21. A hidden edit and no edit look alike to someone who hears only from whoever hides it. -/
theorem hidden_split {Sight : Type} (see : Bool → Sight) (same : see true = see false) (warn : Sight → Bool) :
    ¬ ∀ hidden, warn (see hidden) = hidden := prompt_and_private see same warn
/-- 11. The owner and a thief restore the same copy. -/
theorem owner_or_thief {Sight : Type} (see : Bool → Sight) (same : see true = see false) (welcome : Sight → Bool) :
    ¬ ∀ owner, welcome (see owner) = owner := prompt_and_private see same welcome

/-- 5. Two people who can each make the same claim, apart, and are each told at once that it is theirs. -/
theorem exclusive_offline {Claim : Type} (final : List Claim → Claim → Prop) (a b : Claim) (ne : a ≠ b)
    (atOnce : final [a] a ∧ final [b] b) (lasting : ∀ h c d, final h c → final (h ++ [d]) c ∧ final (d :: h) c)
    (exclusive : ∀ h c d, final h c → final h d → c = d) : False :=
  ne (exclusive [a, b] a b (lasting [a] a b atOnce.1).1 (lasting [b] b a atOnce.2).2)
/-- 6. Ten in the account, and each of two phones may spend eight and have it count. -/
theorem strict_limit_offline (counts : List Nat → Prop) (alone : counts [8]) (together : counts [8] → counts [8] → counts [8, 8])
    (strict : ∀ spent, counts spent → spent.sum ≤ 10) : False := absurd (strict _ (together alone alone)) (by decide)
/-- 7. What is final never changes, so nothing that could still change it may arrive. -/
theorem final_and_open {Event Answer : Type} (observe : List Event → Answer) (h late : List Event) (changes : observe (h ++ late) ≠ observe h) :
    ¬ ∀ later, observe (h ++ later) = observe h := fun all => changes (all late)

/-- A list of kept things shorter than the list of pasts repeats somewhere. -/
theorem repeats {A : Type} [DecidableEq A] (f : Nat → A) : ∀ (kept : List A) (n : Nat), kept.length < n → (∀ i < n, f i ∈ kept) →
    ∃ i j, i < j ∧ j < n ∧ f i = f j := by
  intro kept n
  induction n generalizing kept with
  | zero => intro lt; exact absurd lt (Nat.not_lt_zero _)
  | succ n ih =>
    intro lt all
    by_cases again : ∃ i, i < n ∧ f i = f n
    · obtain ⟨i, hi, e⟩ := again; exact ⟨i, n, hi, Nat.lt_succ_self _, e⟩
    · have mem : f n ∈ kept := all n (Nat.lt_succ_self _)
      have len : (kept.erase (f n)).length < n := by
        rw [List.length_erase_of_mem mem]
        have : 0 < kept.length := List.length_pos_of_mem mem
        omega
      obtain ⟨i, j, a, b, e⟩ := ih (kept.erase (f n)) len fun i hi => by
        refine (List.mem_erase_of_ne ?_).mpr (all i (Nat.lt_succ_of_lt hi))
        exact fun e => again ⟨i, hi, e⟩
      exact ⟨i, j, a, Nat.lt_succ_of_lt b, e⟩
/-- 8. Past `i` is the one in which exactly item `i` was erased, and a resend of any item may follow, brought by someone
    who knows of no erasure. A device with fewer states than there are pasts wrongly shows an erased item or hides a live one. -/
theorem bounded_and_ageless {State : Type} [DecidableEq State] (keep : Nat → State) (states : List State) (n : Nat) (few : states.length < n)
    (all : ∀ i < n, keep i ∈ states) (show_ : State → Nat → Bool) : ¬ ∀ i < n, ∀ item < n, show_ (keep i) item = (item != i) := by
  intro right
  obtain ⟨i, j, lt, hj, e⟩ := repeats keep states n few all
  have a := right i (Nat.lt_trans lt hj) i (Nat.lt_trans lt hj)
  have b := right j hj i (Nat.lt_trans lt hj)
  rw [e] at a; rw [a] at b
  simp at b; exact absurd b (Nat.ne_of_lt lt)

/-- 14. Records that agree in every bit cannot count as two in one world and one in the other. -/
theorem identical_records {Record : Type} (count : List Record → Nat) (r : Record) : ¬ (count [r, r] = 2 ∧ count [r, r] = 1) := by omega
/-- 15. Whoever sees which way a hidden value sent the result can tell the two values apart. -/
theorem seeing_the_outcome {Hidden Result : Type} (run : Hidden → Result) (a b : Hidden) (differ : run a ≠ run b) : ¬ ∀ x y, run x = run y :=
  fun all => differ (all a b)
/-- 24. `place h i` is where item `i` is after these moves, whatever the rule. If the same moves give the same places, any two of three moves
    both take effect, and a move changes no item it does not name, then all three take effect, and that is a loop: 1 in 2, 2 in 3 and 3 in 1.
    So one of them has to give way on account of moves it never named. -/
theorem three_moves (place : List (Nat × Nat) → Nat → Option Nat) (same : ∀ h k, (∀ m, m ∈ h ↔ m ∈ k) → place h = place k)
    (both : ∀ a ∈ [(1, 2), (2, 3), (3, 1)], ∀ b ∈ [(1, 2), (2, 3), (3, 1)], place [a, b] a.1 = some a.2)
    (named : ∀ h m i, i ≠ m.1 → i ≠ m.2 → place (m :: h) i = place h i) :
    place [(1, 2), (2, 3), (3, 1)] 1 = some 2 ∧ place [(1, 2), (2, 3), (3, 1)] 2 = some 3 ∧ place [(1, 2), (2, 3), (3, 1)] 3 = some 1 := by
  -- For each item the move that does not name it is taken last.
  refine ⟨?_, ?_, ?_⟩
  · rw [same _ [(2, 3), (1, 2), (3, 1)] (by intro m; simp only [List.mem_cons, List.not_mem_nil, or_false]; exact or_left_comm), named _ _ _ (by decide) (by decide)]
    exact both (1, 2) (by simp) (3, 1) (by simp)
  · rw [same _ [(3, 1), (2, 3), (1, 2)] (by intro m; simp only [List.mem_cons, List.not_mem_nil, or_false]; exact ⟨fun h => by rcases h with h | h | h <;> simp [h], fun h => by rcases h with h | h | h <;> simp [h]⟩),
      named _ _ _ (by decide) (by decide)]
    exact both (2, 3) (by simp) (1, 2) (by simp)
  · rw [named _ _ _ (by decide) (by decide), same _ [(3, 1), (2, 3)] (by intro m; simp [or_comm])]; exact both (3, 1) (by simp) (2, 3) (by simp)
/-- 28. If every content could explain a stand-in, its author can claim any of them. So one of the two rests on hardness. -/
theorem hiding_or_binding {Content Salt Lock : Type} (lock : Content → Salt → Lock) (a b : Content) (ne : a ≠ b) (s : Salt)
    (hides : ∀ x r y, ∃ t, lock y t = lock x r) : ¬ ∀ x r y t, lock x r = lock y t → x = y := fun binds => by
  obtain ⟨t, e⟩ := hides a s b; exact ne (binds a s b t e.symm)
end Ecrdt.Limits
