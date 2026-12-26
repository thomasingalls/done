/- Why reading order can replace an explicit reference, and on which premise.
   A ledger lists accepted uploads in the service's order. An author can only
   have observed a creation from the common base, an earlier accepted upload or
   its own upload. `names` records the creation the author meant by each slot.
   The receiver never sees that second component. Only this specification does. -/
namespace Cut

variable {Slot Creation : Type}

structure Upload (Slot Creation : Type) where
  stream : Nat
  makes : List (Slot × Creation)
  names : List (Slot × Creation)

def Honest (base : List (Slot × Creation)) (ledger : List (Upload Slot Creation)) : Prop :=
  ∀ (i : Nat) (u : Upload Slot Creation), ledger[i]? = some u → ∀ p ∈ u.names,
    p ∈ base ∨ p ∈ u.makes ∨
      ∃ (j : Nat) (v : Upload Slot Creation), j < i ∧ ledger[j]? = some v ∧ p ∈ v.makes

-- `read s` is how much of the ledger the service had accepted when the receiver
-- last asked for stream s. One signed cut is the special case of a constant.
def Seen (base : List (Slot × Creation)) (ledger : List (Upload Slot Creation))
    (read : Nat → Nat) (p : Slot × Creation) : Prop :=
  p ∈ base ∨ ∃ (j : Nat) (v : Upload Slot Creation),
    j < read v.stream ∧ ledger[j]? = some v ∧ p ∈ v.makes

variable {base : List (Slot × Creation)} {ledger : List (Upload Slot Creation)}

-- Every stream was asked again no earlier than the page being considered was accepted.
theorem closed {read : Nat → Nat} {i : Nat} {u : Upload Slot Creation}
    (honest : Honest base ledger) (page : ledger[i]? = some u)
    (after : ∀ s, i < read s) : ∀ p ∈ u.names, Seen base ledger read p := by
  intro p hp
  rcases honest i u page p hp with h | h | ⟨j, v, lt, at_, h⟩
  · exact Or.inl h
  · exact Or.inr ⟨i, u, after _, page, h⟩
  · exact Or.inr ⟨j, v, Nat.lt_trans lt (after _), at_, h⟩

theorem oneCut {n i : Nat} {u : Upload Slot Creation}
    (honest : Honest base ledger) (page : ledger[i]? = some u) (inside : i < n) :
    ∀ p ∈ u.names, Seen base ledger (fun _ => n) p :=
  closed honest page fun _ => inside

-- The receiver holds d at slot s. If nothing it holds or has seen disagrees at
-- THAT slot, the author meant d. Disputes at other slots are irrelevant, which
-- is what permits a hold narrower than the whole account.
theorem sameCreation {read : Nat → Nat} {i : Nat} {u : Upload Slot Creation}
    {kept : Slot → Creation → Prop} {s : Slot} {c d : Creation}
    (honest : Honest base ledger) (page : ledger[i]? = some u) (after : ∀ s, i < read s)
    (undisputed : ∀ x y, (kept s x ∨ Seen base ledger read (s, x)) →
      (kept s y ∨ Seen base ledger read (s, y)) → x = y)
    (named : (s, c) ∈ u.names) (here : kept s d) : c = d :=
  undisputed c d (Or.inr (closed honest page after _ named)) (Or.inl here)

-- The two failures reproduced in the application.
def create : Upload Nat Bool := ⟨0, [(73, true)], []⟩
def delete : Upload Nat Bool := ⟨1, [], [(73, true)]⟩

theorem honestPair : Honest [] [create, delete] := by
  intro i u page p hp
  match i with
  | 0 => simp at page; subst page; simp [create] at hp
  | 1 =>
    simp at page; subst page
    exact Or.inr (Or.inr ⟨0, create, by decide, rfl, by simpa [create, delete] using hp⟩)
  | n + 2 => simp at page

-- Stream 0 was asked before A was accepted and stream 1 after the deletion.
theorem piecemeal : ∃ read : Nat → Nat, 1 < read delete.stream ∧
    ¬ Seen [] [create, delete] read (73, true) := by
  refine ⟨fun s => if s = 0 then 0 else 2, by decide, ?_⟩
  rintro (h | ⟨j, v, lt, at_, h⟩)
  · simp at h
  · match j with
    | 0 => simp at at_; subst at_; simp [create] at lt
    | 1 => simp at at_; subst at_; simp [delete] at h
    | n + 2 => simp at at_

-- An author that saw A outside the ledger breaks the premise, whatever the reading order.
theorem outside : ¬ Honest [] [delete] ∧
    ∀ read, ¬ Seen [] [delete] read (73, true) := by
  constructor
  · intro h
    rcases h 0 delete rfl (73, true) (by simp [delete]) with h | h | ⟨_, _, lt, _⟩
    · simp at h
    · simp [delete] at h
    · exact absurd lt (Nat.not_lt_zero _)
  · rintro read (h | ⟨j, v, _, at_, h⟩)
    · simp at h
    · match j with
      | 0 => simp at at_; subst at_; simp [delete] at h
      | n + 1 => simp at at_

end Cut
#print axioms Cut.closed
#print axioms Cut.oneCut
#print axioms Cut.sameCreation
#print axioms Cut.honestPair
#print axioms Cut.piecemeal
#print axioms Cut.outside
