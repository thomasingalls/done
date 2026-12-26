import Admission
open Admission
namespace Agreement

abbrev P := Policy_IndT
abbrev M := Removal_IndT
abbrev H := History_IndT
abbrev I := Item_IndT
abbrev R := Reference_IndT
abbrev T := Stage_IndT
abbrev C := LocalCopy_IndT
abbrev S := State (FieldAbstractType P M H I R T C)
noncomputable abbrev system := relationalTransitionSystem P M H I R T C
def precise : Theory P M H I R T C := ⟨.precise, .intact⟩

-- Use only the shared projection. Local repair copies can differ.
def consistent (x : S) : Prop :=
  (x.history = History_IndT.unstarted → x.seenA = false ∧ x.work = Stage_IndT.undelivered) ∧
  (x.history ≠ History_IndT.unstarted →
    (x.intended = Item_IndT.letterA ∧ x.reference = Reference_IndT.exactA) ∨
    (x.intended = Item_IndT.letterB ∧ x.reference = Reference_IndT.exactB)) ∧
  (x.seenA = false → x.chosen = Item_IndT.blank) ∧
  (x.seenA = true → x.chosen = Item_IndT.letterA) ∧
  ((x.work = Stage_IndT.undelivered ∨ x.work = Stage_IndT.queued) →
      x.affected = Item_IndT.blank ∧ x.screen = x.chosen ∧ x.applications = (0 : Nat)) ∧
  (x.work = Stage_IndT.applied →
      x.seenA = true ∧ x.intended = Item_IndT.letterA ∧ x.affected = Item_IndT.letterA ∧
      x.screen = Item_IndT.blank ∧ x.applications = (1 : Nat)) ∧
  (x.work = Stage_IndT.disputed →
      x.seenA = true ∧ x.intended = Item_IndT.letterB ∧ x.affected = Item_IndT.blank ∧
      x.screen = Item_IndT.letterA ∧ x.applications = (0 : Nat))

set_option maxHeartbeats 1500000 in
theorem consistentAt (s : S) (path : system.reachable precise s) : consistent s := by
  induction path with
  | init x _ h =>
    change (⟨History_IndT.unstarted,Item_IndT.blank,Reference_IndT.bare,false,false,Item_IndT.blank,Item_IndT.blank,
             Stage_IndT.undelivered,false,Item_IndT.blank,0,LocalCopy_IndT.noBranch⟩ : S) = x at h
    subst x
    simp [consistent]
  | step x y _ hop ih =>
    obtain ⟨label,h⟩ := hop
    unfold consistent at ih
    cases label <;>
      simp only [system, relationalTransitionSystem, Next, NextAct,
        author.ext.derived_eq, arriveA.ext.derived_eq, arriveB.ext.derived_eq,
        receiveDelete.ext.derived_eq, duplicateDelete.ext.derived_eq,
        decideDelete.ext.derived_eq, reconcile.ext.derived_eq, unrelated.ext.derived_eq] at h
    all_goals
      simp only [author.ext.tr, arriveA.ext.tr, arriveB.ext.tr, receiveDelete.ext.tr,
        duplicateDelete.ext.tr, decideDelete.ext.tr, reconcile.ext.tr, unrelated.ext.tr,
        precise] at h
      dsimp +instances [getFrom, readFrom, setIn, Veil.FieldRepresentation.get,
        Veil.FieldRepresentation.setSingle, Veil.CanonicalField.set,
        Veil.IteratedArrow.curry, Veil.IteratedArrow.uncurry, Veil.FieldUpdatePat.match,
        History_EnumClass.differentDevice, History_EnumClass.ordinary, History_EnumClass.restored,
        History_EnumClass.unstarted, Item_EnumClass.blank, Item_EnumClass.letterA,
        Item_EnumClass.letterB, LocalCopy_EnumClass.protectedCopy, LocalCopy_EnumClass.saved,
        Reference_EnumClass.bare, Reference_EnumClass.exactA, Reference_EnumClass.exactB,
        Reference_EnumClass.holder, Stage_EnumClass.applied, Stage_EnumClass.disputed,
        Stage_EnumClass.queued, Stage_EnumClass.undelivered] at h
      try simp +decide at h
    case author a target => cases target <;> unfold consistent <;> grind
    all_goals
      unfold consistent
      grind (splits := 18)


-- With a missing creation, remaining queued is already quiescent.
def quiet (x : S) : Prop := x.work ≠ Stage_IndT.queued ∨ x.seenA = false

-- Same deliveries (ignoring duplicates). No comparison of the hidden target.
-- A receiver with no delete needs no knowledge of the sender's reference.
def sameInput (x y : S) : Prop :=
  x.history = y.history ∧ x.seenA = y.seenA ∧ x.seenB = y.seenB ∧
  ((x.work = Stage_IndT.undelivered ∧ y.work = Stage_IndT.undelivered) ∨
   (x.work ≠ Stage_IndT.undelivered ∧ y.work ≠ Stage_IndT.undelivered ∧ x.reference = y.reference))

def observation (x : S) : I × I × I × T × Nat :=
  (x.chosen, x.screen, x.affected, x.work, x.applications)

theorem noSubstitution {x : S} (path : system.reachable precise x) :
    x.affected = Item_IndT.blank ∨ x.affected = x.intended := by
  have inv := consistentAt x path
  unfold consistent at inv
  cases h : (x.work : T) <;> grind

-- Two arbitrary finite prefixes of the Veil relation. They can have different
-- lengths, delivery orders and stuttering. No requirement to see A or B.
set_option maxHeartbeats 1500000 in
theorem agree {x y : S} (left : system.reachable precise x) (right : system.reachable precise y)
    (same : sameInput x y) (qx : quiet x) (qy : quiet y) :
    observation x = observation y := by
  have a := consistentAt x left
  have b := consistentAt y right
  unfold consistent at a b
  unfold sameInput at same
  unfold quiet at qx qy
  unfold observation
  cases hx : (x.work : T) <;> cases hy : (y.work : T) <;>
    cases seen : (x.seenA : Bool) <;> grind (splits := 16)

#print axioms consistentAt
#print axioms noSubstitution
#print axioms agree
end Agreement
