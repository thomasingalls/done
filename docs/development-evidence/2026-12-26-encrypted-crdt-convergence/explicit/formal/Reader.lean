import Closure
namespace Reader
open Closure

inductive Verdict where
  | apply | wait | dispute
  deriving BEq, DecidableEq, Repr

-- A slot that is not yet known cannot be used. Still check the remaining
-- edges, since a definitive mismatch takes precedence over a missing edge.
variable {O : Type} [DecidableEq O]
def judge (index : Slot → Option O) (needs : List (Slot × O)) : Verdict :=
  if needs.any (fun e => match index e.1 with
    | none => false
    | some seen => decide (seen ≠ e.2)) then .dispute
  else if needs.all (fun e => (index e.1).isSome) then .apply
  else .wait

theorem dispute_iff (index : Slot → Option O) (needs : List (Slot × O)) :
    judge index needs = .dispute ↔
      ∃ e ∈ needs, ∃ v, index e.1 = some v ∧ v ≠ e.2 := by
  unfold judge
  have aux (e : Slot × O) :
    (match index e.1 with | none => false | some seen => decide (seen ≠ e.2)) = true ↔
      ∃ v, index e.1 = some v ∧ v ≠ e.2 := by
    cases index e.1 <;> simp
  simp only [List.any_eq_true, aux]
  split
  · exact iff_of_true rfl (by assumption)
  · split <;> simp_all <;> assumption

theorem apply_iff (index : Slot → Option O) (needs : List (Slot × O)) :
    judge index needs = .apply ↔ ∀ e ∈ needs, index e.1 = some e.2 := by
  constructor
  · intro yes e mem
    have same : ∀ v, index e.1 = some v → v = e.2 := by
      intro v found
      apply Classical.byContradiction
      intro neq
      have no := (dispute_iff index needs).mpr ⟨e,mem,v,found,neq⟩
      simp [yes] at no
    unfold judge at yes
    split at yes
    · contradiction
    · split at yes
      · rename_i h
        have present := List.all_eq_true.mp h e mem
        cases found : index e.1 with
        | none => simp [found] at present
        | some v => exact congrArg Option.some (same v found)
      · contradiction
  · intro yes
    unfold judge
    split
    · rename_i h
      obtain ⟨e,mem,bad⟩ := List.any_eq_true.mp h
      simp [yes e mem] at bad
    · have good : needs.all (fun e => (index e.1).isSome) = true := by
        apply List.all_eq_true.mpr
        intro e mem
        simp [yes e mem]
      simp only [good, ↓reduceIte]

-- How the implementation's per-slot scan implements the relational rule.
-- A reader already positioned at this publisher's next row has checked the
-- immutable facts. For a fresh slot or an exact repeat, absence of an
-- existing occupant is allowed. A required dependency must be present.
theorem refines {h : History O} {a : Accepted} {r : Row}
    (index : Slot → Option O) (rep : ∀ k v, index k = some v ↔ supplies h a k v)
    (delivered : h.delivered r) (valid : h.wellFormed r)
    (prior : ∀ p, earlier p r → a p) :
    Ready h a r ↔
      (∀ k v, h.makes r k = some v → h.owner k.1 = some r.1) ∧
      (∀ k v, h.makes r k = some v → index k = none ∨ index k = some v) ∧
      judge index (h.needs r) = .apply := by
  rw [apply_iff]
  constructor
  · intro ok
    refine ⟨ok.grant, ?_, fun e he => (rep _ _).mpr (ok.bound e he)⟩
    intro k v mk
    cases seen : index k with
    | none => exact .inl rfl
    | some w =>
      have eq := ok.free k v w mk ((rep k w).mp seen)
      exact .inr (congrArg some eq.symm)
  · rintro ⟨grant,free,bound⟩
    refine ⟨delivered,valid,prior,grant,fun e he => (rep _ _).mp (bound e he),?_⟩
    intro k v w mk found
    have old := (rep k w).mpr found
    rcases free k v mk with empty | eq
    · simp [empty] at old
    · exact Option.some.inj (eq.symm.trans old)

#print axioms dispute_iff
#print axioms apply_iff
#print axioms refines
end Reader
