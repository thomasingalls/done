import Retained

namespace Bridge
open Closure Reader Retained

-- A 'name' here includes the creation identity AND its offset.
-- The old and current slots can have entirely different meanings.
variable {Name : Type} [DecidableEq Name]

def route (lookup : Name → Option Slot) (xs : List (Slot × Name)) :
    Option (List Slot) :=
  xs.mapM fun e => lookup e.2

def issue (old : Cut Name) (lookup : Name → Option Slot)
    (xs : List (Slot × Name)) : Option (List Slot) :=
  if ask old xs = some .apply then route lookup xs else none

def reads (table : Slot → Option Name) (slots : List Slot) := slots.map table

-- The destination resolver may lack names. When it returns a slot, its
-- address table must still be the one used to apply this operation.
omit [DecidableEq Name] in
theorem projected {lookup : Name → Option Slot} {current : Slot → Option Name}
    (inv : ∀ n k, lookup n = some k → current k = some n)
    (xs : List (Slot × Name)) (ys : List Slot)
    (ok : route lookup xs = some ys) :
    reads current ys = xs.map (fun x => some x.2) := by
  induction xs generalizing ys with
  | nil =>
    simp [route] at ok
    simp [reads, ← ok]
  | cons x xs ih =>
    cases h : lookup x.2 with
    | none => simp [route, h] at ok
    | some k =>
      cases t : route lookup xs with
      | none =>
        unfold route at t
        simp [route, h, t] at ok
      | some ks =>
        have tail := ih ks t
        unfold reads at tail
        unfold route at t
        simp [route, h, t] at ok
        subst ys
        simp [reads, tail, inv _ _ h]

-- Exact effects include order and multiplicity. Two successful transports
-- into different current views consequently agree on creation names.
theorem exactTargets {old : Cut Name} {source current : Slot → Option Name}
    {lookup : Name → Option Slot} (authenticated : supported old source)
    (inv : ∀ n k, lookup n = some k → current k = some n)
    (xs : List (Slot × Name)) (ys : List Slot)
    (ok : issue old lookup xs = some ys) :
    reads current ys = reads source (xs.map Prod.fst) ∧
    reads current ys = xs.map (fun x => some x.2) := by
  unfold issue at ok
  split at ok
  · rename_i h
    have correct := (apply_iff source xs).mp (sound authenticated xs .apply h)
    have dest := projected inv xs ys ok
    refine ⟨?_, dest⟩
    rw [dest]
    simp only [reads, List.map_map]
    exact List.map_congr_left (fun e he => (correct e he).symm)
  · contradiction

theorem sufficientEvidence {old : Cut Name} {source : Slot → Option Name}
    {lookup : Name → Option Slot} (authenticated : supported old source)
    (xs : List (Slot × Name)) (ys : List Slot)
    (complete : ∀ x ∈ xs, (old x.1).isSome = true)
    (valid : judge source xs = .apply)
    (mapped : route lookup xs = some ys) : issue old lookup xs = some ys := by
  simp [issue, sufficient authenticated xs complete, valid, mapped]

-- A real rebind is possible and a stale address corrupts its effect.
theorem stale :
    let source : Slot → Option Bool := fun k => some (k.2 == 0)
    let now : Slot → Option Bool := fun k => some (k.2 != 0)
    let old := fun k => some (source k)
    issue old (fun _ => some (1,1)) [((1,0),true)] = some [(1,1)] ∧
    issue old (fun _ => some (1,0)) [((1,0),true)] = some [(1,0)] ∧
    reads now [(1,1)] = reads source [(1,0)] ∧
    reads now [(1,0)] ≠ reads source [(1,0)] := by decide

#print axioms Bridge.exactTargets
#print axioms Bridge.sufficientEvidence
#print axioms Bridge.stale
end Bridge
