# Phase 782. Where the local reply wait goes

**Try a narrow detached selection for the ordinary send and then measure using its verified predecessor.** The deeper device spent 27–29 ms per productive send rebuilding the expected chain alone. A full history walk remains in the normal network reply path even though the separate precommit verifier already has a restricted single-position path. The current scheduler should keep its fair turns.

[Original overlap measurements](README.md) · [Supplemental instrument and rerun](781-instrumentation.md) · [Aggregate checks](check-flight.mjs)

## Results

Same account shape and simultaneous writers, separate diagnostic build. **Source B means receiving on A**, where own history is deeper. All times in milliseconds. One pilot and two full trials. All 1,200 full-run cards arrived. No clock clamps or cards with paused, unknown or expired receive results during pickup occurred in either set of timings. The pilot is excluded from all subsequent tables.

| Run | Source | Busy | Cards | Uploads | Pages | Mean pickup | p95 pickup | p95 arrival | At stop | After drain |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| [pilot](pilotdetail.json) | A | [78.05%](pilotdetail-host.json) | 75 | 40 | 38 | 191.3 | 655 | 1699 | 1 | 0 |
| [pilot](pilotdetail.json) | B | [78.05%](pilotdetail-host.json) | 75 | 52 | 43 | 321.4 | 731 | 1510 | 2 | 0 |
| [1](detail1.json) | A | [89.14%](detail1-host.json) | 300 | 143 | 137 | 325.4 | 807 | 2184 | 3 | 0 |
| [1](detail1.json) | B | [89.14%](detail1-host.json) | 300 | 184 | 139 | 495.7 | 1201 | 2038 | 4 | 0 |
| [2](detail2.json) | A | [83.18%](detail2-host.json) | 300 | 149 | 138 | 311.4 | 909 | 2048 | 5 | 0 |
| [2](detail2.json) | B | [83.18%](detail2-host.json) | 300 | 189 | 139 | 497.2 | 1144 | 2188 | 3 | 0 |

Per incoming card, including zeroes. Tied and After signal are subsets of the original overlap. Later ties are separate. Only selected components of the unfinished send are shown. For the B → A observations, 74–80 ms went to local processing after transport versus 7–8 ms waiting on transport. The comparison uses rounded ranges.

| Run | Source | Overlap | Tied | After signal | Envelope | Submission | Network | Record | Final status | Later ties |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 | A | 134.5 | 94 | 130.1 | 41.7 | 27.8 | 10.8 | 36.4 | 7.3 | 92.5 |
| 1 | B | 233.9 | 229.8 | 226 | 66.8 | 51.3 | 7.7 | 80.3 | 15.7 | 141.8 |
| 2 | A | 142.7 | 100.4 | 138 | 46.1 | 31.7 | 5.1 | 40.8 | 8.5 | 77.7 |
| 2 | B | 181.7 | 177.9 | 173.6 | 33.5 | 42.7 | 6.7 | 74.3 | 13.7 | 191.9 |

## Submission and response on the receiving device

Each row splits one of the Submission or Record cells above, on the same incoming-card denominator. [The field definitions](781-instrumentation.md) specify where the clock starts and stops. No time from another send or before this incoming acceptance is included. Summing rounded cells can introduce small differences.

| Run | Source | Operation | Entry | Load | Projection | Current | Position | Chain | Decision | Witness | Append | Recheck | Proposal | Commit | Readback |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 | A | submission | 0 | 4.3 | 3.5 | 2.7 | 1.4 | – | – | 0.4 | 1 | 1.2 | 4.4 | 1.6 | 7.2 |
| 1 | A | record | 0.1 | 5.1 | 4.5 | 2.9 | 0 | 2.8 | 0.2 | 0.6 | 1.5 | 1.6 | 5.6 | 2.1 | 9.4 |
| 1 | B | submission | 0.5 | 6.5 | 10.3 | 2.7 | 1.9 | – | – | 0.8 | 1.7 | 1.5 | 7.7 | 2.4 | 15.4 |
| 1 | B | record | 0.4 | 9.3 | 13.2 | 3.1 | 0 | 18.7 | 1.2 | 1.1 | 2.3 | 1.9 | 8.7 | 2.8 | 17.4 |
| 2 | A | submission | 0 | 4.2 | 3.5 | 2.3 | 1.4 | – | – | 0.4 | 1.2 | 1.2 | 4.7 | 1.6 | 11.2 |
| 2 | A | record | 0 | 5.3 | 4.7 | 4.4 | 0 | 3 | 0.3 | 0.7 | 1.6 | 1.6 | 6.2 | 2.1 | 10.8 |
| 2 | B | submission | 0 | 5.1 | 8.3 | 2.5 | 1.9 | – | – | 0.8 | 1.2 | 1.2 | 6.3 | 1.9 | 13.3 |
| 2 | B | record | 0.3 | 7.8 | 12.1 | 2.9 | 0 | 17.1 | 1 | 0.9 | 2.3 | 1.8 | 8.4 | 2.7 | 17.1 |

On B → A the chain walk accounts for 18.7 and 17.1 ms per incoming card. Entering and returning from the two detached state projections accounts for 23.5 and 20.4 ms combined across submission and reply. The readbacks together account for 32.8 and 30.4 ms. They also verify the actual committed state. Authority checks and precommit verification are timed separately. None of these elapsed intervals is an estimate of removable CPU time.

## Separate check over complete sends

This table is labelled by the **receiving device itself**. It uses that device's outgoing productive turns across the entire trial, irrespective of individual overlaps. The existing nested counters include other work on the same Worker. Prefix links counts computations, and selected reads counts loads. Remaining numeric columns other than send count and run number are elapsed ms. These are averages per productive turn, rounded to integers. Totals can include sends without a timed card. Do not add these nested timers to each other or to the previous table.

| Run | Receiver | Progress sends | Prefix links | Chain | Selected reads | Selection time | Send step |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 | B | 188 | 199 | 6 | 18 | 22 | 392 |
| 1 | A | 147 | 1084 | 29 | 18 | 53 | 563 |
| 2 | B | 193 | 201 | 5 | 18 | 21 | 387 |
| 2 | A | 153 | 1079 | 27 | 18 | 52 | 539 |

The source and retained counters both point to work proportional to the prefix. This is worth testing even though it only accounts for part of the delay on this fixture. A turn also includes envelope handling, local state checks, signed submission and durable reply recording. There is no controlled estimate here for any proposed change.

## What I would try next

**Keep the single active lane and give the ordinary next-position send a smaller detached view.** This is a proposed experiment. No production change, saved-time projection or new interrupt policy.

1. [The composed owner's loadState](../../../src/crdt/accountReceive.ts#L3778) currently selects the delivery census and the state as separate detached values. [Each verified selection](../../../src/crdt/verifiedRecords.ts#L145) checks the current lease and uses structuredClone. [withState](../../../src/crdt/accountDelivery.ts#L184) does that for signing a new submission and again for the response after transport. Each operation should still enter separately with its own fully validated load, live authority and inbound-fork check. Try copying just the facts needed for the next eligible position. Retain the exact envelope, submission and any relevant decision bytes. No live object or byte buffer may escape. No value selected before the network call should authorize processing the reply.
2. [expectedPosition](../../../src/crdt/deliveryRecord.ts#L196) decodes and hashes forward through the spool on each normal response. Independently of the copy experiment, test using the already verified **predecessor** link from the current view and recomputing the current subject from the exact selected envelope. [The proposal selector](../../../src/crdt/incrementalAccountLedger.ts#L309) illustrates the restricted case. It does not by itself authorize a response. Require positive evidence for the ordinary contiguous attempt. Test the selection against the full chain before considering it, especially across a retry, owner replacement and authority changes. Leave response verification, reservation, independent precommit proof and postcommit readback intact. Never carry a response verdict into the proposal verifier.
3. Keep the full path for any unsupported state, including reduced origins unless separately proved, missing indexes, retries, retained responses, older positions, conflicts, self-read reconciliation and legacy carriers. Preserve the existing failure on invalid authority or mismatched submitted bytes. A different publisher advancing during the request must still be observed by the fresh load. Include a lost reply and a competing accepted response.
4. Use identical saved history and the same ordered source references for the local cost check. Measure selection time, prefix-link computations, complete operation costs and retained authority checks. Follow with interleaved two-writer comparisons on both directions. Check deadlines, readback and progress under sustained traffic. Keep the phase 770 alternative out of that comparison.

The readback includes a full verified selection and cleanup. The later status also publishes the composed inbound cursor. The measurements do not establish that either can be skipped. Likewise, the projection interval includes more than copying, so a smaller selection may not eliminate all of it. Earlier roles and history sizes differ between the two profiles. The code establishes the prefix walk. These trials alone do not measure a controlled history-size slope.

An interruption experiment would need a single bounded opportunity after durable return, guaranteed sender resumption even under repeated hints, fresh preconditions, independent retries, single-use grant ownership and an explicit upper bound on the delay added to local writing. It cannot grant a receive on the strength of a notification, preselect a publisher or treat posted bytes as unsent. The [observed fair turns and slow pickups](README.md) make a send-side cost experiment a better first step.

## Checks

Both sets of instrumented timing controls passed. Run the following in the evidence directory to verify rounded sums, clipping and counts.

```sh
node check-flight.mjs
node check-flight.mjs --detail
```

The focused run passed 151 tests across nine files including alternation, idle-sweep yields, backoff, self reconciliation, the independent delivery proposal, exact signed-page receipt bounds and publisher rotation.

```sh
VITE_ACCOUNT_RANGE_RECEIVE=1 ./node_modules/.bin/vitest run --maxWorkers=2 test/{accountDelivery,accountReceiveDriver,accountSelfReceive,accountSyncDriver,deliveryProposal,receiveEightTurn,receiveSelection,sendDueReceiveYield,inboundPageLedger}.test.ts
```

The prior arrival and hinted aggregates, formatting and lint passed. The runtime census still matches all 555 files. The lab test graph and manifest were refreshed. All 28 inventory controls passed. The inherited planning report remains at 619 unresolved obligations of 1,197. No full suite, release campaign, real account, production code change or deployment.
