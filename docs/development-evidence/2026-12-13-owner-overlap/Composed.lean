import Veil

/- Saturated, healthy flows. A completed lane is immediately due again. A
   dispatcher chooses fairly between free lanes. Each pass gets at most one
   network request. Window registration can lag the owner's durable commit. -/
veil module Composed

param singlePair : Bool
param blanket : Bool
param continuation : Bool
enum Outgoing = {sendDue, requested, attached, flushing, prepared, submitting, returned}
enum Incoming = {readDue, fetching, received, staged, registered, queued, finishing, applied}
individual outbound : Outgoing
individual inbound : Incoming
individual paired : Bool
individual lastSend : Bool
individual lastStoredSend : Bool

#gen_state

after_init {
  outbound := sendDue
  inbound := readDue
  paired := false
  lastSend := true
  lastStoredSend := true
}

ghost relation promoting :=
  inbound = staged ∨ inbound = registered ∨ inbound = queued ∨
  inbound = finishing ∨ inbound = applied
ghost relation canStartSend :=
  outbound = sendDue ∧ (inbound = readDue ∨ (inbound = fetching ∧ paired = false) ∨ singlePair = false)
ghost relation canStartRead :=
  inbound = readDue ∧ (outbound = sendDue ∨ singlePair = false)

-- Availability for this local grant is retained, as in phase 848.
action dispatch {
  require ¬ promoting ∧ (canStartSend ∨ canStartRead)
  if canStartSend ∧ (¬ canStartRead ∨ lastSend = false) then
    outbound := requested
    if inbound = fetching then
      paired := true
    lastSend := true
  else
    inbound := fetching
    paired := false
    lastSend := false
}

-- Durability is requested outside the owner. A registered page makes the
-- barrier wait outside the FIFO. A flush already in it precedes the page.
action postFlush {
  require outbound = requested ∧ (continuation = true ∨ ¬ promoting ∨ inbound = staged)
  if promoting ∧ inbound ≠ staged then
    outbound := attached
  else
    outbound := flushing
}

action readReturns {
  require inbound = fetching
  inbound := received
}
action submitReturns {
  require outbound = submitting
  outbound := returned
}

ghost relation ownerForSend :=
  (outbound = flushing ∧ (blanket = false ∨ ¬ promoting)) ∨
  ((outbound = prepared ∨ outbound = returned) ∧ ¬ promoting)

-- One shared owner. Alternation on contested storage turns is separate
-- from granting a lane. No transport or barrier holds the owner's tail.
action owner {
  require ownerForSend ∨ inbound = received
  if inbound = received ∧ (¬ ownerForSend ∨ lastStoredSend = true) then
    inbound := staged
    lastStoredSend := false
  else
    if outbound = flushing then
      outbound := prepared
    else
      if outbound = prepared then
        outbound := submitting
      else
        outbound := sendDue
    lastStoredSend := true
}

-- The Window cannot take the FIFO head away from an earlier flush.
action promote {
  require promoting ∧ (inbound ≠ queued ∨ outbound ≠ flushing)
  if inbound = staged then
    inbound := registered
  else
    if inbound = registered then
      inbound := queued
    else
      if inbound = queued then
        inbound := finishing
      else
        if inbound = finishing then
          inbound := applied
        else
          -- The attached promise continues before a later Window message.
          if outbound = attached then
            outbound := flushing
          inbound := readDue
}

action tick {
  inbound := inbound
}

safety [priorFlush] outbound = flushing → (inbound ≠ finishing ∧ inbound ≠ applied)

temporal (only := check) [service]
  𝒲ℱ dispatch ∧ 𝒲ℱ postFlush ∧ 𝒲ℱ owner ∧ 𝒲ℱ promote ∧
  𝒲ℱ readReturns ∧ 𝒲ℱ submitReturns →
    (□ ◇ ⌜ outbound = submitting ⌝) ∧ (□ ◇ ⌜ inbound = applied ⌝)

-- These two deliberate negatives demand actual witnesses.
temporal (only := check) [neverOverlap]
  □ ¬ ⌜ outbound = submitting ∧ inbound = fetching ⌝
temporal (only := check) [neverBothQueued]
  □ ¬ ⌜ outbound = flushing ∧ inbound = queued ⌝

#gen_spec

#model_check interpreted { continuation := true, singlePair := true, blanket := false } {} (sequential := true)
#temporal_check [service] interpreted { continuation := true, singlePair := true, blanket := false }
set_option veil.violationIsError false in
#temporal_check [service] interpreted { continuation := false, singlePair := false, blanket := false }
#temporal_check [service] interpreted { continuation := true, singlePair := false, blanket := false }
#temporal_check [service] interpreted { continuation := false, singlePair := true, blanket := false }
set_option veil.violationIsError false in
#temporal_check [service] interpreted { continuation := true, singlePair := true, blanket := true }
set_option veil.violationIsError false in
#temporal_check [neverOverlap] interpreted { continuation := true, singlePair := true, blanket := false }
set_option veil.violationIsError false in
#temporal_check [neverBothQueued] interpreted { continuation := true, singlePair := true, blanket := false }

end Composed
