# Phase 865 · An installed checkpoint preserves a cut

**Both readers got the right text. Neither needed a page for the original insertion.** After installation and a further local reduction, the existing owner could authenticate position 2 from the checkpoint, with no individual receipt for the covered stream. The joining reader saved the same checkpoint and zero stream events.

26 December 2026 · patch 0266 · [test](snapshot.mjs) · [fixture](cuts.mjs) · [output](snapshot.txt) · [local comparison](864-reduction.md).

## What ran

1. A generated publisher inserted A at 73:0 as position 1. It produced snapshot 1. A second credential admitted it. Position 2 added a period at the end under a different writer. Snapshot 2 covered both.
2. The two signers used the product [checkpoint routines](../../../../src/crdt/historyCheckpoint.ts). The second document was independently reconstructed by applying the generated accepted deltas to the same starting handoff. We checked the reopened checkpoint bytes against that replay. These are fixture-driven signatures over actual updates. The second signer did not fetch its inputs through a separate network session or the History UI.
3. The generated service verified publication and admission. We checked both catalog hashes, issued the ordinary signed prune and inspected the resulting service rows. The first became a [pruned decision](../../../../account-service/prunedDecision.ts). The second remained unpruned. No writes were fabricated in the ledger.
4. An existing Account restored from before either arrival installed snapshot 2 through its real receive path, closed, reopened, then reduced and reopened again. Seven rows were removed in that local reduction. The baseline carried the history installation, peer position 2 and a starting point at 2. That stream had no receipt.
5. The separate [joining reader](../../../../src/account/membershipReader.ts) ran against the same generated service with the fixture's membership handoff. It reproduced the text and saved snapshot 2 with no suffix events. Restart from its saved progress repeated that result. This exercises the joining reader under the generated credential, not another enrollment ceremony.

## What that proves

The [checkpoint](../../../../account-protocol/historyCheckpoint.ts) commits to content, publisher heads and handoff inventory. Its [source references](../../../../account-protocol/historySourceRefs.ts) describe original, replacement and recovery handoffs. They stayed equal across the two cuts here. They are not the device's per-command capture catalog. The [service's retired row](../../../../account-service/prunedDecision.ts) keeps authenticated decision evidence without carrying the original encrypted body.

[Installation](../../../../src/crdt/historyInstall.ts) verifies the admission and opens the checkpoint. [Receive cuts](../../../../src/crdt/inboundLedger.ts) check the relevant prefixes. [Reduced replay](../../../../src/crdt/localBaselineReplay.ts) can validate a frontier from the checkpoint without the older envelopes. That is sufficient for the observed cold document and cursor. It does not establish which of two competing originals an arbitrary offline command had observed. In particular, a current document can encode a slot and its contents while omitting its original transaction boundary, as [phase 861](../offline/861-footprint.md) showed.

This test covers a forward cut under fixed membership. It does not cover a cut below a retired frontier, the additional proof and fold that case can require, or rotation.

## Reproduce

Use the [same environment](864-reduction.md) and run the following command from the repository root.

```sh
p=docs/development-evidence/2026-12-26-encrypted-crdt-convergence/continuity
CUT_CASE=snapshot node --import "./$p/hooks.mjs" --test --test-name-pattern='^creation across cuts$' test/account-ceremony/content-transfer.test.mjs
```
