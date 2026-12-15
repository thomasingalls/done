import Veil

/- One contested turn. Use once at dispatch, or independently at owner
   admission of returned work. Pending requests stay pending until granted.
   Fresh work may arrive immediately, intermittently or never. -/
veil module Turns

param alternate : Bool
param eraseOther : Bool
param reservable : Bool
enum Lane = {vacant, upload, download}
individual active : Lane
individual lastGrant : Lane
individual sendDue : Bool
individual readDue : Bool
individual available : Bool

#gen_state
after_init {
  active := vacant
  lastGrant := download
  sendDue := false
  readDue := false
  available := false
}

action needSend {
  require sendDue = false ∧ active ≠ upload
  sendDue := true
}

action needRead {
  require readDue = false ∧ active ≠ download
  readDue := true
}

action offer {
  require available = false ∧ active = vacant
  available := true
}

-- Another consumer may win even if credit was observed.
action takeElsewhere {
  require available = true
  require reservable = false ∨ (sendDue = false ∧ readDue = false)
  available := false
}

action chooseTurn {
  require available = true ∧ active = vacant ∧ (sendDue = true ∨ readDue = true)
  if sendDue = true ∧ (readDue = false ∨ alternate = false ∨ lastGrant ≠ upload) then
    active := upload
    lastGrant := upload
    sendDue := false
    if eraseOther = true then
      readDue := false
  else
    active := download
    lastGrant := download
    readDue := false
  available := false
}

-- A turn ending includes timeout or a refusal. It need not advance a prefix.
action finish {
  require active ≠ vacant
  active := vacant
}

-- Explicitly allow perpetual unrelated activity or an idle event loop.
action tick {
  active := active
}

temporal (only := check) [bothTurns]
  𝒲ℱ offer ∧ 𝒲ℱ chooseTurn ∧ 𝒲ℱ finish →
    (□ (⌜ sendDue = true ⌝ → ◇ ⌜ active = upload ⌝)) ∧
    (□ (⌜ readDue = true ⌝ → ◇ ⌜ active = download ⌝))

temporal (only := check) [withoutOffer]
  𝒲ℱ chooseTurn ∧ 𝒲ℱ finish → □ (⌜ readDue = true ⌝ → ◇ ⌜ active = download ⌝)

temporal (only := check) [withoutDispatch]
  𝒲ℱ offer ∧ 𝒲ℱ finish → □ (⌜ readDue = true ⌝ → ◇ ⌜ active = download ⌝)

temporal (only := check) [withoutSettlement]
  𝒲ℱ offer ∧ 𝒲ℱ chooseTurn → □ (⌜ readDue = true ⌝ → ◇ ⌜ active = download ⌝)

temporal (only := check) [strongDispatch]
  𝒲ℱ offer ∧ 𝒮ℱ chooseTurn ∧ 𝒲ℱ finish →
    (□ (⌜ sendDue = true ⌝ → ◇ ⌜ active = upload ⌝)) ∧
    (□ (⌜ readDue = true ⌝ → ◇ ⌜ active = download ⌝))

-- Deliberate negative. Exhibit a fair run serving both lanes indefinitely.
temporal (only := check) [noBusyRun]
  𝒲ℱ offer ∧ 𝒲ℱ chooseTurn ∧ 𝒲ℱ finish →
    ¬ ((□ ◇ ⌜ active = upload ⌝) ∧ (□ ◇ ⌜ active = download ⌝))

#gen_spec

#temporal_check [bothTurns] interpreted { eraseOther := false, alternate := true, reservable := true }
set_option veil.violationIsError false in
#temporal_check [bothTurns] interpreted { eraseOther := false, alternate := false, reservable := true }
set_option veil.violationIsError false in
#temporal_check [bothTurns] interpreted { eraseOther := false, alternate := true, reservable := false }
#temporal_check [strongDispatch] interpreted { eraseOther := false, alternate := true, reservable := false }
set_option veil.violationIsError false in
#temporal_check [bothTurns] interpreted { eraseOther := true, alternate := true, reservable := true }
set_option veil.violationIsError false in
#temporal_check [withoutOffer] interpreted { eraseOther := false, alternate := true, reservable := true }
set_option veil.violationIsError false in
#temporal_check [withoutDispatch] interpreted { eraseOther := false, alternate := true, reservable := true }
set_option veil.violationIsError false in
#temporal_check [withoutSettlement] interpreted { eraseOther := false, alternate := true, reservable := true }
set_option veil.violationIsError false in
#temporal_check [noBusyRun] interpreted { eraseOther := false, alternate := true, reservable := true }
end Turns
