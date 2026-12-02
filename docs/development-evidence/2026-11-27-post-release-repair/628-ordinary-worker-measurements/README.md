# Phase 628 — Cost of ordinary identity checking

Keep the new check at open and append. At both depths the median added comparison of one newly received frame took 0.4 ms. A batch with 21 authenticated originals took 1.0 ms at both depths in the instrumented run. Whole Worker validation got slower with depth even with warm identity checking disabled. The additional check did not show a repeatable depth penalty on these histories. This observation is specific to these shapes and sizes. Fresh ownership, replacement rows and authority invalidation still require a rebuild.

## Typing with an independently writing peer

Each run started with the stated physical row count in a generated joined Account, using fake IndexedDB in a real Chromium dedicated Worker and the normal Window mirror. One key was submitted every 100 ms for 60 seconds, independently of previous acceptance. Another publisher offered one signed edit every two seconds. The harness drove both authenticated lanes, including durable receive and the service's actual submit decision. Times are elapsed in the Worker including awaits, not sampled CPU. Timed validation starts at owner validation entry and ends at settlement; it excludes other network and IndexedDB work. The added measurement starts before capsule extraction and ends after identity comparison; original receipt callbacks are also part of total validation.

| Saved rows | Warm append validations | Full validation median, enabled / disabled | Added check mean, all appends | Added check median, 1 / 21 originals | Longest key wait | Sent / received by 60 s |
|---:|---:|---:|---:|---:|---:|---|
| 36,864 | 209 | 44.0 / 42.8 ms | 0.258 ms | 0.4 / 1.0 ms | 11.1 ms | 29 of 30 / 30 of 30 |
| 44,900 | 209 | 52.8 / 52.9 ms | 0.229 ms | 0.4 / 1.0 ms | 28.8 ms | 29 of 30 / 30 of 30 |

All 600 keys were accepted in each run. Sending finished at 60.63 and 60.74 seconds. Receiving finished at 58.57 and 58.67 seconds, after the last peer edit at 58.11 seconds. The first repetition saw the same lane counts and longest key waits of 24.6 and 12.4 ms. At both depths the timed run saw 150 validations with no new admitted frames and 30 with a single peer frame. The larger local batches account for the balance. Separate warm-disabled controls retained full cold verification and ordinary ledger validation. Medians of whole validation grew by 8.8 ms enabled and 10.1 ms disabled. Comparing two depths on generated desktop accounts cannot establish constant cost for arbitrary workspaces, especially for a large Yjs document or many overlapping clock claims. [Per-validation timings, key waits and peer timeline](peer.jsonl).

## Own-stream stress case

A second generated shape had 4,094 or 4,987 prior signed positions. The loop read back every submitted position on the same publisher before recording its delivery response. It signed and verified real evidence. This is a deliberately serial harness, independent of the packaged scheduler.

| Saved rows | Median added check, 32 originals | Longest key wait | Positions complete at 60 s | All 21 complete |
|---:|---:|---:|---:|---:|
| 36,864 | 6.8 ms | 28.3 ms | 10 | 121.23 s |
| 44,900 | 6.8 ms | 77.1 ms | 7 | 151.13 s |

Both depths had 18 comparable 32-original batches. This loop fell behind during typing and drained after it stopped. No warm-disabled control was run on this shape, so these results do not attribute its backlog to a single component. [Timings and signed-position counts](own.jsonl).

## Cold open and memory

| Saved rows | Same sealed store, open without / with check | Paired difference | Capsule extraction and comparison | Peak sampled increase over extraction entry |
|---:|---:|---:|---:|---:|
| 36,864 | 16.598 / 16.774 s | +175.6 ms | 162.9 ms | 4,782,558 B (4.56 MiB) |
| 44,900 | 19.299 / 19.065 s | −234.3 ms | 171.7 ms | 5,767,519 B (5.50 MiB) |

Both differences were inside the one-second additional-open limit. One pair per depth, so the negative difference is not evidence that comparison makes opening faster. The memory run used a separate Worker and forced collection at named live boundaries, including while the comparison clone existed. The table subtracts used V8 heap plus backing storage just before capsule extraction. Receipt observations collected earlier in authenticated replay are already live at that point. The peak is sampled and excludes transient allocations between samples. Absolute sampled Worker peaks were 577,625,461 and 701,651,639 bytes, most of which belonged to fake IndexedDB and the existing verifier. [Paired openings and heap readings](open.jsonl).

## Controls and reproduction

Each run of `ORDINARY_CONTROL=fork-identity` or `exempt-admitted` with `vitest run --config test/ordinary-replay/controls.config.mjs test/local-baseline/replay-observation-boundary.test.mjs` deliberately fails its signed-case assertion. Dropping the competing clock claims returned covered for different text. Exempting admitted writing returned covered for a missing update. An inconclusive ordinary owner's negative permission also withholds reduction before preparation, even if the downstream planner is available. A covered status grants no deletion permission.

Use `ORDINARY_PEER_ROWS=36864 ORDINARY_RESULT=/tmp/peer.json FOLD_MEASURE=single node --test --test-name-pattern='retired checkpoint cut on a physically reduced device' test/account-ceremony/content-transfer.test.mjs` for the two-publisher run. Repeat at 44900. Add `ORDINARY_WARM_CONTROL=1` for the disabled comparison arm. For the serial own-stream run use `ORDINARY_ROWS=36864 ORDINARY_RESULT=/tmp/own.json node --test test/ordinary-replay/worker-depth.mjs`. Add `ORDINARY_OPENS=1` for timed opens and heap collection. The hidden and disabled arms exist solely in the disposable build transform. No personal accounts, phones or external services were measured.
