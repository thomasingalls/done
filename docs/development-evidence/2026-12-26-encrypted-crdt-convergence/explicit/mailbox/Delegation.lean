import Veil
veil module Revise
enum AuthMode = {recheck, cache, ignore}
immutable individual policy : AuthMode
individual revoked : Bool
individual delegated : Bool
individual offered : Bool
individual effective : Bool
individual dirty : Bool
individual unrelated : Bool
#gen_state
after_init {
 revoked := false
 delegated := false
 offered := false
 effective := false
 dirty := false
 unrelated := false
}
action revoke {
 require revoked = false
 revoked := true
 if policy ≠ cache then
   effective := false
   dirty := true
}
action grantChild {
 require delegated = false
 delegated := true
 dirty := true
}
action send {
 require offered = false
 offered := true
 dirty := true
}
action decideChild {
 require dirty = true
 dirty := false
 if delegated = true ∧ offered = true ∧ (revoked = false ∨ policy = ignore) then
   effective := true
 else
   effective := false
}
action other {
 unrelated := true
}
safety [permission] effective = false ∨ (delegated = true ∧ offered = true ∧ revoked = false)
temporal (only := check) [decided]
 𝒲ℱ decideChild → □ (⌜ delegated = true ∧ offered = true ⌝ → ◇ ⌜ effective = true ∨ revoked = true ⌝)
temporal (only := check) [fairOther]
 𝒲ℱ other → ◇ ⌜ unrelated = true ⌝
#gen_spec
#model_check interpreted {} {policy := .recheck} (sequential := true)
#temporal_check [decided] [fairOther] interpreted {} {policy := .recheck}
set_option veil.violationIsError false in
#model_check interpreted {} {policy := .cache} (sequential := true)
set_option veil.violationIsError false in
#model_check interpreted {} {policy := .ignore} (sequential := true)
