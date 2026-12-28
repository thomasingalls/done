import Reader
namespace Retained
open Closure Reader

-- A cut can withhold an answer (none) or know a slot is unoccupied
-- (some none). Only the latter is evidence that the dependency is missing.
variable {O : Type} [DecidableEq O]
abbrev Cut (O : Type) := Slot → Option (Option O)
def supported (small : Cut O) (full : Slot → Option O) :=
  ∀ k v, small k = some v → full k = v

def ask (small : Cut O) (edges : List (Slot × O)) : Option Verdict :=
  let v := judge (fun k => (small k).join) edges
  if v = .dispute then some .dispute
  else if edges.all (fun e => (small e.1).isSome) then some v
  else none

theorem sameEdges (x y : Slot → Option O) (es : List (Slot × O))
    (ok : ∀ e ∈ es, x e.1 = y e.1) : judge x es = judge y es := by
  have a : judge x es = .apply ↔ judge y es = .apply := by
    rw [apply_iff, apply_iff]
    exact ⟨fun h e he => (ok e he).symm.trans (h e he),
           fun h e he => (ok e he).trans (h e he)⟩
  have d : judge x es = .dispute ↔ judge y es = .dispute := by
    rw [dispute_iff, dispute_iff]
    constructor
    · rintro ⟨e,he,v,found,neq⟩
      exact ⟨e,he,v,(ok e he).symm.trans found,neq⟩
    · rintro ⟨e,he,v,found,neq⟩
      exact ⟨e,he,v,(ok e he).trans found,neq⟩
  cases hx : judge x es <;> cases hy : judge y es <;> simp_all

theorem sound {small : Cut O} {full : Slot → Option O}
    (ok : supported small full) (es : List (Slot × O)) (v : Verdict)
    (yes : ask small es = some v) : judge full es = v := by
  unfold ask at yes
  dsimp only at yes
  split at yes
  · rename_i h
    obtain ⟨e,he,x,found,neq⟩ := (dispute_iff _ _).mp h
    have old : small e.1 = some (some x) := by
      cases z : small e.1 <;> simp_all
    cases yes
    exact (dispute_iff _ _).mpr ⟨e,he,x,ok _ _ old,neq⟩
  · split at yes
    · rename_i all
      cases yes
      apply sameEdges
      intro e he
      have present := List.all_eq_true.mp all e he
      cases z : small e.1 with
      | none => simp [z] at present
      | some x => exact ok _ _ z
    · contradiction

-- Unrelated retirements cannot change a query when all its lookups survive.
theorem sufficient {small : Cut O} {full : Slot → Option O}
    (ok : supported small full) (es : List (Slot × O))
    (complete : ∀ e ∈ es, (small e.1).isSome = true) :
    ask small es = some (judge full es) := by
  have coverage : es.all (fun e => (small e.1).isSome) = true :=
    List.all_eq_true.mpr complete
  cases h : ask small es with
  | none => unfold ask at h; simp [coverage] at h; split at h <;> contradiction
  | some v => rw [sound ok es v h]

-- If two full histories answer a fixed query differently but give the
-- same observer input, a reader sound on both cannot give a final answer.
-- No restriction on readers with extra evidence.
theorem mustWithhold {World View : Type} {x y : World}
    (index : World → Slot → Option O)
    (see : World → View) (read : View → Option Verdict)
    (es : List (Slot × O))
    (safe : ∀ f v, read (see f) = some v → judge (index f) es = v)
    (same : see x = see y) (different : judge (index x) es ≠ judge (index y) es) :
    read (see x) = none := by
  cases h : read (see x) with
  | none => rfl
  | some v =>
    have other := safe y v (same ▸ h)
    exact (different ((safe x v h).trans other.symm)).elim

#print axioms sameEdges
#print axioms sound
#print axioms sufficient
#print axioms mustWithhold
end Retained
