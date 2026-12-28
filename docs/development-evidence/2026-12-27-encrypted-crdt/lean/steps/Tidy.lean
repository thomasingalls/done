import Veil

/- One device replaces two originals with something smaller while more keep arriving and it keeps being interrupted.
   A late original can land after the work has begun. -/
veil module Tidy
enum Mistake = {none, dropsFirst, dropsLate, startsOver, chasesNew}
immutable individual mistake : Mistake

individual early : Bool
individual late : Bool
-- How far the work has got, kept across interruptions, and what the replacement covers once it is saved.
individual progress : Nat
individual coversLate : Bool
individual replaced : Bool
individual lost : Bool
#gen_state

after_init {
  early := true
  late := false
  progress := 0
  coversLate := false
  replaced := false
  lost := false
}
action arrive {
  require late = false
  late := true
  if mistake = chasesNew ∧ replaced = false then
    progress := 0
}
-- And people keep writing.
action arriveMore {
  require late = true
  if mistake = chasesNew ∧ replaced = false then
    progress := 0
}
action work {
  require progress < 3
  if progress = 0 then
    coversLate := late
  progress := progress + 1
}
action interrupt {
  if mistake = startsOver ∧ replaced = false then
    progress := 0
}
action store {
  require progress = 3 ∧ replaced = false
  replaced := true
}
action discardEarly {
  require early = true ∧ (replaced = true ∨ mistake = dropsFirst)
  early := false
  if replaced = false then
    lost := true
}
action discardLate {
  require late = true ∧ replaced = true ∧ (coversLate = true ∨ mistake = dropsLate)
  if coversLate = false then
    lost := true
}

safety [FORGET_9] lost = false
-- Assumed: each piece of work is small enough to be finished between two interruptions in the end, and saving and discarding get their turn.
temporal (only := check) [FORGET_18]
  𝒲ℱ work ∧ 𝒲ℱ store ∧ 𝒲ℱ discardEarly → ◇ ⌜ replaced = true ∧ early = false ⌝
#gen_spec

#model_check interpreted {} {mistake := .none} (sequential := true)
#temporal_check [FORGET_18] interpreted {} {mistake := .none}
set_option veil.violationIsError false in
#model_check interpreted {} {mistake := .dropsFirst} (sequential := true)
set_option veil.violationIsError false in
#model_check interpreted {} {mistake := .dropsLate} (sequential := true)
set_option veil.violationIsError false in
#temporal_check [FORGET_18] interpreted {} {mistake := .startsOver}
set_option veil.violationIsError false in
#temporal_check [FORGET_18] interpreted {} {mistake := .chasesNew}
end Tidy
