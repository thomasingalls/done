/-! Who may do what when permissions change apart from each other, and who holds an exclusive thing.
    People are numbered from the most senior, the founder being 0, and that order never changes. `first` stands above all of them:
    the founder, or whoever took over as was named beforehand. RIGHTS_15 in `Members` says when that is.
    Here nobody leaves by themselves or hands the first place on, which `Members` deals with. Nothing was settled before, which FORGET-25 puts beyond any
    removal. And no statement says which others its maker had heard of. So all removals count as made apart, and nobody who was removed is let back in.
    RIGHTS_39 in `Managers` has both, for one right, and `where_nobody_names` there says that without them it comes to what stands here. Here it is taken
    as given that whoever removes somebody may do so. There it is not. -/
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
/-- Smaller for whoever stands higher. -/
def rank (first w : Nat) : Nat := if w = first then 0 else w + 1
abbrev Above (first v w : Nat) : Prop := rank first v < rank first w
theorem byRank {first : Nat} {P : Nat → Prop} (step : ∀ w, (∀ v, Above first v w → P v) → P w) (w : Nat) : P w := (measure (rank first)).wf.induction w step
theorem none_above (first v : Nat) : ¬ Above first v first := by simp [Above, rank]
abbrev Removing := (first : Nat) → List Say → Nat → Prop

/-- Whether what `w` said under the name `n` counts. Every removal of `w` by somebody above them, if it counts itself, has to list it. -/
def counts (first : Nat) (h : List Say) (w n : Nat) : Bool :=
  h.all fun
    | .remove m v u known => if _ : Above first v w then u != w || !counts first h v m || known.contains n else true
    | _ => true
termination_by rank first w
/-- Removed by somebody above them, in a statement that counts. -/
def out (first : Nat) (h : List Say) (w : Nat) : Bool := h.any fun | .remove m v u _ => decide (Above first v w) && u == w && counts first h v m | _ => false
theorem counts_iff (f : Nat) (h : List Say) (w n : Nat) :
    counts f h w n = true ↔ ∀ m v k, Above f v w → .remove m v w k ∈ h → counts f h v m = true → n ∈ k := by
  rw [counts, List.all_eq_true]
  constructor
  · intro all m v k lt mem c; have := all _ mem; simpa [lt, c] using this
  · intro all s mem
    cases s with
    | remove m v u k =>
      by_cases lt : Above f v w
      · by_cases e : u = w
        · subst e; cases c : counts f h v m
          · simp [c]
          · simp [all m v k lt mem c]
        · simp [e]
      · simp [lt]
    | _ => rfl
theorem out_iff (f : Nat) (h : List Say) (w : Nat) : out f h w = true ↔ ∃ m v k, Above f v w ∧ .remove m v w k ∈ h ∧ counts f h v m = true := by
  rw [out, List.any_eq_true]
  constructor
  · rintro ⟨s, mem, c⟩
    cases s with
    | remove m v u k => simp only [Bool.and_eq_true, decide_eq_true_eq, beq_iff_eq] at c; obtain ⟨⟨lt, rfl⟩, c⟩ := c; exact ⟨m, v, k, lt, mem, c⟩
    | _ => cases c
  · rintro ⟨m, v, k, lt, mem, c⟩; exact ⟨_, mem, by simp [lt, c]⟩
def seniority : Removing := fun f h w => out f h w = true
/-- Everybody named in any removal is out. -/
def anyWord : Removing := fun _ h w => ∃ m v k, .remove m v w k ∈ h
/-- Seniority only settles ties: a removal counts unless the removed one is senior and removed the remover too. -/
def tieBreak : Removing := fun f h w => ∃ m v k, .remove m v w k ∈ h ∧ ¬ (Above f w v ∧ ∃ n l, .remove n w v l ∈ h)
/-- Reads every removal as if it carried this list. -/
def relist (l : List Nat) (h : List Say) : List Say := h.map fun | .remove n v w _ => .remove n v w l | s => s

/-- Whether somebody is out, and which of their statements count, depends only on what people above them said about removing. -/
theorem same_removals {f : Nat} {h k : List Say} {b : Nat} (s : ∀ m v w l, Above f v w → rank f w ≤ rank f b → (.remove m v w l ∈ h ↔ .remove m v w l ∈ k)) :
    ∀ w, rank f w ≤ rank f b → (∀ n, counts f h w n = counts f k w n) ∧ out f h w = out f k w := by
  refine byRank (first := f) fun w ih le => ?_
  have up : ∀ {v}, Above f v w → ∀ m, counts f h v m = counts f k v m := fun lt => (ih _ lt (Nat.le_trans (Nat.le_of_lt lt) le)).1
  refine ⟨fun n => ?_, ?_⟩
  · rw [Bool.eq_iff_iff, counts_iff, counts_iff]
    exact ⟨fun a m v l lt i c => a m v l lt ((s m v w l lt le).mpr i) (up lt m ▸ c), fun a m v l lt i c => a m v l lt ((s m v w l lt le).mp i) (up lt m ▸ c)⟩
  · rw [Bool.eq_iff_iff, out_iff, out_iff]
    exact ⟨fun ⟨m, v, l, lt, i, c⟩ => ⟨m, v, l, lt, (s m v w l lt le).mp i, up lt m ▸ c⟩, fun ⟨m, v, l, lt, i, c⟩ => ⟨m, v, l, lt, (s m v w l lt le).mpr i, up lt m ▸ c⟩⟩
/-- A statement that does not count changes nothing about who is out or which statements count. -/
theorem idle {f : Nat} {h : List Say} {s : Say} (no : counts f h s.by_ s.name = false) :
    ∀ w, (∀ n, counts f (s :: h) w n = counts f h w n) ∧ out f (s :: h) w = out f h w := by
  refine byRank (first := f) fun w ih => ?_
  have old : ∀ m v l, Above f v w → .remove m v w l ∈ s :: h → counts f (s :: h) v m = true → .remove m v w l ∈ h ∧ counts f h v m = true := fun m v l lt i c => by
    rw [(ih v lt).1] at c
    refine ⟨(List.mem_cons.mp i).resolve_left fun e => ?_, c⟩
    subst e; simp only [Say.by_, Say.name] at no; rw [no] at c; cases c
  have new : ∀ m v, Above f v w → counts f h v m = true → counts f (s :: h) v m = true := fun m v lt c => by rw [(ih v lt).1, c]
  refine ⟨fun n => ?_, ?_⟩
  · rw [Bool.eq_iff_iff, counts_iff, counts_iff]
    exact ⟨fun a m v l lt i c => a m v l lt (List.mem_cons_of_mem _ i) (new m v lt c), fun a m v l lt i c => have o := old m v l lt i c; a m v l lt o.1 o.2⟩
  · rw [Bool.eq_iff_iff, out_iff, out_iff]
    exact ⟨fun ⟨m, v, l, lt, i, c⟩ => ⟨m, v, l, lt, old m v l lt i c⟩, fun ⟨m, v, l, lt, i, c⟩ => ⟨m, v, l, lt, List.mem_cons_of_mem _ i, new m v lt c⟩⟩

/-- Whoever said this was removed by somebody above them who is not out, and that removal does not list it. -/
def Unlisted (r : Removing) (f : Nat) (h : List Say) (s : Say) : Prop := ∃ m v k, Above f v s.by_ ∧ .remove m v s.by_ k ∈ h ∧ ¬ r f h v ∧ s.name ∉ k
/-- Nothing at all that a person says changes whether they are out. Nobody is out on the word of someone below them alone. So whoever took over as was
    named beforehand can remove the manager who fell silent, and nobody else can. A removal by somebody above takes effect if whoever made it is
    not out, or if every removal of that person lists it. And what somebody says who was removed, if it is not on the list, changes nothing about
    who is out. The last two are the other half of RIGHTS-19. That whoever removed somebody, or stands above who did, can let them back in, and that
    nobody else can, is RIGHTS_39 in `Managers`. -/
def RIGHTS_13 (r : Removing) : Prop := ∀ f h, (∀ s, r f (s :: h) s.by_ ↔ r f h s.by_) ∧ (∀ w, r f h w → ∃ m v k, Above f v w ∧ .remove m v w k ∈ h) ∧
  (∀ m v w k, Above f v w → .remove m v w k ∈ h → (¬ r f h v ∨ ∀ n u l, .remove n u v l ∈ h → m ∈ l) → r f h w) ∧
  ∀ s, Unlisted r f h s → ∀ w, r f (s :: h) w ↔ r f h w
/-- Whatever somebody says who is not out counts. -/
theorem free {f : Nat} {h : List Say} {v : Nat} (stays : ¬ seniority f h v) (m : Nat) : counts f h v m = true :=
  (counts_iff f h v m).mpr fun n u l lt i c => absurd ((out_iff f h v).mpr ⟨n, u, l, lt, i, c⟩) stays
theorem unlisted_idle {f : Nat} {h : List Say} {s : Say} (u : Unlisted seniority f h s) : counts f h s.by_ s.name = false := by
  obtain ⟨m, v, k, lt, i, stays, no⟩ := u
  rw [← Bool.not_eq_true, counts_iff]; exact fun all => no (all m v k lt i (free stays m))
theorem RIGHTS_13_met : RIGHTS_13 seniority := by
  refine fun f h => ⟨fun s => ?_, fun w o => ?_, fun m v w k lt i ok => (out_iff f h w).mpr ⟨m, v, k, lt, i, ?_⟩, fun s u w => ?_⟩
  · have := (same_removals (f := f) (h := s :: h) (k := h) (b := s.by_) (fun m v w l lt le => by
      rw [List.mem_cons, or_iff_right]; rintro rfl; exact absurd lt (Nat.not_lt.mpr le)) _ (Nat.le_refl _)).2
    unfold seniority; rw [this]
  · obtain ⟨m, v, k, lt, i, _⟩ := (out_iff f h w).mp o; exact ⟨m, v, k, lt, i⟩
  · exact ok.elim (free · m) fun all => (counts_iff f h v m).mpr fun n u l _ j _ => all n u l j
  · unfold seniority; rw [(idle (unlisted_idle u) w).2]
/-- The removed senior signs a removal of whoever removed them, says it was earlier, and is back. -/
theorem RIGHTS_13_broken : ¬ RIGHTS_13 tieBreak := fun all => by
  obtain ⟨m, v, k, i, no⟩ := ((all 0 [.remove 1 2 1 []]).1 (.remove 2 1 2 [])).mpr ⟨1, 2, [], by simp [Say.by_], by simp [Say.by_]⟩
  simp [Say.by_] at i; obtain ⟨rfl, rfl, rfl⟩ := i; exact no ⟨by decide, 2, [], by simp [Say.by_]⟩
/-- Pays no attention to the list. The manager 1 threw out a thief, 9, and is removed. The list says that the first removal stands,
    and the thief is back. -/
theorem RIGHTS_13_needs_the_list : ¬ RIGHTS_13 fun f h => seniority f (relist [] h) := fun all =>
  absurd ((all 0 [.remove 2 0 1 [1], .remove 1 1 9 []]).2.2.1 1 1 9 [] (by decide) (by simp) (.inr (by simp; rintro _ _ _ _ _ rfl; simp)))
    (by unfold seniority; decide +kernel)
/-- Pays no attention to who took over. The founder, 0, dies and his phone is stolen. Carol, 3, takes over as he had named her, and removes him.
    Every device refuses that. -/
theorem RIGHTS_13_needs_the_successor : ¬ RIGHTS_13 fun _ => seniority 0 := fun all =>
  absurd ((all 3 [.remove 1 3 0 []]).2.2.1 1 3 0 [] (by decide) (by simp) (.inr (by simp))) (by unfold seniority; decide +kernel)
/-- Removals work as in RIGHTS_13. And however many of them cross, one of the managers a document has can still manage it, if whoever stands first is
    one. That the last one is told so before leaving, and what happens if all of them leave, is stated with RIGHTS-15 in `Members`. -/
def RIGHTS_14 (r : Removing) : Prop := RIGHTS_13 r ∧ ∀ f h (managers : List Nat), f ∈ managers → ∃ w ∈ managers, ¬ r f h w
theorem RIGHTS_14_met : RIGHTS_14 seniority := ⟨RIGHTS_13_met, fun f h _ m => ⟨f, m, fun o => by
  obtain ⟨_, _, _, a, _⟩ := (out_iff f h f).mp o; exact none_above f _ a⟩⟩
theorem RIGHTS_14_broken : ¬ RIGHTS_14 anyWord := fun all => by
  obtain ⟨w, m, still⟩ := all.2 0 [.remove 1 0 1 [], .remove 2 1 0 []] [0, 1] (by simp)
  simp at m; rcases m with rfl | rfl
  · exact still ⟨2, 1, [], by simp⟩
  · exact still ⟨1, 0, [], by simp⟩

/-! ## Rights that are passed on -/

abbrev Holding := (first : Nat) → List Say → Nat → Nat → Prop
/-- Somebody who had it let them in, in a statement that counts, or they are the founder or stand first. Whether anyone was removed since makes no
    other difference. -/
inductive had (f : Nat) (h : List Say) : Nat → Nat → Prop where
  | top (w p : Nat) (is : w = 0 ∨ w = f) : had f h w p
  | letIn (n v w p : Nat) (said : .letIn n v w p ∈ h) (stands : counts f h v n = true) (giver : had f h v p) : had f h w p
/-- A person who was let in stays until they are out themselves, whatever becomes of whoever let them in.
    A helper has what somebody who holds it now lends them. -/
inductive holds (f : Nat) (h : List Say) : Nat → Nat → Prop where
  | person (w p : Nat) (let_in : had f h w p) (here : out f h w = false) : holds f h w p
  | helper (n v w p : Nat) (said : .lend n v w p ∈ h) (giver : holds f h v p) (here : out f h w = false) : holds f h w p
theorem holds.stays {f h w p} (a : holds f h w p) : out f h w = false := by cases a <;> assumption
theorem holds_sub {f : Nat} {h k : List Say} (o : ∀ w, out f h w = out f k w)
    (a : ∀ n v w p, .letIn n v w p ∈ h → counts f h v n = true → .letIn n v w p ∈ k ∧ counts f k v n = true)
    (b : ∀ n v w p, .lend n v w p ∈ h → out f h v = false → .lend n v w p ∈ k) {w p} (x : holds f h w p) : holds f k w p := by
  have old : ∀ {w p}, had f h w p → had f k w p := fun x => by
    induction x with
    | top w p is => exact .top w p is
    | letIn n v w p said stands _ ih => exact have := a n v w p said stands; .letIn n v w p this.1 this.2 ih
  induction x with
  | person w p x here => exact .person w p (old x) (o w ▸ here)
  | helper n v w p said giver here ih => exact .helper n v w p (b n v w p said giver.stays) ih (o w ▸ here)
/-- Whoever is out holds nothing. A person who was let in, and whoever stands first, hold what they were given until they are out themselves. -/
def Lasts (x : Holding) : Prop := ∀ f h w p, (seniority f h w → ¬ x f h w p) ∧ (had f h w p → ¬ seniority f h w → x f h w p)
theorem lasts : Lasts holds := fun _ _ w p =>
  ⟨fun o a => absurd o (by simp [seniority, a.stays]), fun a here => .person w p a (by simpa [seniority] using here)⟩
/-- Same statements, same members, with the same rights. Ignoring every statement does not do: removals work as in RIGHTS_13, and rights last. -/
def RIGHTS_5 (r : Removing) (x : Holding) : Prop := RIGHTS_13 r ∧ Lasts x ∧
  ∀ f h k, (∀ s, s ∈ h ↔ s ∈ k) → ∀ w, (r f h w ↔ r f k w) ∧ ∀ p, x f h w p ↔ x f k w p
theorem RIGHTS_5_met : RIGHTS_5 seniority holds := by
  have same : ∀ {f} {h k : List Say}, (∀ s, s ∈ h ↔ s ∈ k) → ∀ w, (∀ n, counts f h w n = counts f k w n) ∧ out f h w = out f k w :=
    fun s w => same_removals (b := w) (fun _ _ _ _ _ _ => s _) w (Nat.le_refl _)
  have one : ∀ {f} {h k : List Say}, (∀ s, s ∈ h ↔ s ∈ k) → ∀ {w p}, holds f h w p → holds f k w p := fun s =>
    holds_sub (fun w => (same s w).2) (fun n v _ _ i c => ⟨(s _).mp i, (same s v).1 n ▸ c⟩) fun _ _ _ _ i _ => (s _).mp i
  exact ⟨RIGHTS_13_met, lasts, fun f h k s w => ⟨by unfold seniority; rw [(same s w).2], fun p => ⟨one s, one fun x => (s x).symm⟩⟩⟩
/-- Goes by what was heard first. Alice, 0, removes Bob, 1, while Bob, offline, lets Dana in. A device that hears of the removal
    first does not count Dana as a member, and one that hears of Dana first does. -/
theorem RIGHTS_5_broken : ¬ RIGHTS_5 seniority fun f h w p => ∃ a b n v, h = a ++ .letIn n v w p :: b ∧ out f b v = false := fun all => by
  obtain ⟨a, b, n, v, e, o⟩ := ((all.2.2 0 [.remove 1 0 1 [], .letIn 2 1 3 5] [.letIn 2 1 3 5, .remove 1 0 1 []] (by intro x; simp [or_comm]) 3).2 5).mp
    ⟨[.remove 1 0 1 []], [], 2, 1, rfl, by simp [out]⟩
  cases a with
  | nil => simp at e; obtain ⟨⟨_, rfl⟩, rfl⟩ := e; revert o; decide +kernel
  | cons x a => cases a <;> simp at e
/-- Rights last as `Lasts` says. And a group gets only what somebody outside it gave it. -/
def RIGHTS_4 (x : Holding) : Prop := Lasts x ∧ ∀ f h (group : Nat → Prop) p, ¬ group 0 → ¬ group f →
  (∀ n v w, .letIn n v w p ∈ h ∨ .lend n v w p ∈ h → group w → group v) → ∀ w, group w → ¬ x f h w p
theorem not_had {f : Nat} {h : List Say} {group : Nat → Prop} {p : Nat} (nz : ¬ group 0) (nf : ¬ group f)
    (people : ∀ n v w, .letIn n v w p ∈ h → group w → group v) : ∀ w, group w → ¬ had f h w p := by
  intro w gw a
  induction a with
  | top w p is => rcases is with rfl | rfl <;> contradiction
  | letIn n v w p said _ _ ih => exact ih people (people n v w said gw)
theorem RIGHTS_4_met : RIGHTS_4 holds := by
  refine ⟨lasts, fun f h group p nz nf inside => ?_⟩
  have old := not_had nz nf fun n v w m => inside n v w (.inl m)
  intro w gw hw
  induction hw with
  | person w p a _ => exact old w gw a
  | helper n v w p said _ _ ih => exact ih inside old (inside n v w (.inr said) gw)
theorem RIGHTS_4_broken : ¬ RIGHTS_4 fun _ h w p => ∃ n v, .letIn n v w p ∈ h := fun all =>
  all.2 0 [.letIn 1 5 6 1] (· ≥ 5) 1 (by decide) (by decide) (by intro n v w m _; simp at m; simp [m]) 6 (by decide) ⟨1, 5, by simp⟩
/-- What a removal does not account for: whatever the removed person said that is here and not on its list. -/
def unaccounted (h : List Say) : Say → List Say | .remove _ _ w k => h.filter fun s => s.by_ = w ∧ s.name ∉ k | _ => []
/-- Rights last as `Lasts` says.
    A helper of somebody who holds a right holds it. And helpers, with people let in only by them, lose it together, however they lend it
    to each other, once nobody outside their group who lent it to one of them still holds it.
    And what somebody says who was removed, if it is not on the list, changes nothing about who holds what. So nobody gets anything by
    being let in by it, or lent something. Whoever made the removal is told of everything of that kind that turns up, the permissions given and
    the people removed, and of nothing that is on the list or that others said. That is the rest of RIGHTS-9, and of RIGHTS-19. -/
def RIGHTS_18 (x : Holding) (told : List Say → Say → List Say) : Prop := Lasts x ∧ ∀ f h,
  (∀ n v w p, x f h v p → .lend n v w p ∈ h → ¬ seniority f h w → x f h w p) ∧
  (∀ (group : Nat → Prop) p, ¬ group 0 → ¬ group f → (∀ n v w, .letIn n v w p ∈ h → group w → group v) →
    (∀ n v w, .lend n v w p ∈ h → group w → ¬ group v → ¬ x f h v p) → ∀ w, group w → ¬ x f h w p) ∧
  (∀ s, Unlisted seniority f h s → ∀ w p, x f (s :: h) w p ↔ x f h w p) ∧
  ∀ m v w k s, s ∈ told h (.remove m v w k) ↔ s ∈ h ∧ s.by_ = w ∧ s.name ∉ k
theorem RIGHTS_18_met : RIGHTS_18 holds unaccounted := by
  refine ⟨lasts, fun f h => ⟨fun n v w p a m here => .helper n v w p m a (by simpa [seniority] using here), fun group p nz nf people => ?_, fun s u w p => ?_,
    fun _ _ _ _ _ => by simp [unaccounted]⟩⟩
  · have old := not_had nz nf people
    intro left w gw a
    induction a with
    | person w p a _ => exact old w gw a
    | helper n v w p said giver _ ih =>
      by_cases gv : group v
      · exact ih people old left gv
      · exact left n v w said gw gv giver
  · have idles := unlisted_idle u
    obtain ⟨m, v, k, lt, i, stays, _⟩ := u
    have gone : out f h s.by_ = true := (out_iff f h s.by_).mpr ⟨m, v, k, lt, i, free stays m⟩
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
theorem RIGHTS_18_broken : ¬ RIGHTS_18 (fun f h w p => out f h w = false ∧ (w = 0 ∨ w = f ∨ ∃ n v, .letIn n v w p ∈ h ∨ .lend n v w p ∈ h)) unaccounted := fun all => by
  refine (all.2 0 [.remove 3 0 1 [1, 2], .letIn 1 0 1 5, .lend 2 1 9 5]).2.1 (· = 9) 5 (by decide) (by decide) (by intro n v w m; simp at m; simp [m]) ?_ 9 rfl
    ⟨by simp [out], .inr (.inr ⟨2, 1, by simp⟩)⟩
  intro n v w m _ _ a; simp at m; obtain ⟨_, rfl, _⟩ := m; exact absurd a.1 (by decide +kernel)
/-- Reads every removal as if it honoured all that was ever said. 0 removes 1, who lets 2 in afterwards. -/
theorem RIGHTS_18_needs_the_list : ¬ RIGHTS_18 (fun f h => holds f (relist (h.map (·.name)) h)) unaccounted := fun all => by
  have := ((all.2 0 [.remove 2 0 1 [1], .letIn 1 0 1 5]).2.2.1 (.letIn 3 1 2 5)
    ⟨2, 0, [1], by decide, by simp [Say.by_], by simp [seniority, out], by simp [Say.name]⟩ 2 5).mp
    (.person 2 5 (.letIn 3 1 2 5 (by simp [relist]) (by decide +kernel) (.letIn 1 0 1 5 (by simp [relist]) (by decide +kernel) (.top 0 5 (.inl rfl))))
      (by decide +kernel))
  exact RIGHTS_4_met.2 0 _ (· = 2) 5 (by decide) (by decide) (by intro n v w m g; subst g; simp [relist] at m) 2 rfl this
/-- Tells nobody. Bob, 1, let Carol, 2, in, and Alice, 0, has not heard of it when she removes Bob. Carol's week of work disappears, and Alice
    never learns why. -/
theorem RIGHTS_18_needs_telling : ¬ RIGHTS_18 holds fun _ _ => [] := fun all => by
  have := ((all.2 0 [.letIn 2 1 2 5]).2.2.2 3 0 1 [] (.letIn 2 1 2 5)).mpr (by simp [Say.by_]); cases this

/-! ## Exclusive things -/

/-- The signed word of `by_`, who decides, that a thing is somebody's. -/
structure Award where
  by_ : Nat
  thing : Nat
  who : Nat
  deriving DecidableEq, Repr
/-- `x needed h t w` tells `w` that `t` is finally theirs. `needed` are those whose word it takes: the decider and, if somebody was named to take over
    deciding, that one too. Once that one has taken over, it is that one alone. -/
abbrev Winner := (needed : List Nat) → List Award → Nat → Nat → Prop
/-- This one gave it to `w`, and never said anything else about it. -/
def OneWord (h : List Award) (t w d : Nat) : Prop := ⟨d, t, w⟩ ∈ h ∧ ∀ v, ⟨d, t, v⟩ ∈ h → v = w
/-- Counts only if everybody needed gave it, and none of them has said anything else about the thing. -/
def undisputed : Winner := fun needed h t w => needed ≠ [] ∧ ∀ d ∈ needed, OneWord h t w d
def claimed : Winner := fun needed h t w => ∃ d ∈ needed, ⟨d, t, w⟩ ∈ h
/-- Whoever was awarded a thing by everybody needed, with nothing else said about it by any of them, is told so, whatever else was awarded. -/
def Tells (x : Winner) : Prop := ∀ needed h t w, needed ≠ [] → (∀ d ∈ needed, OneWord h t w d) → x needed h t w
/-- On a device that knows of both words, one thing is never two people's. -/
def CLAIM_1 (x : Winner) : Prop := Tells x ∧ ∀ needed h t v w, x needed h t v → x needed h t w → v = w
theorem tells : Tells undisputed := fun _ _ _ _ some all => ⟨some, all⟩
theorem CLAIM_1_met : CLAIM_1 undisputed := ⟨tells, fun needed _ _ v _ a b => by
  obtain ⟨d, m⟩ := List.exists_mem_of_ne_nil needed a.1; exact (b.2 d m).2 v (a.2 d m).1⟩
theorem CLAIM_1_broken : ¬ CLAIM_1 claimed := fun all =>
  absurd (all.2 [0] [⟨0, 1, 1⟩, ⟨0, 1, 2⟩] 1 1 2 ⟨0, by simp, by simp⟩ ⟨0, by simp, by simp⟩) (by decide)
/-- Two people apart, each with part of the evidence, are never both told that they won, if one of those whose word both of them need keeps to
    one word. So it holds also if one knows that somebody has taken over deciding and the other does not. Also the rest of RIGHTS-15. -/
def CLAIM_2 (x : Winner) : Prop := Tells x ∧ ∀ here there h k t v w d, d ∈ here → d ∈ there →
  (∀ a b, ⟨d, t, a⟩ ∈ h ++ k → ⟨d, t, b⟩ ∈ h ++ k → a = b) → x here h t v → x there k t w → v = w
theorem CLAIM_2_met : CLAIM_2 undisputed := ⟨tells, fun _ _ _ _ _ v w d m m' one a b =>
  one v w (List.mem_append.mpr (.inl (a.2 d m).1)) (List.mem_append.mpr (.inr (b.2 d m').1))⟩
/-- And without that, no way of telling people keeps the promise, if it does tell somebody who asked alone.
    Here is the decider's restored copy. -/
theorem CLAIM_2_needs_one_word (x : Winner) (tells : Tells x) : ∃ h k v w, x [0] h 1 v ∧ x [0] k 1 w ∧ v ≠ w :=
  ⟨[⟨0, 1, 1⟩], [⟨0, 1, 2⟩], 1, 2, tells _ _ _ _ (by simp) (by simp [OneWord]), tells _ _ _ _ (by simp) (by simp [OneWord]), by decide⟩
/-- Tells people that they won as soon as they ask. -/
theorem CLAIM_2_broken : ¬ CLAIM_2 fun _ _ _ _ => True := fun all => absurd (all.2 [0] [0] [] [] 1 1 2 0 (by simp) (by simp) (by simp) trivial trivial) (by decide)
/-- Takes the word of either. Alice, 0, gives seat 12 to Dana, 5, on a boat, and Dana's phone says it is hers. After the wait Bob, 1, takes over and
    gives it to Eve, 6. -/
theorem CLAIM_2_needs_both : ¬ CLAIM_2 fun needed h t w => ∃ d ∈ needed, OneWord h t w d := fun all =>
  absurd (all.2 [0, 1] [1] [⟨0, 12, 5⟩] [⟨1, 12, 6⟩] 12 5 6 1 (by simp) (by simp) (by simp) ⟨0, by simp, by simp [OneWord]⟩ ⟨1, by simp, by simp [OneWord]⟩)
    (by decide)
/-- Shares handed out beforehand, and what each phone spent. A phone's spending counts up to its share. -/
def spent (count : Nat → Nat → Nat) (phones : List (Nat × Nat)) : Nat := (phones.map fun p => count p.1 p.2).sum
/-- What counts never goes past the limit, whatever each phone tries to spend. Spending within a phone's own share counts in full.
    Left out: two copies of one phone, which can spend one share twice, and limits that are only reported when broken, which are not strict. -/
def CLAIM_3 (count : Nat → Nat → Nat) : Prop :=
  (∀ phones limit, (phones.map (·.1)).sum ≤ limit → spent count phones ≤ limit) ∧ ∀ share want, want ≤ share → count share want = want
theorem CLAIM_3_met : CLAIM_3 min := by
  refine ⟨fun phones limit le => Nat.le_trans ?_ le, fun _ _ => Nat.min_eq_right⟩
  clear le
  induction phones with
  | nil => exact Nat.le_refl _
  | cons p rest ih => exact Nat.add_le_add (Nat.min_le_left _ _) ih
theorem CLAIM_3_broken : ¬ CLAIM_3 fun _ want => want := fun all => absurd (all.1 [(5, 8), (5, 8)] 10 (by decide)) (by decide)
/-- As many approvals as there are different people whose word counts, neither more nor fewer, however often and on however many devices each of them
    approves. `devices` is anything that approved, `owner` says whose each one is, and `agent` which of them are agents. An agent's word counts as its
    owner's only if the rule says that agents' words count. How anyone knows whose an agent is, is left out. -/
def CLAIM_8 (count : (agentsCount : Bool) → (agent : Nat → Bool) → (owner : Nat → Nat) → List Nat → Nat) : Prop := ∀ rule agent owner devices (people : List Nat),
  people.Nodup → (∀ p, p ∈ people ↔ ∃ d ∈ devices, owner d = p ∧ (agent d = true → rule = true)) → count rule agent owner devices = people.length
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
def approvals (rule : Bool) (agent : Nat → Bool) (owner : Nat → Nat) (devices : List Nat) : Nat :=
  ((devices.filter fun d => rule || !agent d).map owner).eraseDups.length
theorem CLAIM_8_met : CLAIM_8 approvals := fun rule agent owner devices people nd is => by
  have same : ∀ p, p ∈ (devices.filter fun d => rule || !agent d).map owner ↔ p ∈ people := fun p => by rw [is]; simp; grind
  refine Nat.le_antisymm (people_length _ people fun p m => (same p).mp m) ?_
  have := people_length people ((devices.filter fun d => rule || !agent d).map owner).eraseDups fun p m => List.mem_eraseDups.mpr ((same p).mpr m)
  rwa [nodup_same _ nd] at this
/-- Counts whatever approves. Mallory, 7, approves on her phone, 1. Then her bot, 2, approves for her, and that makes two. -/
theorem CLAIM_8_broken : ¬ CLAIM_8 fun _ _ _ devices => devices.length := fun all =>
  absurd (all true (· == 2) (fun _ => 7) [1, 2] [7] (by decide) (by intro p; simp; grind)) (by decide)
/-- Counts a bot although the rule does not. Alice's bot, 2, approves and she never sees it. Then Bob, 8, approves on 3, and the expense is paid. -/
theorem CLAIM_8_needs_the_rule : ¬ CLAIM_8 fun _ => approvals true := fun all =>
  absurd (all false (· == 2) (fun d => if d = 3 then 8 else 7) [2, 3] [8] (by decide) (by intro p; simp; grind)) (by decide)
/-- Counts nothing as soon as anybody approved twice. Mallory approves on two devices, and no payment ever goes through. -/
theorem CLAIM_8_needs_everybody : ¬ CLAIM_8 fun rule agent owner devices => if (devices.map owner).Nodup then approvals rule agent owner devices else 0 := fun all =>
  absurd (all true (fun _ => false) (fun d => if d = 3 then 8 else 7) [1, 2, 3] [7, 8] (by decide) (by intro p; simp; grind)) (by decide)
end Ecrdt.Roles
