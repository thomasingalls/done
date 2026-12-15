import Veil

/- One issued read of a different publisher and one authenticated own receipt.
   A page is counted only at its durable decision. Its status can be sampled later. -/
veil module Attribution

param serialized : Bool
param aggregate : Bool
enum Result = {waiting, unknown, expired, idle, blocked, progress}

individual own : Nat
individual peer : Nat
individual startOwn : Nat
individual startPeer : Nat
individual reading : Bool
individual outcome : Result
individual report : Result

#gen_state

after_init {
  own := 4
  peer := 6
  startOwn := 0
  startPeer := 0
  reading := false
  outcome := waiting
  report := waiting
}

action beginPeer {
  require reading = false ∧ report = waiting
  startOwn := own
  startPeer := peer
  reading := true
}

action ownReceipt {
  require own = 4 ∧ (serialized = false ∨ reading = false)
  own := own + 1
}

action settlePeer (r : Result) {
  require reading = true ∧ outcome = waiting ∧ r ≠ waiting
  if r = progress then
    peer := peer + 1
  outcome := r
}

action classify {
  require reading = true ∧ outcome ≠ waiting
  if outcome = blocked then
    report := blocked
  else
    if (aggregate = true ∧ own + peer > startOwn + startPeer) ∨
       (aggregate = false ∧ peer > startPeer) then
      report := progress
    else
      if outcome = progress then
        report := unknown
      else
        report := outcome
  reading := false
}

-- Ground truth is the peer operation's outcome, independent of the two census samples.
safety [peerOnly] report = waiting ∨ report = outcome
termination [bothFinished] report ≠ waiting ∧ own = 5
#gen_spec

#model_check interpreted { serialized := true, aggregate := true } {} (sequential := true)
#model_check interpreted { serialized := false, aggregate := false } {} (sequential := true)

-- Reintroduce the aggregate test under overlap.
set_option veil.violationIsError false in
#model_check interpreted { serialized := false, aggregate := true } {} (sequential := true)
end Attribution
