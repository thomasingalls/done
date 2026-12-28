import Veil

/- One offered operation, a second unrelated publisher, and two
   current assignments of the same two immutable names. The target
   is the first name, which used to be at the first address. -/
veil module Basis
enum Policy = {checked, stale, forget, skip, obstruct}
immutable individual policy : Policy
individual evidence : Bool
individual swapped : Bool
individual done : Bool
individual prepared : Bool
individual cachedRight : Bool
individual selectedRight : Bool
individual targetRightAtCommit : Bool
individual advanced : Bool
individual independent : Bool
#gen_state
after_init {
  evidence := false
  swapped := false
  done := false
  prepared := false
  cachedRight := false
  selectedRight := false
  targetRightAtCommit := false
  advanced := false
  independent := false
}

-- Delivery is possible, never assumed for isolation or safety.
action supply {
  require evidence = false
  evidence := true
}
action unrelatedReplacement {
  if swapped = true then
    swapped := false
  else
    swapped := true
  if policy = forget then
    evidence := false
    prepared := false
}
action prepare {
  require evidence = true ∧ prepared = false ∧ done = false
  cachedRight := swapped
  prepared := true
}
action commit {
  require prepared = true ∧ done = false
  targetRightAtCommit := swapped
  if policy = stale then
    selectedRight := cachedRight
  else
    selectedRight := swapped
  done := true
  advanced := true
}
action overlook {
  require policy = skip ∧ done = false
  advanced := true
}
action other {
  require independent = false ∧ (policy ≠ obstruct ∨ done = true)
  independent := true
}
action busy {
  done := done
}
safety [exact] done = false ∨ selectedRight = targetRightAtCommit
safety [position] advanced = false ∨ done = true
temporal (only := check) [onceSupplied]
  𝒲ℱ prepare ∧ 𝒲ℱ commit → □ (⌜ evidence = true ⌝ → ◇ ⌜ done = true ⌝)
temporal (only := check) [resupply]
  𝒲ℱ supply ∧ 𝒲ℱ prepare ∧ 𝒲ℱ commit → ◇ ⌜ done = true ⌝
temporal (only := check) [unrelated]
  𝒲ℱ other → ◇ ⌜ independent = true ⌝
temporal (only := check) [withoutSupply]
  𝒲ℱ prepare ∧ 𝒲ℱ commit → ◇ ⌜ done = true ⌝
temporal (only := check) [withoutTurn]
  𝒲ℱ prepare → □ (⌜ evidence = true ⌝ → ◇ ⌜ done = true ⌝)
#gen_spec
#model_check interpreted {} {policy := .checked} (sequential := true)
#temporal_check [onceSupplied] [unrelated] [resupply] interpreted {} {policy := .checked}
set_option veil.violationIsError false in
#model_check interpreted {} {policy := .stale} (sequential := true)
set_option veil.violationIsError false in
#model_check interpreted {} {policy := .skip} (sequential := true)
set_option veil.violationIsError false in
#temporal_check [resupply] interpreted {} {policy := .forget}
set_option veil.violationIsError false in
#temporal_check [unrelated] interpreted {} {policy := .obstruct}
set_option veil.violationIsError false in
#temporal_check [withoutSupply] interpreted {} {policy := .checked}
set_option veil.violationIsError false in
#temporal_check [withoutTurn] interpreted {} {policy := .checked}
