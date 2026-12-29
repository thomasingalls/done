import Things
/-! What holds of every scene, whatever anybody signed: things can be put into one order, nothing is in two places, and nothing is inside itself. -/
namespace Ecrdt.One

/-! ## Lists in order -/
section
variable {A : Type} {lt : A → A → Prop}
open Classical in
theorem put_in (tr : ∀ {x y z}, lt x y → lt y z → lt x z) (l : List A) (s : l.Pairwise lt) (a : A) (new : a ∉ l)
    (tot : ∀ b ∈ l, lt a b ∨ lt b a) : ∃ k : List A, k.Pairwise lt ∧ ∀ x, x ∈ k ↔ x = a ∨ x ∈ l := by
  refine ⟨l.filter (fun x => lt x a) ++ a :: l.filter (fun x => lt a x), ?_, fun x => ?_⟩
  · refine List.pairwise_append.mpr ⟨s.filter _, List.pairwise_cons.mpr ⟨fun x m => by simpa using (List.mem_filter.mp m).2, s.filter _⟩, fun x m y n => ?_⟩
    have xa : lt x a := by simpa using (List.mem_filter.mp m).2
    rcases List.mem_cons.mp n with rfl | n
    · exact xa
    · exact tr xa (by simpa using (List.mem_filter.mp n).2)
  · simp only [List.mem_append, List.mem_filter, List.mem_cons, decide_eq_true_eq]
    constructor
    · rintro (⟨m, _⟩ | rfl | ⟨m, _⟩)
      · exact .inr m
      · exact .inl rfl
      · exact .inr m
    · rintro (rfl | m)
      · exact .inr (.inl rfl)
      · exact (tot x m).elim (fun h => .inr (.inr ⟨m, h⟩)) fun h => .inl ⟨m, h⟩
theorem sorted (tr : ∀ {x y z}, lt x y → lt y z → lt x z) (P : A → Prop) (tot : ∀ x y, P x → P y → x ≠ y → lt x y ∨ lt y x) :
    ∀ S : List A, (∀ x, P x → x ∈ S) → ∃ l : List A, l.Pairwise lt ∧ ∀ x, x ∈ l ↔ P x := by
  intro S fin
  have : ∀ S : List A, ∃ l : List A, l.Pairwise lt ∧ ∀ x, x ∈ l ↔ P x ∧ x ∈ S := by
    intro S
    induction S with
    | nil => exact ⟨[], .nil, by simp⟩
    | cons a S ih =>
      obtain ⟨l, s, m⟩ := ih
      by_cases h : P a ∧ a ∉ l
      · obtain ⟨k, sk, mk⟩ := put_in (lt := lt) tr l s a h.2 fun b mb => tot a b h.1 ((m b).mp mb).1 fun e => h.2 (e ▸ mb)
        exact ⟨k, sk, fun x => by rw [mk, m]; grind⟩
      · exact ⟨l, s, fun x => by rw [m]; grind⟩
  obtain ⟨l, s, m⟩ := this S
  exact ⟨l, s, fun x => (m x).trans ⟨And.left, fun p => ⟨p, fin x p⟩⟩⟩
theorem one_order (irr : ∀ x, ¬ lt x x) (tr : ∀ {x y z}, lt x y → lt y z → lt x z) {l k : List A} (s : l.Pairwise lt) (t : k.Pairwise lt) (m : ∀ x, x ∈ l ↔ x ∈ k) : l = k := by
  have nd {l : List A} (s : l.Pairwise lt) : l.Nodup := List.Pairwise.imp (fun {x y} (h : lt x y) (e : x = y) => irr y (e ▸ h)) s
  exact ((List.perm_ext_iff_of_nodup (nd s) (nd t)).mpr m).eq_of_pairwise (fun _ _ _ _ x y => absurd (tr x y) (irr _)) s t
end

theorem earlier_iff (a b : Nat × Id) : Earlier a b ↔ a.1 < b.1 ∨ a.1 = b.1 ∧ (Nat.lt a.2.act b.2.act ∨ @Eq Nat a.2.act b.2.act ∧ a.2.nth < b.2.nth) := Iff.rfl
theorem Earlier.once (x : Nat × Id) : ¬ Earlier x x := by rw [earlier_iff]; simp only [Nat.lt_eq]; omega
theorem Earlier.through {x y z : Nat × Id} : Earlier x y → Earlier y z → Earlier x z := by rw [earlier_iff, earlier_iff, earlier_iff]; simp only [Nat.lt_eq]; omega
theorem Earlier.either {x y : Nat × Id} (ne : x ≠ y) : Earlier x y ∨ Earlier y x := by
  obtain ⟨l, a, b⟩ := x; obtain ⟨m, c, d⟩ := y
  have : ¬ (l = m ∧ @Eq Nat a c ∧ b = d) := by rintro ⟨rfl, h, rfl⟩; cases h; exact ne rfl
  rw [earlier_iff, earlier_iff]; simp only [Nat.lt_eq]; omega

/-! ## Boxes in boxes

    As in `Trees` of the small worlds, for things instead of numbers, and with a top. -/

def NoLoop (f : Id → Option Id) : Prop := ∀ x k, up f (k + 1) x ≠ some x
def putAt (f : Id → Option Id) (x : Id) (y : Option Id) : Id → Option Id := fun z => if z = x then y else f z
theorem up_add (f : Id → Option Id) : ∀ j k x, up f (j + k) x = (up f j x).bind (up f k) := by
  intro j; induction j with
  | zero => intro k x; simp [up]
  | succ j ih => intro k x; rw [Nat.succ_add]; cases h : f x with
    | none => simp [up, h]
    | some y => simpa [up, h] using ih k y
theorem up_putAt (f : Id → Option Id) (x : Id) (y : Option Id) : ∀ k z, (∀ j ≤ k, up f j z ≠ some x) → up (putAt f x y) k z = up f k z := by
  intro k; induction k with
  | zero => intros; rfl
  | succ k ih =>
    intro z off
    have nz : z ≠ x := fun e => off 0 (Nat.zero_le _) (by simp [up, e])
    simp only [up, putAt, ite_eq_right nz]
    cases h : f z with
    | none => rfl
    | some w => exact ih w fun j le e => off (j + 1) (Nat.succ_le_succ le) (by simp [up, h, e])
theorem put_safe (f : Id → Option Id) (x : Id) (y : Option Id) (none_ : NoLoop f) (outside : ∀ b, y = some b → ∀ k, up f k b ≠ some x) : NoLoop (putAt f x y) := by
  intro z k loop
  by_cases meets : ∃ j ≤ k + 1, up f j z = some x
  · have first : ∃ j ≤ k + 1, up f j z = some x ∧ ∀ i < j, up f i z ≠ some x := by
      obtain ⟨j, le, hj⟩ := meets
      induction j using Nat.strongRecOn with
      | ind j ih =>
        by_cases e : ∃ i < j, up f i z = some x
        · obtain ⟨i, lt, hi⟩ := e; exact ih i lt (Nat.le_trans (Nat.le_of_lt lt) le) hi
        · exact ⟨j, le, hj, fun i lt hi => e ⟨i, lt, hi⟩⟩
    obtain ⟨i, le, hi, before⟩ := first
    have hit : up (putAt f x y) i z = some x := by
      cases i with
      | zero => simpa [up] using hi
      | succ i =>
        have same := up_putAt f x y i z fun j lej => before j (Nat.lt_succ_of_le lej)
        rw [up_add _ i 1, same]; rw [up_add _ i 1] at hi
        cases w : up f i z with
        | none => rw [w] at hi; cases hi
        | some w' =>
          rw [w] at hi
          have nw : w' ≠ x := fun e => before i (Nat.lt_succ_self _) (e ▸ w)
          simpa [up, putAt, nw] using hi
    have around : up (putAt f x y) (k + 1) x = some x := by
      have a : up (putAt f x y) (k + 1 + i) z = some x := by rw [up_add, loop]; exact hit
      rw [Nat.add_comm, up_add, hit] at a; exact a
    cases y with
    | none => simp [up, putAt] at around
    | some b =>
      have fromB : up (putAt f x (some b)) k b = some x := by simpa [up, putAt] using around
      rw [up_putAt f x _ k b fun j _ => outside b rfl j] at fromB
      exact outside b rfl k fromB
  · have off : ∀ j ≤ k + 1, up f j z ≠ some x := fun j le e => meets ⟨j, le, e⟩
    rw [up_putAt f x y (k + 1) z off] at loop
    exact none_ z k loop

variable {sk : Tree → Putting → Prop}
theorem box_putIn (t : Tree) (m : Putting) (none_ : NoLoop (boxOf t)) : NoLoop (boxOf (putIn sk t m)) := by
  have set (m' : Putting) : boxOf (fun i => if i = m.item then some m' else t i) = putAt (boxOf t) m.item m'.spot.box := by
    funext i; unfold boxOf putAt; split <;> simp_all
  unfold putIn; split
  · split
    · rw [set]; exact put_safe _ _ _ none_ fun b e => by cases e
    · exact none_
  · rename_i c; rw [set]
    exact put_safe _ _ _ none_ fun b e k h => c ⟨b, k, e, h⟩
theorem no_loop (l : List Putting) : NoLoop (boxOf (treeOf sk l)) := by
  have : ∀ t, NoLoop (boxOf t) → NoLoop (boxOf (l.foldl (putIn sk) t)) := by
    induction l with
    | nil => exact fun _ h => h
    | cons m l ih => exact fun t h => ih _ (box_putIn t m h)
  exact this _ fun x k => by simp [up, boxOf]
/-- What a putting can leave in the tree: itself, or itself at the top. -/
def Leaves_ (m0 m : Putting) : Prop := m = m0 ∨ m = { m0 with spot := {} }
theorem putIn_cases (t : Tree) (m0 : Putting) (i : Id) : putIn sk t m0 i = t i ∨ i = m0.item ∧ ∃ m, Leaves_ m0 m ∧ putIn sk t m0 i = some m := by
  unfold putIn; split
  · split
    · by_cases e : i = m0.item
      · exact .inr ⟨e, _, .inr rfl, by simp [e]⟩
      · exact .inl (by simp [e])
    · exact .inl rfl
  · by_cases e : i = m0.item
    · exact .inr ⟨e, _, .inl rfl, by simp [e]⟩
    · exact .inl (by simp [e])
/-- The tree holds only what the list held, each thing under its own name. -/
theorem tree_mem (l : List Putting) {i : Id} {m : Putting} (h : treeOf sk l i = some m) : ∃ m0 ∈ l, m0.item = i ∧ Leaves_ m0 m := by
  have : ∀ (l : List Putting) (t : Tree) (m : Putting), l.foldl (putIn sk) t i = some m → t i = some m ∨ ∃ m0 ∈ l, m0.item = i ∧ Leaves_ m0 m := by
    intro l; induction l with
    | nil => exact fun _ _ h => .inl h
    | cons x l ih =>
      intro t m h
      rcases ih (putIn sk t x) m h with h | ⟨m0, a, b⟩
      · rcases putIn_cases t x i with e | ⟨e, m', lv, e'⟩
        · exact .inl (e ▸ h)
        · rw [e'] at h; cases h; exact .inr ⟨x, .head _, e.symm, lv⟩
      · exact .inr ⟨m0, .tail _ a, b⟩
  exact (this l _ m h).resolve_left (by simp)
/-- Whatever was put anywhere is somewhere. -/
theorem placed (l : List Putting) {m : Putting} (h : m ∈ l) : ∃ m', treeOf sk l m.item = some m' := by
  have stays : ∀ (l : List Putting) (t : Tree) (i : Id), (∃ m, t i = some m) → ∃ m, l.foldl (putIn sk) t i = some m := by
    intro l; induction l with
    | nil => exact fun _ _ h => h
    | cons x l ih => exact fun t i h => ih _ i ((putIn_cases t x i).elim (fun e => e ▸ h) fun ⟨_, m, _, e⟩ => ⟨m, e⟩)
  have : ∀ (l : List Putting) (t : Tree), m ∈ l → ∃ m', l.foldl (putIn sk) t m.item = some m' := by
    intro l; induction l with
    | nil => exact fun _ h => nomatch h
    | cons x l ih =>
      intro t h
      rcases List.mem_cons.mp h with rfl | h
      · refine stays l _ _ ?_
        unfold putIn; split
        · split
          · exact ⟨_, by simp; rfl⟩
          · rename_i n; exact Option.ne_none_iff_exists'.mp (not_or.mp n).1
        · exact ⟨m, by simp⟩
      · exact ih _ h
  exact this l _ h

/-! ## Scenes -/
section
variable {K : Nat → Kind} {o : Placing} {c : Scene}
theorem InTurn.unique {l k : List Putting} (x : InTurn K c l) (y : InTurn K c k) : l = k :=
  one_order (lt := fun a b => Earlier (a.line, a.at_) (b.line, b.at_)) (fun _ => Earlier.once _) Earlier.through x.1 y.1 fun m => (x.2 m).trans (y.2 m).symm
open Classical in
/-- The puttings that are allowed, in the one order. -/
theorem lies_iff {ok : Putting → Prop} {l : List Putting} (t : InTurn K c l) {i m} : LiesIn K c sk ok i m ↔ treeOf sk (l.filter fun m => ok m) i = some m := by
  constructor
  · rintro ⟨l', k, t', sub, mem, h⟩
    cases t'.unique t
    have : k = l.filter fun m => ok m := one_order (lt := fun a b => Earlier (a.line, a.at_) (b.line, b.at_)) (fun _ => Earlier.once _) Earlier.through
      (t.1.sublist sub) (t.1.filter _) fun m => by simp [mem]
    exact this ▸ h
  · exact fun h => ⟨l, _, t, List.filter_sublist, fun m => by simp, h⟩
/-- **MOVE-1.** Nothing is in two places. -/
theorem one_place {ok : Putting → Prop} {i : Id} {m n : Putting} (x : LiesIn K c sk ok i m) (y : LiesIn K c sk ok i n) : m = n := by
  obtain ⟨l, _, t, _⟩ := id x
  have a := (lies_iff t).mp x; have b := (lies_iff t).mp y
  exact Option.some.inj (a.symm.trans b)
theorem within_up {ok : Putting → Prop} {l : List Putting} (t : InTurn K c l) {i b : Id} (w : Within (LiesIn K c sk ok) i b) :
    ∃ k, up (boxOf (treeOf sk (l.filter fun m => @decide (ok m) (Classical.propDecidable _)))) (k + 1) i = some b := by
  induction w with
  | here i m b at_ box => exact ⟨0, by simp [up, boxOf, (lies_iff t).mp at_, box]⟩
  | up i m x b at_ box _ ih => obtain ⟨k, e⟩ := ih; exact ⟨k + 1, by rw [up]; simp only [boxOf, (lies_iff t).mp at_, Option.bind_some, box]; exact e⟩
/-- **TREE-1.** Nothing is inside itself. -/
theorem never_inside {ok : Putting → Prop} {i : Id} : ¬ Within (LiesIn K c sk ok) i i := by
  intro w
  have ⟨l, t⟩ : ∃ l, InTurn K c l := by cases w with | here _ _ _ at_ => exact ⟨at_.choose, at_.choose_spec.choose_spec.1⟩ | up _ _ _ _ at_ => exact ⟨at_.choose, at_.choose_spec.choose_spec.1⟩
  obtain ⟨k, e⟩ := within_up t w
  exact no_loop _ i k e

/-- What makes a scene one that a device can have: there are finitely many records, and each has a name of its own. -/
structure Scene.Real (c : Scene) : Prop where
  few : ∃ l : List Record, ∀ r, c.there r → r ∈ l
  own : ∀ r s, c.there r → c.there s → r.name = s.name → r = s
/-- What effect `n` of record `r` puts somewhere, if it does. -/
def puttingOf (r : Record) (n : Nat) (e : Effect) : Option Putting := match e.does with
  | .make _ s _ => some ⟨⟨r.name, n⟩, ⟨r.name, n⟩, s, r.line, e.saw, true⟩
  | .bring b s => some ⟨⟨r.name, n⟩, b.id, s, r.line, e.saw, true⟩
  | .put i s => some ⟨⟨r.name, n⟩, i, s, r.line, e.saw, false⟩
  | _ => none
theorem Makes.made {m : Putting} (h : Makes K c m) : Made K c m := h.1
theorem puts_of {m : Putting} (h : Puts K c m) : ∃ r n e, c.there r ∧ r.effects[n]? = some e ∧ m.at_ = ⟨r.name, n⟩ ∧ puttingOf r n e = some m := by
  obtain ⟨at_, item, spot, line, saw, first⟩ := m
  rcases h with ⟨⟨r, n, e, a, l, s, f, h⟩, _⟩ | ⟨⟨r, n, e, a, l, s, f, d, h⟩, _⟩ <;> dsimp only at a l s f h <;> subst a l s f
  · rcases h with ⟨k, l, d, rfl, h⟩ | ⟨b, d, rfl, _, h⟩
    · exact ⟨r, n, e, h.elim (·.1) (·.1), h.elim (·.2.2.1) (·.2.1), rfl, by simp [puttingOf, d]⟩
    · exact ⟨r, n, e, h.1, h.2.2.1, rfl, by simp [puttingOf, d]⟩
  · exact ⟨r, n, e, h.1, h.2.2.1, rfl, by simp [puttingOf, d]⟩
theorem puts_one (real : c.Real) {m m' : Putting} (x : Puts K c m) (y : Puts K c m') (e : m.at_ = m'.at_) : m = m' := by
  obtain ⟨r, n, f, hr, ef, a, p⟩ := puts_of x; obtain ⟨r', n', f', hr', ef', a', p'⟩ := puts_of y
  rw [a, a'] at e; obtain ⟨e1, e2⟩ := Id.mk.injEq _ _ _ _ ▸ e
  cases real.own r r' hr hr' e1; subst e2; rw [ef] at ef'; cases ef'; rw [p] at p'; exact Option.some.inj p'
/-- One thing is put here by one making, or by one bringing. -/
theorem makes_one {m n : Putting} (x : Makes K c m) (y : Makes K c n) (e : m.item = n.item) : m = n := by
  rcases x.2 n y.1 e.symm with h | ⟨a, b⟩ | ⟨a, b⟩
  · exact h.symm
  · rcases y.2 m x.1 e with h | ⟨c, _⟩ | ⟨c, _⟩
    · exact h
    · exact absurd c b
    · exact absurd (c.mpr a) b
  · rcases y.2 m x.1 e with h | ⟨c, d⟩ | ⟨_, c⟩
    · exact h
    · exact absurd (a.mpr c) d
    · exact absurd (Earlier.through b c) (Earlier.once _)
theorem in_turn (real : c.Real) : ∃ l, InTurn K c l := by
  obtain ⟨rs, few⟩ := real.few
  refine sorted (lt := fun a b : Putting => Earlier (a.line, a.at_) (b.line, b.at_)) Earlier.through (Puts K c) (fun x y px py ne => ?_)
    (rs.flatMap fun r => (List.range r.effects.length).filterMap fun n => r.effects[n]?.bind (puttingOf r n)) fun m pm => ?_
  · exact Earlier.either fun e => ne (puts_one real px py (congrArg Prod.snd e))
  · obtain ⟨r, n, e, hr, ef, _, p⟩ := puts_of pm
    refine List.mem_flatMap.mpr ⟨r, few r hr, List.mem_filterMap.mpr ⟨n, ?_, by simp [ef, p]⟩⟩
    exact List.mem_range.mpr (List.getElem?_eq_some_iff.mp ef).1
end
end Ecrdt.One
