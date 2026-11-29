# For docs/product-backlog.md (phase 590)

## AUTO-HIST-STAGES — add after the H2 sentences ("... within 90 s of the decision.")

H5 is built (phase 590, flag off): the scheduler discards this device's own saved snapshot when the
owner's answer shows it can never be sent or verified as it stands (blocked, superseded, stale; the
pending one with the account changed or too large to install; Resume's "too large to send"). A
blocked one keeps its cancellation until the other snapshot is verified or discarded (phase 547).
Never one that waits or can be resumed, never another device's. With the scheduler driving, the six
states of `race.test.mjs` each end with nothing saved and a Create possible; the two-device deadlock
ends with no one pressing anything.

## AUTO-HIST-DECISIONS — add after the 2026-11-29 answers

*Phase 590 builds the automatic discard ruling* ("good default, go with that"), with the flag off.
Not built from its wording: "definitely refused" (a single-device account's Resume refused because
its own snapshot holds writing the service did not accept, phase 571, stays parked). One thing for
the producer's saved step, still open: if the producer clears its saved step once the service holds
its snapshot as waiting, the owner's answer no longer says that the pending snapshot is this
device's (`saved` is gone), so automation can no longer discard its own pending snapshot once the
account changes or it is too large to install. Whoever builds that step keeps a way for the answer
to say so, or that case waits for a person again.

## New: AUTO-HIST-DISCARD-LEFT — what phase 590 found and left

- A blocked snapshot is discarded even when the snapshot blocking it is stale and so may later be
  discarded instead; this device's would then have been sendable. The cost is one more Create.
- Between the inspection that decides a discard and the discard itself, the other device can
  discard its snapshot. A hint ends a paused turn first, so only a notification that has not arrived
  yet leaves the window; the owner's Discard then cancels a snapshot that had become sendable. The
  cost is one more Create; nothing a person can use is lost.
- An automatic discard is silent: the History section shows only the page's own commands. A status
  line (H6) would show it. Any sentence is the operator's to approve.
- Another device's stale proposal is never discarded automatically. If its producer is gone (for
  example removed, which is what made it stale), it stays until a person presses Discard, and no
  device can create meanwhile.
