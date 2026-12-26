# Phase 884 · Refuse a snapshot over two edits that claim one identifier

**Creating and verifying a service snapshot now refuse a history that contradicts itself.** This is a product change. Until now both kept one edit silently, and pruning then removed the only evidence ([879](879-lost-evidence.md), [881](881-commands.md)).

> **Corrected in [phase 886](886-review.md).** A review found contradictions this version missed, and the comparison was rewritten. The memory figures below were wrong. Snapshots made before the update are covered by [phase 887](887-before-pruning.md).

26 December 2026 · patch 0285 · [comparison](../../../../src/crdt/replayIdentity.ts) · [replay](../../../../src/crdt/historySource.ts) · [contract](../../../account-history-management.md) · [decision](../../../decisions.md).

## What changes

| | Before | Now |
| --- | --- | --- |
| Create, or Verify another device's snapshot | One edit kept, no notice | Refused. Nothing is sent or admitted |
| What the person sees | Nothing | The sentence already approved for a contradiction |
| Automatic history | Continued | Stops for the session and shows the same sentence |
| Typing, sending, receiving healthy writing | Continue | Continue |
| **Adding a device** | One edit kept, no notice | **Unchanged, on purpose** |
| Account recovery | One edit kept, no notice | Unchanged. It uses a different replay |

Adding a device uses the same replay function. The prototype in phase 881 would have refused there too, and kept a person from adding a device over one disputed edit. The replay now refuses unless its caller says otherwise, and adding a device is the only caller that does.

No stored format, message or service behaviour changes. If two devices make and verify a **new** snapshot, updating one of them is enough, provided that device replays the originals itself. It does not when it resumes work an older build saved, or starts from a snapshot an older build made ([886](886-review.md)).

## Why not the prototype

The prototype reused the index that keeps every original. That is too much memory for work the app starts by itself.

| Document work only, one Mac | 4,096 uploads | 35,000 uploads |
| --- | ---: | ---: |
| No comparison | 34 ms | 464 ms |
| Prototype | 113 ms, 13 MiB held | 1,328 ms, **107 MiB held** |
| This change | 57 ms, under 1 MiB | 631 ms, under 1 MiB |

**The memory column is unreliable**, because every case shared one process. [Corrected measurement](replay-cost.txt). These histories start with a handoff that overlaps every later upload, which is the most work for the comparison. The document being rebuilt already holds every item, so this version remembered only ranges of clocks and compared content where an upload overlapped an earlier one. That is what made it miss cases.

## A mistake the random test caught

The first version excused an edit that the document showed as deleted. But the deletion can have been meant for the **other** edit, which is the very damage to prevent. In 36,000 random histories one showed it. The comparison now remembers which clocks some original left live, whatever arrived later. 48,000 histories then agreed with comparing every pair of originals directly. The case is a named test. That search was still too narrow.

Yjs itself can fail partway through an update when a contradiction's second half has not been read yet. The replay then fails and nothing is published, with the general sentence instead of this one.

## Tests

| Test | Shows |
| --- | --- |
| [Comparison](../../../../test/replayIdentity.test.ts) | 400 random histories against the definition, and named cases for placement, splits, handoffs, waiting dependencies and stray deletions |
| [Replay](../../../../test/account-history/source.test.mjs) | Two streams, and a handoff against a stream. Refused by default, accepted for adding a device |
| [Real device](../../../../test/account-membership/snapshot-contradiction.mjs) | The app's own Create works on a healthy history, then refuses. Verify refuses an older build's proposal. Writing continues. The real handoff for a new device succeeds |
| Scheduler, Worker message, History screen | The reason survives and shows the approved sentence |

With the comparison removed, the replay and device tests fail because a snapshot is made. With the opt-out removed, the device test fails because the handoff is refused.

| Suite, on the final code | Result |
| --- | --- |
| Unit tests | 4,265 passed. One reduction test passed its five-second limit while three suites shared the machine, and passed alone |
| History, membership and recovery sources, in Node | 352 passed |
| Ceremony and native devices, in Chromium | 196 passed |
| Type check, production build, size budget, source and test inventories | Passed |

Four entries in the authority map's list of source lines were already out of date on this branch, and remain so. The one this change moved is updated. `trace:check` needs receipts from a full `pnpm check`, which was not run.

## Limits

- **It tries again at every opening.** Nothing about the refusal is saved, so each session that is due a snapshot replays the history again before refusing. On a long history that is real network use. Saving it needs a stored-format change.
- Service history cannot get shorter while the contradiction remains. There is still no repair.
- A snapshot admitted earlier keeps whatever it hides.
- A difference the content cannot settle is not refused, as decided for phase 599.
- Locally reduced devices still accepted a contradictory upload without noticing. That was the other backlog entry, repaired in [888](888-reduced-device.md).
- Not released. Not run on a phone or in the packaged app.

## Reproduce

```sh
npx vitest run test/replayIdentity.test.ts          # SEEDS=8000 FROM=10000 widens the search
node --test --test-name-pattern='phase 884' test/account-history/source.test.mjs test/account-ceremony/content-transfer.test.mjs
node --expose-gc docs/development-evidence/2026-12-26-encrypted-crdt-convergence/hold/replay-cost.mjs
```

The phase 879 to 883 cases describe the app before this change. Their loaders now switch the comparison off in memory, so they still run. [refuse.mjs](refuse.mjs) runs the app as it is.
