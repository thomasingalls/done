# Phase 783 — Smaller detached inputs for an ordinary send

[Verified predecessor](784-predecessor.md) · [Simultaneous writing](785-writing.md) · [Controls and reproduction](786-checks.md)

The [overlap measurements](../2026-12-12-send-overlap/README.md) pointed to the cost of signing a submission and recording its reply while the other device is writing. Leave the scheduler and the separate phase 770 envelope candidate alone. First narrow the reads while retaining the whole reply chain walk. Then measure reusing a verified predecessor separately. Test the combined result under simultaneous writing.

## Ownership and checks

The composed owner selects from the current authenticated lease. Signing gets just the next unsent envelope. Recording a response acquires a **new** lease after transport and takes a detached copy of the exact pending submission plus the envelope bytes and positions needed to reconstruct the expected subject from the start. Only the target's retry history could supply its parent. Any target with a retry takes the full path.

The selector requires the ordinary ready frontier, the verified ledger index and the current spool witness. An inbound fork stops publication. Baselines, missing indexes, conflicting or already recorded responses, existing submissions at preparation and other exceptional states retain full handling. The owner checks authority after loading and again at the existing signing, transmission and precommit boundaries. A response still has to match the sent submission and verify independently. The proposed durable row has its own check and witness comparison. No answer from the network and no prepared projection advances the verified owner. The detached selections are wiped on exit including errors.

## Fixed comparison

[Execution order](783-fixed.json) using [phase 764](../2026-12-11-send-storage/README.md) and LAB_FIXED_ORDER=abba, automatic history on. Restored copies of the same offline profile and service state with four saved cards at position 1,003. The driver requires identical ordered source references. A is 0183, B is 0184. Times are milliseconds. Local is the step less the measured network interval. Timers overlap.

| Arm | Step | Network | Local | Selection | Expected subject | Precommit | Prepare submission |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| A | 915.7 | 531.1 | 384.6 | 40.7 | 19.8 | 17.7 | 64.0 |
| B | 893.0 | 554.5 | 338.5 | 9.3 | 19.2 | 16.7 | 41.1 |
| B | 861.8 | 515.2 | 346.6 | 9.6 | 20.3 | 17.3 | 44.1 |
| A | 907.4 | 539.6 | 367.8 | 35.7 | 19.5 | 17.1 | 58.5 |

Local work fell 46.1 and 21.2 ms. All four sends had 17 warm loads, 11 authority checks, 272 audited rows and 1,005 link computations. The response still spends about 20 ms reconstructing the chain. This comparison alone says little about steady-state arrival.

The 25 delivery proposal cases passed. New controls compare signed subjects at positions 1, 8 and 35, mutate returned bytes, expire the lease and exercise unsupported states. A signed transport fixture covers acceptance, refusal, a lost reply and byte-identical retry, a changed submission, authority loss, another acceptance landing first and a damaged decision. It counts independent precommit checks, verifies durable advancement and tests cleanup. TypeScript, focused lint and inventory regeneration passed. The release plan remains a coverage inventory with 619 unresolved obligations. No full campaign ran.
