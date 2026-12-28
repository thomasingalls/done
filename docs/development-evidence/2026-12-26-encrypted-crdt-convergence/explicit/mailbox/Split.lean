import Veil
veil module Split
enum Mode = {hold, sticky, park}
enum BranchView = {empty, a, b}
immutable individual policy : Mode
individual left : BranchView
individual right : BranchView
individual shared : Bool
individual settled : Bool
individual independent : Bool
#gen_state
after_init {
  left := a
  right := b
  shared := false
  settled := false
  independent := false
}
action exchange {
  require shared = false
  shared := true
}
action recompute {
  require shared = true ∧ settled = false
  if policy ≠ sticky then
    left := empty
    right := empty
  settled := true
}
action separate {
  require independent = false ∧ policy ≠ park
  independent := true
}
action stay {
  shared := shared
}
safety [agree] settled = false ∨ left = right
safety [neverInvent] left ≠ b ∧ right ≠ a
temporal (only := check) [eventual]
  𝒲ℱ recompute → □ (⌜ shared = true ⌝ → ◇ ⌜ settled = true ∧ left = right ⌝)
temporal (only := check) [elsewhere]
  𝒲ℱ separate → ◇ ⌜ independent = true ⌝
temporal (only := check) [noNetwork]
  𝒲ℱ recompute → ◇ ⌜ settled = true ⌝
#gen_spec
#model_check interpreted {} {policy := .hold} (sequential := true)
#temporal_check [eventual] [elsewhere] interpreted {} {policy := .hold}
set_option veil.violationIsError false in
#model_check interpreted {} {policy := .sticky} (sequential := true)
set_option veil.violationIsError false in
#temporal_check [elsewhere] interpreted {} {policy := .park}
set_option veil.violationIsError false in
#temporal_check [noNetwork] interpreted {} {policy := .hold}
