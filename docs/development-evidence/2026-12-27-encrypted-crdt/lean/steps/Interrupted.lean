import Veil

/- One device moves a ticket to another board, deletes a letter, and records an expense for a bot.
   It can crash between any two steps. -/
veil module Interrupted
enum Mistake = {none, onlyInHand, byPlace, worksOutAgain, forgetsNumber, numberFirst}
enum Letter = {noLetter, letterA, letterB}
immutable individual mistake : Mistake

-- The ticket on each board, whether the move is written down, and whether the ticket is in memory.
individual onOld : Bool
individual onNew : Bool
individual noted : Bool
individual inHand : Bool
-- Which letter the place where Bob presses delete points at, which one he meant, which one his edit names, and whether it went out.
individual atPlace : Letter
individual meant : Letter
individual names : Letter
individual sent : Bool
-- The bot's request, whether its number is known, how often the expense was recorded, and whether the bot heard back.
individual asked : Bool
individual known : Bool
individual recorded : Nat
individual heard : Bool
#gen_state

after_init {
  onOld := true
  onNew := false
  noted := false
  inHand := false
  atPlace := letterB
  meant := noLetter
  names := noLetter
  sent := false
  asked := false
  known := false
  recorded := 0
  heard := false
}
action writeDown {
  require onOld = true ∧ noted = false ∧ mistake ≠ onlyInHand
  noted := true
}
action takeOut {
  require onOld = true ∧ (noted = true ∨ mistake = onlyInHand)
  onOld := false
  inHand := true
}
action putIn {
  require onOld = false ∧ onNew = false ∧ (inHand = true ∨ noted = true)
  onNew := true
}
action pressDelete {
  require meant = noLetter
  meant := atPlace
  names := atPlace
}
-- Someone's A arrives in the same spot.
action arrive {
  atPlace := letterA
}
action send {
  require meant ≠ noLetter ∧ sent = false
  sent := true
  if mistake = byPlace then
    names := atPlace
}
action ask {
  asked := true
}
-- The expense and the number of the request are stored in one step. Counting stops at two, which is already wrong.
action record {
  require asked = true ∧ heard = false ∧ known = false ∧ recorded < 2
  recorded := recorded + 1
  known := true
}
action answer {
  require asked = true ∧ known = true
  heard := true
}
-- Memory goes. With `numberFirst` the crash falls after the number was stored and before the expense was.
action crash {
  inHand := false
  if mistake = worksOutAgain ∧ meant ≠ noLetter ∧ sent = false then
    names := atPlace
  if mistake = forgetsNumber then
    known := false
  if mistake = numberFirst ∧ asked = true then
    known := true
}

safety [EDIT_5] names = meant
-- Assumes that a device that wrote the move down goes on with it.
temporal (only := check) [LOCAL_14]
  𝒲ℱ putIn → □ (⌜ onOld = false ∧ onNew = false ⌝ → ◇ ⌜ onOld = true ∨ onNew = true ⌝)
-- Assumes that the bot asks again until it hears back, and that its request gets a turn.
-- The count never goes down, so it was never more than one either.
temporal (only := check) [EDIT_12]
  𝒲ℱ record → □ (⌜ asked = true ⌝ → ◇ □ ⌜ recorded = 1 ⌝)
#gen_spec

#model_check interpreted {} {mistake := .none} (sequential := true)
#temporal_check [LOCAL_14] [EDIT_12] interpreted {} {mistake := .none}
set_option veil.violationIsError false in
#model_check interpreted {} {mistake := .byPlace} (sequential := true)
set_option veil.violationIsError false in
#model_check interpreted {} {mistake := .worksOutAgain} (sequential := true)
set_option veil.violationIsError false in
#temporal_check [LOCAL_14] interpreted {} {mistake := .onlyInHand}
set_option veil.violationIsError false in
#temporal_check [EDIT_12] interpreted {} {mistake := .forgetsNumber}
set_option veil.violationIsError false in
#temporal_check [EDIT_12] interpreted {} {mistake := .numberFirst}
end Interrupted
