# Phase 883 · Fitting a hold into the rules already decided

**A hold can use the existing block and yields to the signed-fork rule, with one adjustment.** Switched on as it is, the block also stops healthy devices' writing. Removed devices stay covered. Account recovery chooses a side silently, as snapshots do, but must not be made to refuse.

26 December 2026 · patch 0284 · test only · [block](order-block.mjs) · [output](order-block.txt) · [signed fork](order-fork.mjs) · [output](order-fork.txt) · [removal and recovery](recovery.mjs) · [output](recovery.txt).

## The November 30 block

[Phase 872](872-scope.md) found that a hold left reduction running and showed nothing. The test now stops the publisher making the contradictory claim through the application's own block.

| While held | Notice | Reduction and Create | Healthy writing |
| --- | --- | --- | --- |
| No block | None | **Run** | Arrives |
| Block as it is | Shown | Refused | **Stops** |
| Block, signed reply still read | Shown | Refused | Arrives |

Both stores agreed. The block [stops the catalog request](../../../../src/crdt/accountReceive.ts) (line 2127), because today that request only serves snapshots. The reading-order rule takes its ceiling from the same reply. So the reply has to keep coming while installing stays blocked. The decision says healthy devices continue, so this is needed to honour it.

**Healthy writing stops again** once other devices admit a snapshot over both letters. This rule does not read past a snapshot it has not compared, and may not install it. Comparing without installing would help only until a prune. Refusing such snapshots ([phase 881](881-commands.md)) avoids it.

## Signed forks

A held device then met two signed uploads at one position of an unrelated stream. The existing rule won on both stores: both receipts kept, sending and receiving stopped, the same after reopening, editing still possible.

My rule made one more request after the fork. It now stops first. In the application its requests must also run inside the fork's network stop.

A hold does not delay finding a fork. By reading, normal receiving never asks again for a position it already has. A device's own fork is found when it uploads, which a hold does not stop ([phase 876](876-restored-copies.md)).

## Removed devices

A device uploaded `C`, then was removed and the key was changed. The signed reply still listed its stream at its final position. [`verifyHistoryHeads`](../../../../account-protocol/historyCheckpoint.ts) refuses a reply that leaves out a removed device or changes its final position. So a removed device's writing stays in the evidence. The reading-order rule itself was not run on a device after a removal.

## Recovery

The remaining device then uploaded `A` at the same identifier, under the new key. Everything was lost and the saved code was used. **Recovery read both uploads, kept one letter and committed, with no notice.** [Its replay](../../../../src/crdt/recoverySource.ts) has the same shape as the snapshot replay.

Refusing here would be wrong. It would keep a person out of their whole workspace over one disputed edit, at the moment they have no other device. Recovery should continue, keep the losing original where it can be read, and say so. That needs a design.

By reading, adding a device ([handoff](../../../../src/crdt/handoffHistory.ts), [new device](../../../../src/crdt/replacementSource.ts)) replays the same way. Those were not run with a contradiction.

## Limits

The recovery case ran in Node with the suite's removal, key-change and recovery steps. Which letter it keeps follows device names. Reading a recovery handoff as evidence remains untested.

## Reproduce

```sh
p=docs/development-evidence/2026-12-26-encrypted-crdt-convergence/hold
run() { CUT_CASE="$1" node --import "./$p/$2.mjs" --test --test-name-pattern='^creation across cuts$' test/account-ceremony/content-transfer.test.mjs; }
run order-block block-load
run order-fork order-load
node --import "./$p/recovery-load.mjs" --test --test-name-pattern='^recovery over a contradiction$' test/account-ceremony/content-transfer.test.mjs
```
