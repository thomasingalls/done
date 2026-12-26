# Phase 871 · How long does a receive hold last?

**Only as long as the device keeps finding the contradiction again.** The hold in [phase 870](../precommit/870-sweep.md) is a variable in memory. Closing the app loses it. A new owner is safe when it reads the same evidence before it reads anything else. In three situations it did not, and the local letter was lost.

26 December 2026 · patch 0272 · test only · [cases](lifetime.mjs) · [output](lifetime.txt) · [ordinary timing](gap.mjs) · [output](gap.txt), [reduced](gap-reduced.txt) · [older service view](absent.mjs) · [output](absent.txt).

## Setup

As before, a device types `B!` offline. Another device's `A` occupies the same Yjs identifier, forced in the fixture. A third device deletes `A`. The device already refused the signed snapshot that contains `A`, so it still shows `B!` at positions 0/0. Every row was run on an ordinary and a locally reduced store with the same result. An underscore stands for the unchanged text.

| After closing and reopening | What the new owner read | Result |
| --- | --- | --- |
| Nothing changed | Catalog, snapshot | Held again |
| Snapshot reply slow | Catalog, then waited | Nothing admitted while waiting. Held |
| Catalog request failed once | Catalog again, snapshot | Held |
| **Snapshot request failed once, next turn within 5 s** | Catalog only | **`!_` at 0/1** |
| Same, catalog forced to be read again | Catalog and snapshot twice | Held |
| Same, next turn after 5 s | Catalog and snapshot twice | Held |
| Snapshot replaced twice and pruned again | Newest catalog and snapshot | Held |
| **Service showing its state from before the snapshot was admitted** | Older catalog, no snapshot | **`!_` at 0/1** |

The third loss needs **no failure at all**. The device reads an empty catalog. Within half a second the service has accepted `A`, its snapshot and the deletion. The next turn trusts the catalog it already has, reads the deletion and applies it. A new owner on the same saved copy reads the new catalog first and holds `B!`.

## Why

[fetchHistory](../../../../src/crdt/accountReceive.ts) sets its next catalog read five seconds ahead as soon as the catalog arrives (line 2196), before it asks for the snapshot. Until then the history step reports that there is nothing to do, and the ordinary sweep runs. This is reasonable spacing for a snapshot that only saves work. It is unsafe for a snapshot that is also the evidence for a hold. By reading, not by running it, the scheduler's first retry after a failed step comes after one second, inside that window.

Finding the contradiction again after a loss does not help. In the older-view and timing cases the device later held at 0/1 with the letter already gone from the editor and the export.

## What this establishes

1. A volatile hold is enough across reopening **only if** nothing can be admitted before the evidence has been read again. The variable is not what protects the writing.
2. The evidence must be at least as new as the update being admitted. A successful read a moment earlier is not enough.
3. Replacing and pruning snapshots did not remove the evidence in these cases, because the snapshot keeps the original insertion.

The collisions are deliberate. This says nothing about how often they occur. The product has no such hold today, so these are requirements for one, not newly found regressions. A saved marker was not tried. It would be a stored-format change and belongs with the format decision.

## Reproduce

Node 26.15.1, installed dependencies and Playwright Chromium, from the repository root. Outputs omit Node's two-line localStorage warning.

```sh
p=docs/development-evidence/2026-12-26-encrypted-crdt-convergence/hold
for k in lifetime gap gap-reduced absent; do
  CUT_CASE="$k" node --import "./$p/load.mjs" --test --test-name-pattern='^creation across cuts$' test/account-ceremony/content-transfer.test.mjs
done
```
