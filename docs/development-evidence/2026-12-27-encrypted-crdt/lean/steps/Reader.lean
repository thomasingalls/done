import Veil

/- One device receives three edits. The second rests on the first. The third is a member's own and rests on nothing.
   The relay may withhold, repeat and reorder, strangers send without end, and the device may restart with things still waiting. -/
veil module Reader
enum Mistake = {none, guesses, restartApplies, repeats, parks, fullHouse, oneRoom}
immutable individual mistake : Mistake

individual here1 : Bool
individual here2 : Bool
individual here3 : Bool
individual on1 : Bool
individual on2 : Bool
individual on3 : Bool
individual effects : Nat
-- Two places for what arrives from outside. One of them is only ever a member's.
individual strangers : Nat
#gen_state

after_init {
  here1 := false
  here2 := false
  here3 := false
  on1 := false
  on2 := false
  on3 := false
  effects := 0
  strangers := 0
}
action deliver1 {
  require mistake ≠ fullHouse ∨ here2 = false
  here1 := true
}
action deliver2 {
  here2 := true
}
action deliver3 {
  require here3 = false ∧ strangers < 2
  here3 := true
}
-- Valid forms from people who may send them. They are never cleared away here.
action flood {
  require strangers < 1 ∨ (mistake = oneRoom ∧ strangers < 2 ∧ here3 = false)
  strangers := strangers + 1
}
-- The first edit may arrive again at any time. Counting stops at two, which is already wrong.
action apply1 {
  require here1 = true ∧ (on1 = false ∨ mistake = repeats) ∧ effects < 2
  on1 := true
  effects := effects + 1
}
action apply2 {
  require here2 = true ∧ on2 = false ∧ mistake ≠ parks ∧ (on1 = true ∨ mistake = guesses)
  on2 := true
}
action apply3 {
  require here3 = true ∧ on3 = false
  on3 := true
}
action restart {
  if mistake = restartApplies ∧ here2 = true then
    on2 := true
}

-- Also after a restart. Also KNOW-15.
safety [KNOW_1] on2 = false ∨ on1 = true
safety [MERGE_4] effects ≤ 1
-- Assumed in all three: a step that stays possible is taken in the end. GO_7 and GO_8 also assume that the relay, or somebody else,
-- brings the edit as long as there is room for it.
temporal (only := check) [GO_2]
  𝒲ℱ apply1 ∧ 𝒲ℱ apply2 → □ (⌜ here1 = true ∧ here2 = true ⌝ → ◇ ⌜ on2 = true ⌝)
temporal (only := check) [GO_7]
  𝒲ℱ deliver1 ∧ 𝒲ℱ apply1 ∧ 𝒲ℱ apply2 → □ (⌜ here2 = true ⌝ → ◇ ⌜ on2 = true ⌝)
temporal (only := check) [GO_8]
  𝒲ℱ deliver3 ∧ 𝒲ℱ apply3 → ◇ ⌜ on3 = true ⌝
-- The same without that assumption, to show that it is needed.
temporal (only := check) [noTurns]
  □ (⌜ here3 = true ⌝ → ◇ ⌜ on3 = true ⌝)
#gen_spec

#model_check interpreted {} {mistake := .none} (sequential := true)
#temporal_check [GO_2] [GO_7] [GO_8] interpreted {} {mistake := .none}
set_option veil.violationIsError false in
#model_check interpreted {} {mistake := .guesses} (sequential := true)
set_option veil.violationIsError false in
#model_check interpreted {} {mistake := .restartApplies} (sequential := true)
set_option veil.violationIsError false in
#model_check interpreted {} {mistake := .repeats} (sequential := true)
set_option veil.violationIsError false in
#temporal_check [GO_2] interpreted {} {mistake := .parks}
set_option veil.violationIsError false in
#temporal_check [GO_7] interpreted {} {mistake := .fullHouse}
set_option veil.violationIsError false in
#temporal_check [GO_8] interpreted {} {mistake := .oneRoom}
set_option veil.violationIsError false in
#temporal_check [noTurns] interpreted {} {mistake := .none}
end Reader
