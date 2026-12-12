# Phase 764. Fixed history, fixed outgoing cards

[Exact scan repair and fixed comparison](765-scan.md) · [Simultaneous writing and verification](766-writing.md)

Two fresh reopens of the same offline A profile sent the same four source references at position 1,003 in the same order. Their observed send steps were 1,214 and 1,180 ms. The transport wait was 638 and 632 ms, including first use of a fresh service process. **Local work was 576 and 548 ms** after subtracting that interval. [Per-load observations](initial.json).

| Per accepted send | Run 1 | Run 2 |
| --- | ---: | ---: |
| Warm loads, of which selected | 17 / 15 | 17 / 15 |
| Audited physical rows / fresh authority checks | 272 / 11 | 272 / 11 |
| Unchanged comparisons / prefix scans | 11 / 6 | 11 / 6 |
| Record bytes copied | 8,820,824 | 8,820,824 |
| All loads, ms | 333 | 330 |
| Shape checks, ms | 61 | 60 |
| Exact unchanged comparisons, ms | 64 | 64 |
| Exact prefix comparisons, ms | 42 | 41 |
| Proposal checks, ms | 89 | 90 |
| Detached read / selection, ms | 37 / 40 | 37 / 39 |

Timers nest. The two status reads at the beginning, seven envelope loads, three submission loads, four submit loads and the final status load include two full-record reads for the speculative delivery checks. The unchanged and prefix counters measure separate passes here. Each prefix scan awaited a second async routine per row, forming two singleton arrays per call. Both scans consulted the CPU budget twice per ordinary small copied row. The next comparison targets this overhead. Keep all byte comparisons, row metadata, owner checks, authorization, caller isolation, witness checks, counters and rolling audits. No timer or identity match alone establishes equality.

## Reproduction

Use the generated phase 686 snapshot only. The first pilot encountered a separate single-source upload before the four cards. On a fresh clone, waiting without editing produced no upload in 30 seconds. The retained setup enters a warm-up card, waits for both acceptances and the idle indication, disables networking, saves four cards and locks. Each timed run gets a fresh copy of the resulting profile and service, freshly built assets and an independent service process. It must see exactly one new accepted position, all four markers and the same ordered capsule hashes and indexes as the first timed run. Those references are checked locally inside the scratch fixture. The report keeps only aggregate counters and timings. Sealing randomness is fresh. No user data, service request logs, added latency, phone or CPU emulation.

Use the [phase 760 settings](../2026-12-11-peer-arrival/README.md) with the following additions. Set the build variables before building. Keep LAB_FIXED_ROOT outside the repository and outside LAB_SNAPSHOT. Build the baseline at 0165. For a comparison, build the candidate into a second directory with the same flags and set LAB_ALTERNATE to that directory.

```sh
export LAB_FIXED_PROBE=1 VITE_ACCOUNT_LEDGER_PROFILE=1
export LAB_FIXED_ROOT="$dir/offline"
node_modules/.bin/vite build --config test/automatic-history-lab/arrival.config.mjs --outDir "$LAB_BUILD"
LAB_FIXED_ORDER=seed node_modules/.bin/playwright test --config test/automatic-history-lab/steady.config.mjs
LAB_FIXED_ORDER=aa LAB_OUT="$dir/initial.json" node_modules/.bin/playwright test --config test/automatic-history-lab/steady.config.mjs
```

For the paired run use LAB_FIXED_ORDER=abba, with a for baseline and b for candidate. Use whole send minus sendNetwork as the primary local measure. Compare in both orders. For simultaneous writing leave LAB_FIXED_ROOT and LAB_FIXED_PROBE unset, use the phase 761 120-second build and compare both directions in both orders. Keep a candidate out of the product series if local work does not improve consistently or if peer latency shows a repeatable regression.
