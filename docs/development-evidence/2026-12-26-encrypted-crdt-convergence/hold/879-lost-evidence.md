# Phase 879 · Evidence that disappears before anyone looks

**Creating a snapshot can silently choose a side, and pruning then removes the other one for good.** After that the full rule finds nothing wrong and an honest edit deletes the surviving letter. The present application also misses the contradiction on any device that has reduced its local history.

26 December 2026 · patch 0280 · test only · [snapshot and prune](order-pruned.mjs) · [output](order-pruned.txt) · [does the app notice?](noticed.mjs) · [output](noticed.txt).

## A snapshot over a contradiction

Two devices uploaded different letters at the same identifier. The application's own snapshot producer and verifier each replayed the accepted history.

| Step | Observed |
| --- | --- |
| Before any snapshot, full rule | Both letters readable. Held |
| Create and verify a snapshot | **No refusal.** One letter kept, the other absent |
| Second snapshot, then prune | Neither original can be read |
| The author of the missing letter deletes it, honestly | |
| New reader, full rule | No dispute to find. **The surviving letter is deleted** |

By reading, [the replay](../../../../src/crdt/historySource.ts) applies updates one after another and Yjs drops the second claim. Both devices replay in the same order, so they agree with each other, and agreement is what the verifier checks.

[Phase 871](871-lifetime.md) found that snapshots preserve the evidence. That holds when the snapshot was made from one side. It fails when the snapshot covers both.

## Does a device notice first?

A device that has noticed a contradiction refuses to create, verify or prune. So the question is whether it notices. This part uses the present receive path with **no experimental rule**.

| Reader has its own `B!`, then reads the contradictory `A` | Upload | Position | Notice |
| --- | --- | --- | --- |
| Ordinary store | Refused, publisher stopped | 0 | Shown. Gone after reopening |
| **Locally reduced store** | **Accepted** | **1** | **None** |

The identity check [returns early](../../../../src/crdt/accountReceive.ts) for a reduced store (line 2591). [Phase 634](../../2026-11-27-post-release-repair/634-ordinary-publisher-quarantine/README.md) deliberately covered unreduced devices only. I found no backlog entry stating what that means for the others. By reading, the flags that block snapshot work come only from that check, so a reduced device is never blocked this way.

The branch was run, not the released build. The released source has the same shape: the proof it consults exists only for unreduced stores.

A contradiction still needs two devices to use one identifier, which is very unlikely among correct devices. The [November 30 decision](../../../decisions.md) nevertheless asks for that stream to stop and for snapshot work to wait. A reduced device did not stop the stream, and by reading nothing there makes snapshot work wait.

## What follows

1. **Compare before creating or verifying a snapshot.** Both devices replay every accepted original at that moment. It is the last point where all of it is available. Both should refuse on a contradiction. This needs no format change and protects the evidence whatever is decided about the rest.
2. **Check incoming uploads on reduced devices too.** Their saved snapshot keeps the insertions, as the reduced rows in this folder show.

**Both are built since**, in [884](884-snapshot-check.md) to [887](887-before-pruning.md) and in [888](888-reduced-device.md). Neither is implemented here. Both are worth doing even if the reading-order rule is never adopted, and both are in the [product backlog](../../../product-backlog.md).

## Limits

The producer and verifier functions were called directly, without the History command around them. [Phase 881](881-commands.md) runs the commands, and checks what a reduced device's next reduction does.

## Reproduce

```sh
p=docs/development-evidence/2026-12-26-encrypted-crdt-convergence/hold
run() { CUT_CASE="$1" node --import "./$p/$2.mjs" --test --test-name-pattern='^creation across cuts$' test/account-ceremony/content-transfer.test.mjs; }
run order-pruned join-load
run noticed load
```
