import Ranked
/-! **What can be said of a word for good, where managers stand in ranks**: that it never counts, whatever else is here, and that it counts whatever still comes. The judge goes by this (`Run`). -/
namespace Ecrdt.One
namespace Ranks
variable {g : Grouping}

/-- It says something that is never so. It gives or ends a right that nobody can be given, or contradicts itself, or whoever stands first says that they stand lower, or somebody else says that they stand first. Or it is one of the words
    that only whoever stands first can say. -/
def Hopeless (g : Grouping) (s : Record) : Prop := if aboutRight s then (∀ w k, ¬ About g s w k) ∨ s.who ≠ 0 ∧ height s = 0 else ∃ v x, s.body = .says v ∧ v.takes = some x ∧ g.of x = none ∧ s.who ≠ 0
/-- A permission by whoever stands first, that openly takes `s` in. -/
def lets (s : Record) (x : Right) (seat_ : Nat) : Record := { name := 0, who := 0, part := s.part, body := .says (.give s.who x [s.name] [0, seat_, 1]) }
theorem lets_about {s : Record} {x : Right} {n : Nat} {k : Right} (e : g.of x = some k) (p : 0 < n) : About g (lets s x n) s.who k :=
  ⟨by simp [target, lets, e], by simp [lets], fun _ => rfl, fun _ => p⟩
theorem lets_counts {T : Record → Prop} {s : Record} {x : Right} {n : Nat} {k : Right} (e : g.of x = some k) (p : 0 < n) (t : T (lets s x n)) : Counts g T (lets s x n) := counts_iff.mpr ⟨⟨t, _, _, lets_about e p⟩, .inl rfl⟩
theorem lets_past {s : Record} {x : Right} {n : Nat} : past (lets s x n) = true := by simp [past, lets]
theorem covers_it {s : Record} {x : Right} {n : Nat} : Covers (lets s x n) (some s) := fun c e => by cases e; exact .inr (.head _)
theorem right_word {s : Record} (a : aboutRight s = true) : ∃ v, s.body = .says v ∧ v.takes = some .manage := by
  unfold aboutRight at a; split at a <;> first | (rename_i b; exact ⟨_, b, rfl⟩) | cases a
theorem never_iff {s : Record} (w : s.isWord) (d : s.doc = home) : (∀ h, ¬ (ranks g).counts h s) ↔ Hopeless g s := by
  constructor
  · intro no
    unfold Hopeless
    cases a : aboutRight s with
    | true =>
      simp only [↓reduceIte]
      refine Classical.or_iff_not_imp_left.mpr fun ab => ?_
      have ⟨v, k, ab⟩ : ∃ v k, About g s v k := Classical.byContradiction fun n => ab fun v k h => n ⟨v, k, h⟩
      refine Classical.byContradiction fun low => ?_
      by_cases z : s.who = 0
      · refine no [.record s] ⟨⟨.head _, d⟩, w, ?_⟩
        rw [ite_eq_left a]; exact counts_iff.mpr ⟨⟨⟨⟨.head _, d⟩, rfl⟩, v, k, ab⟩, .inl z⟩
      have pos : 0 < height s := Nat.pos_of_ne_zero fun e => low ⟨z, e⟩
      let p := lets s .manage (height s)
      refine no [.record s, .record p] ⟨⟨.head _, d⟩, w, ?_⟩
      rw [ite_eq_left a]
      have here : ∀ {r}, At [.record s, .record p] s.part r → r = s ∨ r = p := fun x => by have := x.1.1; simpa using this
      refine counts_iff.mpr ⟨⟨⟨⟨.head _, d⟩, rfl⟩, v, k, ab⟩, .inr ⟨p, ⟨lets_counts g.manage pos ⟨⟨.tail _ (.head _), rfl⟩, rfl⟩, lets_about g.manage pos, rfl, covers_it, p, .inl rfl, fun q en re => ?_⟩, ?_, fun _ => lets_past⟩⟩
      · rcases here en.1.here with rfl | rfl
        · exact absurd re.1 (Nat.lt_irrefl _)
        · cases en.2.2.1
      · exact Nat.le_refl _
    | false =>
      simp only [Bool.false_eq_true, ↓reduceIte]
      obtain ⟨v, b⟩ := w
      refine Classical.byContradiction fun ne => ?_
      cases t : v.takes with
      | none => exact no [.record s] ⟨⟨.head _, d⟩, ⟨v, b⟩, by rw [a]; exact fun v' x b' t' => by rw [b] at b'; cases b'; rw [t] at t'; cases t'⟩
      | some x =>
        by_cases z : s.who = 0
        · exact no [.record s] ⟨⟨.head _, d⟩, ⟨v, b⟩, by rw [a]; exact fun v' x b' t' => .inl z⟩
        cases e : g.of x with
        | none => exact ne ⟨v, x, b, t, e, z⟩
        | some k =>
          let p := lets s x 1
          refine no [.record s, .record p] ⟨⟨.head _, d⟩, ⟨v, b⟩, ?_⟩
          rw [a]; intro v' x' b' t'; rw [b] at b'; cases b'; rw [t] at t'; cases t'
          have here : ∀ {r}, At [.record s, .record p] s.part r → r = s ∨ r = p := fun x => by have := x.1.1; simpa using this
          refine .inr ⟨k, e, p, ⟨lets_counts e Nat.one_pos ⟨⟨.tail _ (.head _), rfl⟩, rfl⟩, lets_about e Nat.one_pos, rfl, covers_it, p, .inl rfl, fun q en _ => ?_⟩, fun _ => lets_past⟩
          rcases here en.1.here with rfl | rfl
          · rw [target_right en.2.1.1] at a; cases a
          · cases en.2.2.1
  · intro bad h ⟨_, _, c⟩
    unfold Hopeless at bad
    split at bad
    · rename_i a
      rw [ite_eq_left a] at c
      rcases bad with n | ⟨n, z⟩
      · obtain ⟨v, k, ab⟩ := c.is; exact n v k ab
      · exact n (top c z)
    · rename_i a
      rw [ite_eq_right a] at c
      obtain ⟨v, x, b, t, e, z⟩ := bad
      exact (c v x b t).elim z fun ⟨_, e', _⟩ => by rw [e] at e'; cases e'
theorem fresh (h : List Fact) (s : Record) : ∃ n : Nat, ∀ c, .record c ∈ h ∨ c = s → n ∉ c.heard := by
  have up : ∀ l : List Nat, ∃ n : Nat, ∀ m ∈ l, m < n := fun l => by
    induction l with
    | nil => exact ⟨0, fun _ i => nomatch i⟩
    | cons x l ih => obtain ⟨n, a⟩ := ih; exact ⟨x + n + 1, fun m i => (List.mem_cons.mp i).elim (fun e => by omega) fun i => by have := a m i; omega⟩
  obtain ⟨n, a⟩ := up (s.heard ++ h.flatMap fun | .record c => c.heard | _ => [])
  refine ⟨n, fun c i m => Nat.lt_irrefl _ (a n ?_)⟩
  rcases i with i | rfl
  · exact List.mem_append_right _ (List.mem_flatMap.mpr ⟨_, i, m⟩)
  · exact List.mem_append_left _ m
/-- **A word is in force for good just if whoever stands first said it, or if it takes no right.** Everybody else can still turn out to have been put out before. -/
theorem for_good {h : List Fact} {s : Record} (w : s.isWord) : (∀ more, (ranks g).counts (h ++ more) s) ↔ (ranks g).counts h s ∧ (s.who = 0 ∨ ∃ v, s.body = .says v ∧ v.takes = none) := by
  constructor
  · intro all
    have now_ := all []; rw [List.append_nil] at now_
    refine ⟨now_, Classical.byContradiction fun ne => ?_⟩
    have ⟨z, nt⟩ := not_or.mp ne
    obtain ⟨v, b⟩ := w
    obtain ⟨x, t⟩ : ∃ x, v.takes = some x := Option.ne_none_iff_exists'.mp fun e => nt ⟨v, b, e⟩
    obtain ⟨n, new⟩ := fresh h s
    -- Whoever stands first ends the right by which it was said, and whoever is here has not heard of that.
    let e : Record := { name := n, who := 0, part := s.part, body := .says (.stop s.who x []) }
    have none_ : ∀ {k r}, g.of x = some k → ¬ Stands g (Counts g (At (h ++ [.record e]) s.part)) s.who k (some s) r := fun {k r} ek st => by
      obtain ⟨cr, ab, gr, _, q, th, ends⟩ := st
      have he : ∀ {c}, At (h ++ [.record e]) s.part c → n ∉ c.heard := fun {c} a => (List.mem_append.mp a.1.1).elim (fun i => new c (.inl i)) fun i => by cases List.mem_singleton.mp i; exact nofun
      have ae : About g e s.who k := ⟨by simp [target, e, ek], nofun, fun _ => rfl, nofun⟩
      have ce : Counts g (At (h ++ [.record e]) s.part) e := counts_iff.mpr ⟨⟨⟨⟨List.mem_append_right _ (.head _), rfl⟩, rfl⟩, _, _, ae⟩, .inl rfl⟩
      obtain ⟨c, ec, i⟩ := ends e ⟨ce, ae, rfl, fun c cc _ _ l => he cc.here l.1⟩ ⟨Nat.lt_of_le_of_lt (Nat.zero_le _) (lower ab gr), fun h => he cr.here h.1⟩
      cases i
    have ⟨_, _, c⟩ := all [.record e]
    split at c
    · rename_i a
      obtain ⟨v', b', t'⟩ := right_word a
      rw [b] at b'; cases b'; rw [t] at t'; cases t'
      rcases (counts_iff.mp c).2 with z' | ⟨r, st, _⟩
      · exact z z'
      · exact none_ g.manage st
    · rcases c v x b t with z' | ⟨k, ek, r, st, _⟩
      · exact z z'
      · exact none_ ek st
  · rintro ⟨⟨a, wd, c⟩, f⟩ more
    refine ⟨⟨List.mem_append_left _ a.1, a.2⟩, wd, ?_⟩
    split at c
    · rename_i ab
      rcases f with z | ⟨v, b, t⟩
      · rw [ite_eq_left ab]; exact counts_iff.mpr ⟨⟨⟨⟨List.mem_append_left _ a.1, a.2⟩, rfl⟩, c.is⟩, .inl z⟩
      · obtain ⟨v', b', t'⟩ := right_word ab; rw [b] at b'; cases b'; rw [t] at t'; cases t'
    · rename_i ab
      rw [ite_eq_right ab]; intro v x b t
      rcases f with z | ⟨v', b', t'⟩
      · exact .inl z
      · rw [b] at b'; cases b'; rw [t] at t'; cases t'
end Ranks
end Ecrdt.One
