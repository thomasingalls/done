# Phase 670 — Verify one prepared receipt's signatures together

## Approach before implementation

After prefix reuse, traffic prune took 30.011 seconds and rolled back. It spent 18.002 seconds verifying the 34,999 new receipts. Each receipt has three independent signatures: the service's signature on the archival record and the publisher's signatures on the envelope and on its submission. Once the prepared bytes have been parsed and scope, digest and epoch checked, all three messages are fixed. Start these three read-only checks together for the newly prepared receipt. Wait for all three and require every result before staging the row or signing anything for the next row. Retained receipt reads keep their current path. The signing order, final transaction, expiry and durable bytes remain the same.

Exercise a failure in each of the three signatures, compare all three commands to the pinned original verifier and repeat the two prune measurements at 35,000 positions. Publish and admit do not enter the changed branch.

## Measurements

The same scoped HTTP fixture used 35,000 accepted positions and a prune floor of 34,999. Times are seconds. The final quiet fixture also reran publish and admit. Their card-traffic measurements are in [phase 669](../669-service-mutation-remeasurement/README.md). Neither command calls the prepared-receipt branch.

| Prune | Original domain | Prefix repair alone | Final domain | Prepare / verify replacement receipts | HTTP result | Committed | Cards accepted |
| --- | ---: | ---: | ---: | ---: | --- | --- | ---: |
| Quiet | 37.98 | 23.68 | 16.74 | 6.85 / 8.30 | history-timeout at 10.00 | yes | 0 |
| Cards offered every 50 ms | 46.12 | 30.01 | 21.43 | 7.81 / 9.63 | history-timeout at 10.00 | yes | 373 |

On a separate fresh service owner, a SQLite twin of the pre-prune store received a newly signed 30-second request with no concurrent uploads. The twin was copied before signing the timed traffic request and ran after that measurement and its reconciliation. The test read the physical row count after every attempt. Attempt 1 returned `unavailable` after 33.31 seconds with 0 converted rows. Attempt 2 returned `committed` after 15.86 seconds with 34,999 converted rows. A retry, if needed, signs a new request for the same two cuts. These cold observations time the domain directly. [Aggregate observations](observations.json).

## Verification and handoff

The four focused service-history files passed 100/100, including a control that holds every signature check until all three have started. Disabling parallel checking made this control fail. Removing any one signature check made its corresponding injected failure control fail. In the intact service each failed signature refused prune and preserved all rows. All 60 paired histories still agreed with the pinned verifier on replies or refusals, signature issuance counts and durable effects. The service TypeScript project passed.

The complete service deployment spans **five files**: `account-service/delivery.ts`, `account-service/deliveryVerification.ts`, `account-service/historyMutationPrefix.ts`, `account-service/historyCheckpoint.ts` and `account-service/prunedDecision.ts`. The current database schema, public protocol and signed request lifetime work with this repair. No request logging was added.

These are individual generated desktop trials. A timeout still requires reconciliation. Next, if successful deep prunes need to return inside the current 10-second HTTP window, target the remaining per-row preparation and signature work. The initial census after startup also remains material.
