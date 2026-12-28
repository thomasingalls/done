/-! Who may do what when permissions change apart from each other, and who holds an exclusive thing.
    People are numbered from the most senior, the founder being 0. The numbering is fixed when the document starts. -/
namespace Ecrdt.Roles

/-- `by_` removes `who`, admits a person to a part, or lends the right to a part to a helper such as a bot. -/
inductive Say where
  | remove (by_ who : Nat)
  | letIn (by_ who part : Nat)
  | lend (by_ who part : Nat)
  deriving DecidableEq, Repr
def Say.by_ : Say → Nat | .remove v _ | .letIn v _ _ | .lend v _ _ => v
abbrev Removing := List Say → Nat → Prop

/-- Removed by somebody more senior who is not removed themselves. -/
def out (h : List Say) (w : Nat) : Bool :=
  (List.range w).attach.any fun ⟨v, _⟩ => h.contains (.remove v w) && !out h v
termination_by w
decreasing_by exact List.mem_range.mp ‹_›
theorem out_iff (h : List Say) (w : Nat) : out h w = true ↔ ∃ v, v < w ∧ .remove v w ∈ h ∧ out h v = false := by
  rw [out]; simp only [List.any_eq_true, List.mem_attach, true_and, Subtype.exists, List.mem_range, Bool.and_eq_true,
    List.contains_iff_mem, Bool.not_eq_true']
  exact ⟨fun ⟨v, a, b, c⟩ => ⟨v, a, b, c⟩, fun ⟨v, a, b, c⟩ => ⟨v, a, b, c⟩⟩
def seniority : Removing := fun h w => out h w = true
/-- Everybody named in any removal is out. -/
def anyWord : Removing := fun h w => ∃ v, .remove v w ∈ h
/-- Seniority only settles ties: a removal counts unless the removed one is senior and removed the remover too. -/
def tieBreak : Removing := fun h w => ∃ v, .remove v w ∈ h ∧ ¬ (w < v ∧ .remove w v ∈ h)

theorem out_same {h k : List Say} (s : ∀ x, x ∈ h ↔ x ∈ k) : ∀ w, out h w = out k w := by
  intro w
  induction w using Nat.strongRecOn with
  | ind w ih =>
    rw [Bool.eq_iff_iff, out_iff, out_iff]
    exact exists_congr fun v => ⟨fun ⟨a, b, c⟩ => ⟨a, (s _).mp b, ih v a ▸ c⟩, fun ⟨a, b, c⟩ => ⟨a, (s _).mpr b, ih v a ▸ c⟩⟩
/-- Same statements, same members. -/
def RIGHTS_5 (r : Removing) : Prop := ∀ h k, (∀ x, x ∈ h ↔ x ∈ k) → ∀ w, r h w ↔ r k w
theorem RIGHTS_5_met : RIGHTS_5 seniority := fun h k s w => by unfold seniority; rw [out_same s]
theorem RIGHTS_5_broken : ¬ RIGHTS_5 fun h w => ∃ v, h.head? = some (.remove v w) := fun all => by
  obtain ⟨v, e⟩ := (all [.remove 1 2, .remove 2 1] [.remove 2 1, .remove 1 2] (by intro x; simp [or_comm]) 2).mp ⟨1, rfl⟩
  simp at e
/-- Nothing at all that a person says changes whether they are out. Nobody is out on the word of someone below them alone.
    And a removal by somebody senior who is not out themselves takes effect. -/
def RIGHTS_13 (r : Removing) : Prop := (∀ h s, r (s :: h) s.by_ ↔ r h s.by_) ∧ (∀ h w, r h w → ∃ v, v < w ∧ .remove v w ∈ h) ∧
  ∀ h v w, v < w → .remove v w ∈ h → ¬ r h v → r h w
theorem out_own_word (h : List Say) (s : Say) : ∀ x ≤ s.by_, out (s :: h) x = out h x := by
  intro x
  induction x using Nat.strongRecOn with
  | ind x ih =>
    intro le
    rw [Bool.eq_iff_iff, out_iff, out_iff]
    refine exists_congr fun u => ⟨fun ⟨a, b, c⟩ => ?_, fun ⟨a, b, c⟩ => ?_⟩
    · have ne : u ≠ s.by_ := Nat.ne_of_lt (Nat.lt_of_lt_of_le a le)
      exact ⟨a, (List.mem_cons.mp b).resolve_left fun e => ne (by rw [← e]; rfl), ih u a (Nat.le_of_lt (Nat.lt_of_lt_of_le a le)) ▸ c⟩
    · exact ⟨a, List.mem_cons_of_mem _ b, (ih u a (Nat.le_of_lt (Nat.lt_of_lt_of_le a le))).symm ▸ c⟩
theorem RIGHTS_13_met : RIGHTS_13 seniority := by
  refine ⟨fun h s => ?_, fun h w o => ?_, fun h v w lt m stays => ?_⟩
  · unfold seniority; rw [out_own_word h s _ (Nat.le_refl _)]
  · obtain ⟨v, a, b, _⟩ := (out_iff h w).mp o; exact ⟨v, a, b⟩
  · exact (out_iff h w).mpr ⟨v, lt, m, by simpa [seniority] using stays⟩
/-- The removed senior signs a removal of whoever removed them, says it was earlier, and is back. -/
theorem RIGHTS_13_broken : ¬ RIGHTS_13 tieBreak := fun all => by
  obtain ⟨v, m, no⟩ := (all.1 [.remove 2 1] (.remove 1 2)).mpr ⟨2, by simp [Say.by_], by simp [Say.by_]⟩
  simp [Say.by_] at m; subst m; exact no ⟨by decide, by simp [Say.by_]⟩
/-- However many removals cross, one of the managers a document started with can still manage it. -/
def RIGHTS_14 (r : Removing) : Prop := ∀ h (managers : List Nat), 0 ∈ managers → ∃ w ∈ managers, ¬ r h w
theorem RIGHTS_14_met : RIGHTS_14 seniority := fun h _ m => ⟨0, m, fun o => by
  obtain ⟨v, a, _⟩ := (out_iff h 0).mp o; exact absurd a (Nat.not_lt_zero _)⟩
theorem RIGHTS_14_broken : ¬ RIGHTS_14 anyWord := fun all => by
  obtain ⟨w, m, still⟩ := all [.remove 0 1, .remove 1 0] [0, 1] (by simp)
  simp at m; rcases m with rfl | rfl
  · exact still ⟨1, by simp⟩
  · exact still ⟨0, by simp⟩

/-! ## Rights that are passed on -/

abbrev Holding := List Say → Nat → Nat → Prop
/-- Somebody who had it let them in, or they are the founder. Whether anyone was removed since makes no difference. -/
inductive had (h : List Say) : Nat → Nat → Prop where
  | founder (p : Nat) : had h 0 p
  | letIn (v w p : Nat) (said : .letIn v w p ∈ h) (giver : had h v p) : had h w p
/-- A person who was let in stays until they are out themselves, whatever becomes of whoever let them in.
    A helper has what somebody who holds it now lends them. -/
inductive holds (h : List Say) : Nat → Nat → Prop where
  | person (w p : Nat) (let_in : had h w p) (here : out h w = false) : holds h w p
  | helper (v w p : Nat) (said : .lend v w p ∈ h) (giver : holds h v p) (here : out h w = false) : holds h w p
/-- A group gets only what somebody outside it gave it. -/
def RIGHTS_4 (x : Holding) : Prop := ∀ h (group : Nat → Prop) p, ¬ group 0 → (∀ v w, .letIn v w p ∈ h ∨ .lend v w p ∈ h → group w → group v) →
  ∀ w, group w → ¬ x h w p
theorem RIGHTS_4_met : RIGHTS_4 holds := by
  intro h group p nf inside
  have old : ∀ w, group w → ¬ had h w p := by
    intro w gw hw
    induction hw with
    | founder => exact nf gw
    | letIn v w p said _ ih => exact ih inside (inside v w (.inl said) gw)
  intro w gw hw
  induction hw with
  | person w p a _ => exact old w gw a
  | helper v w p said _ _ ih => exact ih inside old (inside v w (.inr said) gw)
theorem RIGHTS_4_broken : ¬ RIGHTS_4 fun h w p => ∃ v, .letIn v w p ∈ h := fun all =>
  all [.letIn 5 6 1] (· ≥ 5) 1 (by decide) (by intro v w m _; simp at m; simp [m]) 6 (by decide) ⟨5, by simp⟩
/-- Whoever is out holds nothing. A person who was let in, and the founder, hold what they were given until they are out themselves.
    A helper of somebody who holds a right holds it. And helpers, with people let in only by them, lose it together, however they lend it
    to each other, once nobody outside their group who lent it to one of them still holds it. -/
def RIGHTS_18 (x : Holding) : Prop := (∀ h w p, seniority h w → ¬ x h w p) ∧ (∀ h w p, had h w p → ¬ seniority h w → x h w p) ∧
  (∀ h v w p, x h v p → .lend v w p ∈ h → ¬ seniority h w → x h w p) ∧
  ∀ h (group : Nat → Prop) p, ¬ group 0 → (∀ v w, .letIn v w p ∈ h → group w → group v) → (∀ v w, .lend v w p ∈ h → group w → ¬ group v → ¬ x h v p) →
    ∀ w, group w → ¬ x h w p
theorem RIGHTS_18_met : RIGHTS_18 holds := by
  refine ⟨fun h w p o a => ?_, fun h w p a here => .person w p a (by simpa [seniority] using here),
    fun h v w p a m here => .helper v w p m a (by simpa [seniority] using here), fun h group p nf people => ?_⟩
  · unfold seniority at o
    cases a with
    | person _ _ _ here | helper _ _ _ _ _ here => rw [here] at o; cases o
  · have old : ∀ w, group w → ¬ had h w p := by
      intro w gw a
      induction a with
      | founder => exact nf gw
      | letIn v w p said _ ih => exact ih people (people v w said gw)
    intro left w gw a
    induction a with
    | person w p a _ => exact old w gw a
    | helper v w p said giver _ ih =>
      by_cases gv : group v
      · exact ih people old left gv
      · exact left v w said gw gv giver
/-- Asks only whether the bot itself was removed. 0 lets 1 in, 1 lends to a bot, 9, and 0 removes 1. -/
theorem RIGHTS_18_broken : ¬ RIGHTS_18 fun h w p => out h w = false ∧ (w = 0 ∨ ∃ v, .letIn v w p ∈ h ∨ .lend v w p ∈ h) := fun all => by
  have gone : out [.remove 0 1, .letIn 0 1 5, .lend 1 9 5] 1 = true := by
    rw [out_iff]; refine ⟨0, by decide, by simp, ?_⟩
    rw [← Bool.not_eq_true, out_iff]; rintro ⟨v, a, _⟩; exact absurd a (Nat.not_lt_zero _)
  have bot : out [.remove 0 1, .letIn 0 1 5, .lend 1 9 5] 9 = false := by
    rw [← Bool.not_eq_true, out_iff]; rintro ⟨v, _, m, _⟩; simp at m
  refine all.2.2.2 _ (· = 9) 5 (by decide) (by intro v w m; simp at m; simp [m]) ?_ 9 rfl ⟨bot, .inr ⟨1, by simp⟩⟩
  intro v w m _ _ a; simp at m; obtain ⟨rfl, _⟩ := m; rw [gone] at a; cases a.1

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
/-- Never more approvals than people who approved, whatever the number of devices, and one for each if each used one device. -/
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
/-- Counts devices. Mallory approves twice and Bob once, and that makes three. -/
theorem CLAIM_8_broken : ¬ CLAIM_8 fun _ devices => devices.length := fun all => absurd ((all (fun d => if d < 3 then 7 else 8) [1, 2, 3]).1 [7, 8] (by decide)) (by decide)
end Ecrdt.Roles
