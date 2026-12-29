import Behind
/-! One way of giving places that keeps every law of `Placing`. What is placed by hand has the way to it for a place: from what it hangs, on which side, and so on up to the top. That is read
    as numbers, what hangs above being negative, and a way that stops is read as if 0 came next. What goes by time has a row of times: those that it had to follow although they are later
    than its own, and then its own. The lemmas are those of `Order`. -/
namespace Ecrdt.One

abbrev Hung := Bool × Id
def step (x : Hung) : List Int := [if x.1 then 1 else -1, Int.ofNat x.2.act, Int.ofNat x.2.nth]
def read (p : List Hung) : List Int := p.flatMap step
def byHand (p q : List Hung) : Prop := read p ++ [0] < read q ++ [0]

theorem step_one {x y : Hung} (h : step x = step y) : x = y := by
  obtain ⟨a, b, c⟩ := x; obtain ⟨a', b', c'⟩ := y
  simp only [step, List.cons.injEq, and_true] at h
  obtain ⟨h1, h3, h4⟩ := h
  cases Int.ofNat.inj h3; cases Int.ofNat.inj h4
  cases a <;> cases a' <;> first | rfl | simp at h1
theorem read_prefix : ∀ {p q : List Hung}, read p <+: read q → p <+: q
  | [], _, _ => List.nil_prefix
  | x :: p, [], h => by simp [read, step] at h
  | x :: p, y :: q, h => by
    have h : step x ++ read p <+: step y ++ read q := by simpa [read] using h
    have e : step x = step y := by
      simp only [step, List.cons_append, List.nil_append, List.cons_prefix_cons] at h ⊢; rw [h.1, h.2.1, h.2.2.1]
    rw [e, List.prefix_append_right_inj] at h
    rw [step_one e]; exact List.cons_prefix_cons.mpr ⟨rfl, read_prefix h⟩
theorem read_one {p q : List Hung} (h : read p = read q) : p = q :=
  (read_prefix (h ▸ List.prefix_refl _)).eq_of_length_le (read_prefix (h ▸ List.prefix_refl _)).length_le
theorem below_off : ∀ {p q : List Int}, ¬ p <+: q → p ++ [0] < q ++ [0] → ∀ s, p ++ s < q ++ [0]
  | [], _, no, _, _ => absurd List.nil_prefix no
  | a :: p, [], _, h, s => by simp [List.cons_lt_cons_iff] at h ⊢; omega
  | a :: p, b :: q, no, h, s => by
    simp only [List.cons_append, List.cons_lt_cons_iff] at h ⊢
    exact h.imp id fun h => ⟨h.1, below_off (fun g => no (List.cons_prefix_cons.mpr ⟨h.1, g⟩)) h.2 s⟩
theorem above_off : ∀ {p q : List Int}, ¬ q <+: p → p ++ [0] < q ++ [0] → ∀ s, p ++ [0] < q ++ (s ++ [0])
  | _, [], no, _, _ => absurd List.nil_prefix no
  | [], b :: q, _, h, s => by
    simp only [List.nil_append, List.cons_append, List.cons_lt_cons_iff] at h ⊢
    exact h.imp id fun h => ⟨h.1, by cases q <;> cases s <;> simp⟩
  | a :: p, b :: q, no, h, s => by
    simp only [List.cons_append, List.cons_lt_cons_iff] at h ⊢
    exact h.imp id fun h => ⟨h.1, above_off (fun g => no (List.cons_prefix_cons.mpr ⟨h.1.symm, g⟩)) h.2 s⟩
theorem List.reverseRecOn_ {A : Type} {P : List A → Prop} (l : List A) (nil : P []) (snoc : ∀ s x, P s → P (s ++ [x])) : P l := by
  have : ∀ n (l : List A), l.length = n → P l := by
    intro n; induction n with
    | zero => intro l e; cases l with | nil => exact nil | cons => cases e
    | succ n ih => intro l e; rw [← List.dropLast_concat_getLast (l := l) (by rintro rfl; cases e)]; exact snoc _ _ (ih _ (by simp [e]))
  exact this _ l rfl
theorem hand_either {p q : List Hung} (ne : p ≠ q) : byHand p q ∨ byHand q p := by
  apply Classical.byContradiction; intro no
  have no := not_or.mp no
  exact ne (read_one (List.append_cancel_right (List.le_antisymm (List.not_lt.mp no.2) (List.not_lt.mp no.1))))
theorem hand_whole {p q : List Hung} (no : ¬ p <+: q) : (∀ s, byHand q (p ++ s)) ∨ ∀ s, byHand (p ++ s) q := by
  have no' : ¬ read p <+: read q := fun h => no (read_prefix h)
  refine (hand_either (fun e : q = p => no (e ▸ List.prefix_refl _))).imp (fun lt s => ?_) fun lt s => ?_
  · show read q ++ [0] < read (p ++ s) ++ [0]
    rw [show read (p ++ s) = read p ++ read s from List.flatMap_append, List.append_assoc]; exact above_off no' lt _
  · show read (p ++ s) ++ [0] < read q ++ [0]
    rw [show read (p ++ s) = read p ++ read s from List.flatMap_append, List.append_assoc]; exact below_off no' lt _

/-- Of a row of times, those as late as this one, from the beginning. Then this one. -/
def under (row : List Nat) (t : Nat) : List Nat := row.takeWhile (t ≤ ·) ++ [t]
abbrev Row := List Nat × Id
/-- What goes by time stands below what was placed by hand at the top. -/
def rowBefore : Option Row → Option Row → Prop
  | none, some _ => True
  | some (r, i), some (s, j) => r < s ∨ r = s ∧ (i.act < j.act ∨ i.act = j.act ∧ i.nth < j.nth)
  | _, none => False
def rowOf (h : Option Row) : List Nat := (h.map (·.1)).getD []
abbrev ways : Placing where
  Place := Option Row × List Hung
  root := (none, [])
  child p below i := (p.1, p.2 ++ [(below, i)])
  dated p d i := (some (under (rowOf p.1) d, i), [])
  before p q := rowBefore p.1 q.1 ∨ p.1 = q.1 ∧ byHand p.2 q.2
theorem row_once : ∀ r, ¬ rowBefore r r
  | none, h => h
  | some (r, i), h => by rcases h with h | ⟨_, h⟩; exact List.lt_irrefl _ h; (have : ∀ n : Nat, ¬ n < n := Nat.lt_irrefl); rcases h with h | ⟨_, h⟩ <;> exact this _ h
theorem row_through : ∀ {r s t}, rowBefore r s → rowBefore s t → rowBefore r t
  | none, some _, some _, _, _ => trivial
  | some (r, i), some (s, j), some (t, k), a, b => by
    rcases a with a | ⟨rfl, a⟩ <;> rcases b with b | ⟨rfl, b⟩
    · exact .inl (List.lt_trans a b)
    · exact .inl a
    · exact .inl b
    · refine .inr ⟨rfl, ?_⟩
      rcases a with a | ⟨a, a'⟩ <;> rcases b with b | ⟨b, b'⟩
      · exact .inl (Nat.lt_trans a b)
      · exact .inl (b ▸ a)
      · exact .inl (a ▸ b)
      · exact .inr ⟨a.trans b, Nat.lt_trans a' b'⟩
  | none, none, _, a, _ => a.elim
  | some _, none, _, a, _ => a.elim
  | _, some _, none, _, b => b.elim
theorem row_either : ∀ {r s : Option Row}, r ≠ s → rowBefore r s ∨ rowBefore s r
  | none, none, h => absurd rfl h
  | none, some _, _ => .inl trivial
  | some _, none, _ => .inr trivial
  | some (r, i), some (s, j), h => by
    by_cases e : r = s
    · subst e
      obtain ⟨a, b⟩ := i; obtain ⟨a', b'⟩ := j
      rcases Nat.lt_trichotomy a a' with x | x | x
      · exact .inl (.inr ⟨rfl, .inl x⟩)
      · rcases Nat.lt_trichotomy b b' with y | y | y
        · exact .inl (.inr ⟨rfl, .inr ⟨x, y⟩⟩)
        · subst x y; exact absurd rfl h
        · exact .inr (.inr ⟨rfl, .inr ⟨x.symm, y⟩⟩)
      · exact .inr (.inr ⟨rfl, .inl x⟩)
    · by_cases x : r < s
      · exact .inl (.inl x)
      · by_cases y : s < r
        · exact .inr (.inl y)
        · exact absurd (List.le_antisymm (List.not_lt.mp y) (List.not_lt.mp x)) e
theorem cut_after (t : Nat) : ∀ p : List Nat, p < under p t
  | [] => by simp [under]
  | x :: p => by
    unfold under; rw [List.takeWhile_cons]; split
    · exact List.cons_lt_cons_iff.mpr (.inr ⟨rfl, cut_after t p⟩)
    · rename_i h; exact List.cons_lt_cons_iff.mpr (.inl (by simpa using h))
/-- Something that goes on after `A` with a time earlier than `e` stands above whatever states `e` and is no higher than `A` to begin with. -/
theorem cut_before {e b : Nat} (early : b < e) (B : List Nat) : ∀ A r : List Nat, (∀ x ∈ A, e ≤ x) → ¬ r < A → A ++ b :: B < under r e
  | [], [], _, _ => List.cons_lt_cons_iff.mpr (.inl early)
  | [], x :: r, _, _ => by
    unfold under; rw [List.takeWhile_cons]; split
    · rename_i h; exact List.cons_lt_cons_iff.mpr (.inl (Nat.lt_of_lt_of_le early (by simpa using h)))
    · exact List.cons_lt_cons_iff.mpr (.inl early)
  | a :: A, [], _, no => absurd (by simp) no
  | a :: A, x :: r, all, no => by
    have ea := all a (.head _)
    have ax : a < x ∨ a = x ∧ ¬ r < A := by
      rcases Nat.lt_trichotomy a x with h | h | h
      · exact .inl h
      · exact .inr ⟨h, fun l => no (List.cons_lt_cons_iff.mpr (.inr ⟨h.symm, l⟩))⟩
      · exact absurd (List.cons_lt_cons_iff.mpr (.inl h)) no
    have ex : e ≤ x := ax.elim (fun h => Nat.le_trans ea (Nat.le_of_lt h)) fun h => h.1 ▸ ea
    unfold under; rw [List.takeWhile_cons, ite_eq_left (by simpa using ex)]
    refine List.cons_lt_cons_iff.mpr (ax.imp id fun h => ⟨h.1, cut_before early B A r (fun y m => all y (.tail _ m)) h.2⟩)
theorem way_more (o : Placing) (l : List Step) (s : Step) : o.way (l ++ [s]) = o.go (o.way l) s := by unfold Placing.way; rw [List.foldl_append]; rfl
/-- Every beginning of a row is the row of something that was followed on that way. -/
theorem row_from : ∀ (n : Nat) (l : List Step), l.length = n → ∀ A, A ≠ [] → A <+: rowOf (ways.way l).1 → ∃ a t k, a ++ [.timed t k] <+: l ∧ (ways.way (a ++ [.timed t k])).1 = some (A, k) ∧ t ∈ A
  | 0, l, e, A, ne, p => by cases l with | nil => exact absurd (List.prefix_nil.mp p) ne | cons => cases e
  | n + 1, l, e, A, ne, p => by
    obtain ⟨m, s, rfl⟩ : ∃ m s, l = m ++ [s] := ⟨l.dropLast, l.getLast (by rintro rfl; cases e), (List.dropLast_concat_getLast _).symm⟩
    have len : m.length = n := by simpa using e
    have up_ : A <+: rowOf (ways.way m).1 → ∃ a t k, a ++ [.timed t k] <+: m ++ [s] ∧ (ways.way (a ++ [.timed t k])).1 = some (A, k) ∧ t ∈ A := fun q => by
      obtain ⟨a, t, k, x, y⟩ := row_from n m len A ne q; exact ⟨a, t, k, x.trans (List.prefix_append _ _), y⟩
    rw [way_more] at p
    cases s with
    | hung b i => exact up_ p
    | timed d i =>
      have p : A <+: (rowOf (ways.way m).1).takeWhile (d ≤ ·) ++ [d] := p
      rcases List.prefix_concat_iff.mp p with h | h
      · subst h; exact ⟨m, d, i, List.prefix_refl _, by rw [way_more]; rfl, by simp⟩
      · exact up_ (h.trans (List.takeWhile_prefix _))
theorem ways_lawful : ways.Lawful where
  once p h := h.elim (row_once _) fun h => List.lt_irrefl _ h.2
  through {p q r} a b := by
    rcases a with a | ⟨a, a'⟩ <;> rcases b with b | ⟨b, b'⟩
    · exact .inl (row_through a b)
    · exact .inl (b ▸ a)
    · exact .inl (a ▸ b)
    · exact .inr ⟨a.trans b, List.lt_trans a' b'⟩
  either {p q} ne := by
    by_cases e : p.1 = q.1
    · rcases hand_either (p := p.2) (q := q.2) fun h => ne (Prod.ext e h) with h | h
      · exact .inl (.inr ⟨e, h⟩)
      · exact .inr (.inr ⟨e.symm, h⟩)
    · exact (row_either e).imp .inl .inl
  lands p i := by
    have a : byHand (p.2 ++ [(false, i)]) p.2 ∧ byHand p.2 (p.2 ++ [(true, i)]) := by
      unfold byHand
      simp only [read, List.flatMap_append, List.flatMap_cons, List.flatMap_nil, List.append_nil, List.append_assoc]
      exact ⟨List.append_left_lt (by simp [step, List.cons_lt_cons_iff]), List.append_left_lt (by simp [step, List.cons_lt_cons_iff])⟩
    exact ⟨.inr ⟨rfl, a.1⟩, .inr ⟨rfl, a.2⟩⟩
  own {p q s t} h := by
    cases s <;> cases t <;> simp only [Placing.go, Prod.mk.injEq] at h
    · have := (List.append_inj' h.2 rfl).2; simp only [List.cons.injEq, Prod.mk.injEq, and_true] at this; exact this.2
    · exact absurd h.2 (by simp)
    · exact absurd h.2.symm (by simp)
    · simp only [Option.some.injEq, Prod.mk.injEq, and_true] at h; exact h.2
  whole {p q} no := by
    have hang : ∀ r, ways.Hangs p r → r.1 = p.1 ∧ ∃ s, r.2 = p.2 ++ s := fun r h => by
      induction h with
      | self => exact ⟨rfl, [], (List.append_nil _).symm⟩
      | child q b i _ ih => obtain ⟨a, s, e⟩ := ih; exact ⟨a, s ++ [(b, i)], by show q.2 ++ _ = _; rw [e, List.append_assoc]⟩
    have to : ∀ s, ways.Hangs p (p.1, p.2 ++ s) := fun s => by
      induction s using List.reverseRecOn_ with
      | nil => rw [List.append_nil]; exact .self
      | snoc s x ih => have := Placing.Hangs.child _ x.1 x.2 ih; rwa [show (p.1, p.2 ++ (s ++ [x])) = ways.child (p.1, p.2 ++ s) x.1 x.2 from by simp]
    by_cases e : q.1 = p.1
    · have no' : ¬ p.2 <+: q.2 := fun ⟨s, h⟩ => no (by have := to s; rwa [h, ← e] at this)
      refine (hand_whole no').imp (fun f r h => ?_) fun f r h => ?_ <;> obtain ⟨a, s, x⟩ := hang r h
      · exact .inr ⟨e.trans a.symm, x ▸ f s⟩
      · exact .inr ⟨a.trans e.symm, x ▸ f s⟩
    · exact (row_either e).imp (fun f r h => .inl ((hang r h).1 ▸ f)) fun f r h => .inl ((hang r h).1 ▸ f)
  later p d i := .inl (by
    obtain ⟨h, _⟩ := p
    cases h with
    | none => trivial
    | some x => exact .inl (cut_after d x.1))
  times {l k d e} i j lt seen := .inl (by
    show rowBefore (some (under (rowOf (ways.way l).1) d, i)) (some (under (rowOf (ways.way k).1) e, j))
    refine .inl ?_
    generalize hr : rowOf (ways.way l).1 = r at *
    -- What of it is as late as `e`, and then something earlier.
    have split : ∃ b B, under r d = r.takeWhile (e ≤ ·) ++ b :: B ∧ b < e := by
      clear hr
      induction r with
      | nil => exact ⟨d, [], rfl, lt⟩
      | cons x r ih =>
        by_cases ex : e ≤ x
        · obtain ⟨b, B, h, q⟩ := ih
          refine ⟨b, B, ?_, q⟩
          unfold under at h ⊢; rw [List.takeWhile_cons, List.takeWhile_cons, ite_eq_left (by simpa using Nat.le_trans (Nat.le_of_lt lt) ex), ite_eq_left (by simpa using ex), List.cons_append, h]; rfl
        · rw [show (x :: r).takeWhile (e ≤ ·) = [] by rw [List.takeWhile_cons, ite_eq_right (by simpa using ex)]]
          by_cases dx : d ≤ x
          · exact ⟨x, r.takeWhile (d ≤ ·) ++ [d], by unfold under; rw [List.takeWhile_cons, ite_eq_left (by simpa using dx)]; rfl, Nat.lt_of_not_le ex⟩
          · exact ⟨d, [], by unfold under; rw [List.takeWhile_cons, ite_eq_right (by simpa using dx)], lt⟩
    obtain ⟨b, B, h, q⟩ := split
    rw [h]
    have late : ∀ x ∈ r.takeWhile (e ≤ ·), e ≤ x := fun x m => of_decide_eq_true (List.all_eq_true.mp List.all_takeWhile x m)
    refine cut_before q B _ _ late fun less => ?_
    by_cases em : r.takeWhile (e ≤ ·) = []
    · rw [em] at less; exact absurd less (List.not_lt_nil _)
    obtain ⟨a, t, n, pre, row, mt⟩ := row_from l.length l rfl _ em (hr ▸ List.takeWhile_prefix _)
    refine seen a t n pre (late t mt) (.inl ?_)
    rw [row]
    cases hk : (ways.way k).1 with
    | none => trivial
    | some x => rw [hk] at less; exact .inl less)
end Ecrdt.One
