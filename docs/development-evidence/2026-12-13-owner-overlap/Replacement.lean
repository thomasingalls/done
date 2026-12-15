import Veil

/- One issued persisted submission, one peer read already issued, one replacement.
   Modelling the choice of a commit separately from observing its reply matters.
   End by reconciling the exact original fenced attempt with a healthy service. -/
veil module Replacement

param witness : Nat
param drain : Bool
param matchOwner : Bool
param preserve : Bool
param replay : Bool
enum Life = {old, closing, released, fresh}
enum Delivery = {away, accepted, dropped, settled}
enum Peer = {reading, committing, saved, displayed, acknowledged, cancelled}
individual life : Life
individual packet : Delivery
individual peer : Peer
individual serviceHasIt : Bool
individual pending : Bool
individual ownRecorded : Bool
individual retryStarted : Bool
individual pageDurable : Bool
individual visible : Bool
individual creditedOldReply : Bool
individual lateDrain : Bool

#gen_state
after_init {
  life := old
  packet := away
  peer := reading
  serviceHasIt := false
  pending := true
  ownRecorded := false
  retryStarted := false
  pageDurable := false
  visible := false
  creditedOldReply := false
  lateDrain := false
}

-- Neither lock nor cancellation reverses a remote effect. Retrying the
-- exact frozen position is idempotent even if the old packet arrives later.
action resolveRemote (accept : Bool) {
  require packet = away
  if accept = true then
    serviceHasIt := true
    packet := accepted
  else
    packet := dropped
}

action completeOld (seen : Bool) {
  require packet = accepted ∨ packet = dropped
  if packet = accepted ∧ seen = true ∧ (life = old ∨ (matchOwner = false ∧ life = fresh)) then
    if life ≠ old then
      creditedOldReply := true
    ownRecorded := true
    pending := false
  packet := settled
}

action beginCommit {
  require life = old ∧ peer = reading
  peer := committing
}
-- A transaction already issued may still settle during drain.
action settleNative (commit : Bool) {
  require peer = committing
  if commit = true then
    pageDurable := true
    peer := saved
  else
    peer := cancelled
}

action publish {
  require life = old ∧ peer = saved
  visible := true
  peer := displayed
}
action acknowledge {
  require life = old ∧ peer = displayed
  peer := acknowledged
}

action lock {
  require life = old
  life := closing
  visible := false
  if preserve = false then
    pending := false
}

-- Abort the local wait. The external service may still have the packet.
action retireCallback {
  require life = closing ∧ (peer = reading ∨ peer = saved ∨ peer = displayed)
  peer := cancelled
}
action releaseOwner {
  require life = closing ∧ (drain = false ∨ peer = acknowledged ∨ peer = cancelled)
  if peer ≠ acknowledged ∧ peer ≠ cancelled then
    lateDrain := true
  life := released
}
action coldReopen {
  require life = released
  if replay = true then
    visible := pageDurable
  life := fresh
}

-- Fresh authenticated self read, or replay the exact retained upload.
-- Absence proves nothing about an old in-flight submission.
action checkSelf {
  require life = fresh ∧ pending = true ∧ retryStarted = false
  if serviceHasIt = true then
    pending := false
    ownRecorded := true
  else
    retryStarted := true
}
action retryExact {
  require life = fresh ∧ retryStarted = true ∧ pending = true
  serviceHasIt := true
  pending := false
  ownRecorded := true
}

safety [drained] lateDrain = false
safety [ownEvidence] ownRecorded = true → serviceHasIt = true
safety [retainUntilKnown] pending = true ∨ ownRecorded = true
safety [generation] creditedOldReply = false
safety [publication] visible = true → pageDurable = true
safety [reopened] life = fresh → visible = pageDurable
-- Negative reachability controls on the unchanged transitions.
safety [noRetryRace] witness ≠ 1 ∨ ¬ (life = fresh ∧ retryStarted = true ∧
  packet = accepted ∧ pending = true ∧ serviceHasIt = true)
safety [noLateCommit] witness ≠ 2 ∨ ¬ (life = closing ∧ peer = committing)
safety [noRecoveredPage] witness ≠ 3 ∨ ¬ (life = fresh ∧ visible = true ∧ peer = cancelled)
termination [resolved] life = fresh ∧ packet = settled ∧ ownRecorded = true ∧
  (peer = acknowledged ∨ peer = cancelled)
#gen_spec

#model_check interpreted { witness := 0, drain := true, matchOwner := true, preserve := true, replay := true } {} (sequential := true)
set_option veil.violationIsError false in
#model_check interpreted { witness := 0, drain := false, matchOwner := true, preserve := true, replay := true } {} (sequential := true)
set_option veil.violationIsError false in
#model_check interpreted { witness := 0, drain := true, matchOwner := false, preserve := true, replay := true } {} (sequential := true)
set_option veil.violationIsError false in
#model_check interpreted { witness := 0, drain := true, matchOwner := true, preserve := false, replay := true } {} (sequential := true)
set_option veil.violationIsError false in
#model_check interpreted { witness := 0, drain := true, matchOwner := true, preserve := true, replay := false } {} (sequential := true)
set_option veil.violationIsError false in
#model_check interpreted { witness := 1, drain := true, matchOwner := true, preserve := true, replay := true } {} (sequential := true)
set_option veil.violationIsError false in
#model_check interpreted { witness := 2, drain := true, matchOwner := true, preserve := true, replay := true } {} (sequential := true)
set_option veil.violationIsError false in
#model_check interpreted { witness := 3, drain := true, matchOwner := true, preserve := true, replay := true } {} (sequential := true)
end Replacement
