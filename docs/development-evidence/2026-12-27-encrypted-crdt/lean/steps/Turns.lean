import Veil

/- Alice is online only in the mornings and Bob only in the evenings. All they share is a store that is slow and
   sometimes gives no answer. Each has written one edit, and the device of either may shorten a history that is too long. -/
veil module Turns
enum Mistake = {none, bothOnline, looksOnce, staysStopped, stopsAtSilence}
immutable individual mistake : Mistake
enum Person = {alice, bob}
enum Job = {resting, working, tooLate, stopped}

individual online : Person
-- For each author's edit: the store has it, the store shows it, the other person has it, or has given up looking.
relation stored : Person → Bool
relation shown : Person → Bool
relation read : Person → Bool
relation skipped : Person → Bool
-- Whether the history needs shortening, and how far each device has got with that.
individual tooLong : Bool
function job : Person → Job
#gen_state

after_init {
  online := alice
  stored P := false
  shown P := false
  read P := false
  skipped P := false
  tooLong := true
  job P := resting
}
action changeOver {
  online := if online = alice then bob else alice
}
action send (author : Person) {
  require online = author ∧ stored author = false ∧ mistake ≠ bothOnline
  stored author := true
}
action storeShows (author : Person) {
  require stored author = true ∧ shown author = false
  shown author := true
}
action fetch (author : Person) {
  require online ≠ author ∧ shown author = true ∧ read author = false ∧ skipped author = false
  read author := true
}
-- The other person looks before the store shows it.
action findNothing (author : Person) {
  require online ≠ author ∧ stored author = true ∧ shown author = false
  if mistake = looksOnce then
    skipped author := true
}
action writeMore {
  require tooLong = false
  tooLong := true
}
action startWork (p : Person) {
  require online = p ∧ tooLong = true ∧ job p = resting
  job p := working
}
-- The first to save wins. A device that began from the same history is too late.
action save (p : Person) {
  require online = p ∧ job p = working
  tooLong := false
  job Q := if Q = p then resting else if job Q = working then tooLate else job Q
}
action giveWay (p : Person) {
  require online = p ∧ job p = tooLate
  job p := if mistake = staysStopped then stopped else resting
}
-- The store cannot be reached, and nothing was saved.
action noAnswer (p : Person) {
  require online = p ∧ job p = working
  if mistake = stopsAtSilence then
    job p := stopped
}
-- It was saved and the device never hears so. Its next try comes too late.
action loseAnswer (p : Person) {
  require online = p ∧ job p = working
  tooLong := false
  job Q := if job Q = working then tooLate else job Q
  if mistake = stopsAtSilence then
    job p := stopped
}
action restart (p : Person) {
  job p := resting
}

-- Assumed: both are online again and again, the store shows in the end what it has,
-- and a step that keeps becoming possible is taken in the end.
temporal (only := check) [GO_10]
  𝒲ℱ changeOver ∧ (∀ p : Person, 𝒮ℱ (send p)) ∧ (∀ p : Person, 𝒲ℱ (storeShows p)) ∧ (∀ p : Person, 𝒮ℱ (fetch p)) →
    ◇ ⌜ ∀ p : Person, read p = true ⌝
-- Assumed: Bob is online again and again, and his steps that keep becoming possible are taken in the end.
-- Nothing is assumed of Alice's device, and nobody has to restart Bob's.
temporal (only := check) [GO_22]
  𝒲ℱ changeOver ∧ 𝒮ℱ (startWork bob) ∧ 𝒮ℱ (save bob) ∧ 𝒮ℱ (giveWay bob) →
    □ (⌜ tooLong = true ⌝ → ◇ ⌜ tooLong = false ⌝)
#gen_spec

#temporal_check [GO_10] [GO_22] interpreted {} {mistake := .none}
set_option veil.violationIsError false in
#temporal_check [GO_10] interpreted {} {mistake := .bothOnline}
set_option veil.violationIsError false in
#temporal_check [GO_10] interpreted {} {mistake := .looksOnce}
set_option veil.violationIsError false in
#temporal_check [GO_22] interpreted {} {mistake := .staysStopped}
set_option veil.violationIsError false in
#temporal_check [GO_22] interpreted {} {mistake := .stopsAtSilence}
end Turns
