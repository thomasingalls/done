-- One logical signing lifetime, multiple native allocation domains.
-- No theorem about cryptography, arbitrary Yjs documents or deleted clocks.
namespace Gap
variable {Client : Type}

-- Fresh occurrences may not reuse retained addresses. A native creation
-- above zero requires every earlier clock to be present in the replay
-- (including any actual tombstones). An omitted insertion is not present.
def canCreate (used present : Client → Nat → Prop) (c : Client) (k : Nat) :=
  ¬used c k ∧ ∀ j, j < k → present c j

theorem exhausted {used present : Client → Nat → Prop} {c : Client} {i : Nat}
    (allocated : ∀ j, j ≤ i → used c j) (lost : ¬present c i) :
    ¬ ∃ k, canCreate used present c k := by
  rintro ⟨k, fresh, contiguous⟩
  by_cases h : k ≤ i
  · exact fresh (allocated k h)
  · exact lost (contiguous i (by omega))

theorem freshZero {used present : Client → Nat → Prop} {c : Client}
    (fresh : ¬used c 0) : canCreate used present c 0 := by
  exact ⟨fresh, by intro j h; omega⟩

-- Removal controls on one occupied but excluded address. Skipping and
-- recycling each satisfy only one of the two obligations.
def allocatedZero (_ : Unit) (k : Nat) := k = 0
def absent (_ : Unit) (_ : Nat) := False
example : (∀ j, j < 0 → absent () j) ∧ allocatedZero () 0 := by
  exact ⟨by intro j h; omega, rfl⟩
example : ¬allocatedZero () 1 ∧ ¬(∀ j, j < 1 → absent () j) := by
  exact ⟨by unfold allocatedZero; decide, fun h => h 0 (by decide)⟩

-- Distinct loss episodes require distinct addresses for the first
-- new allocation if all earlier gaps persist. Each episode has its
-- own state. The proof does not assume a choice of allocation strategy.
theorem distinctEpochs
    (used present : Nat → Client → Nat → Prop)
    (chosen : Nat → Client) (clock : Nat → Nat)
    (can : ∀ i, canCreate (used i) (present i) (chosen i) (clock i))
    (persists : ∀ i j, i < j → ∃ k, (∀ a, a ≤ k → used j (chosen i) a) ∧
                    ¬present j (chosen i) k)
    (i j : Nat) (lt : i < j) : chosen i ≠ chosen j := by
  intro eq
  obtain ⟨k, past, gap⟩ := persists i j lt
  exact exhausted past gap ⟨clock j, eq.symm ▸ can j⟩

-- A separate bounded prediction for the generated trace. Bits represent
-- request, approval, x, y, z, r, !, and a rival third position on xz.
-- The rival and r at the same publisher position exclude one another
-- even when only one of them has a complete native basis.
def observed (mask : Nat) : String :=
  let has := mask.testBit
  let authority := has 0 && has 1
  let prior := authority && has 2 && has 4
  let dispute := has 2 && has 3
  if dispute then
    if prior && has 5 && !(has 7) then (if has 6 then "r!" else "r") else ""
  else if has 2 then
    if prior then (if has 7 && !(has 5) then "xzu" else "xz") else "x"
  else if has 3 then "y" else ""

#eval (List.range 256).map observed
end Gap