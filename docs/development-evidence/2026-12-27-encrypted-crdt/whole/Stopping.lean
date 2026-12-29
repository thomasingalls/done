/-! Acts that stop each other and acts that need each other, together (APP-6 with GO-1).

    `Stops x e`: `x` tells against the condition of `e`. `Needs e n`: `e` counts only if `n` does. What needs what goes back in time, and what stops what can go round in circles.
    `judged` finds an answer for all of them: whoever fails is stopped by one that stands, or lies in a circle with one that stands, or needs one that fails. The small world of `Use`
    had only the stopping. Nothing here knows what a record is. -/
namespace Ecrdt.One
section
variable {A : Type} (Stops Needs : A → A → Prop)
def Leads (S : A → Prop) : A → A → Prop := Relation.TransGen fun x y => S x ∧ (Stops x y ∨ Needs y x)
/-- `s` is a right answer for the things in `S`. -/
def Judged (S s : A → Prop) : Prop := ∀ e, S e →
  (s e → (∀ x, S x → Stops x e → ¬ s x) ∧ ∀ n, Needs e n → S n ∧ s n) ∧
  (¬ s e → (∃ x, S x ∧ s x ∧ (Stops x e ∨ Leads Stops Needs S x e ∧ Leads Stops Needs S e x)) ∨ ∃ n, S n ∧ Needs e n ∧ ¬ s n)

theorem first_of (S : A → Prop) : ∀ l : List A, l ≠ [] → ∃ m ∈ l, ∀ y ∈ l, Leads Stops Needs S y m → Leads Stops Needs S m y
  | [a], _ => ⟨a, by simp⟩
  | a :: b :: l, _ => by
    obtain ⟨m, i, lead⟩ := first_of S (b :: l) (by simp)
    by_cases h : Leads Stops Needs S a m ∧ ¬ Leads Stops Needs S m a
    · refine ⟨a, .head _, fun y my ya => ?_⟩
      rcases List.mem_cons.mp my with rfl | my
      · exact ya
      · exact h.1.trans (lead y my (ya.trans h.1))
    · refine ⟨m, .tail _ i, fun y my ym => ?_⟩
      rcases List.mem_cons.mp my with rfl | my
      · exact Classical.byContradiction fun no => h ⟨ym, no⟩
      · exact lead y my ym
/-- Of the first ones, the one that was there first needs none of the others. -/
theorem free_of (time : A → Nat) (S : A → Prop) (back : ∀ e n, Needs e n → time n < time e) (l : List A) (sub : ∀ e ∈ l, S e) (ne : l ≠ []) :
    ∃ m ∈ l, (∀ y ∈ l, Leads Stops Needs S y m → Leads Stops Needs S m y) ∧ ∀ n ∈ l, ¬ Needs m n := by
  obtain ⟨f, i, lead⟩ := first_of Stops Needs S l ne
  have : ∀ t, ∀ m ∈ l, time m ≤ t → (m = f ∨ Leads Stops Needs S m f) → ∃ m ∈ l, (m = f ∨ Leads Stops Needs S m f) ∧ ∀ n ∈ l, ¬ Needs m n := by
    intro t; induction t with
    | zero => exact fun m im le c => ⟨m, im, c, fun n _ h => absurd (back _ _ h) (by omega)⟩
    | succ t ih =>
      intro m im le c
      by_cases h : ∃ n ∈ l, Needs m n
      · obtain ⟨n, inn, hn⟩ := h
        have nm : Leads Stops Needs S n m := .single ⟨sub n inn, .inr hn⟩
        exact ih n inn (by have := back _ _ hn; omega) (.inr (c.elim (fun e => e ▸ nm) nm.trans))
      · exact ⟨m, im, c, fun n inn hn => h ⟨n, inn, hn⟩⟩
  obtain ⟨m, im, c, free⟩ := this _ f i (Nat.le_refl _) (.inl rfl)
  refine ⟨m, im, fun y iy ym => ?_, free⟩
  rcases c with rfl | c
  · exact lead y iy ym
  · exact (lead m im c |> fun fm => (fun mf => Relation.TransGen.trans mf (lead y iy (ym.trans mf))) c)

/-- One of these, or something that needs one of them, by way of others in `l`. -/
inductive Falls (l : List A) (F : A → Prop) : A → Prop where
  | here (e) (f : F e) : Falls l F e
  | need (e n) (i : n ∈ l) (h : Needs e n) (more : Falls l F n) : Falls l F e
open Classical in
theorem judging (time : A → Nat) (S : A → Prop) (back : ∀ e n, Needs e n → time n < time e) (self : ∀ m, ¬ Stops m m) (l : List A) (st : A → Prop)
    (sub : ∀ e ∈ l, S e) (off : ∀ e ∈ l, ¬ st e) (needs : ∀ e ∈ l, ∀ n, Needs e n → n ∈ l ∨ st n) :
    ∃ s : A → Prop, (∀ e, s e → e ∈ l) ∧ ∀ e ∈ l, (s e → (∀ x, Stops x e → ¬ s x) ∧ ∀ n, Needs e n → s n ∨ st n) ∧
      (¬ s e → (∃ x, s x ∧ (Stops x e ∨ Leads Stops Needs S x e ∧ Leads Stops Needs S e x)) ∨ ∃ n ∈ l, Needs e n ∧ ¬ s n) := by
  by_cases ne : l = []
  · exact ⟨fun _ => False, by simp [ne]⟩
  obtain ⟨m, im, lead, free⟩ := free_of Stops Needs time S back l sub ne
  -- What `m` stops, what stops `m`, and all that rests on any of these.
  let F e := Stops m e ∨ Stops e m
  let falls := Falls Needs l F
  have mfree : ¬ falls m := by
    intro h; cases h with
    | here _ h => exact h.elim (self _) (self _)
    | need _ n i h _ => exact free n i h
  obtain ⟨s, old, all⟩ := judging time S back self (l.filter fun e => e ≠ m ∧ ¬ falls e) (fun e => st e ∨ e = m)
    (fun e me => sub e (List.mem_filter.mp me).1) (fun e me => by have := (List.mem_filter.mp me); simp at this; grind)
    (fun e me n hn => by
      have ⟨a, b⟩ := List.mem_filter.mp me; simp at b
      rcases needs e a n hn with h | h
      · by_cases q : n = m
        · exact .inr (.inr q)
        · refine .inl (List.mem_filter.mpr ⟨h, ?_⟩); simp only [ne_eq, decide_eq_true_eq]
          exact ⟨q, fun fn => b.2 (.need e n h hn fn)⟩
      · exact .inr (.inl h))
  have inl : ∀ e, s e → e ∈ l ∧ e ≠ m ∧ ¬ falls e := fun e h => by have := List.mem_filter.mp (old e h); simp at this; exact this
  refine ⟨fun e => e = m ∨ s e, fun e h => h.elim (· ▸ im) fun h => (inl e h).1, fun e ie => ?_⟩
  by_cases em : e = m
  · subst em
    refine ⟨fun _ => ⟨fun x sx h => h.elim (fun h => self _ (h ▸ sx)) fun h => (inl x h).2.2 (.here x (.inr sx)), fun n hn => ?_⟩, fun no => absurd (.inl rfl) no⟩
    exact .inr ((needs e ie n hn).resolve_left fun h => free n h hn)
  by_cases fe : falls e
  · have no : ¬ (e = m ∨ s e) := fun h => h.elim em fun h => (inl e h).2.2 fe
    refine ⟨fun h => absurd h no, fun _ => ?_⟩
    cases fe with
    | here _ h =>
      rcases h with h | h
      · exact .inl ⟨m, .inl rfl, .inl h⟩
      · have a : Leads Stops Needs S e m := .single ⟨sub e ie, .inl h⟩
        exact .inl ⟨m, .inl rfl, .inr ⟨lead e ie a, a⟩⟩
    | need _ n inn hn fn =>
      exact .inr ⟨n, inn, hn, fun h => h.elim (fun h => mfree (h ▸ fn)) fun h => (inl n h).2.2 fn⟩
  · have ie' : e ∈ l.filter fun e => e ≠ m ∧ ¬ falls e := List.mem_filter.mpr ⟨ie, by simp [em, fe]⟩
    have ⟨yes, no⟩ := all e ie'
    constructor
    · intro h
      have ⟨a, b⟩ := yes (h.resolve_left em)
      exact ⟨fun x sx h => h.elim (fun h => fe (.here e (.inl (h ▸ sx)))) (a x sx), fun n hn => (b n hn).elim (fun h => .inl (.inr h)) fun h => h.elim .inr fun h => .inl (.inl h)⟩
    · intro h
      rcases no fun h' => h (.inr h') with ⟨x, sx, r⟩ | ⟨n, inn, hn, no⟩
      · exact .inl ⟨x, .inr sx, r⟩
      · have ⟨inn, r⟩ := List.mem_filter.mp inn; simp at r
        exact .inr ⟨n, inn, hn, fun h => h.elim r.1 no⟩
termination_by l.length
decreasing_by exact List.length_filter_lt_length_iff_exists.mpr ⟨m, im, by simp⟩
/-- For finitely many acts of which none needs a later one, or one that is not among them, there is a right answer. -/
theorem judged (time : A → Nat) (l : List A) (back : ∀ e n, Needs e n → time n < time e) (self : ∀ m, ¬ Stops m m) (S : A → Prop) (is : ∀ e, e ∈ l ↔ S e)
    (needs : ∀ e, S e → ∀ n, Needs e n → S n) : ∃ s, Judged Stops Needs S s := by
  obtain ⟨s, old, all⟩ := judging Stops Needs time S back self l (fun _ => False) (fun e => (is e).mp) (by simp) (fun e ie n hn => .inl ((is n).mpr (needs e ((is e).mp ie) n hn)))
  refine ⟨s, fun e he => ?_⟩
  have ⟨yes, no⟩ := all e ((is e).mpr he)
  refine ⟨fun h => ⟨fun x _ => (yes h).1 x, fun n hn => ?_⟩, fun h => (no h).imp (fun ⟨x, sx, r⟩ => ⟨x, (is x).mp (old x sx), sx, r⟩) fun ⟨n, inn, r⟩ => ⟨n, (is n).mp inn, r⟩⟩
  have := ((yes h).2 n hn).resolve_right id
  exact ⟨(is n).mp (old n this), this⟩
end
end Ecrdt.One
