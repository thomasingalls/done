import Veil

/- Alice's device removes Bob's tablet in two halves: the tablet is taken off the list, and the key is changed. Answers get
   lost, both devices restart, and the tablet goes on asking a relay that tells it nothing. -/
veil module Removal
enum Mistake = {none, notWritten, halfIsDone, carolSilent, tabletForgets, startsAnew}
immutable individual mistake : Mistake
enum Screen = {nothing, unfinished, done}

-- What Alice asked for, and what her device shows about it.
individual asked : Bool
individual screen : Screen
-- Which halves have been carried out, and whether a second, different removal is out too. Two of them block each other.
individual offList : Bool
individual keyChanged : Bool
individual rival : Bool
-- Whether Carol has heard, whether the tablet has reached her since, and what the tablet knows and says.
individual carolKnows : Bool
individual reached : Bool
individual learned : Bool
individual saysCurrent : Bool
#gen_state

after_init {
  asked := false
  screen := nothing
  offList := false
  keyChanged := false
  rival := false
  carolKnows := false
  reached := false
  learned := false
  saysCurrent := false
}
-- Written down first, and only then shown.
action remove {
  require asked = false
  asked := true
  screen := unfinished
}
-- Tried again until an answer comes.
action takeOffList {
  require screen = unfinished
  if mistake = startsAnew ∧ offList = true then
    rival := true
  offList := true
}
action changeKey {
  require screen = unfinished
  keyChanged := true
}
action answerLost {
  require offList = true
  screen := screen
}
action answerArrives {
  require screen = unfinished ∧ offList = true ∧ (keyChanged = true ∨ mistake = halfIsDone)
  screen := done
}
action restart {
  if mistake = notWritten ∧ screen = unfinished then
    screen := nothing
}
action carolHears {
  require offList = true
  carolKnows := true
}
-- The relay says that there is nothing new.
action tabletAsksRelay {
  if learned = false then
    saysCurrent := true
}
action tabletReachesCarol {
  require carolKnows = true
  reached := true
  if mistake ≠ carolSilent then
    learned := true
    saysCurrent := false
}
action tabletRestarts {
  if mistake = tabletForgets then
    learned := false
}

safety [RIGHTS_26] asked = false ∨ screen = unfinished ∨ (screen = done ∧ offList = true ∧ keyChanged = true)
safety [RIGHTS_32] reached = false ∨ (learned = true ∧ saysCurrent = false)
-- Assumed: each half is tried again and again while it is unfinished, and a try gets there. No answer need ever come back.
temporal (only := check) [RIGHTS_25]
  𝒲ℱ takeOffList ∧ 𝒲ℱ changeKey →
    □ (⌜ asked = true ⌝ → ◇ □ ⌜ offList = true ∧ keyChanged = true ∧ rival = false ⌝)
#gen_spec

#model_check interpreted {} {mistake := .none} (sequential := true)
#temporal_check [RIGHTS_25] interpreted {} {mistake := .none}
set_option veil.violationIsError false in
#model_check interpreted {} {mistake := .notWritten} (sequential := true)
set_option veil.violationIsError false in
#model_check interpreted {} {mistake := .halfIsDone} (sequential := true)
set_option veil.violationIsError false in
#model_check interpreted {} {mistake := .carolSilent} (sequential := true)
set_option veil.violationIsError false in
#model_check interpreted {} {mistake := .tabletForgets} (sequential := true)
set_option veil.violationIsError false in
#temporal_check [RIGHTS_25] interpreted {} {mistake := .startsAnew}
end Removal
