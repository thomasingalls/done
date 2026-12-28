import Veil

/- Honest people pass on what only one of them has at first: Mallory's edit, a way to open it, news of a move,
   and what a new phone started from. Messages are lost and repeated, and Alice's device restarts. -/
veil module Spread
enum Mistake = {none, leftToAuthor, passesOnce, listInMemory, oneStepOnly, stopsAtArrival, leftToOldRelay, countsAsSent, leftOnLaptop}
immutable individual mistake : Mistake

-- Alice has Mallory's edit and can open it. Bob and Dave may have it and be unable to. Dave can reach only Bob.
individual aliceOpens : Bool
individual onTheWay : Bool
individual crossedOff : Bool
individual bobHas : Bool
individual bobOpens : Bool
individual daveHas : Bool
individual daveOpens : Bool
-- The others change relay. Carol was away, and has writing to share.
individual moved : Bool
individual carolKnows : Bool
individual sentToOld : Bool
individual sentToNew : Bool
-- A laptop sets up a phone. Checking the phone's edit takes what the phone was given to start from.
individual laptop : Bool
individual phone : Bool
individual startShared : Bool
individual editShared : Bool
individual checked : Bool
#gen_state

after_init {
  aliceOpens := false
  onTheWay := false
  crossedOff := false
  bobHas := false
  bobOpens := false
  daveHas := false
  daveOpens := false
  moved := false
  carolKnows := false
  sentToOld := false
  sentToNew := false
  laptop := true
  phone := false
  startShared := false
  editShared := false
  checked := false
}
action malloryTellsAlice {
  require aliceOpens = false
  aliceOpens := true
}
-- Mallory gives Bob a copy that he cannot open.
action malloryFoolsBob {
  require bobHas = false
  bobHas := true
}
-- Alice sends it with a way to open it, and stops when Bob can open it, not when he has it.
action alicePasses {
  require aliceOpens = true ∧ bobOpens = false ∧ onTheWay = false ∧ crossedOff = false
  require mistake ≠ leftToAuthor ∧ (mistake ≠ stopsAtArrival ∨ bobHas = false)
  onTheWay := true
  if mistake = passesOnce then
    crossedOff := true
}
action lose {
  require onTheWay = true
  onTheWay := false
}
-- What Alice still has to pass on is worked out again from what she stored.
action aliceRestarts {
  onTheWay := false
  if mistake = listInMemory ∧ aliceOpens = true then
    crossedOff := true
}
-- The message stays on its way, so it can arrive again.
action bobReceives {
  require onTheWay = true
  bobHas := true
  bobOpens := true
}
action bobPasses {
  require bobHas = true ∧ (daveHas = false ∨ (bobOpens = true ∧ daveOpens = false)) ∧ mistake ≠ oneStepOnly
  daveHas := true
  daveOpens := bobOpens
}
action move {
  require moved = false
  moved := true
}
-- The old relay takes it and does not say that everyone has left.
action carolSendsToOld {
  require carolKnows = false ∧ sentToOld = false
  sentToOld := true
}
-- Anyone who knows tells her.
action carolHears {
  require moved = true ∧ carolKnows = false ∧ mistake ≠ leftToOldRelay
  carolKnows := true
}
action carolSendsToNew {
  require carolKnows = true ∧ sentToNew = false ∧ (mistake ≠ countsAsSent ∨ sentToOld = false)
  sentToNew := true
}
action setUpPhone {
  require laptop = true ∧ phone = false
  phone := true
}
action destroyLaptop {
  require laptop = true
  laptop := false
}
-- The phone shares what it was given before it shares its first edit.
action phoneSharesStart {
  require phone = true ∧ startShared = false ∧ mistake ≠ leftOnLaptop
  startShared := true
}
action phoneSharesEdit {
  require phone = true ∧ editShared = false ∧ (startShared = true ∨ mistake = leftOnLaptop)
  editShared := true
}
action checkEdit {
  require editShared = true ∧ checked = false ∧ (startShared = true ∨ laptop = true)
  checked := true
}

-- Assumed: Alice and Bob each take their turn, and a message sent again and again arrives in the end.
temporal (only := check) [GO_9]
  𝒲ℱ alicePasses ∧ 𝒮ℱ bobReceives ∧ 𝒲ℱ bobPasses →
    □ (⌜ aliceOpens = true ⌝ → ◇ ⌜ bobHas = true ∧ daveHas = true ⌝)
-- Assumed: the same. That they all find the same thing in it is a separate argument.
temporal (only := check) [GO_20]
  𝒲ℱ alicePasses ∧ 𝒮ℱ bobReceives ∧ 𝒲ℱ bobPasses →
    □ (⌜ aliceOpens = true ⌝ → ◇ ⌜ bobOpens = true ∧ daveOpens = true ⌝)
-- Assumed: Carol reaches someone who knows in the end, and takes her turn to send.
temporal (only := check) [GO_12]
  𝒲ℱ carolHears ∧ 𝒲ℱ carolSendsToNew → □ (⌜ moved = true ⌝ → ◇ ⌜ carolKnows = true ∧ sentToNew = true ⌝)
-- Assumed: whoever checks the edit keeps asking, and reaches anyone who still has what it needs.
temporal (only := check) [JOIN_11]
  𝒲ℱ checkEdit → □ (⌜ editShared = true ⌝ → ◇ ⌜ checked = true ⌝)
#gen_spec

#temporal_check [GO_9] [GO_20] [GO_12] [JOIN_11] interpreted {} {mistake := .none}
set_option veil.violationIsError false in
#temporal_check [GO_9] interpreted {} {mistake := .leftToAuthor}
set_option veil.violationIsError false in
#temporal_check [GO_9] interpreted {} {mistake := .passesOnce}
set_option veil.violationIsError false in
#temporal_check [GO_9] interpreted {} {mistake := .listInMemory}
set_option veil.violationIsError false in
#temporal_check [GO_9] interpreted {} {mistake := .oneStepOnly}
set_option veil.violationIsError false in
#temporal_check [GO_20] interpreted {} {mistake := .stopsAtArrival}
set_option veil.violationIsError false in
#temporal_check [GO_12] interpreted {} {mistake := .leftToOldRelay}
set_option veil.violationIsError false in
#temporal_check [GO_12] interpreted {} {mistake := .countsAsSent}
set_option veil.violationIsError false in
#temporal_check [JOIN_11] interpreted {} {mistake := .leftOnLaptop}
end Spread
