import Cut
/- Which streams have to be read to their end before a page may be shown (phase 886).
   `read s` is how much of the ledger the service had accepted when stream s was last asked, so
   reading a stream only through one page is the same as having asked right after that page. -/
namespace Cut

variable {Slot Creation : Type}
variable {base : List (Slot × Creation)} {ledger : List (Upload Slot Creation)}

-- One signed reply fixes the ceiling n. Every OTHER stream is read up to it. The page's own
-- stream is read only as far as the page, however much follows.
theorem ownStreamThroughPage {n i : Nat} {u : Upload Slot Creation}
    (honest : Honest base ledger) (page : ledger[i]? = some u) (inside : i < n) :
    ∀ p ∈ u.names, Seen base ledger (fun s => if s = u.stream then i + 1 else n) p := by
  refine closed honest page fun s => ?_
  by_cases h : s = u.stream
  · simp [h]
  · simpa [h] using inside

-- A batch asks for stream 0 and then stream 1. Between the two answers the service accepts a
-- creation in stream 0 and an upload in stream 1 that deletes it.
def quiet : Upload Nat Bool := ⟨0, [], []⟩
def batch : Nat → Nat := fun s => if s = 0 then 1 else 3

theorem batchHonest : Honest [] [quiet, create, delete] := by
  intro i u page p hp
  match i with
  | 0 => simp at page; subst page; simp [quiet] at hp
  | 1 => simp at page; subst page; simp [create] at hp
  | 2 =>
    simp at page; subst page
    exact Or.inr (Or.inr ⟨1, create, by decide, rfl, by simpa [create, delete] using hp⟩)
  | n + 3 => simp at page

-- The first page is covered. The second is not, so it is evidence and may not be shown yet.
theorem batchFirst : ∀ s, 0 < batch s := by
  intro s; unfold batch; split <;> decide

theorem batchSecond : 2 < batch delete.stream ∧ ¬ Seen [] [quiet, create, delete] batch (73, true) := by
  refine ⟨by decide, ?_⟩
  rintro (h | ⟨j, v, lt, at_, h⟩)
  · simp at h
  · match j with
    | 0 => simp at at_; subst at_; simp [quiet] at h
    | 1 => simp at at_; subst at_; simp [create, batch] at lt
    | 2 => simp at at_; subst at_; simp [delete] at h
    | n + 3 => simp at at_

end Cut
#print axioms Cut.ownStreamThroughPage
#print axioms Cut.batchHonest
#print axioms Cut.batchFirst
#print axioms Cut.batchSecond
