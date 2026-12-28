import Veil

/- One device writes two edits, the second resting on the first. It can crash between any two steps, sends again until it hears
   an answer, and the relay can lie about what it received. An edit has details, 1 or 2, drawn when it is made. -/
veil module Author
enum Mistake = {none, toldEarly, secondFirst, sendsUnsaved, changed, drops, wrongMark, waitsForPerson}
immutable individual mistake : Mistake

-- The details of the first edit in memory and in storage, 0 for no edit, and which details the next one would get.
individual held : Nat
individual kept : Nat
individual next : Nat
individual typed2 : Bool
individual saved2 : Bool
individual told : Bool
-- Whether the edit has gone out with details 1, and with details 2, and whether the relay claimed to have refused it.
individual out1 : Bool
individual out2 : Bool
individual refused : Bool
individual relay2 : Bool
individual marked : Bool
#gen_state

after_init {
  held := 0
  kept := 0
  next := 1
  typed2 := false
  saved2 := false
  told := false
  out1 := false
  out2 := false
  refused := false
  relay2 := false
  marked := false
}
-- After a crash that lost it, the person makes the edit again, and it gets new details.
action type1 {
  require held = 0
  held := next
  next := 2
}
action type2 {
  require held ≠ 0 ∧ typed2 = false
  typed2 := true
}
action save1 {
  require held ≠ 0 ∧ kept = 0
  kept := held
}
action save2 {
  require typed2 = true ∧ saved2 = false ∧ (kept ≠ 0 ∨ mistake = secondFirst)
  saved2 := true
}
action tell {
  require told = false ∧ held ≠ 0 ∧ (kept ≠ 0 ∨ mistake = toldEarly)
  told := true
}
-- Memory goes. What was stored is read again.
action crash {
  held := kept
  typed2 := saved2
}
-- Sent again and again until an answer is believed.
action send1 {
  require held ≠ 0 ∧ marked = false ∧ (kept ≠ 0 ∨ mistake = sendsUnsaved) ∧ mistake ≠ waitsForPerson
  if held = 1 then
    out1 := true
  else
    out2 := true
}
action send2 {
  require saved2 = true ∧ relay2 = false
  relay2 := true
}
-- The relay has the edit and answers "rejected".
action lie {
  require out1 = true ∧ kept = 1 ∧ marked = false
  refused := true
  if mistake = changed then
    held := 2
    kept := 2
  if mistake = drops then
    held := 0
    kept := 0
}
action confirm {
  require marked = false ∧ (out1 = true ∨ out2 = true ∨ (mistake = wrongMark ∧ relay2 = true))
  marked := true
}

safety [LOCAL_2] told = false ∨ kept ≠ 0
safety [LOCAL_3] saved2 = false ∨ kept ≠ 0
safety [EDIT_11] out1 = false ∨ out2 = false
safety [CHEAT_10] refused = false ∨ kept = 1
safety [LOCAL_12] marked = false ∨ out1 = true ∨ out2 = true
-- Assumed: the device gets a turn to send in the end.
temporal (only := check) [LOCAL_10]
  𝒲ℱ send1 → □ (⌜ kept ≠ 0 ⌝ → ◇ ⌜ out1 = true ∨ out2 = true ⌝)
#gen_spec

#model_check interpreted {} {mistake := .none} (sequential := true)
#temporal_check [LOCAL_10] interpreted {} {mistake := .none}
set_option veil.violationIsError false in
#model_check interpreted {} {mistake := .toldEarly} (sequential := true)
set_option veil.violationIsError false in
#model_check interpreted {} {mistake := .secondFirst} (sequential := true)
set_option veil.violationIsError false in
#model_check interpreted {} {mistake := .sendsUnsaved} (sequential := true)
set_option veil.violationIsError false in
#model_check interpreted {} {mistake := .changed} (sequential := true)
set_option veil.violationIsError false in
#model_check interpreted {} {mistake := .drops} (sequential := true)
set_option veil.violationIsError false in
#model_check interpreted {} {mistake := .wrongMark} (sequential := true)
set_option veil.violationIsError false in
#temporal_check [LOCAL_10] interpreted {} {mistake := .waitsForPerson}
end Author
