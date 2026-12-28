import Veil

/- Alice has put Bob out. Carol types a line and sends it later. She may hear of Bob at any moment. Mallory sends a line of her own to
   Alice alone, under a seal that names what she likes. A seal names the endings of a right that whoever made it had heard of, and nobody opens it before
   they have heard of the same ones. Alice passes on what she can open, under a seal of her own. Dave gives Bob what he asks for as long as he has not
   heard. Alice gives him nothing, because she knows. The relay delivers any message at any time, again and again, or never. Once, Dave's phone may be
   put back to what it was before all this.
   Left out: that Dave is told who sealed what he cannot open yet, and that news is awaited. If that news is lost, GO_14 in Managers says what then. -/
veil module Seals
enum Mistake = {none, opensAtOnce, namesWhenTyped, sealedWhenTyped, repeatsClaims, onlyKeepsQuiet, newsWaits, keepsThePages, cheatHandsOn}
immutable individual mistake : Mistake
-- What a seal names: no ending at all, that Bob is out, or one that Mallory made up.
enum Names = {nothing, real, invented}

-- Carol's line, and whether she knows that Bob is out, knew it when she typed and knew it when she sent the line. What its seal names, and whether it is
-- sealed to Bob as well.
individual typed : Bool
individual carolKnows : Bool
individual knewTyping : Bool
individual sent : Bool
individual knewSending : Bool
individual carolNames : Names
individual toBob : Bool
-- Mallory, a manager, has signed a rule that says it follows an ending that does not exist, and everybody has that rule.
individual claimed : Bool
-- Whether Mallory has sent her line to Alice, and what its seal names.
individual malloryTold : Bool
individual malloryNames : Names
-- Who can read Carol's line, and who can read Mallory's. Whether Carol's has reached Dave under a seal that names nothing, or that names only that Bob is
-- out. The same for Mallory's. One that names an ending that does not exist never opens, so it is not written down here.
individual aliceReads : Bool
individual aliceReadsMallory : Bool
individual plain : Bool
individual named : Bool
individual namedMallory : Bool
individual daveKnows : Bool
individual daveReads : Bool
individual daveReadsMallory : Bool
individual bobReads : Bool
individual putBack : Bool
-- Mallory has handed on Carol's line under a seal of her own that names nothing.
individual helped : Bool
#gen_state

after_init {
  typed := false
  carolKnows := false
  knewTyping := false
  sent := false
  knewSending := false
  carolNames := nothing
  toBob := false
  claimed := false
  malloryTold := false
  malloryNames := nothing
  aliceReads := false
  aliceReadsMallory := false
  plain := false
  named := false
  namedMallory := false
  daveKnows := false
  daveReads := false
  daveReadsMallory := false
  bobReads := false
  putBack := false
  helped := false
}
action carolTypes {
  require typed = false
  typed := true
  knewTyping := carolKnows
}
action carolHears {
  carolKnows := true
}
action malloryClaims {
  claimed := true
}
-- The seal is made now, and goes by what Carol knows now.
action carolSends {
  require typed = true ∧ sent = false
  sent := true
  knewSending := carolKnows
  let goesBy := if mistake = namesWhenTyped then knewTyping else carolKnows
  carolNames := if mistake = repeatsClaims ∧ claimed = true then invented else if goesBy = true then real else nothing
  toBob := if mistake = sealedWhenTyped then !knewTyping else !carolKnows
}
-- Bob needs no news. He opens whatever is sealed to him.
action bobReceives {
  require toBob = true
  bobReads := true
}
-- Alice knows that Bob is out, because she did it.
action aliceReceives {
  require sent = true ∧ carolNames ≠ invented
  aliceReads := true
}
action daveReceives {
  require sent = true
  if carolNames = nothing then
    plain := true
  if carolNames = real then
    named := true
}
action alicePasses {
  require aliceReads = true
  if mistake ≠ repeatsClaims ∨ claimed = false then
    named := true
}
action malloryTellsAlice (n : Names) {
  require malloryTold = false
  malloryTold := true
  malloryNames := n
}
action aliceOpensMallory {
  require malloryTold = true ∧ (malloryNames ≠ invented ∨ mistake = onlyKeepsQuiet)
  aliceReadsMallory := true
}
action alicePassesMallory {
  require aliceReadsMallory = true ∧ malloryNames ≠ invented
  if mistake ≠ repeatsClaims ∨ claimed = false then
    namedMallory := true
}
-- The news comes by itself and waits for nothing. If it came under a seal like the rest, made by somebody who had heard of it, it would wait for itself.
action daveHears {
  require mistake ≠ newsWaits
  daveKnows := true
}
action daveOpens {
  require plain = true ∨ (named = true ∧ (daveKnows = true ∨ mistake = opensAtOnce))
  daveReads := true
}
action daveOpensMallory {
  require namedMallory = true ∧ (daveKnows = true ∨ mistake = opensAtOnce)
  daveReadsMallory := true
}
-- What he had heard and what he had opened are gone together, and the messages come again. If the two are kept in different places, only the first may go.
action daveIsPutBack {
  require putBack = false
  putBack := true
  daveKnows := false
  if mistake ≠ keepsThePages then
    daveReads := false
    daveReadsMallory := false
}
action bobAsksDave {
  require daveReads = true ∧ daveKnows = false
  bobReads := true
}
action malloryHandsOn {
  require mistake = cheatHandsOn ∧ sent = true
  helped := true
  plain := true
}

-- Dave does not open what Carol sealed when she knew that Bob is out before he knows it too. What Mallory seals again is hers and not Carol's.
safety [SECRET_40] daveReads = false ∨ knewSending = false ∨ daveKnows = true ∨ helped = true
-- What was first sent by somebody who knew that Bob is out never reaches him, also if it was typed before that. Assumed: whoever passes it on is honest.
safety [SECRET_17] bobReads = false ∨ knewSending = false
-- Assumed: Alice and Dave take their turn, and what Carol sends to Alice, what Alice sends to Dave and the news arrive in the end. Then Dave can read what
-- Carol has sent. And he can read what Alice can read of Mallory's, whatever that names and whatever else Mallory claims.
temporal (only := check) [GO_20]
  𝒲ℱ aliceReceives ∧ 𝒲ℱ alicePasses ∧ 𝒲ℱ alicePassesMallory ∧ 𝒲ℱ daveHears ∧ 𝒲ℱ daveOpens ∧ 𝒲ℱ daveOpensMallory →
    □ (⌜ sent = true ⌝ → ◇ ⌜ daveReads = true ⌝) ∧ □ (⌜ aliceReadsMallory = true ⌝ → ◇ ⌜ daveReadsMallory = true ⌝)
#gen_spec

#model_check interpreted {} {mistake := .none} (sequential := true)
#temporal_check [GO_20] interpreted {} {mistake := .none}
set_option veil.violationIsError false in
#model_check interpreted {} {mistake := .opensAtOnce} (sequential := true)
set_option veil.violationIsError false in
#model_check interpreted {} {mistake := .namesWhenTyped} (sequential := true)
set_option veil.violationIsError false in
#model_check interpreted {} {mistake := .sealedWhenTyped} (sequential := true)
set_option veil.violationIsError false in
#temporal_check [GO_20] interpreted {} {mistake := .repeatsClaims}
set_option veil.violationIsError false in
#temporal_check [GO_20] interpreted {} {mistake := .onlyKeepsQuiet}
set_option veil.violationIsError false in
#temporal_check [GO_20] interpreted {} {mistake := .newsWaits}
set_option veil.violationIsError false in
#model_check interpreted {} {mistake := .keepsThePages} (sequential := true)
-- This one is no mistake of the library's. It shows that the assumption is needed. Nobody can prevent it, because Mallory could tell Bob herself.
set_option veil.violationIsError false in
#model_check interpreted {} {mistake := .cheatHandsOn} (sequential := true)
end Seals
