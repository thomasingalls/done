# Phase 591 — backlog text

## HIST-INSTALL-HOLDS-WRITING (append to the entry)

*Built in [phase 591](development-evidence/2026-11-27-post-release-repair/591-snapshot-install-prepared/README.md),
awaiting the operator's signature* (the coordinating session's decision to build; the operator has
not ruled on the 2026-10-12 scope line). An installation that does not make a reduction due now goes
through the prepared handoff, as a receipt does; one that would (the fold) is redone fenced. In the
short lab scenario (small snapshot), cards after the admission took at most 95 / 111 ms unreduced,
108 / 102 ms reduced and 115 / 117 ms at 50 ms (bounds 145 to 254 ms), where the base took 2,535 /
1,218, 379 / 568 and 2,601 / 938 ms; nothing typed was lost and both devices installed. Typing is
freed; the rest is not:

- **What P leaves.** The install's single storage task still holds the storage queue for its whole
  length, 0.6 to 4.2 s in phase 588 (1,400 to 17,000 saved records; almost all of it the full
  readback after the commit). Sync waits both ways meanwhile, and so do journal flushes, so cards
  reach the other device that much later and the page is "durable" later; nothing typed waits to
  show. Shortening that needs the readback to extend incrementally over an installation (option I,
  a verification change for review) or devices that reduce (LOCAL-REDUCTION-NO-BOUNDED-START).
- **The fold path stays fenced,** so a reduced device whose snapshot cut lies in retired history
  still holds input for the fenced install, as before (0.6 to 2.1 s measured in phase 588 on reduced
  devices, where none of the runs took the fold path).
- **Not established:** a phone; 150 ms; the gate for a larger snapshot (with 1.22 MB the page waited
  97 / 78 ms for the final apply, but the long cards needed to make it slow every card, even placed
  two days ahead, so the run's idle bound cannot be read).

## CARD-RENDER-LARGE-DAY (append to the entry phase 588 proposed)

*Phase 591:* the slowdown is not only the active day's rendering. With the two 250,000-character
cards two days ahead (not rendered), cards still took 90 to 107 ms at the median from their turn to
the page, against 34 to 35 ms before the cards were added.

## REDUCE-HOLD-RESIDUAL (append to the entry)

*Phase 591:* the history install is no longer a fenced caller except on the fold path; it now holds
the one handoff slot as a prepared flight, so the other fenced callers still meet the busy-handoff
refusal while an install runs, as they do behind any receipt.
