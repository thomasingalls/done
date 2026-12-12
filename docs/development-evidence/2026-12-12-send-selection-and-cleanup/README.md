# Phase 838 · Keep the shared cleanup traversal on its own

**Take Walk into the sequential patches. Leave Open and Both separate.** Walk reduced local send time in both fixed pairs and shortened preparation for both writers in both orders. Adding Open cost B → A tail latency relative to each single change in both blocks. The reliable gain is less local work. No build demonstrated a repeatable improvement in both directions across all the measures.

[Plan](836-plan.md) · [Exact fixed upload and Worker identities](837-fixed.md) · [Recalculate](check-live.mjs) · [Prior ten-load attribution](../2026-12-12-send-shape-checks/834-sends.md)

## Two profiles writing at once

Base includes the repaired scheduler. Open combines source selection with the initial publication decision after checking current authority. Walk shares a synchronous traversal during replacement of a verified result. Both is their combination. Follow the links for individual timing and host records. Each pair of values is A / B for local measures and A → B / B → A for arrival. Preparation is mean elapsed envelope plus submission preparation per new position. Adoption is the part of that work installing verified views. Arrival starts at trusted Enter and ends at the first peer DOM observation. Times in ms, in execution order.

| Trial | Host busy | Cards | Uploads | Adoption | Preparation | Arrival p50 | Arrival p95 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| [Base 1](matrix-base1.json) | [70.63%](matrix-base1-host.json) | 300 / 300 | 156 / 173 | 49.88 / 24.97 | 264.67 / 189.56 | 1190 / 1146 | 1993 / 2045 |
| [Open 1](matrix-open1.json) | [67.37%](matrix-open1-host.json) | 299 / 299 | 160 / 178 | 48.78 / 23.58 | 250.06 / 171.36 | 1147 / 1071 | 1915 / 1874 |
| [Walk 1](matrix-walk1.json) | [70.99%](matrix-walk1-host.json) | 300 / 300 | 161 / 177 | 31.76 / 15.62 | 245.62 / 180.95 | 1124 / 1157 | 1792 / 1871 |
| [Both 1](matrix-both1.json) | [66.39%](matrix-both1-host.json) | 300 / 300 | 160 / 177 | 31.28 / 15.00 | 235.85 / 172.47 | 1116 / 1089 | 1950 / 1974 |
| [Both 2](matrix-both2.json) | [57.08%](matrix-both2-host.json) | 300 / 300 | 170 / 181 | 29.93 / 13.95 | 218.38 / 156.49 | 1032 / 1034 | 1696 / 1867 |
| [Walk 2](matrix-walk2.json) | [62.68%](matrix-walk2-host.json) | 300 / 300 | 162 / 182 | 30.47 / 14.56 | 234.91 / 166.47 | 1137 / 1042 | 1886 / 1861 |
| [Open 2](matrix-open2.json) | [63.31%](matrix-open2-host.json) | 300 / 300 | 158 / 177 | 49.31 / 23.35 | 250.51 / 172.16 | 1135 / 1052 | 1752 / 1700 |
| [Base 2](matrix-base2.json) | [58.07%](matrix-base2-host.json) | 300 / 300 | 161 / 183 | 46.28 / 22.29 | 245.56 / 171.11 | 1120 / 1063 | 1757 / 1819 |

All 4,798 entered cards appeared on both devices. A time-based loop submitted 299 per side in Open 1. No entered card was missing after drain. Every one of the 2,716 accepted uploads matched a productive send, a completed envelope and a completed submission in the corresponding aggregates. The [arrival harness](../../../test/automatic-history-lab/arrival-summary.mjs) rejects a duplicate acceptance at a position, a duplicate marker in durable receipts or missing stages before emitting the summaries.

All 16 owners finished independent replay with equality after writing stopped (2.63–5.40 seconds), including a fresh authority check and disk read. None had an unfinished check at the end. Both single and combined selections kept four envelope and three submission authority checks, three independent publication checks before the envelope-related writes, an independent proposed submission check, four durable writes and one shape and rolling check per load. The nine-load variants saved just the first redundant selection. No count, rolling deadline, or integrity condition was removed.

## Decision by treatment

- **Walk** reduced adoption by 18.12 / 9.35 ms and 15.81 / 7.73 ms across the two blocks. Time in the first traversal stayed close. Time in the second traversal fell from 24.17 / 11.64 to 6.56 / 2.19 ms in block 1 and from 22.57 / 10.39 to 6.37 / 2.07 in block 2. The number of adoptions per preparation varied slightly. Cost per adoption fell in every comparison. Whole preparation fell by 19.05 / 8.61 and 10.65 / 4.64 ms even though the machine was busier during both Walk runs. Peer p95 fell by 201 / 174 ms in the first block and rose by 129 / 42 ms in the second. The earlier [808](../2026-12-12-verified-buffers/README.md) B → A regression did not repeat consistently here. A peer speedup remains unproved.
- **Open** shortened the opening itself by 11.28 / 9.17 and 9.12 / 6.88 ms. B → A p95 was the best of the candidates both times. Overall preparation fell in block 1 but rose by 4.95 / 1.05 ms in block 2. Fixed local time rose in both pairs. This is worth retaining for future comparisons, especially for peer delivery, but it does not meet the local criterion.
- **Both** saved 28.82 / 17.09 and 27.18 / 14.62 ms of preparation against Base. That is the largest consistent preparation gain. B → A p95 rose against Open by 100 and 167 ms and against Walk by 103 and 6 ms. Against Base it fell by 71 ms and rose by 48 ms. The repeated direction against the single changes meets the plan's conservative hold condition. Six milliseconds alone is unpersuasive. Host busy time was lower in Both than in either single trial in each block. This evidence does not establish a causal interaction.

## Why faster preparation need not speed up the last cards

The slowest 15 B → A cards in each trial are selected on **total** arrival time. These are means of that subset, distinct from the p95 observation. Intervals that overlap a send or receive turn include waiting. They do not measure CPU time or prove the turn blocked a particular card.

| Trial | Enter to submit | Service acceptance to page return | Total |
| --- | ---: | ---: | ---: |
| Base 1 | 815 | 1292 | 2335 |
| Open 1 | 1012 | 959 | 2134 |
| Walk 1 | 902 | 1020 | 2096 |
| Both 1 | 1594 | 727 | 2500 |
| Both 2 | 782 | 1155 | 2110 |
| Walk 2 | 780 | 1236 | 2196 |
| Open 2 | 1275 | 552 | 1985 |
| Base 2 | 968 | 970 | 2088 |

In Both 1, 896 ms of the 1,594 ms before submit overlapped the writer's receive turns. In Both 2 the longer interval was on the other side. Of the 1,155 ms waiting for the page, 734 ms overlapped the reader's send turns. The excess moved between stages. The aggregate record cannot identify the precise point at which each card became eligible for a send or its peer for a read. A useful next comparison would distinguish waiting for eligibility, waiting for a turn and time in service for the same cards, with explicit batch boundaries.

## Reproduction and limits

Use the [phase 831 procedure](../2026-12-12-warm-audit-scheduling/README.md) and [these builds](837-fixed.md), each on a fresh copy of the generated near-due pair. The two profiles write concurrently, one card per side every 400 ms for 120 seconds, followed by drain and 45 seconds of quiet observation. The simulated relay adds 40 ms per direction. No fixed-profile switch or ten-site shape probe. Each trial ran alone with no other test suite. Host busy is the fraction of total logical CPU time spent outside idle between Playwright start and exit. It includes other programs. Reversing order cannot control that load or the exact phase of two concurrent editors relative to their batch timers.

Run `node check-live.mjs` to validate all saved summaries and print per-trial comparisons. These were generated accounts on desktop Chromium. We used no CPU throttling or production traffic. There was no mobile run. The two runs per treatment share the generated starting point, and cards share batches and service state. They are not independent statistical replications.
