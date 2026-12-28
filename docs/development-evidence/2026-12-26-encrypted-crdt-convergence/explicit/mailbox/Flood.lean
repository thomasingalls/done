import Veil
veil module Flood
enum Plan = {reserved, global}
immutable individual policy : Plan
individual busy : Bool
individual queued : Bool
individual done : Bool
individual dependency : Bool
#gen_state
after_init {
  busy := false
  queued := false
  done := false
  dependency := false
}
action noisy {
  busy := true
}
action dependencyArrives {
  dependency := true
}
action offer {
  require queued = false ∧ done = false ∧ (policy = reserved ∨ busy = false)
  queued := true
}
action serve {
  require queued = true ∧ dependency = true
  done := true
  queued := false
}
safety [safe] done = false ∨ dependency = true
temporal (only := check) [eventual]
  𝒲ℱ offer → 𝒲ℱ serve → (◇ ⌜ dependency = true ⌝ → ◇ ⌜ done = true ⌝)
temporal (only := check) [noTurn]
  𝒲ℱ offer → (◇ ⌜ dependency = true ⌝ → ◇ ⌜ done = true ⌝)
temporal (only := check) [noParent]
  𝒲ℱ offer → 𝒲ℱ serve → ◇ ⌜ done = true ⌝
#gen_spec
#model_check interpreted {} {policy := .reserved} (sequential := true)
#temporal_check [eventual] interpreted {} {policy := .reserved}
set_option veil.violationIsError false in
#temporal_check [eventual] interpreted {} {policy := .global}
set_option veil.violationIsError false in
#temporal_check [noTurn] interpreted {} {policy := .reserved}
set_option veil.violationIsError false in
#temporal_check [noParent] interpreted {} {policy := .reserved}
