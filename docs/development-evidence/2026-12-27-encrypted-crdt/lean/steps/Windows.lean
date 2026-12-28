import Veil

/- One document is open in two windows on one device. The second window may sleep between any two of its steps.
   A change from elsewhere takes time to check, and the document can be erased meanwhile. -/
veil module Windows
enum Mistake = {none, landsOnOld, landsAnyway, savesAnyway, savesWhole, addsAgain}
immutable individual mistake : Mistake

-- Whether the document is here, and whether someone erased it and nobody has brought it back on purpose.
individual here : Bool
individual erased : Bool
-- What the person typed in each window, and whether the first window still shows it.
individual typed1 : Bool
individual typed2 : Bool
individual shown1 : Bool
-- Whether those words were saved, and how often the saved document holds them.
individual saved1 : Bool
individual saved2 : Bool
individual copies1 : Nat
individual copies2 : Nat
-- The change being checked, whether the words were already in the line when the check began, and whether it is in.
individual checking : Bool
individual sawWords : Bool
individual landed : Bool
#gen_state

after_init {
  here := true
  erased := false
  typed1 := false
  typed2 := false
  shown1 := false
  saved1 := false
  saved2 := false
  copies1 := 0
  copies2 := 0
  checking := false
  sawWords := false
  landed := false
}
action type1 {
  require here = true ∧ typed1 = false
  typed1 := true
  shown1 := true
}
action type2 {
  require here = true ∧ typed2 = false
  typed2 := true
}
action beginCheck {
  require here = true ∧ checking = false ∧ landed = false
  checking := true
  sawWords := shown1
}
-- Whoever made the change had not seen the words typed here, so it has no business with them.
action land {
  require checking = true ∧ (here = true ∨ mistake = landsAnyway)
  here := true
  landed := true
  checking := false
  if mistake = landsOnOld then
    shown1 := sawWords
}
-- A window that did not hear the answer saves again.
action save1 {
  require shown1 = true ∧ here = true
  saved1 := true
  copies1 := 1
}
-- The second window's own copy of the document is older than anything typed in the first.
action save2 {
  require typed2 = true ∧ (here = true ∨ mistake = savesAnyway)
  here := true
  saved2 := true
  copies2 := 1
  if mistake = savesWhole then
    copies1 := 0
}
-- The first window finds the other one's words waiting and saves them for it.
action help {
  require typed2 = true ∧ here = true ∧ (saved2 = false ∨ mistake = addsAgain)
  saved2 := true
  copies2 := copies2 + 1
}
-- Done in the first window. Words the second has not saved stay with it.
action erase {
  require here = true
  here := false
  erased := true
  typed1 := false
  shown1 := false
  if saved2 = true then
    typed2 := false
  saved1 := false
  saved2 := false
  copies1 := 0
  copies2 := 0
  landed := false
}
-- Somebody brings it back on purpose.
action restore {
  require here = false
  here := true
  erased := false
}
-- The check is lost. What was typed is kept on the device and shown again.
action restart {
  checking := false
  sawWords := false
  shown1 := typed1
}

safety [LOCAL_11] typed1 = false ∨ shown1 = true
safety [LOCAL_17] erased = false ∨ here = false
safety [LOCAL_18] (saved1 = false ∨ copies1 = 1) ∧ (saved2 = false ∨ copies2 = 1)
#gen_spec

#model_check interpreted {} {mistake := .none} (sequential := true)
set_option veil.violationIsError false in
#model_check interpreted {} {mistake := .landsOnOld} (sequential := true)
set_option veil.violationIsError false in
#model_check interpreted {} {mistake := .landsAnyway} (sequential := true)
set_option veil.violationIsError false in
#model_check interpreted {} {mistake := .savesAnyway} (sequential := true)
set_option veil.violationIsError false in
#model_check interpreted {} {mistake := .savesWhole} (sequential := true)
set_option veil.violationIsError false in
#model_check interpreted {} {mistake := .addsAgain} (sequential := true)
end Windows
