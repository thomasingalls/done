import Std
namespace Intent
structure Row (α : Type) where
  deps : List α
  permit : Bool
  compatible : Bool
inductive Answer where
  | denied | pending | accepted
  deriving BEq, DecidableEq, Repr
open Answer
abbrev Store (α : Type) := α → Option (Row α)

def step {α : Type} (r : Row α) (ps : List Answer) : Answer :=
  if !r.permit || ps.contains denied then denied
  else if ps.contains pending then pending
  else if r.compatible then accepted else denied

-- Finite rounds. Missing parents and cycles remain pending unless denied.
def judge {α : Type} (s : Store α) : Nat → α → Answer
  | 0, _ => pending
  | n+1, x =>
    match s x with
    | none => pending
    | some r => step r (r.deps.map (judge s n))

-- Clean names have identical local inputs and no edge to a dirty name.
-- No requirement that the parents exist or have settled yet.
theorem unchanged {α : Type} (a b : Store α) (clean : α → Prop)
    (fixed : ∀ i, clean i → a i = b i)
    (closed : ∀ i r, clean i → a i = some r → ∀ j ∈ r.deps, clean j)
    (n : Nat) (i : α) (h : clean i) : judge a n i = judge b n i := by
  induction n generalizing i with
  | zero => rfl
  | succ n ih =>
    simp only [judge, ← fixed i h]
    cases e : a i with
    | none => rfl
    | some r =>
      have same : r.deps.map (judge a n) = r.deps.map (judge b n) :=
        List.map_congr_left (fun j hj => ih j (closed i r h e j hj))
      simp only [same]

theorem replaceDirty {α : Type} (a b : Store α) (clean : α → Prop) [DecidablePred clean]
    (fixed : ∀ i, clean i → a i = b i)
    (closed : ∀ i r, clean i → a i = some r → ∀ j ∈ r.deps, clean j)
    (n : Nat) (prior : α → Answer) (verified : prior = judge a n) :
    (fun i => if clean i then prior i else judge b n i) = judge b n := by
  funext i
  split
  · rw [verified]
    exact unchanged a b clean fixed closed n i (by assumption)
  · rfl
#print axioms unchanged
#print axioms replaceDirty
end Intent
