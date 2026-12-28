import Veil
veil module Revision
enum Policy = {checked, stale, shared}
immutable individual policy : Policy
individual withdrawn : Bool
individual visible : Bool
individual dirty : Bool
individual staged : Bool
individual settled : Bool
#gen_state
after_init {
 withdrawn := false
 visible := true
 dirty := false
 staged := false
 settled := false
}
action start {
 require dirty = true ∧ staged = false
 staged := true
}
action withdraw {
 require withdrawn = false
 withdrawn := true
 if policy ≠ stale then
   visible := false
   dirty := true
}
action noisy {
 if policy = shared ∧ dirty = true then
   staged := false
}
action finish {
 require staged = true
 staged := false
 dirty := false
 settled := true
}
safety [hidden] withdrawn = false ∨ visible = false
temporal (only := check) [drains]
  𝒲ℱ start → 𝒲ℱ finish → □ (⌜ withdrawn = true ⌝ → ◇ ⌜ settled = true ⌝)
temporal (only := check) [unfair]
  𝒲ℱ start → □ (⌜ withdrawn = true ⌝ → ◇ ⌜ settled = true ⌝)
#gen_spec
#model_check interpreted {} {policy := .checked} (sequential := true)
#temporal_check [drains] interpreted {} {policy := .checked}
set_option veil.violationIsError false in
#model_check interpreted {} {policy := .stale} (sequential := true)
set_option veil.violationIsError false in
#temporal_check [drains] interpreted {} {policy := .shared}
set_option veil.violationIsError false in
#temporal_check [unfair] interpreted {} {policy := .checked}
