import Veil

/- The original of ! depends on one of two letters. The two versions of !
   have identical immediate bytes, publisher and occurrence. A delete at C1
   binds the whole origin of !. A2 reuses A1's slot after a restore.
   D1 can progress without A, B or C. Inputs are authenticated per position. -/
veil module Branches
enum Change = {intact, arrivalWins, shallow, skip, double, park}
enum Root = {absent, original, restored}
enum Stage = {missing, waiting, admitted, disputed}
immutable individual change : Change

individual chosen : Root
individual sawA2 : Bool
individual parent : Root
individual child : Stage
individual basis : Root
individual removal : Stage
individual again : Bool
individual effects : Nat
individual later : Stage
individual other : Stage

#gen_state
after_init {
  chosen := absent
  sawA2 := false
  parent := absent
  child := missing
  basis := absent
  removal := missing
  again := false
  effects := 0
  later := missing
  other := missing
}

action first {
  require chosen = absent
  chosen := original
}
action sibling {
  require sawA2 = false
  sawA2 := true
  if change = arrivalWins ∧ chosen = absent then
    chosen := restored
}
-- Independent author observations. Either may have seen a losing history.
action seeChild (p : Root) {
  require child = missing ∧ p ≠ absent
  parent := p
  child := waiting
}
action seeDelete (p : Root) {
  require removal = missing ∧ p ≠ absent
  basis := p
  removal := waiting
}
action retry {
  require removal ≠ missing ∧ again = false
  again := true
  if change = double ∧ removal = admitted then
    removal := waiting
}
action seeLater {
  require later = missing
  later := waiting
}
action seeOther {
  require other = missing
  other := waiting
}

action link {
  require child = waiting ∧ chosen ≠ absent
  if parent = chosen then
    child := admitted
  else
    child := disputed
}
action erase {
  require removal = waiting ∧ child = admitted ∧ change ≠ park
  if parent = basis ∨ change = shallow then
    removal := admitted
    effects := effects + 1
  else
    removal := disputed
}
action advance {
  require later = waiting ∧ (removal = admitted ∨ (change = skip ∧ removal = disputed))
  later := admitted
}
action independent {
  require other = waiting
  other := admitted
}
action busy {
  again := again
}

safety [priority] chosen ≠ restored
safety [bound] child ≠ admitted ∨ (chosen = parent ∧ parent ≠ absent)
safety [target] effects = 0 ∨ (child = admitted ∧ parent = basis)
safety [atMostOnce] effects ≤ 1
safety [keepPrefix] later ≠ admitted ∨ removal = admitted
safety [noGuess] child = admitted ∨ removal = waiting ∨ removal = missing

temporal (only := check) [goodChain]
  𝒲ℱ link ∧ 𝒲ℱ erase ∧ 𝒲ℱ advance →
    □ (⌜ chosen = original ∧ parent = original ∧ basis = original ∧ later ≠ missing ⌝ →
       ◇ ⌜ later = admitted ∧ effects = 1 ⌝)
temporal (only := check) [otherBranch]
  𝒲ℱ link ∧ 𝒲ℱ erase →
    □ (⌜ chosen = original ∧ parent = original ∧ basis = restored ⌝ →
       ◇ ⌜ removal = disputed ∧ effects = 0 ⌝)
temporal (only := check) [badChild]
  𝒲ℱ link →
    □ (⌜ chosen = original ∧ parent = restored ⌝ → ◇ ⌜ child = disputed ⌝)
temporal (only := check) [otherTurns]
  𝒲ℱ independent → □ (⌜ other = waiting ⌝ → ◇ ⌜ other = admitted ⌝)
temporal (only := check) [noTurn]
  □ (⌜ child = admitted ∧ basis = original ⌝ → ◇ ⌜ effects = 1 ⌝)
-- Deliberately false. Demand a trace of useful work with a real dispute.
temporal (only := check) [noExample]
  □ ¬ ⌜ removal = disputed ∧ later = waiting ∧ other = admitted ∧ sawA2 = true ⌝
#gen_spec

#model_check interpreted {} {change := .intact} (sequential := true)
#temporal_check [goodChain] [otherBranch] [badChild] [otherTurns] interpreted {} {change := .intact}
set_option veil.violationIsError false in
#model_check interpreted {} {change := .arrivalWins} (sequential := true)
set_option veil.violationIsError false in
#model_check interpreted {} {change := .shallow} (sequential := true)
set_option veil.violationIsError false in
#model_check interpreted {} {change := .skip} (sequential := true)
set_option veil.violationIsError false in
#model_check interpreted {} {change := .double} (sequential := true)
set_option veil.violationIsError false in
#temporal_check [goodChain] interpreted {} {change := .park}
set_option veil.violationIsError false in
#temporal_check [noTurn] interpreted {} {change := .intact}
set_option veil.violationIsError false in
#temporal_check [noExample] interpreted {} {change := .intact}
