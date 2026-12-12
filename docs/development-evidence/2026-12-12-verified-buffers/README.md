# Phase 808 — Sharing a visited set during verified view replacement

**Keep the shared walk as a separate patch.** It removed 45.1% of the object visits at the fixed upload and saved time in both orders. Live adoption was also faster on both writers every time. B → A arrival p95 rose by 31 and 291 ms. This meets the [plan's condition for holding the change](806-plan.md). The machine was busier during both candidate trials. This is insufficient to attribute that tail to the change.

[Count the intersection](806-counts.md) · [Candidate, controls and fixed sends](807-cleanup.md) · [Check the saved results](check-walks.mjs)

Patches 0207–0209 add the counts, controls and measurement record. The implementation and tests are together in the separate phase 807 patch. Both builds include the [phase 803 flag](../2026-12-12-send-loads/803-fold-observation.md) that eliminated the extra whole-history comparison to retrieve one boolean. Both use the same seven envelope and three submission loads. The optional nine-load change remains separate.

## Simultaneous writing

In execution order, times in ms. Each pair is A → B / B → A. Preparation and adoption are means per completed upload on the sender. Arrival is per card. Each run has one baseline or candidate build on both devices.

| Run | Cards per writer | Uploads | Host busy | Adoption | Preparation | Arrival p50 | Arrival p95 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| [0206](owbase1.json) | 300 | 150 / 172 | 76.40% | 50.12 / 24.19 | 271.03 / 194.16 | 1218 / 1167 | 2129 / 2248 |
| [Shared](owshared1.json) | 300 | 150 / 169 | 84.43% | 33.63 / 15.45 | 278.95 / 194.78 | 1222 / 1231 | 2334 / 2279 |
| [Shared](owshared2.json) | 299 | 153 / 168 | 78.96% | 31.54 / 15.20 | 252.20 / 180.35 | 1160 / 1165 | 1931 / 2453 |
| [0206](owbase2.json) | 300 | 151 / 170 | 76.32% | 48.89 / 23.62 | 278.43 / 193.02 | 1206 / 1205 | 2231 / 2162 |

All 2,398 entered cards were present on both devices after drain. Each of the 1,283 accepted positions matched a completed envelope, a signed submission and a productive send. Four durable writes and seven current authority checks per preparation remained. The measured relay means were 40.71–41.04 ms outbound and 40.54–40.56 ms inbound.

The following means give each trial equal weight. The first pass still protects every retained buffer. The second pass is the change. The two nested timers exclude a small amount of surrounding bookkeeping.

| Mean per preparation | A before | A shared | B before | B shared |
| --- | ---: | ---: | ---: | ---: |
| Protect retained | 25.31 | 25.76 | 12.57 | 13.02 |
| Visit previous and erase | 24.13 | 6.78 | 11.29 | 2.25 |
| Entire adoption | 49.51 | 32.59 | 23.91 | 15.33 |
| Entire preparation | 274.73 | 265.58 | 193.59 | 187.57 |

Mean total preparation fell by about 3% on both writers. Only the second pair improved on that measure. The fixed local send fell by 18.5 and 39.0 ms. Those figures exclude the transport interval and include work outside preparation. Comparing old, quieter trials with these would confound host and code changes.

## Where the B → A delay appeared

These are **means for the slowest 15 cards by total arrival in each run**, separate from the p95 values above. Several cards can share a page. The first five intervals partition each card's arrival. The last two columns describe portions of the pickup interval, measured on A.

| Run | Enter to submit | Submit to commit | Commit to page | Page to durable | Durable to display | Total | A sending during pickup | Sweep before fetch |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 0206 first | 761 | 52 | 1484 | 228 | 102 | 2627 | 871 | 37.9 |
| Shared first | 869 | 54 | 1719 | 50 | 82 | 2774 | 1086 | 43.9 |
| Shared second | 1001 | 125 | 1579 | 65 | 103 | 2873 | 652 | 438.2 |
| 0206 second | 881 | 54 | 1485 | 49 | 87 | 2556 | 938 | 26.8 |

A's outgoing send occupied more of pickup in the first pair and less in the second. In the second candidate run the [sweep interval](../../../test/automatic-history-lab/pickup-probe.mjs) was unusually long. This label starts at sweep entry and includes time before the next fetch, including the [receive status check](../../../src/crdt/accountReceiveDriver.ts). It cannot distinguish storage queue waits, CPU work or descheduling. The same interval averaged 39.3 ms across all B → A arrivals in that run. It would be premature to assign 438 ms to a particular check.

The next discriminating comparison would repeat both orders with comparable host load, marking the request, start and completion of that initial status read. Keep measures of A's competing sends. No scheduler behavior was changed here.

## Reproduction

[Fixed send](../2026-12-11-send-storage/README.md) with the warmed four-card fixture and order `abba`. [Live probe](../2026-12-12-send-preparation/800-method.md) with `LAB_PREPARATION_DETAIL=1` during the build. Enable coordinated batching, range receive, incremental verification, automatic service history and automatic local retention with resume on both builds. Reuse the two phase 805 Flag bundles as the reference. They have the same Worker hashes as before. No other candidates are active. The counter transforms do not participate in any time measurement.

Each live trial used a fresh copy of the same saved generated profiles and loopback service, including 1,000 uploads from A and 101 from B at the beginning. Two desktop Chromium writers each entered a card every 400 ms for 120 seconds. Gateway traffic including notifications was delayed 40 ms per direction. The static app was local. No service request logs, personal data, phones or CPU throttling. Enter to first peer DOM observation includes batching, transport and receiving. Preparation is elapsed Worker time for the envelope and signed submission per position. Protect and retire are nested inside adoption, which is itself inside preparation. Sums of nested timers would double-count time.

| Account Worker SHA-256 | Fixed | Simultaneous |
| --- | --- | --- |
| 0206 | `a7da47d013ad1d122cc23f4f18dab8c4aeb7f4243cfde266f49ef07c8d315e0f` | `9c380ccf524c2801bab188908370ba6ec7de4cc92e18441d0ef615d048d0af0e` |
| Shared walk | `9e84327be9ed12b9b4e422064c24f8189a54aea5a2cc41f54707e0741093c053` | `6c74c536be7f0e3ab81c00dd449f8860e3e8223ed5d40eb09a295a5f99c68454` |

Run `node check-walks.mjs` in this directory to check the saved counts, fixed positions, phase boundaries, protected buffers, completed sends, load counts and arrival coverage. Each live trial has its own matching `-host.json` with elapsed time, the fraction of all cores busy and one-minute load averages at entry and exit. Host busy includes unrelated work. It cannot attribute a stall to this app.

## Checks

The candidate passed 119 cases across 13 focused files, including receipt turns, account ledger limits, oracle replay, ownership, warm reads and the fold flag. The independent enumeration control and 200 generated alias cases are in the candidate. The original implementation failed the new visit-count assertion. TypeScript, formatting, focused lint, preparation and pickup probe controls, census, inventory and 28 registration and inventory tests passed. The two additional tests belong to a file whose dynamic census runs separately. The initial attempt to include them in the general denominator was incorrect and failed the inventory tests. That change was removed and the general count remains 3,209. Planning still reports 619 unresolved obligations of 1,197. No full unit, native or release campaign was run.
