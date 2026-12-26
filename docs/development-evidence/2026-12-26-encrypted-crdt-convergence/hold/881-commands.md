# Phase 881 · The History commands, and what a reduced device does next

**The app's own History commands create, verify and prune over a contradiction, and the device that noticed it can end up read-only.** A reduced device does notice at its next local reduction, so reduction does not destroy the evidence. A small check in one shared function stops the snapshot problem in the test.

26 December 2026 · patch 0282 · test only · [commands](command.mjs) · [output](command.txt) · [create under way](command-flight.mjs) · [output](command-flight.txt) · [the device that noticed](stranded.mjs) · [output](stranded.txt) · [cases with the check](refuse.mjs) · [output](refuse.txt).

[Phase 879](879-lost-evidence.md) called the producer and verifier functions directly. This phase runs the real commands on the device. No experimental rule is active except in the last section.

## Which device refuses what

One device holds its own `B!`. Another uploaded `A` at the same identifier. Both are at the service.

| Device | Local reduction | Create | Verify and prune |
| --- | --- | --- | --- |
| Unreduced, has just met `A` | Refused | Refused | Refused ([phase 634](../../2026-11-27-post-release-repair/634-ordinary-publisher-quarantine/README.md)) |
| **The same device after reopening**, before its next read | Not run | **Runs** | Not run |
| **Reduced, has accepted `A`** | Refused | **Runs** | **Run** |

- The reduced device compares its saved snapshot with every later upload when it next reduces, and finds the contradiction. It keeps refusing afterwards, so its local history can no longer shrink. The refusal does not set the block that stops snapshot work, and sync status shows nothing.
- An unreduced device forgets the block on reopening, as [phase 871](871-lifetime.md) found for the hold.
- If `A` is read while Create is running, an unreduced device abandons it and proposes nothing. A reduced one finishes and proposes it.

## The device that noticed is worse off

The unreduced device has stopped the publisher. Two others have not noticed. They make two ordinary snapshots and prune. A healthy device had also written `S` and `T`.

| Step | The device that noticed |
| --- | --- |
| Same session | Shows `B!`. May not install the snapshot, and the pruned `S` can no longer be read separately. **Healthy writing stops arriving** |
| Reopened | The block is gone, so it installs the snapshot |
| If the snapshot kept `A` | The workspace closes, and **every later opening is read-only** |
| If the snapshot kept `B!` | It stays editable, and `A` is not in it |

Which letter a snapshot keeps follows the order of random device names. Both outcomes were reached.

Read-only opening is the November 30 ruling for a contradiction that cannot be attributed. It is meant for a rare case that nobody could prevent. Here other devices' routine snapshot causes it.

## The candidate check

**Built since, with a lighter comparison, in [phase 884](884-snapshot-check.md).** This section records the prototype. Its files now run the built version.

Creating and verifying share one function, [`readHistorySource`](../../../../src/crdt/historySource.ts). The prototype passed everything it replayed through the application's existing identity index first.

| With the check | Result |
| --- | --- |
| Create on either kind of device, and by a peer | Refused |
| Verify a snapshot proposed by a build without the check | Refused, on this device and a peer |
| Originals at the service | Both still there |
| Typing, sending, receiving healthy writing | Continue |
| The existing history tests that use this function's bundle | 210 of 210 pass ([output](refuse-suite.txt)) |
| Added document work at 4,096 positions | About 40 ms on top of 15 ms. Memory was not measured, and turned out to rule it out ([884](884-snapshot-check.md)) |

One updated device is enough to stop a new snapshot, because creating and verifying are normally done by different devices. Work saved by an older build, and snapshots it made, are not covered ([886](886-review.md)). An account with one device does both itself.

## Limits

- The added time is one Mac, small updates and document work only. The real replay also reads, verifies and decrypts. A phone and a large starting document were not measured.
- Service history cannot be shortened while the contradiction remains. Nothing yet tells the person why.
- It does not help an account whose latest snapshot already hides a contradiction.
- Recovery needs different treatment. See [phase 883](883-existing-rules.md).
- Collisions are forced. The released build was not run. The full test suite was not run.

## Reproduce

```sh
p=docs/development-evidence/2026-12-26-encrypted-crdt-convergence/hold
run() { CUT_CASE="$1" node --import "./$p/$2.mjs" --test --test-name-pattern='^creation across cuts$' test/account-ceremony/content-transfer.test.mjs; }
for k in command command-flight stranded; do run "$k" command-load; done
run refuse refuse-load
node --test test/account-history/*.test.mjs
```

`stranded` prints one of its two outcomes per run.
