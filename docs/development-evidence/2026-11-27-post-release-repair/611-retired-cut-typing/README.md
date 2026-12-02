# Phase 611 — Typing during a verified installation on a physically reduced Account

**Stopping point.** The phase 591 exception for a fold is observable. In the timed run a key submitted as the final storage check began was accepted 18.2 ms later. The installation committed at 5.9 ms and its verified readback finished at 12.9 ms, all measured from that same submission. The missing remote card appeared once and the local edit appeared once, including after closing and reopening the Account. No artificial delay was inserted. These are timings for one small generated Account. They do not bound a phone or a large installation.

## What ran

Three certified publishers belonged to the same generated Account. The joined editor received A1, missed B1 (a card authored in an independent Yjs document), then received A2. A and B produced and admitted the checkpoint at A1/B1 through the fixture service. The editor sent its own startup writing and physically removed 14 saved rows at baseline revision 1. The card was absent from its view. The editor then received that checkpoint. The retired A1 cut required reading back to the retained frontier. B1 advanced a different stream. The normal install path returned `history-required`, then `fence-required`, then `installed`. Removing the verified evidence from the second prepared attempt made the result `history-required` twice and the regression failed before the card appeared (phase 591 control V11).

The fixture runs the actual joined Account editor, signed service exchanges, current cut checks, durable installation, readback and admission queue in headless Chromium with fake IndexedDB. Its test bundle exposes normally private steps, directs initial reads to A and injects one ordinary editing command inside the fold fence. The generated service uses its real signed decisions through an in-process transport. The activation scaffold removes its own synthetic unfinished setup envelope before opening the active device. The native reduction and install each check the resulting settled custody state. Neither a retired-proof result nor the fold decision is injected. Page rendering, physical keyboard latency, network login, the packaged Worker and device hardware were outside this check.

`node --test --test-name-pattern 'retired checkpoint cut on a physically reduced device' test/account-ceremony/content-transfer.test.mjs`. Run with `RETIRED_DEVICE_DROP_PROOF=1` to exercise V11; that run must fail on the repeated request for proof.

## Operator decision

Phase 550 requires a device to verify a cut in retired history and ensure that reduction can follow. Phase 591 explicitly approved a final fence for this case. It flushes the journal, checks again for unsent writing, verifies the snapshot and keeps admission behind the commit and authenticated readback. A key journalled between the settled-writing check and the write would invalidate that check. Releasing input earlier requires a different ordering argument. The present run establishes the ordering on a real reduced store. It does not establish an impossibility for every future design.

**May this specific fallback retain its input fence for release, or must a new install design take priority?** Keeping it preserves the approved check and allows a short pause in this run, with its worst case still unmeasured. If uninterrupted typing is absolute, design how incoming input cancels or supersedes the install before the write, and how it can safely proceed once a write is irreversible. A device with persistent typing or unsent work might wait longer to see the missing card. No relaxation of authority, retired-cut, journal or readback checks was made. The operator's current stop rule was reached before starting the remaining full-verifier and automatic-pruning work.

## Work at the stop

| Item | State at this boundary | Record |
| --- | --- | --- |
| 1. Ordinary compaction dry run | Measured, nine windows plus controls | [605](../605-ordinary-compaction-dry-run/README.md), [607 editor-open follow-up](../607-account-open-after-compaction/README.md) |
| 2. Faster test comparator | Done, with differential verdicts and deep timings | [606](../606-fast-coverage-comparator/README.md) |
| 3. Product compaction guard | Waiting for the operator's choice between retaining rows and the guarded writer | [607](../607-account-open-after-compaction/README.md) |
| 4. Two pre-deletion checks | Done in the private planner, with intact-store refusal controls | [610](../610-reduction-coverage/README.md) |
| 5. Full product verifier | Pending at the early stop. The already-reduced inconclusive-baseline ruling remains separate. | [599](../599-coverage-same-identity-design/README.md) |
| 6. Conflict recovery | Waiting on the recovery path and wording. Reduction now preserves a proved conflict; an end-user recovery flow is still outstanding. | [608](../608-maintenance-decisions/README.md) |
| 7. Two regressions | Done. The scheduler retargets; the physically reduced device preserves both edits after reopen. | [609](../609-discard-retarget/README.md), this record |
| 8. Snapshot-based automatic prune and catch-up cases | Pending at the early stop, including the guided re-sync design. The earlier snapshot-based ruling stands. | [backlog](../../../product-backlog.md) |
| 9. Scheduler status | Design recorded. Waiting for approval of the wording. | [608](../608-maintenance-decisions/README.md) |
| 10. Remaining decisions | Waiting. Each question, previous ruling and user-visible cost is in the decision table. | [608](../608-maintenance-decisions/README.md) |

Automatic service history remains off. This is a sequential patch checkpoint on signed phase 604. No release validation was run.
