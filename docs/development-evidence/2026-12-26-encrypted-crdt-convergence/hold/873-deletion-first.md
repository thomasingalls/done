# Phase 873 · What if the deletion arrives first?

**A hold comes too late. There is nothing to compare when the deletion is read, so it is applied to whichever letter this device has.** Reading the original afterwards proves the contradiction and restores nothing.

26 December 2026 · patch 0274 · test only · [cases](first.mjs) · [output](first.txt) · [with the local letter uploaded](uploaded.mjs) · [output](uploaded.txt).

The deletion of `A` and the deletion of `B` are the same bytes: no new content, one deleted clock at `73:[0,1)`. No amount of checking that update alone can tell them apart. Ordinary and reduced stores agreed in every row.

| What this device had | After the deletion, and after a cold reopen | After a snapshot containing `A` |
| --- | --- | --- |
| Its own `B!` at the same identifier | `!_` at 0/1, no conflict reported | Contradiction found, held, **letter already lost** |
| Its own `B!` at the same identifier, already uploaded | `!_` at 0/1, no conflict reported | Not run. The service then holds both originals. |
| `A` itself, then `!` | `!_` at 1/1, correct | Installed normally |
| Its own `B!` at a different identifier | `B!_` at 0/1, deletion waiting inside Yjs | See below |

## A second problem in the harmless case

The last row has no contradiction. The deletion waits for an original this device has not read. When the snapshot carrying that original arrived, the [phase 867 check](../precommit/867-comparison.md) **refused it**, because it accepts a snapshot only if the device's existing state is complete, and a waiting deletion makes it incomplete. The snapshot is exactly what would have completed it. With only that condition relaxed (existing state waiting, combined state complete), the same device installed it, reached 1/1 and kept `B!_` with nothing waiting.

A hold must therefore separate three answers. *Contradiction* stops. *Waiting for something this candidate supplies* must proceed. *Waiting for something nobody has supplied* must wait without blocking the supplier. Treating the last two as refusals can leave a healthy device stuck.

## What is needed

The evidence has to be in hand **before** the deletion is applied. Either the deletion says which creation it means, which is the format question, or the device reads what the deletion's author could have seen first. [Phase 874](874-order.md) tests the second.

## Reproduce

```sh
p=docs/development-evidence/2026-12-26-encrypted-crdt-convergence/hold
for k in first uploaded; do
  CUT_CASE="$k" node --import "./$p/load.mjs" --test --test-name-pattern='^creation across cuts$' test/account-ceremony/content-transfer.test.mjs
done
```
