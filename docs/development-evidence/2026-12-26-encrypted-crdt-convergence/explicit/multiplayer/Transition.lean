import Veil
/- A local operation, a service position, and a delayed dependency.
   A withdrawal closes the publisher's old prefix at zero or one.
   It can occur before or after an acceptance or before its delivery.
   Another writer can continue without either receipt or permission. -/
veil module Transition
enum Policy = {checked, latest, stale, drop, global}
enum Result = {noneYet, waiting, applied, denied}
immutable individual policy : Policy
individual closed : Bool
individual saved : Bool
individual issued : Bool
individual early : Bool
individual available : Bool
individual result : Result
individual other : Result
#gen_state
after_init {
  closed := false
  saved := true
  issued := false
  early := false
  available := false
  result := noneYet
  other := waiting
}
-- Deliberately allow an out-of-cut receipt. The receiver has an
-- independent authority cut. A receipt alone cannot override it.
action issue {
  require issued = false
  issued := true
  if closed = false then early := true
}
action revoke {
  require closed = false
  closed := true
  if policy = drop then saved := false
}
action receive {
  require issued = true ∧ result = noneYet
  result := waiting
}
action dependency {
  require available = false
  available := true
}
action decide {
  require result = waiting ∧ available = true
  if (policy = latest ∧ closed = false) ∨ (policy ≠ latest ∧ early = true) ∨ policy = stale then
    result := applied
  else
    result := denied
}
action nextWriter {
  require other = waiting ∧ (policy ≠ global ∨ result = applied)
  other := applied
}
action stall {
  saved := saved
}
safety [permission] result ≠ applied ∨ (early = true ∧ available = true)
safety [history] result ≠ denied ∨ early = false
safety [preserved] saved = true
temporal (only := check) [eventual]
  𝒲ℱ decide → □ (⌜ result = waiting ∧ available = true ⌝ →
    ◇ ⌜ result = applied ∨ result = denied ⌝)
temporal (only := check) [isolated]
  𝒲ℱ nextWriter → ◇ ⌜ other = applied ⌝
temporal (only := check) [noJustice]
  □ (⌜ result = waiting ∧ available = true ⌝ → ◇ ⌜ result = applied ∨ result = denied ⌝)
temporal (only := check) [noEvidence]
  𝒲ℱ decide → □ (⌜ result = waiting ∧ early = true ⌝ → ◇ ⌜ result = applied ⌝)
#gen_spec
#model_check interpreted {} {policy := .checked} (sequential := true)
#temporal_check [eventual] [isolated] interpreted {} {policy := .checked}
set_option veil.violationIsError false in
#model_check interpreted {} {policy := .latest} (sequential := true)
set_option veil.violationIsError false in
#model_check interpreted {} {policy := .stale} (sequential := true)
set_option veil.violationIsError false in
#model_check interpreted {} {policy := .drop} (sequential := true)
set_option veil.violationIsError false in
#temporal_check [isolated] interpreted {} {policy := .global}
set_option veil.violationIsError false in
#temporal_check [noJustice] interpreted {} {policy := .checked}
set_option veil.violationIsError false in
#temporal_check [noEvidence] interpreted {} {policy := .checked}
