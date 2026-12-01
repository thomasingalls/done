# Phase 679. Confirm a prune after loss of the first reply

## Approach before changing the reader

The first real scheduler run converted 34,999 rows at 28.253 s from opening the scheduler. Its prune timed out at 20.198 s. No command ran at the retry floor alone. An external hint at 85.201 s triggered inspection. That catalog read timed out at 95.213 s, leaving the admission saved and the result unknown through 210 s. Only one prune was signed. This is a separate failure from the signed mutation deadline.

Change only the catalog's cold full-census scheduling. Use bounded parallel row verification with the existing ordered chain fold, witness check, verified-tip lifetime, fresh served-cut checks and final read transaction guard. Warm tips keep their existing continuation. Compare read results to the pinned verifier on intact and damaged stores including pruned ones, then repeat the same scheduler trace. A hint in the measurement is an explicit event. No new polling or retry authority.

## What inspection actually reads

The first trace recorded the action without its selection. Inspection starts with the latest checkpoint. Changing only the literal catalog selection still left the result unconfirmed at 210 s. Apply bounded cold verification to all four signed checkpoint read selections. Each read still checks the captured ledger, signatures, chain and witness, the served checkpoint and the final transaction guard. A warm read continues to use its original tip. Source and discard take their original path.

## Scheduler result

One generated 35,000-position account on the scoped loopback transport. Times start at scheduler creation. At 10.163 s it signed prune. HTTP timed out at 20.163 s, and History displayed “Automatic history is waiting to check again.” The service committed 34,999 conversions at 25.279 s. A controlled history scheduler hint at 85.216 s woke the scheduler. Inspect took 7.250 s. It signed a second prune at 92.556 s, confirmed the already committed pair at 100.136 s, removed the saved admission, and returned to idle. Two signatures, zero overlap. Confirmation took 74.857 s after commit, including the deliberate wait for the hint. A network-online event or a control notification calls this same scheduler method. An ordinary content notification wakes the receive lane only. This does not establish a bound for a quiet account that receives no further history hint. [Catalog-only trial](catalog-only.json) and [final trace](all-checkpoint-reads.json).

Across 12 generated ledger conditions before and immediately after prune, all four fresh checkpoint read selections agreed with the pinned reader (48 pairs). Controls include intact data, a missing witness, a missing interior row, changed decision bytes, changed response bytes, and a changed terminal digest. The tests compare full replies and saved rows. The earlier differential covers the mutation paths. To reproduce the scheduler trace run `HISTORY_AUTO_PRUNE_ROWS=35000 HISTORY_EXPECT_CONFIRMED=1 node --test test/account-history/automatic-deep-prune.node.mjs`.

The service files in this patch are `account-service/delivery.ts` and `account-service/historyCheckpoint.ts`. The cumulative deployment also includes `account-service/deliveryVerification.ts`, `account-service/historyMutationPrefix.ts` and `account-service/prunedDecision.ts`. The database schema, signed messages, expiry and HTTP timeout are unchanged.

Six focused service test files passed 242 checks across the runs. The sandbox denied a loopback listener for two HTTP cases in the first run. Both passed on loopback with listener access. The service and application TypeScript checks passed.
