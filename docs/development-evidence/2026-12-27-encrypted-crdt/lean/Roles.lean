/-! Who may do what when permissions change apart from each other, and who holds an exclusive thing.
    People are numbered from the most senior, the founder being 0. The numbering is fixed when the document starts.
    Here nobody leaves by themselves, which `Members` deals with, and nobody who was removed is let back in, which RIGHTS-36 deals with. -/
namespace Ecrdt.Roles

/-- What `by_` says under the name `n`. A name stands for one statement. `by_` removes `who`, and lists what that person said that
    still counts. Or `by_` admits a person to a part, or lends the right to a part to a helper such as a bot. -/
inductive Say where
  | remove (n by_ who : Nat) (known : List Nat)
  | letIn (n by_ who part : Nat)
  | lend (n by_ who part : Nat)
  deriving DecidableEq, Repr
def Say.name : Say → Nat | .remove n _ _ _ | .letIn n _ _ _ | .lend n _ _ _ => n
def Say.by_ : Say → Nat | .remove _ v _ _ | .letIn _ v _ _ | .lend _ v _ _ => v
abbrev Removing := List Say → Nat → Prop

/-- Whether what `w` said under the name `n` counts. Every removal of `w` by somebody more senior, if it counts itself, has to list it. -/
def counts (h : List Say) (w n : Nat) : Bool :=
  h.all fun
    | .remove m v u known => if _ : v < w then u != w || !counts h v m || known.contains n else true
    | _ => true
termination_by w
/-- Removed by somebody more senior, in a statement that counts. -/
def out (h : List Say) (w : Nat) : Bool := h.any fun | .remove m v u _ => decide (v < w) && u == w && counts h v m | _ => false
theorem counts_iff (h : List Say) (w n : Nat) : counts h w n = true ↔ ∀ m v k, v < w → .remove m v w k ∈ h → counts h v m = true → n ∈ k := by
  rw [counts, List.all_eq_true]
  constructor
  · intro all m v k lt mem c; have := all _ mem; simpa [lt, c] using this
  · intro all s mem
    cases s with
    | remove m v u k =>
      by_cases lt : v < w
      · by_cases e : u = w
        · subst e; cases c : counts h v m
          · simp [c]
          · simp [all m v k lt mem c]
        · simp [e]
      · simp [lt]
    | _ => rfl
theorem out_iff (h : List Say) (w : Nat) : out h w = true ↔ ∃ m v k, v < w ∧ .remove m v w k ∈ h ∧ counts h v m = true := by
  rw [out, List.any_eq_true]
  constructor
  · rintro ⟨s, mem, c⟩
    cases s with
    | remove m v u k => simp at c; obtain ⟨⟨lt, rfl⟩, c⟩ := c; exact ⟨m, v, k, lt, mem, c⟩
    | _ => cases c
  · rintro ⟨m, v, k, lt, mem, c⟩; exact ⟨_, mem, by simp [lt, c]⟩
def seniority : Removing := fun h w => out h w = true
/-- Everybody named in any removal is out. -/
def anyWord : Removing := fun h w => ∃ m v k, .remove m v w k ∈ h
/-- Seniority only settles ties: a removal counts unless the removed one is senior and removed the remover too. -/
def tieBreak : Removing := fun h w => ∃ m v k, .remove m v w k ∈ h ∧ ¬ (w < v ∧ ∃ n l, .remove n w v l ∈ h)
/-- Reads every removal as if it carried this list. -/
def relist (l : List Nat) (h : List Say) : List Say := h.map fun | .remove n v w _ => .remove n v w l | s => s

/-- Whether somebody is out, and which of their statements count, depends only on what people above them said about removing. -/
theorem same_removals {h k : List Say} {b : Nat} (s : ∀ m v w l, v < w → w ≤ b → (.remove m v w l ∈ h ↔ .remove m v w l ∈ k)) :
    ∀ w ≤ b, (∀ n, counts h w n = counts k w n) ∧ out h w = out k w := by
  intro w
  induction w using Nat.strongRecOn with
  | ind w ih =>
    intro le
    have up : ∀ {v}, v < w → ∀ m, counts h v m = counts k v m := fun lt => (ih _ lt (Nat.le_trans (Nat.le_of_lt lt) le)).1
    refine ⟨fun n => ?_, ?_⟩
    · rw [Bool.eq_iff_iff, counts_iff, counts_iff]
      exact ⟨fun a m v l lt i c => a m v l lt ((s m v w l lt le).mpr i) (up lt m ▸ c), fun a m v l lt i c => a m v l lt ((s m v w l lt le).mp i) (up lt m ▸ c)⟩
    · rw [Bool.eq_iff_iff, out_iff, out_iff]
      exact ⟨fun ⟨m, v, l, lt, i, c⟩ => ⟨m, v, l, lt, (s m v w l lt le).mp i, up lt m ▸ c⟩, fun ⟨m, v, l, lt, i, c⟩ => ⟨m, v, l, lt, (s m v w l lt le).mpr i, up lt m ▸ c⟩⟩
/-- A statement that does not count changes nothing about who is out or which statements count. -/
theorem idle {h : List Say} {s : Say} (no : counts h s.by_ s.name = false) : ∀ w, (∀ n, counts (s :: h) w n = counts h w n) ∧ out (s :: h) w = out h w := by
  intro w
  induction w using Nat.strongRecOn with
  | ind w ih =>
    have old : ∀ m v l, v < w → .remove m v w l ∈ s :: h → counts (s :: h) v m = true → .remove m v w l ∈ h ∧ counts h v m = true := fun m v l lt i c => by
      rw [(ih v lt).1] at c
      refine ⟨(List.mem_cons.mp i).resolve_left fun e => ?_, c⟩
      subst e; simp only [Say.by_, Say.name] at no; rw [no] at c; cases c
    have new : ∀ m v, v < w → counts h v m = true → counts (s :: h) v m = true := fun m v lt c => by rw [(ih v lt).1, c]
    refine ⟨fun n => ?_, ?_⟩
    · rw [Bool.eq_iff_iff, counts_iff, counts_iff]
      exact ⟨fun a m v l lt i c => a m v l lt (List.mem_cons_of_mem _ i) (new m v lt c), fun a m v l lt i c => have o := old m v l lt i c; a m v l lt o.1 o.2⟩
    · rw [Bool.eq_iff_iff, out_iff, out_iff]
      exact ⟨fun ⟨m, v, l, lt, i, c⟩ => ⟨m, v, l, lt, old m v l lt i c⟩, fun ⟨m, v, l, lt, i, c⟩ => ⟨m, v, l, lt, List.mem_cons_of_mem _ i, new m v lt c⟩⟩

/-- Whoever said this was removed by somebody above them who is not out, and that removal does not list it. -/
def Unlisted (r : Removing) (h : List Say) (s : Say) : Prop := ∃ m v k, v < s.by_ ∧ .remove m v s.by_ k ∈ h ∧ ¬ r h v ∧ s.name ∉ k
/-- Nothing at all that a person says changes whether they are out. Nobody is out on the word of someone below them alone.
    A removal by somebody senior takes effect if whoever made it is not out, or if every removal of that person lists it.
    And what somebody says who was removed, if it is not on the list, changes nothing about who is out.
    The last two are the other half of RIGHTS-19. -/
def RIGHTS_13 (r : Removing) : Prop := (∀ h s, r (s :: h) s.by_ ↔ r h s.by_) ∧ (∀ h w, r h w → ∃ m v k, v < w ∧ .remove m v w k ∈ h) ∧
  (∀ h m v w k, v < w → .remove m v w k ∈ h → (¬ r h v ∨ ∀ n u l, .remove n u v l ∈ h → m ∈ l) → r h w) ∧
  ∀ h s, Unlisted r h s → ∀ w, r (s :: h) w ↔ r h w
/-- Whatever somebody says who is not out counts. -/
theorem free {h : List Say} {v : Nat} (stays : ¬ seniority h v) (m : Nat) : counts h v m = true :=
  (counts_iff h v m).mpr fun n u l lt i c => absurd ((out_iff h v).mpr ⟨n, u, l, lt, i, c⟩) stays
theorem unlisted_idle {h : List Say} {s : Say} (u : Unlisted seniority h s) : counts h s.by_ s.name = false := by
  obtain ⟨m, v, k, lt, i, stays, no⟩ := u
  rw [← Bool.not_eq_true, counts_iff]; exact fun all => no (all m v k lt i (free stays m))
theorem RIGHTS_13_met : RIGHTS_13 seniority := by
  refine ⟨fun h s => ?_, fun h w o => ?_, fun h m v w k lt i ok => (out_iff h w).mpr ⟨m, v, k, lt, i, ?_⟩, fun h s u w => ?_⟩
  · have := (same_removals (h := s :: h) (k := h) (b := s.by_) (fun m v w l lt le => by
      rw [List.mem_cons, or_iff_right]; rintro rfl; exact absurd lt (Nat.not_lt.mpr le)) _ (Nat.le_refl _)).2
    unfold seniority; rw [this]
  · obtain ⟨m, v, k, lt, i, _⟩ := (out_iff h w).mp o; exact ⟨m, v, k, lt, i⟩
  · exact ok.elim (free · m) fun all => (counts_iff h v m).mpr fun n u l _ j _ => all n u l j
  · unfold seniority; rw [(idle (unlisted_idle u) w).2]
/-- The removed senior signs a removal of whoever removed them, says it was earlier, and is back. -/
theorem RIGHTS_13_broken : ¬ RIGHTS_13 tieBreak := fun all => by
  obtain ⟨m, v, k, i, no⟩ := (all.1 [.remove 1 2 1 []] (.remove 2 1 2 [])).mpr ⟨1, 2, [], by simp [Say.by_], by simp [Say.by_]⟩
  simp [Say.by_] at i; obtain ⟨rfl, rfl, rfl⟩ := i; exact no ⟨by decide, 2, [], by simp [Say.by_]⟩
/-- Pays no attention to the list. The manager 1 threw out a thief, 9, and is removed. The list says that the first removal stands,
    and the thief is back. -/
theorem RIGHTS_13_needs_the_list : ¬ RIGHTS_13 fun h => seniority (relist [] h) := fun all =>
  absurd (all.2.2.1 [.remove 2 0 1 [1], .remove 1 1 9 []] 1 1 9 [] (by decide) (by simp) (.inr (by simp; rintro _ _ _ _ _ rfl; simp)))
    (by unfold seniority; decide +kernel)
/-- However many removals cross, one of the managers a document started with can still manage it. That the last one is told so
    before leaving is stated with RIGHTS-15 in `Members`. -/
def RIGHTS_14 (r : Removing) : Prop := ∀ h (managers : List Nat), 0 ∈ managers → ∃ w ∈ managers, ¬ r h w
theorem RIGHTS_14_met : RIGHTS_14 seniority := fun h _ m => ⟨0, m, fun o => by
  obtain ⟨_, _, _, a, _⟩ := (out_iff h 0).mp o; exact absurd a (Nat.not_lt_zero _)⟩
theorem RIGHTS_14_broken : ¬ RIGHTS_14 anyWord := fun all => by
  obtain ⟨w, m, still⟩ := all [.remove 1 0 1 [], .remove 2 1 0 []] [0, 1] (by simp)
  simp at m; rcases m with rfl | rfl
  · exact still ⟨2, 1, [], by simp⟩
  · exact still ⟨1, 0, [], by simp⟩

/-! ## Rights that are passed on -/

abbrev Holding := List Say → Nat → Nat → Prop
/-- Somebody who had it let them in, in a statement that counts, or they are the founder. Whether anyone was removed since makes no
    other difference. -/
inductive had (h : List Say) : Nat → Nat → Prop where
  | founder (p : Nat) : had h 0 p
  | letIn (n v w p : Nat) (said : .letIn n v w p ∈ h) (stands : counts h v n = true) (giver : had h v p) : had h w p
/-- A person who was let in stays until they are out themselves, whatever becomes of whoever let them in.
    A helper has what somebody who holds it now lends them. -/
inductive holds (h : List Say) : Nat → Nat → Prop where
  | person (w p : Nat) (let_in : had h w p) (here : out h w = false) : holds h w p
  | helper (n v w p : Nat) (said : .lend n v w p ∈ h) (giver : holds h v p) (here : out h w = false) : holds h w p
theorem holds.stays {h w p} (a : holds h w p) : out h w = false := by cases a <;> assumption
theorem holds_sub {h k : List Say} (o : ∀ w, out h w = out k w) (a : ∀ n v w p, .letIn n v w p ∈ h → counts h v n = true → .letIn n v w p ∈ k ∧ counts k v n = true)
    (b : ∀ n v w p, .lend n v w p ∈ h → out h v = false → .lend n v w p ∈ k) {w p} (x : holds h w p) : holds k w p := by
  have old : ∀ {w p}, had h w p → had k w p := fun x => by
    induction x with
    | founder p => exact .founder p
    | letIn n v w p said stands _ ih => exact have := a n v w p said stands; .letIn n v w p this.1 this.2 ih
  induction x with
  | person w p x here => exact .person w p (old x) (o w ▸ here)
  | helper n v w p said giver here ih => exact .helper n v w p (b n v w p said giver.stays) ih (o w ▸ here)
/-- Same statements, same members, with the same rights. -/
def RIGHTS_5 (r : Removing) (x : Holding) : Prop := ∀ h k, (∀ s, s ∈ h ↔ s ∈ k) → ∀ w, (r h w ↔ r k w) ∧ ∀ p, x h w p ↔ x k w p
theorem RIGHTS_5_met : RIGHTS_5 seniority holds := by
  have same : ∀ {h k : List Say}, (∀ s, s ∈ h ↔ s ∈ k) → ∀ w, (∀ n, counts h w n = counts k w n) ∧ out h w = out k w :=
    fun s w => same_removals (b := w) (fun _ _ _ _ _ _ => s _) w (Nat.le_refl _)
  have one : ∀ {h k : List Say}, (∀ s, s ∈ h ↔ s ∈ k) → ∀ {w p}, holds h w p → holds k w p := fun s =>
    holds_sub (fun w => (same s w).2) (fun n v _ _ i c => ⟨(s _).mp i, (same s v).1 n ▸ c⟩) fun _ _ _ _ i _ => (s _).mp i
  exact fun h k s w => ⟨by unfold seniority; rw [(same s w).2], fun p => ⟨one s, one fun x => (s x).symm⟩⟩
/-- Goes by what was heard first. Alice, 0, removes Bob, 1, while Bob, offline, lets Dana in. A device that hears of the removal
    first does not count Dana as a member, and one that hears of Dana first does. -/
theorem RIGHTS_5_broken : ¬ RIGHTS_5 seniority fun h w p => ∃ a b n v, h = a ++ .letIn n v w p :: b ∧ out b v = false := fun all => by
  obtain ⟨a, b, n, v, e, o⟩ := ((all [.remove 1 0 1 [], .letIn 2 1 3 5] [.letIn 2 1 3 5, .remove 1 0 1 []] (by intro x; simp [or_comm]) 3).2 5).mp
    ⟨[.remove 1 0 1 []], [], 2, 1, rfl, by simp [out]⟩
  cases a with
  | nil => simp at e; obtain ⟨⟨_, rfl⟩, rfl⟩ := e; revert o; decide +kernel
  | cons x a => cases a <;> simp at e
/-- A group gets only what somebody outside it gave it. -/
def RIGHTS_4 (x : Holding) : Prop := ∀ h (group : Nat → Prop) p, ¬ group 0 → (∀ n v w, .letIn n v w p ∈ h ∨ .lend n v w p ∈ h → group w → group v) →
  ∀ w, group w → ¬ x h w p
theorem not_had {h : List Say} {group : Nat → Prop} {p : Nat} (nf : ¬ group 0) (people : ∀ n v w, .letIn n v w p ∈ h → group w → group v) :
    ∀ w, group w → ¬ had h w p := by
  intro w gw a
  induction a with
  | founder => exact nf gw
  | letIn n v w p said _ _ ih => exact ih people (people n v w said gw)
theorem RIGHTS_4_met : RIGHTS_4 holds := by
  intro h group p nf inside
  have old := not_had nf fun n v w m => inside n v w (.inl m)
  intro w gw hw
  induction hw with
  | person w p a _ => exact old w gw a
  | helper n v w p said _ _ ih => exact ih inside old (inside n v w (.inr said) gw)
theorem RIGHTS_4_broken : ¬ RIGHTS_4 fun h w p => ∃ n v, .letIn n v w p ∈ h := fun all =>
  all [.letIn 1 5 6 1] (· ≥ 5) 1 (by decide) (by intro n v w m _; simp at m; simp [m]) 6 (by decide) ⟨1, 5, by simp⟩
/-- Whoever is out holds nothing. A person who was let in, and the founder, hold what they were given until they are out themselves.
    A helper of somebody who holds a right holds it. And helpers, with people let in only by them, lose it together, however they lend it
    to each other, once nobody outside their group who lent it to one of them still holds it.
    And what somebody says who was removed, if it is not on the list, changes nothing about who holds what. So nobody gets anything by
    being let in by it, or lent something. -/
def RIGHTS_18 (x : Holding) : Prop := (∀ h w p, seniority h w → ¬ x h w p) ∧ (∀ h w p, had h w p → ¬ seniority h w → x h w p) ∧
  (∀ h n v w p, x h v p → .lend n v w p ∈ h → ¬ seniority h w → x h w p) ∧
  (∀ h (group : Nat → Prop) p, ¬ group 0 → (∀ n v w, .letIn n v w p ∈ h → group w → group v) → (∀ n v w, .lend n v w p ∈ h → group w → ¬ group v → ¬ x h v p) →
    ∀ w, group w → ¬ x h w p) ∧
  ∀ h s, Unlisted seniority h s → ∀ w p, x (s :: h) w p ↔ x h w p
theorem RIGHTS_18_met : RIGHTS_18 holds := by
  refine ⟨fun h w p o a => ?_, fun h w p a here => .person w p a (by simpa [seniority] using here),
    fun h n v w p a m here => .helper n v w p m a (by simpa [seniority] using here), fun h group p nf people => ?_, fun h s u w p => ?_⟩
  · unfold seniority at o; rw [a.stays] at o; cases o
  · have old := not_had nf people
    intro left w gw a
    induction a with
    | person w p a _ => exact old w gw a
    | helper n v w p said giver _ ih =>
      by_cases gv : group v
      · exact ih people old left gv
      · exact left n v w said gw gv giver
  · have idles := unlisted_idle u
    obtain ⟨m, v, k, lt, i, stays, _⟩ := u
    have gone : out h s.by_ = true := (out_iff h s.by_).mpr ⟨m, v, k, lt, i, free stays m⟩
    have same := idle idles
    refine ⟨holds_sub (fun w => (same w).2) (fun n v w p i c => ?_) (fun n v w p i o => ?_),
      holds_sub (fun w => (same w).2.symm) (fun n v w p i c => ⟨List.mem_cons_of_mem _ i, by rw [(same v).1, c]⟩) fun _ _ _ _ i _ => List.mem_cons_of_mem _ i⟩
    · rw [(same v).1] at c
      refine ⟨(List.mem_cons.mp i).resolve_left fun e => ?_, c⟩
      subst e; simp only [Say.by_, Say.name] at idles; rw [idles] at c; cases c
    · rw [(same v).2] at o
      refine (List.mem_cons.mp i).resolve_left fun e => ?_
      subst e; simp only [Say.by_] at gone; rw [gone] at o; cases o
/-- Asks only whether the bot itself was removed. 0 lets 1 in, 1 lends to a bot, 9, and 0 removes 1. -/
theorem RIGHTS_18_broken : ¬ RIGHTS_18 fun h w p => out h w = false ∧ (w = 0 ∨ ∃ n v, .letIn n v w p ∈ h ∨ .lend n v w p ∈ h) := fun all => by
  refine all.2.2.2.1 [.remove 3 0 1 [1, 2], .letIn 1 0 1 5, .lend 2 1 9 5] (· = 9) 5 (by decide) (by intro n v w m; simp at m; simp [m]) ?_ 9 rfl
    ⟨by simp [out], .inr ⟨2, 1, by simp⟩⟩
  intro n v w m _ _ a; simp at m; obtain ⟨_, rfl, _⟩ := m; exact absurd a.1 (by decide +kernel)
/-- Reads every removal as if it honoured all that was ever said. 0 removes 1, who lets 2 in afterwards. -/
theorem RIGHTS_18_needs_the_list : ¬ RIGHTS_18 fun h => holds (relist (h.map (·.name)) h) := fun all => by
  have := (all.2.2.2.2 [.remove 2 0 1 [1], .letIn 1 0 1 5] (.letIn 3 1 2 5) ⟨2, 0, [1], by decide, by simp [Say.by_], by simp [seniority, out], by simp [Say.name]⟩ 2 5).mp
    (.person 2 5 (.letIn 3 1 2 5 (by simp [relist]) (by decide +kernel) (.letIn 1 0 1 5 (by simp [relist]) (by decide +kernel) (.founder 5))) (by decide +kernel))
  exact RIGHTS_4_met _ (· = 2) 5 (by decide) (by intro n v w m g; subst g; simp [relist] at m) 2 rfl this

/-! ## Exclusive things -/

/-- The decider's signed word that a thing is somebody's. -/
structure Award where
  thing : Nat
  who : Nat
  deriving DecidableEq, Repr
abbrev Winner := List Award → Nat → Nat → Prop
/-- Counts only while the decider has said nothing else about the thing. -/
def undisputed : Winner := fun h t w => ⟨t, w⟩ ∈ h ∧ ∀ v, ⟨t, v⟩ ∈ h → v = w
def claimed : Winner := fun h t w => ⟨t, w⟩ ∈ h
/-- Somebody who was awarded a thing, with nothing said against it, is told so. -/
def Tells (x : Winner) : Prop := ∀ t w, x [⟨t, w⟩] t w
def CLAIM_1 (x : Winner) : Prop := Tells x ∧ ∀ h t v w, x h t v → x h t w → v = w
theorem tells : Tells undisputed := fun t w => by simp [undisputed]
theorem CLAIM_1_met : CLAIM_1 undisputed := ⟨tells, fun _ _ v _ a b => b.2 v a.1⟩
theorem CLAIM_1_broken : ¬ CLAIM_1 claimed := fun all => absurd (all.2 [⟨1, 1⟩, ⟨1, 2⟩] 1 1 2 (by simp [claimed]) (by simp [claimed])) (by decide)
/-- Two people apart, each with part of the evidence, are never both told that they won, if the decider keeps to one word. -/
def CLAIM_2 (x : Winner) : Prop := Tells x ∧ ∀ h k t v w, (∀ a b, ⟨t, a⟩ ∈ h ++ k → ⟨t, b⟩ ∈ h ++ k → a = b) → x h t v → x k t w → v = w
theorem CLAIM_2_met : CLAIM_2 undisputed := ⟨tells, fun _ _ _ v w one a b =>
  one v w (List.mem_append.mpr (.inl a.1)) (List.mem_append.mpr (.inr b.1))⟩
/-- And without that, no way of telling people keeps the promise, if it does tell somebody who asked alone.
    Here is the decider's restored copy. -/
theorem CLAIM_2_needs_one_word (x : Winner) (tells : Tells x) : ∃ h k v w, x h 1 v ∧ x k 1 w ∧ v ≠ w :=
  ⟨[⟨1, 1⟩], [⟨1, 2⟩], 1, 2, tells 1 1, tells 1 2, by decide⟩
/-- Tells people that they won as soon as they ask. -/
theorem CLAIM_2_broken : ¬ CLAIM_2 fun _ _ _ => True := fun all => absurd (all.2 [] [] 1 1 2 (by simp) trivial trivial) (by decide)
/-- Shares handed out beforehand, and what each phone spent. A phone's spending counts up to its share. -/
def spent (count : Nat → Nat → Nat) (phones : List (Nat × Nat)) : Nat := (phones.map fun p => count p.1 p.2).sum
def CLAIM_3 (count : Nat → Nat → Nat) : Prop := ∀ phones limit, (phones.map (·.1)).sum ≤ limit → spent count phones ≤ limit
theorem CLAIM_3_met : CLAIM_3 min := by
  intro phones limit le
  refine Nat.le_trans ?_ le
  clear le
  induction phones with
  | nil => exact Nat.le_refl _
  | cons p rest ih => exact Nat.add_le_add (Nat.min_le_left _ _) ih
theorem CLAIM_3_broken : ¬ CLAIM_3 fun _ want => want := fun all => absurd (all [(5, 8), (5, 8)] 10 (by decide)) (by decide)
/-- Never more approvals than people who approved, whatever the number of devices, and one for each if each used one device.
    A device here is anything that approves for a person, so their agents are devices too, and `owner` says whose each one is.
    How anyone knows whose an agent is, is left out. -/
def CLAIM_8 (count : (Nat → Nat) → List Nat → Nat) : Prop := ∀ owner devices, (∀ people : List Nat, (∀ d ∈ devices, owner d ∈ people) → count owner devices ≤ people.length) ∧
  ((devices.map owner).Nodup → count owner devices = devices.length)
theorem people_length (l : List Nat) : ∀ people : List Nat, (∀ x ∈ l, x ∈ people) → l.eraseDups.length ≤ people.length := by
  induction h : l.length using Nat.strongRecOn generalizing l with
  | ind n ih =>
    intro people all
    cases l with
    | nil => simp
    | cons a l =>
      rw [List.eraseDups_cons, List.length_cons]
      have ha := all a List.mem_cons_self
      have short : (l.filter fun b => !b == a).length < n := by
        have := List.length_filter_le (fun b => !b == a) l; simp only [List.length_cons] at h; omega
      have := ih _ short _ rfl (people.erase a) fun x hx => by
        obtain ⟨m, ne⟩ := List.mem_filter.mp hx
        exact (List.mem_erase_of_ne (by simpa using ne)).mpr (all x (List.mem_cons_of_mem _ m))
      rw [List.length_erase_of_mem ha] at this
      have : 0 < people.length := List.length_pos_of_mem ha
      omega
theorem nodup_same (l : List Nat) (nd : l.Nodup) : l.eraseDups = l := by
  induction l with
  | nil => simp
  | cons a l ih =>
    obtain ⟨no, nd⟩ := List.nodup_cons.mp nd
    rw [List.eraseDups_cons, List.filter_eq_self.mpr fun b hb => by simpa using fun e : b = a => no (e ▸ hb), ih nd]
theorem CLAIM_8_met : CLAIM_8 fun owner devices => (devices.map owner).eraseDups.length := fun owner devices =>
  ⟨fun people all => people_length _ people fun x hx => by obtain ⟨d, hd, rfl⟩ := List.mem_map.mp hx; exact all d hd,
   fun nd => by simp [nodup_same _ nd]⟩
/-- Counts whatever approves. Mallory, 7, approves on her phone, 1. Then her bot, 2, approves for her, and that makes two. -/
theorem CLAIM_8_broken : ¬ CLAIM_8 fun _ devices => devices.length := fun all => absurd ((all (fun _ => 7) [1, 2]).1 [7] (by decide)) (by decide)
end Ecrdt.Roles
