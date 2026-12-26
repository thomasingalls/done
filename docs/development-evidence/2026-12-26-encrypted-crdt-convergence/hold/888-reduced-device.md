# Phase 888 · A reduced device checks what arrives

**A device that has shortened its local history now refuses a contradictory upload, like any other device.** Until now it saved the upload, moved past it and showed nothing. Reduction is automatic, so most devices end up reduced.

> **Corrected in [phase 889](889-review.md)**, after a review. The check looked only at saved text and skipped originals the device still had. The question about read-only is answered there: such devices stay editable.

26 December 2026 · patch 0289 · changes the app · [check](../../../../src/crdt/reducedIdentity.ts) · [where it is used](../../../../src/crdt/accountReceive.ts) · [comparison tests](../../../../test/replayIdentity.test.ts) · [device cases](../../../../test/account-membership/identity-quarantine.mjs) · [the case from 879](noticed-now.mjs) · [output](noticed-now.txt).

## What changes

| On a reduced device | Before | Now |
| --- | --- | --- |
| A contradictory upload arrives | Saved, no notice | Refused. That device's stream stops where it was |
| What the person sees | Nothing | The notice approved on 30 November, with the other device's name |
| Typing, sending, other devices | Continue | Continue |
| Snapshot work and local reduction | Ran | Wait while the contradiction is known |
| A contradiction **already saved** before this update | The next reduction refused, silently | It still refuses. Now the approved sentence is shown and snapshot work waits |

Several uploads read at once are narrowed to one, so the good ones before a refused one are kept. No stored format, message or service behaviour changes, and no new wording was written.

## How it compares

An unreduced device keeps every upload and compares with all of them. A reduced one has only its snapshot of the text and the rows saved since.

1. It remembers which clocks are saved, as ranges.
2. An upload normally makes new clocks only. Nothing saved can contradict it, so it passes at once.
3. An upload that touches a saved clock is compared with the saved rows, which are read again for that. The comparison is the one from [886](886-review.md).

| Document work, one Mac, 1,000 rows after the snapshot | 4,096 edits | 35,000 | 100,000 |
| --- | ---: | ---: | ---: |
| Added at opening | 7 ms | 15 ms | 33 ms |
| An ordinary upload | 0.01 ms | 0.01 ms | 0.01 ms |
| An upload that touches saved text | 10 ms | 50 ms | 155 ms |
| Memory held | 0.2 MiB | 0.2 MiB | 0.2 MiB |

[Measurement](reduced-cost.mjs) · [output](reduced-cost.txt). The opening is far inside the one-second ceiling from 30 November. Touching saved text without contradicting it is rare. It happens when a device was added with someone's unsent writing in its handoff, and that writing is uploaded later.

## Limits

- **The snapshot can hold less than was written.** Originals the device still has are compared too since [889](889-review.md). If a contradiction can no longer be proved from any of them, the upload is accepted, as decided for inconclusive evidence.
- **A contradiction already saved cannot name a device**, so nobody's stream is stopped for it. The ruling of 30 November says that such a device opens read-only. This phase does **not** do that to a reduced device. It would take editing away from devices that have it today. The operator has since decided that they stay editable until a contradiction can be repaired.
- As on an unreduced device, a refusal is forgotten when the app closes and found again at the next read, and a snapshot from other devices can still bring the refused writing in.
- Typing that is not saved yet is not compared ([882](882-in-flight.md)). The same is true of unreduced devices.
- Comparing with a very large snapshot takes over 100 ms in one piece. It runs in the background worker.
- Not released. Not run on a phone or in the packaged app.

## Tests

| | |
| --- | --- |
| Phase 634's cases repeated on a reduced device | A live refusal, both orders of arrival, several uploads read at once, and one that was saved before the update. Each covers typing, sending, a healthy third device, refused snapshot work and reopening |
| The comparison against the definition | Every pair of 26 awkward saved originals with each as a third, and 400 random histories. 48,000 more agreed once |
| Controls | Without the check four device cases fail. Without the notice after a refused reduction the fifth fails. Removing each of seven parts of the comparison fails a test |

| Run on the final code | Result |
| --- | --- |
| Tests for receiving, reading pages and the comparison | 287 unit and 48 history tests passed |
| Native device tests for contradictions, snapshots and reduction | 23 passed |
| Chromium evidence cases in this folder, and the signed ones that depend on it | 26 and 14 passed |

The full unit suite ran once shortly before the last edit, and 4,276 of 4,277 passed. The failure was real. A control test removes one check by matching a source line, and patch 0288 had reworded that line. **0288 alone fails that test, and 0289 repairs it**, so take them together.

## Older evidence

The cases before this phase describe a reduced device that did not check. [One small loader](unchecked-load.mjs) puts that back in memory. The cases here use it already. The signed ones in `../precommit` need it added after their own loader:

```sh
e=docs/development-evidence/2026-12-26-encrypted-crdt-convergence
CUT_CASE=guard node --import "./$e/precommit/load.mjs" --import "./$e/hold/unchecked-load.mjs" --test --test-name-pattern='^creation across cuts$' test/account-ceremony/content-transfer.test.mjs
```

## Reproduce

```sh
node --test --test-name-pattern='phase 888' test/account-ceremony/content-transfer.test.mjs
npx vitest run test/replayIdentity.test.ts      # SEEDS=12000 FROM=100000 widens the search
node docs/development-evidence/2026-12-26-encrypted-crdt-convergence/hold/reduced-cost.mjs
```
