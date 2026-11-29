# Phase 598 — Peer receipt verification after a delivery conflict

Starting revision `eabe9e13c`. Phase 595 reproduced a disagreement after the service signed both an acceptance and a refusal for one of the device’s uploads. Cold replay retained the contradiction and accepted a valid stored peer receipt. The warm reader raised `Inbound acceptance contradicts outbound decision` on the same rows.

The full check first verifies independently received evidence against the outbound decisions. It then adds the device’s own accepted uploads to its receive cursor. A warm view already includes those uploads. Reusing that cursor as independent evidence against the refusal made the peer receipt appear to contradict a decision about a different publisher.

The shared ledger continuation now declines reuse when its verified delivery state is conflicted. Testing the result of delivery verification covers both a previously recorded contradiction and a refusal arriving in the current append. The ordinary owner runs its full check. The reduced owner replays its authenticated baseline and suffix. Both keep the original accepted prefix and contradictory proofs. Publication remains halted. Changed views in this exceptional state pay for full replay.

## Evidence

- The four unreduced histories from the phase 593 comparison have 145, 213, 163 and 259 rows. On phase 597, cold replay accepted all four and warm verification refused all four. With the repair, each warm result matched cold replay for the entire ledger view and the continuation indexes.
- Two permanent cases in `test/localBaselineReuse.test.ts` start from an authenticated reduction, accept another own upload and present a signed refusal for that same upload. One seeds the warm reader after the refusal. The other appends the refusal and the peer receipt together. Both previously raised the reported exception. Both now select full replay, which preserves the two signed responses, the accepted self prefix, its proof and the conflict status, and advances the peer with its own proof. Removing the peer’s saved update still fails coverage.
- Seven focused Vitest suites passed all 52 tests. The application TypeScript project and formatter checks passed.

To repeat the unreduced comparison, use the [phase 595 replay instructions](../595-codex-review-2026-11-29/evidence/README.md) with `PROTO593_OFF=1`, `PROTO593_ONLY='^ordinary-receipt-after-delivery-conflict'` and `PROTO593_SPEC` unset. Inspect all four case records for `agree`, `sameView` and `sameIndexes`. The historical probe excludes this known finding from its summary assertion. These comparisons use generated signed ledgers and an unreduced owner replica. The reduced cases use the production reuse and replay functions. This phase did not exercise a live device or measure latency.
