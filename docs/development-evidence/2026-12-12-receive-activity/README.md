# Phase 789 — What the additional reads returned

**The additional calls mostly come in empty pairs.** Across both matched pairs and both receivers, the faster send runtime made 1,616 delivery fetch attempts in completed receive groups against 1,379 for the control. Of the 237 additional calls, 103 were empty peer reads, 98 checked the local stream and 36 were fresh peer reads carrying writing. Every self result was empty. Some self requests also carried useful peer probes. One additional control transport start was still unmatched at the observation boundary. Neither its result nor its dispatch count is assumed.

On deeper device A the two comparisons added 79 and 76 calls. In the first pair A saw identical incoming card upload counts and in the second it saw nine fewer. It took more reads to receive fewer positions per page and it reached an empty peer result more often. B had a smaller increase in calls and did receive more card uploads. No unresolved submission, self decision, clock rollback or transport retry accounts for the increase in these completed groups. All 2,392 cards arrived. In these two pairs arrival medians improved both ways. The p95s improved in one pair and worsened by 40 and 11 ms in the other. The new instrument and small sample preclude a stronger latency claim.

## Why this follows from the code

1. [The sync driver](../../../src/crdt/accountSyncDriver.ts) schedules another receive after progress. The [selector](../../../src/crdt/receiveSelection.ts) stays on a productive peer within its fairness allowance. Faster local sends give the receiver more chances to catch up to the peer. The extra productive and empty checks are measured. The precise counterfactual timing for each check is not.
2. On an empty peer result, the selector rotates to the next publisher, clears its productive flag and no longer has the backlog reason to skip self. In this two-publisher workload, the idle sweep is allowed another step even if it yields to sending first. The prior successful self check is recorded but the idle path deliberately does not suppress the next self selection. Every one of the 473 nonpending, under-five-second self turns in the combined runs followed an empty peer check.
3. [Read preparation](../../../src/crdt/accountReceive.ts) can use a spare slot in this request for a signed peer probe. An original must still match its cursor and context and later pass normal verification. The combined runs sent 146 peer probes in self batches. In 114 cases the next selection used that original and received writing. Unused probes cannot be classified as empty. A count of 483 empty self results would therefore exaggerate the savings from eliminating calls.

## Next bounded experiment

Start with the **333 standalone self checks** after empty peer results, across both combined runs. These are 20.6% of the 1,616 calls. They occupied 13,585 ms across four receiver observations, about 41 ms each. This is an upper bound on the observed opportunities. Removing one changes the next deadline, hint timing, batching and opportunities to take later turns. It is not a prediction of requests saved or user-visible latency.

* Try a scheduling credit for the last outstanding self slot only in a two-publisher composed sweep after an authenticated empty peer result. Keep the existing fresh owner selection and pending-submission check. Reuse no old authority. Require the exact live publisher and authority context, a recent verified self check, no unresolved submission or other reconciliation need and no useful peer probe planned. Check eligibility after any yield or intervening send. Take the normal path on uncertainty, a reset, changed membership or cursor, a clock rollback, failure or expiry. Keep first, periodic, manual, multi-peer and receive-only behavior. Do not refresh the original check time on a skip or count a skip as a successful verification.
* Preserve any intervening hint, repair deadline and dirty work. Ensure a skipped check cannot push the actual self poll past its bound. Avoid running probe selection twice. [Quiet page availability](../../../src/crdt/receiveQuietPages.ts) records attempts even before a probe is sent. The [existing idle-sweep test](../../../test/receiveSelection.test.ts) protects against substituting another empty peer read. A selector-only change would risk doing just that.
* Exercise a lost submission reply after a fresh check, pending work appearing during a yielded sweep, changed authority, verification failures, actual poll expiry, peer hints, useful cached originals and due-send fairness. Verify exact signed evidence after reopening. Compare calls, signed inner work, arrivals, empty peer reads and self decisions against 0187 in both orders. These runs cannot establish the safety of a skip when replies are lost.

No product change was made. This series leaves the authority, reconciliation, verification and fairness rules intact. The optional envelope candidate stays separate.

[Prior observations and hypothesis](787-question.md) · [Probe and counting rules](788-probe.md) · [Recheck the aggregates](check-activity.mjs)

## Matched trials

Name the receiving device throughout. A starts with 1,000 uploads and B with 101. Both enter a card every 400 ms for two minutes on disposable copies of the generated phase 686 fixture. Each control (0183) is compared with the combination (0187) in the same numbered pair. Columns 0183 and 0187 give the means of two runs per arm. Pair columns give 0187 less 0183. No added latency or CPU throttling. Count completed observations including drain and attached observation boundaries. No phone or real account.

| Measure | Device | 0183 | 0187 | Pair 1 | Pair 2 | Mean difference |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Dispatches | A | 278 | 355.5 | +79 | +76 | +77.5 |
|  | B | 411.5 | 452.5 | +39 | +43 | +41 |
| Signed read requests prepared | A | 315 | 387 | +71 | +73 | +72 |
|  | B | 444.5 | 494 | +52 | +47 | +49.5 |
| Fresh peer reads with writing | A | 163 | 179 | +22 | +10 | +16 |
|  | B | 145.5 | 147.5 | -3 | +7 | +2 |
| Empty peer reads | A | 56 | 88 | +29 | +35 | +32 |
|  | B | 132.5 | 152 | +21 | +18 | +19.5 |
| Self reads | A | 59 | 88.5 | +28 | +31 | +29.5 |
|  | B | 133.5 | 153 | +21 | +18 | +19.5 |
| Self after empty, solo | A | 19.5 | 55 | +36 | +35 | +35.5 |
|  | B | 100.5 | 111.5 | +8 | +14 | +11 |
| Self after empty, paired | A | 32 | 29.5 | -5 | +0 | -2.5 |
|  | B | 32 | 40.5 | +13 | +4 | +8.5 |
| Other self reads | A | 7.5 | 4 | -3 | -4 | -3.5 |
|  | B | 1 | 1 | +0 | +0 | +0 |
| Quiet probes used with writing | A | 14 | 17.5 | +5 | +2 | +3.5 |
|  | B | 32.5 | 39.5 | +13 | +1 | +7 |
| Incoming card uploads | A | 219.5 | 215 | +0 | -9 | -4.5 |
|  | B | 177.5 | 186.5 | +10 | +8 | +9 |
| Self time, ms | A | 2618.5 | 3786.5 | +921 | +1415 | +1168 |
|  | B | 5432 | 6355 | +758 | +1088 | +923 |
| Solo time, ms | A | 785.5 | 2214 | +1387 | +1470 | +1428.5 |
|  | B | 3977.5 | 4578.5 | +248 | +954 | +601 |
| Arrival p95, ms | A | 1499 | 1443 | -152 | +40 | -56 |
|  | B | 1416 | 1405.5 | -32 | +11 | -10.5 |

## Dispatches and outcomes

A group is a transport start. Fetch is a read route invocation in the client. Prepared counts signed primary and probe requests. The two peer columns refer to fresh transport groups. Quiet and tail count productive selections from a previously retained original. Other counts unclassified outcomes, and boundary is unmatched transport starts. Cached results make progress without starting a new group.

| Trial | Device | Groups | Fetch | Prepared | Peer progress | Peer empty | Self empty | Self progress | Quiet | Tail | Other | Boundary |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 0183 1 | A | 282 | 282 | 320 | 160 | 60 | 62 | 0 | 12 | 0 | 0 | 0 |
|  | B | 412 | 412 | 441 | 151 | 130 | 131 | 0 | 28 | 0 | 0 | 0 |
| 0187 1 | A | 361 | 361 | 391 | 182 | 89 | 90 | 0 | 17 | 0 | 0 | 0 |
|  | B | 451 | 451 | 493 | 148 | 151 | 152 | 0 | 41 | 0 | 0 | 0 |
| 0187 2 | A | 350 | 350 | 383 | 176 | 87 | 87 | 0 | 18 | 0 | 0 | 0 |
|  | B | 454 | 454 | 495 | 147 | 153 | 154 | 0 | 38 | 0 | 0 | 0 |
| 0183 2 | A | 275 | 274 | 310 | 166 | 52 | 56 | 0 | 16 | 0 | 0 | 1 |
|  | B | 411 | 411 | 448 | 140 | 135 | 136 | 0 | 37 | 0 | 0 | 0 |

## Why self was selected

First includes a newly bound selector. Due means the prior check was at least five seconds old. Recent means under 750 ms, fresh means 750 ms through just under five seconds, both without a pending submission. Decision counts actual self reconciliation calls. For recent or fresh self checks after an empty peer result, split the choices into no probe planned (solo) and a planned peer probe (paired). Else means a recent or fresh choice without that preceding empty result. Send and hint count intervening activity between the empty check and self turn, and can overlap.

| Trial | Device | Pending | First | Rollback | Due | Recent | Fresh | Decision | Solo | Paired | Else | Send | Hint |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 0183 1 | A | 0 | 1 | 0 | 6 | 14 | 41 | 0 | 22 | 33 | 0 | 25 | 27 |
|  | B | 0 | 1 | 0 | 0 | 56 | 74 | 0 | 102 | 28 | 0 | 48 | 17 |
| 0187 1 | A | 0 | 1 | 0 | 3 | 32 | 54 | 0 | 58 | 28 | 0 | 25 | 23 |
|  | B | 0 | 1 | 0 | 0 | 82 | 69 | 0 | 110 | 41 | 0 | 67 | 29 |
| 0187 2 | A | 0 | 1 | 0 | 3 | 27 | 56 | 0 | 52 | 31 | 0 | 29 | 29 |
|  | B | 0 | 1 | 0 | 0 | 86 | 67 | 0 | 113 | 40 | 0 | 73 | 29 |
| 0183 2 | A | 0 | 1 | 0 | 7 | 17 | 31 | 0 | 17 | 31 | 0 | 20 | 25 |
|  | B | 0 | 1 | 0 | 0 | 72 | 63 | 0 | 99 | 36 | 0 | 49 | 23 |

## Value of self batches

Only self dispatches here. Planned, returned and stored refer to a signed peer request taking a spare batch slot. Next counts uses in the immediately following flight. Useful and empty are its verified results. All quiet uses and their position count include later use as well. A stored probe that goes unused has no verified outcome.

| Trial | Device | Single | Batch | Planned | Returned | Stored | Next | Useful | Empty | All quiet uses | Quiet positions |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 0183 1 | A | 24 | 38 | 38 | 38 | 38 | 12 | 12 | 0 | 12 | 12 |
|  | B | 102 | 29 | 29 | 29 | 29 | 28 | 28 | 0 | 28 | 28 |
| 0187 1 | A | 60 | 30 | 30 | 30 | 30 | 17 | 17 | 0 | 17 | 17 |
|  | B | 110 | 42 | 42 | 42 | 42 | 41 | 41 | 0 | 41 | 41 |
| 0187 2 | A | 54 | 33 | 33 | 33 | 33 | 18 | 18 | 0 | 18 | 18 |
|  | B | 113 | 41 | 41 | 41 | 41 | 38 | 38 | 0 | 38 | 38 |
| 0183 2 | A | 20 | 36 | 36 | 36 | 35 | 16 | 16 | 0 | 16 | 16 |
|  | B | 99 | 37 | 37 | 37 | 37 | 37 | 37 | 0 | 37 | 37 |

## Occupied time

All self turns and the recent or fresh subsets above. Elapsed ms in receiveNext include storage, authority, verification and transport waits. This is serialized sync time. It does not measure held typing or predict how much faster a replacement scheduler would be.

| Trial | Device | Self total | Solo total | Paired total | Per solo | Per paired |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| 0183 1 | A | 2871 | 920 | 1570 | 41.8 | 47.6 |
|  | B | 5421 | 4121 | 1262 | 40.4 | 45.1 |
| 0187 1 | A | 3792 | 2307 | 1292 | 39.8 | 46.1 |
|  | B | 6179 | 4369 | 1770 | 39.7 | 43.2 |
| 0187 2 | A | 3781 | 2121 | 1464 | 40.8 | 47.2 |
|  | B | 6531 | 4788 | 1702 | 42.4 | 42.5 |
| 0183 2 | A | 2366 | 651 | 1360 | 38.3 | 43.9 |
|  | B | 5443 | 3834 | 1568 | 38.7 | 43.6 |

## Writing and drain

Count incoming synthetic cards, distinct upload positions carrying them and all peer positions credited by the probe. Positions can also include other updates in the fixture. The three clocks start at Enter, service acceptance and page arrival respectively. Times in ms. The arrival columns are measured to the other profile's visible saved card.

| Trial | Device | Cards | Card positions | All positions | Arrival median | Arrival p95 | Pickup p95 | Page to durable p95 |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 0183 1 | A | 299 | 216 | 219 | 937 | 1565 | 760 | 63 |
|  | B | 299 | 178 | 181 | 878 | 1426 | 463 | 47 |
| 0187 1 | A | 299 | 216 | 219 | 851 | 1413 | 706 | 68 |
|  | B | 299 | 188 | 191 | 790 | 1394 | 429 | 52 |
| 0187 2 | A | 299 | 214 | 217 | 839 | 1473 | 673 | 60 |
|  | B | 299 | 185 | 188 | 800 | 1417 | 468 | 53 |
| 0183 2 | A | 299 | 223 | 225 | 915 | 1433 | 755 | 62 |
|  | B | 299 | 177 | 178 | 858 | 1406 | 539 | 54 |

The stop and missing columns below name **senders**. Host busy includes all processes. A single host and two pairs are enough to identify common read shapes here. Do not pool these timings with the differently instrumented phase 785.

| Trial | Host busy | Drain ms | A at stop | B at stop | A missing | B missing |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| [0183 1](rxa1.json) | [49.51%](rxa1-host.json) | 1041 | 2 | 2 | 0 | 0 |
| [0187 1](rxb1.json) | [48.68%](rxb1-host.json) | 1543 | 3 | 3 | 0 | 0 |
| [0187 2](rxb2.json) | [48.89%](rxb2-host.json) | 1037 | 3 | 1 | 0 | 0 |
| [0183 2](rxa2.json) | [49.34%](rxa2-host.json) | 1035 | 3 | 2 | 0 | 0 |

## Run record

The first full control attempt was excluded. Its cross-clock postprocessing check saw one service acceptance 730.9 ms after Enter against a Worker submit marker at 733.2 ms. The 2.3 ms inversion exceeded the unchanged 2 ms tolerance. Durable receipt and display were observed but no summary was emitted. The runner stopped before the paired candidate. The same builds and check were used for the replacement pair. This ordering anomaly also warrants caution about small cross-clock differences. The read census uses events on one Worker.

Build with [the same flags as phase 786](../2026-12-12-send-selection/786-checks.md), LAB_PICKUP=1 and LAB_RECEIVE_ACTIVITY=1. Use the same probe and postprocessing from this series with 0183 and 0187 product files respectively. The Worker entry SHA-256 values were `f5f2d3cb15e8085cde50f444c9a0827296f3ac92a9ddf5ed93f6e821f9986313` (control) and `37da8885e71cd45790db65791deff55b02c9b66a2c3c9d71a0122375ae44d561` (combined). Set LAB_SNAPSHOT to the saved generated fixture and run from the checkout.

```sh
LAB_RECEIVE_ACTIVITY=1 node docs/development-evidence/2026-12-12-receive-scheduling/run-trials.mjs \
  rxa1/rxcontrol-live/120/pickup rxb1/rxsend-live/120/pickup \
  rxb2/rxsend-live/120/pickup rxa2/rxcontrol-live/120/pickup
node docs/development-evidence/2026-12-12-receive-activity/check-activity.mjs
```

## Focused checks

The synthetic activity and pickup controls passed. All 199 cases across these ten files passed. Formatting and lint, the aggregate checker and 28 inventory checks passed. The runtime census still covers 555 files, with no change under src, account-service or account-protocol. The planning report still lists 619 unresolved obligations out of 1,197. No full validation campaign ran.

```sh
node test/automatic-history-lab/pickup-controls.mjs
VITE_ACCOUNT_RANGE_RECEIVE=1 ./node_modules/.bin/vitest run --maxWorkers=2 test/{accountReceiveDriver,accountSelfReceive,accountSyncDriver,receiveEightTurn,receiveSelection,sendDueReceiveYield,receiveQuietPages,receivePageTransport,receiveRepairPolling,deliveryProposal}.test.ts
node scripts/release-validation/check.mjs
node scripts/release-validation/plan.mjs
node scripts/account-crypto-prep/run.mjs
node --test test/release-validation/general-tests.test.mjs test/release-validation/generated-tests.test.mjs test/release-validation/inventory.test.mjs
```
