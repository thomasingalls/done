-- Candidate 1. Restrict a full projection to one closed observation history.
-- A is a checked occurrence with immutable metadata, not a mutable address.
namespace Isolation
variable {A : Type}

def step (observed : A → A → Bool) (eligible : A → List A → Bool)
    (claimed : A → Bool) (active : List A) (next : A) : List A :=
  if claimed next || !(eligible next (active.filter (observed next))) then active
  else active ++ [next]

def project (observed : A → A → Bool) (eligible : A → List A → Bool)
    (claimed : A → Bool) (archive : List A) : List A :=
  archive.foldl (step observed eligible claimed) []

-- No selected row sees a row outside the retained set. Its position has
-- the same conflict verdict on either side, even if a proof packet is
-- outside that set. There are no assumptions about unrelated positions.
theorem restrictFold
    (observed : A → A → Bool) (eligible : A → List A → Bool)
    (known localCut selected : A → Bool)
    (closed : ∀ a, selected a = true → ∀ b, observed a b = true → selected b = true)
    (agree : ∀ a, selected a = true → known a = localCut a)
    (archive active : List A) :
    (archive.foldl (step observed eligible known) active).filter selected =
      (archive.filter selected).foldl (step observed eligible localCut)
        (active.filter selected) := by
  induction archive generalizing active with
  | nil => simp
  | cons x rest ih =>
    rw [List.foldl_cons, ih, List.filter_cons]
    cases keep : selected x with
    | false =>
      simp only [Bool.false_eq_true, ite_false]
      unfold step
      split <;> simp [keep]
    | true =>
      have sameInput : (active.filter selected).filter (observed x) =
          active.filter (observed x) := by
        rw [List.filter_filter]
        congr 1
        funext b
        cases h : observed x b with
        | false => simp
        | true => simp [closed x keep b h]
      simp only [ite_true, List.foldl_cons]
      unfold step
      rw [sameInput, agree x keep]
      split <;> simp [keep]

theorem restrictProjection
    (observed : A → A → Bool) (eligible : A → List A → Bool)
    (known localCut selected : A → Bool)
    (closed : ∀ a, selected a = true → ∀ b, observed a b = true → selected b = true)
    (agree : ∀ a, selected a = true → known a = localCut a)
    (archive : List A) :
    (project observed eligible known archive).filter selected =
      project observed eligible localCut (archive.filter selected) :=
  restrictFold observed eligible known localCut selected closed agree archive []

-- Drop closure. The later edit needs the other selected-out observation.
example :
    let sees := fun x y : Bool => x && !y
    let needs := fun (x : Bool) (ys : List Bool) => !x || !ys.isEmpty
    let none := fun _ : Bool => false
    (project sees needs none [false,true]).filter id ≠ project sees needs none [true] := by
  decide

-- Drop cut agreement. A packet outside the selected history proves a
-- conflict at a retained position. A closure check by itself cannot help.
example :
    let sees := fun _ _ : Bool => false
    let all := fun (_ : Bool) (_ : List Bool) => true
    (project sees all id [true]).filter id ≠ project sees all (fun _ => false) [true] := by
  decide

#print axioms Isolation.restrictProjection
end Isolation
