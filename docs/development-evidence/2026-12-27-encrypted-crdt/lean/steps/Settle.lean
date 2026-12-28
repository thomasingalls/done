import Veil

/-- How many of four signatures are for Dana, leaving out the one that was missed. `0` means that none was missed. -/
def forDana (a b c d : Bool) (missed : Fin 5) : Nat :=
  (a && missed != 1).toNat + (b && missed != 2).toNat + (c && missed != 3).toNat + (d && missed != 4).toNat

/- Dana and Dave want one seat, or two invitations cannot both go through. Four people decide, and three signatures settle
   it, so one of the four may be silent for good. The relay first showed Dana's to two of them and Dave's to the others.
   Dave's phone is in a lake, so no step here is his. -/
veil module Settle
enum Mistake = {none, waitsForDave, givesUp, newRule, forgets, firstForEver, loserWaits, bothFall}
immutable individual mistake : Mistake

-- Whether each of the four has signed for Dana. If not, it has signed for Dave.
individual dana1 : Bool
individual dana2 : Bool
individual dana3 : Bool
individual dana4 : Bool
-- Who was told yes, and who was told no.
individual danaYes : Bool
individual daveYes : Bool
individual danaNo : Bool
individual daveNo : Bool
#gen_state

after_init {
  dana1 := true
  dana2 := true
  dana3 := false
  dana4 := false
  danaYes := false
  daveYes := false
  danaNo := false
  daveNo := false
}
-- Each signs again for the side with most signatures among those it heard. An even split goes to Dana, by a rule fixed
-- beforehand. One that "missed itself" heard too little, and stays.
procedure signAgain (m1 : Fin 5) (m2 : Fin 5) (m3 : Fin 5) (m4 : Fin 5) {
  let next1 := if m1 = 1 then dana1 else decide (forDana dana1 dana2 dana3 dana4 m1 ≥ 2)
  let next2 := if m2 = 2 then dana2 else decide (forDana dana1 dana2 dana3 dana4 m2 ≥ 2)
  let next3 := if m3 = 3 then dana3 else decide (forDana dana1 dana2 dana3 dana4 m3 ≥ 2)
  let next4 := if m4 = 4 then dana4 else decide (forDana dana1 dana2 dana3 dana4 m4 ≥ 2)
  if mistake ≠ firstForEver then
    dana1 := next1
    dana2 := next2
    if mistake ≠ waitsForDave then
      dana3 := next3
      dana4 := next4
}
-- The relay picks whom each of them misses. A signature that comes later than its own exchange is left aside.
action exchange (m1 : Fin 5) (m2 : Fin 5) (m3 : Fin 5) (m4 : Fin 5) {
  signAgain m1 m2 m3 m4
}
-- Everyone who takes part hears the same ones. One may be silent, and it may be the same one every time.
action evenExchange (silent : Fin 5) {
  if mistake = bothFall ∧ silent = 0 ∧ forDana dana1 dana2 dana3 dana4 0 = 2 then
    danaNo := true
    daveNo := true
  else
    signAgain silent silent silent silent
}
action danaWins {
  require danaYes = false
  require forDana dana1 dana2 dana3 dana4 0 ≥ (if mistake = newRule then 2 else 3) ∨ mistake = givesUp
  danaYes := true
  if mistake ≠ loserWaits then
    daveNo := true
}
action daveWins {
  require daveYes = false
  require forDana dana1 dana2 dana3 dana4 0 ≤ (if mistake = newRule then 2 else 1)
  daveYes := true
  if mistake ≠ loserWaits then
    danaNo := true
}
-- One of those that signed for Dave at first restarts.
action restart {
  if mistake = forgets then
    dana3 := false
}

safety [oneWinner] danaYes = false ∨ daveYes = false
-- Assumed: again and again there is an exchange in which everyone who takes part hears the same ones, and whoever can see
-- three signatures says so. Dave's claim wins, or three signatures against it are on record. Nothing less turns it down.
temporal (only := check) [CLAIM_4]
  𝒲ℱ evenExchange ∧ 𝒲ℱ daveWins →
    ◇ ⌜ daveYes = true ∨ forDana dana1 dana2 dana3 dana4 0 ≥ 3 ⌝ ∧
    □ ⌜ daveNo = false ∨ forDana dana1 dana2 dana3 dana4 0 ≥ 3 ⌝
temporal (only := check) [CLAIM_6]
  𝒲ℱ evenExchange ∧ 𝒲ℱ danaWins ∧ 𝒲ℱ daveWins → ◇ ⌜ danaYes = true ∨ daveYes = true ⌝
temporal (only := check) [RIGHTS_28]
  𝒲ℱ evenExchange ∧ 𝒲ℱ danaWins ∧ 𝒲ℱ daveWins →
    ◇ ⌜ (danaYes = true ∨ danaNo = true) ∧ (daveYes = true ∨ daveNo = true) ⌝
-- The same without that assumption. It fails, as row 20 of the limits says it must.
temporal (only := check) [neverEven]
  𝒲ℱ exchange ∧ 𝒲ℱ danaWins ∧ 𝒲ℱ daveWins → ◇ ⌜ danaYes = true ∨ daveYes = true ⌝
#gen_spec

#model_check interpreted {} {mistake := .none} (sequential := true)
#temporal_check [CLAIM_4] [CLAIM_6] [RIGHTS_28] interpreted {} {mistake := .none}
set_option veil.violationIsError false in
#model_check interpreted {} {mistake := .forgets} (sequential := true)
set_option veil.violationIsError false in
#temporal_check [CLAIM_4] interpreted {} {mistake := .waitsForDave}
set_option veil.violationIsError false in
#temporal_check [CLAIM_4] interpreted {} {mistake := .givesUp}
set_option veil.violationIsError false in
#temporal_check [CLAIM_4] interpreted {} {mistake := .newRule}
set_option veil.violationIsError false in
#temporal_check [CLAIM_6] interpreted {} {mistake := .firstForEver}
set_option veil.violationIsError false in
#temporal_check [CLAIM_6] interpreted {} {mistake := .bothFall}
set_option veil.violationIsError false in
#temporal_check [RIGHTS_28] interpreted {} {mistake := .firstForEver}
set_option veil.violationIsError false in
#temporal_check [RIGHTS_28] interpreted {} {mistake := .loserWaits}
set_option veil.violationIsError false in
#temporal_check [neverEven] interpreted {} {mistake := .none}
end Settle
