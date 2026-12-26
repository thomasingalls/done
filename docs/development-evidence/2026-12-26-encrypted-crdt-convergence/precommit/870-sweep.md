# Phase 870 · A refused installation can still be followed by delivery

**Treating a proved contradiction as an ordinary “nothing installed” result lost B in all four controlled schedules.** A separate stop before the sweep preserved both positions, the earlier B! and its export. We also exercised a stale check that required comparison again before delivery.

26 December 2026 · patch 0271 · [sweep](sweep.mjs) · [optional batch route](aggregate.mjs) · [instrumentation](sweep-load.mjs) · [individual output](sweep.txt) · [batch output](aggregate.txt).

## Why the return value matters

In [receiveStep](../../../../src/crdt/accountReceive.ts), true from receiveHistory means progress. False permits the [ordinary sweep](../../../../src/crdt/accountSyncDriver.ts). A checkpoint that combines conflicting claims does not necessarily identify a single guilty stream. In this example the dangerous follow-up is from a **different** publisher. Its signed update deletes the character at 73:0 and contains no competing insertion to compare. See [the prior dependency experiment](../856-dependent.md).

The history work and signed deletion were ready on the generated service. Snapshot 2 contains A and a trailing period. The service has pruned position 1. The returning copy has saved B! with B at A's clock. Enter at the actual receive step just after discovery. Select the deletion publisher first using the existing fixture seam. Give the sweep a send due after any idle read. Let the product call the history reader first, then its sweep, transport, verifier, storage owner and promotion code.

| Transport | Ordinary and reduced with fallthrough | With experimental stop |
| --- | --- | --- |
| Optional aggregate endpoint absent, supported individual fallback | Both accepted the deletion on the first turn | Neither entered the sweep |
| Aggregate endpoint present | Both got unavailable on the first batch. No change then. The next manually driven turn applied the deletion. | Neither entered the sweep |

On both paths the snapshot stayed uninstalled. With fallthrough, positions changed from 0/0 to **0/1**. The first stream never advanced. The second stream's deletion left ! instead of B! in the cold editor and master.md. The period never arrived. On batch retry the catalog was not fetched again in that short interval. We did not isolate which inner request caused unavailable. An early harness that assumed a successful aggregate response failed here. The retained adapter maps the service's actual unknown result to its [409 response](../../../../account-service/scoped-http.ts) and explicitly drives a subsequent turn.

## Two experimental boundaries

- **Proved contradiction.** A local variable holds the receive step for this owner. An immediate second step still stops. Reopen loses that variable. When the same signed snapshot is checked first, the owner rediscovers the conflict and stops before reading a page. All four controlled returns retained 0/0 and B!. With distinct writers, all eight controls installed the checkpoint, then received the signed deletion, retained B! and reached 2/1.
- **Changed inputs.** In eight more schedules, type B! after the initial check and before taking the journal fence. The first attempt deferred, with unchanged cut and B! visible and exportable. The experiment rearmed the catalog using retryHistoryRead and drove a second step before any ordinary read. All four colliding returns stopped at 0/0. All four independent returns reached 2/0 with A and B! present. No sweep ran in either of those two steps. The test only covers an available catalog and a successful second check.

The stop and recheck are internal experimental effects. No public statuses, persistent marker or scheduler policy changed. Holding an entire receive lane could indefinitely delay unrelated writing. This control does not prevent outbound sends or maintenance, does not identify a faulty device, and may not survive a missing, replaced or delayed checkpoint on a new owner. It proves neither end-to-end recovery nor a general requirement to block all peers. A deployment needs a deliberate rule for those situations.

## Reproduce

Same [setup](867-comparison.md). Both use generated service reads. The batch adapter uses the real [sequential batch wrapper](../../../../account-service/inboundBatch.ts). The test invokes the post-discovery function directly and controls publisher order. It excludes live sessions, timers, notification behavior, network latency and discovery. It does not show how often the scheduler would choose this order.

```sh
p=docs/development-evidence/2026-12-26-encrypted-crdt-convergence/precommit
for k in sweep aggregate; do
  CUT_CASE="$k" node --import "./$p/sweep-load.mjs" --test --test-name-pattern='^creation across cuts$' test/account-ceremony/content-transfer.test.mjs
done
```
