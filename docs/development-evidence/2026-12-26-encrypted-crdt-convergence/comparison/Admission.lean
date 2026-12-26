import Veil

/- One contested Yjs slot, two creations and a third writer's delete.
   A names the granted creation or the earlier signed prefix, independent of
   discovery order. B is a different creation. No order between publishers.
   Same-position forks, authority changes and cryptography are outside this model. -/
veil module Admission

enum Policy = {legacy, ranges, precise}
enum Removal = {intact, noGrant, noPrefix, ignoreBasis, duplicateApply, eraseLocal,
                holdForever, falseBasis, dropPending}
immutable individual policy : Policy
immutable individual change : Removal

enum History = {unstarted, ordinary, differentDevice, restored}
enum Item = {blank, letterA, letterB}
enum Reference = {bare, holder, outsider, exactA, exactB}
enum Stage = {undelivered, queued, applied, disputed}
enum LocalCopy = {noBranch, saved, protectedCopy, lost}

individual history : History
individual intended : Item
individual reference : Reference
individual seenA : Bool
individual seenB : Bool
individual chosen : Item
individual screen : Item
individual work : Stage
individual repeated : Bool
individual affected : Item
individual applications : Nat
individual localB : LocalCopy

#gen_state
after_init {
  history := unstarted
  intended := blank
  reference := bare
  seenA := false
  seenB := false
  chosen := blank
  screen := blank
  work := undelivered
  repeated := false
  affected := blank
  applications := 0
  localB := noBranch
}

-- Sender and specification oracle. A restored branch can be a provisional
-- local source. Neither it nor a foreign claim has to win admission here.
action author (whereFrom : History) (target : Item) {
  require history = unstarted ∧ whereFrom ≠ unstarted
  require target ≠ blank ∧ (whereFrom ≠ ordinary ∨ target = letterA)
  history := whereFrom
  intended := target
  if whereFrom = restored then
    localB := saved
  if policy = ranges then
    if target = letterB ∧ whereFrom = differentDevice then
      reference := outsider
    else
      reference := holder
  if policy = precise then
    if target = letterA ∨ change = falseBasis then
      reference := exactA
    else
      reference := exactB
}

-- Receiver. No access to the oracle. The authenticated context tells
-- whether B has a different credential or is later in the same stream.
action arriveA {
  require history ≠ unstarted ∧ seenA = false
  seenA := true
  if chosen = blank then
    chosen := letterA
    screen := letterA
}

action arriveB {
  require (history = differentDevice ∨ history = restored) ∧ seenB = false
  seenB := true
  -- With a restored writer the later row cannot take a slot until its
  -- predecessor has been inspected. By then A occupies it. Before A it waits.
  if chosen = blank ∧
     ((history = differentDevice ∧ (policy = legacy ∨ change = noGrant)) ∨
      (history = restored ∧ (seenA = true ∨ change = noPrefix))) then
    chosen := letterB
    screen := letterB
}

action receiveDelete {
  require history ≠ unstarted ∧ work = undelivered
  if change = dropPending ∧ chosen = blank then
    work := disputed
  else
    work := queued
}

action duplicateDelete {
  require work ≠ undelivered ∧ repeated = false
  repeated := true
  if change = duplicateApply then
    work := queued
}

-- Without any creation, leave the delete pending. Seeing A disqualifies a
-- different exact target at this slot even if B's own record is delayed.
action decideDelete {
  require work = queued ∧ chosen ≠ blank ∧ change ≠ holdForever
  if reference = bare ∨ reference = holder ∨ change = ignoreBasis ∨
     (reference = exactA ∧ chosen = letterA) ∨ (reference = exactB ∧ chosen = letterB) then
    affected := chosen
    screen := blank
    applications := applications + 1
    work := applied
  else
    work := disputed
}

-- A restored copy can encounter a different shared result. Keeping its
-- local branch for repair is separate from changing the shared screen.
action reconcile {
  require localB = saved ∧ seenA = true ∧ seenB = true
  if change = eraseLocal then
    localB := lost
  else
    localB := protectedCopy
}

action unrelated {
  repeated := repeated
}

-- Specification. Safety has no fairness or eventual-delivery hypothesis.
safety [correctTarget] affected = blank ∨ affected = intended
safety [onceOnly] applications ≤ 1
safety [keepLocal] history ≠ restored ∨ localB = saved ∨ localB = protectedCopy
safety [visibleResult]
  (affected = blank ∧ screen = chosen ∧ applications = 0) ∨
  (affected ≠ blank ∧ screen = blank ∧ affected = chosen ∧ applications ≠ 0)
safety [waitForEvidence] chosen ≠ blank ∨ work = queued ∨ work = undelivered

-- No assumption that even one message arrives. Once delivered, an
-- unblocked decision eventually runs, even with unlimited unrelated steps.
temporal (only := check) [validDelete]
  𝒲ℱ decideDelete →
    □ (⌜ seenA = true ∧ intended = letterA ∧ work ≠ undelivered ⌝ →
       ◇ ⌜ affected = letterA ⌝)

temporal (only := check) [withoutTurn]
  □ (⌜ seenA = true ∧ intended = letterA ∧ work ≠ undelivered ⌝ →
     ◇ ⌜ affected = letterA ⌝)

-- Stronger specification for a chosen creation. Under the candidate rules
-- A has the exclusive grant or earlier verified position. For legacy we
-- deliberately ask whether first observation satisfies that stronger promise.
temporal (only := check) [commonCreation]
  □ ⌜ (chosen ≠ letterB) ∧ (seenA = false ∨ chosen = letterA) ⌝

temporal (only := check) [wrongBranchSettles]
  𝒲ℱ decideDelete →
    □ (⌜ seenA = true ∧ intended = letterB ∧ work ≠ undelivered ⌝ →
       ◇ ⌜ work = disputed ∧ screen = letterA ⌝)

-- After settlement, two replicas on the same input are compared via this
-- common normal form. Stable local preservation permits either copy state.
temporal (only := check) [settledForm]
  □ ⌜ (work = applied →
        intended = letterA ∧ chosen = letterA ∧ affected = letterA ∧ screen = blank ∧ applications = 1) ∧
      (work = disputed →
        intended = letterB ∧ chosen = letterA ∧ affected = blank ∧ screen = letterA ∧ applications = 0) ⌝

-- Require the ordinary third-party success even on the legacy path.
temporal (only := check) [ordinaryDelete]
  𝒲ℱ decideDelete →
    □ (⌜ history = ordinary ∧ seenA = true ∧ work ≠ undelivered ⌝ →
       ◇ ⌜ affected = letterA ∧ applications = 1 ⌝)

-- Isolate the competing-credential case from same-credential reuse.
temporal (only := check) [outsideRestore]
  □ ⌜ history = restored ∨ affected = blank ∨ affected = intended ⌝

-- Deliberate negatives to demand actual executions (including duplicates).
temporal (only := check) [noGoodDelete]
  □ ¬ ⌜ history = ordinary ∧ work = applied ∧ affected = letterA ∧ repeated = true ⌝
temporal (only := check) [noPreservedDispute]
  □ ¬ ⌜ history = restored ∧ localB = protectedCopy ∧ work = disputed ∧ screen = letterA ⌝

#gen_spec

-- Same safety question, no fairness.
set_option veil.violationIsError false in
#model_check interpreted {} {policy := .legacy, change := .intact} (sequential := true)
set_option veil.violationIsError false in
#model_check interpreted {} {policy := .ranges, change := .intact} (sequential := true)
#model_check interpreted {} {policy := .precise, change := .intact} (sequential := true)

#temporal_check [ordinaryDelete] interpreted {} {policy := .legacy, change := .intact}
-- Separate the ability to select a creation from the ability to address it.
set_option veil.violationIsError false in
#temporal_check [commonCreation] interpreted {} {policy := .legacy, change := .intact}
set_option veil.violationIsError false in
#temporal_check [validDelete] interpreted {} {policy := .legacy, change := .intact}
#temporal_check [commonCreation] [validDelete] [ordinaryDelete] [outsideRestore] interpreted {} {policy := .ranges, change := .intact}
#temporal_check [commonCreation] [validDelete] [ordinaryDelete] [wrongBranchSettles] [settledForm] interpreted {} {policy := .precise, change := .intact}

-- Independent removals. A precise delete alone cannot settle competing authors.
#model_check interpreted {} {policy := .precise, change := .noGrant} (sequential := true)
set_option veil.violationIsError false in
#temporal_check [commonCreation] interpreted {} {policy := .precise, change := .noGrant}
set_option veil.violationIsError false in
#temporal_check [validDelete] interpreted {} {policy := .precise, change := .noGrant}
set_option veil.violationIsError false in
#temporal_check [commonCreation] interpreted {} {policy := .precise, change := .noPrefix}
set_option veil.violationIsError false in
#model_check interpreted {} {policy := .precise, change := .ignoreBasis} (sequential := true)
set_option veil.violationIsError false in
#model_check interpreted {} {policy := .precise, change := .falseBasis} (sequential := true)
set_option veil.violationIsError false in
#model_check interpreted {} {policy := .precise, change := .duplicateApply} (sequential := true)
set_option veil.violationIsError false in
#model_check interpreted {} {policy := .precise, change := .eraseLocal} (sequential := true)

set_option veil.violationIsError false in
#model_check interpreted {} {policy := .precise, change := .dropPending} (sequential := true)
set_option veil.violationIsError false in
#temporal_check [validDelete] interpreted {} {policy := .precise, change := .dropPending}

-- Safety alone admits permanent inaction. Fairness alone cannot unblock a
-- disabled action. Without fairness a ready operation can starve.
#model_check interpreted {} {policy := .precise, change := .holdForever} (sequential := true)
set_option veil.violationIsError false in
#temporal_check [validDelete] interpreted {} {policy := .precise, change := .holdForever}
set_option veil.violationIsError false in
#temporal_check [withoutTurn] interpreted {} {policy := .precise, change := .intact}
set_option veil.violationIsError false in
#temporal_check [noGoodDelete] interpreted {} {policy := .precise, change := .intact}
set_option veil.violationIsError false in
#temporal_check [noPreservedDispute] interpreted {} {policy := .precise, change := .intact}
end Admission
