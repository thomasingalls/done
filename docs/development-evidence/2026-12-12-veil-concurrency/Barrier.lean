import Veil

/- The Window uses one FIFO. A barrier that arrives after registration waits
   outside. Otherwise, a queued flush stays ahead of any later page. -/
set_option veil.smt.trust false
veil module Barrier

immutable individual blanket : Bool
immutable individual requeue : Bool
enum BarrierState = {unissued, requested, flushing, durable, sent}
enum PageState = {inFlight, staged, registered, queued, finishing, applied, acknowledged}
individual barrier : BarrierState
individual page : PageState

#gen_state

after_init {
  barrier := unissued
  page := inFlight
}

action requestDurability {
  require barrier = unissued ∧ (page = inFlight ∨ page = acknowledged)
  barrier := requested
}

action enqueueFlush {
  require barrier = requested ∧ (page = inFlight ∨ page = staged ∨ page = acknowledged)
  barrier := flushing
}

action grantFlushStorage {
  require barrier = flushing
  require blanket = false ∨ page = inFlight ∨ page = acknowledged
  barrier := durable
}

action continueSend {
  require barrier = durable ∧ (page = inFlight ∨ page = acknowledged)
  barrier := sent
}

action commitAndReadBack {
  require page = inFlight
  page := staged
}

action registerPage {
  require page = staged
  page := registered
}

action enqueuePage {
  require page = registered
  page := queued
}

action takePageHead {
  require page = queued ∧ barrier ≠ flushing
  page := finishing
}

action nestedApply {
  require page = finishing
  -- A fresh FIFO job cannot run behind its own current head.
  require requeue = false
  page := applied
}

action acknowledge {
  require page = applied
  page := acknowledged
}

safety [priorFlush] barrier = flushing → (page ≠ finishing ∧ page ≠ applied)
termination [drained] barrier = sent ∧ page = acknowledged
#gen_spec

sat trace [flushCanFinish] {
  requestDurability
  enqueueFlush
  commitAndReadBack
  registerPage
  enqueuePage
  grantFlushStorage
  takePageHead
}
sat trace [registerBeforeBarrier] {
  requestDurability
  commitAndReadBack
  registerPage
  enqueuePage
  takePageHead
  nestedApply
  acknowledge
  enqueueFlush
}
#check_invariants
#gen_theorems
#print axioms Barrier.takePageHead_priorFlush
#model_check interpreted {} { blanket := false, requeue := false } (sequential := true)
set_option veil.violationIsError false in
#model_check interpreted {} { blanket := true, requeue := false } (sequential := true)
set_option veil.violationIsError false in
#model_check interpreted {} { blanket := false, requeue := true } (sequential := true)
end Barrier
