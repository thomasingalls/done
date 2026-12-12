# Phase 805 — Verified loads during simultaneous writing

**Keep the single maintenance flag in the series. Keep the combined opening separate.** A verified load reuses an open view and performs fresh checks. On the fixed fixture all 17 loads in a complete send were warm. Seven were for the envelope, three for the signed submission and seven for surrounding operations. One opening selection can cover two of those ten preparation loads. The other improvement removes a second record comparison inside each load, without removing the load.

[Plan](802-plan.md) · [Fold observation and fixed history](803-fold-observation.md) · [Ten loads explained and combined opening](804-opening.md) · [Check the saved results](check-loads.mjs)

## Simultaneous writing

Two generated Chromium profiles wrote a card every 400 ms for 120 seconds each. Every run started with a fresh copy of the same profiles and service. A started with 1,000 uploads, B with 101. The relay between gateway and service delayed each direction, including notifications, by 40 ms. The two blocks used opposite orders. Host busy is the all-core fraction over each invocation, not the application's share. All times below are ms. Preparation is mean elapsed envelope plus submission time per fresh accepted position on each writer. Arrival runs from Enter to observation in the peer DOM. Each pair of values is A → B / B → A.

| Trial in order | Cards per writer | Accepted positions | Host busy | Mean added delay out / in | Preparation | Arrival p50 | Arrival p95 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| [0202](flref1.json) | 300 | 153 / 176 | 53.25% | 41.28 / 40.97 | 263.3 / 191.1 | 1187 / 1114 | 1985 / 2023 |
| [Flag](flbit1.json) | 300 | 161 / 186 | 59.77% | 41.24 / 40.93 | 247.9 / 169.3 | 1094 / 1072 | 2024 / 1782 |
| [Combined](flone1.json) | 299 | 165 / 188 | 55.00% | 41.25 / 41.01 | 231.2 / 157.8 | 1064 / 1074 | 1976 / 1968 |
| [Combined](flone2.json) | 300 | 167 / 182 | 57.54% | 41.21 / 41.03 | 228.7 / 162.3 | 1062 / 1111 | 1749 / 2113 |
| [Flag](flbit2.json) | 300 | 162 / 189 | 55.28% | 41.20 / 40.93 | 243.9 / 158.6 | 1070 / 1049 | 1990 / 1852 |
| [0202](flref2.json) | 300 | 155 / 177 | 52.33% | 41.80 / 41.06 | 263.0 / 187.3 | 1167 / 1176 | 2003 / 2121 |

All 3,598 submitted cards appeared locally and remotely after draining. One trial issued 299 per writer in the allotted interval. Across the six runs 2,061 accepted positions matched 2,061 productive sends and as many completed preparations of each kind. Each preparation kept four authority checks for the envelope and three for submission, three durable writes for the envelope and one for submission. The fixed sends had eleven fresh authority checks including operations outside preparation.

## What changed

Each figure below is the unweighted average of the two trials for the indicated arm and writer. Percentiles are averages of per-trial percentiles. The nested timings overlap and must not be summed.

| Build | Preparation loads | Preparation | Inside loads | Separate flag lookup | Adopting verified buffers | Equality or prefix check | Store shape |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 0202 | 10 | 263.2 / 189.2 | 176.9 / 123.6 | 27.1 / 23.7 | 44.3 / 22.0 | 37.6 / 34.1 | 37.4 / 21.6 |
| Flag | 10 | 245.9 / 164.0 | 158.8 / 100.7 | <0.1 / <0.1 | 44.2 / 22.0 | 38.2 / 34.6 | 38.6 / 22.2 |
| Combined | 9 | 230.0 / 160.1 | 144.5 / 96.7 | <0.1 / <0.1 | 44.1 / 21.8 | 34.3 / 31.1 | 33.0 / 20.9 |

The flag saved 17.3 ms on A and 25.2 ms on B per preparation. Both orders improved on both writers, and both fixed sends improved. The extraction itself is now charged inside verification. The separate lookup measures only consulting the observation. Faster preparation also coincided with more, smaller uploads for much the same typing. No claim about total CPU or battery follows from time per position.

For the flag, average median arrival fell from 1,177 to 1,082 on A → B and 1,145 to 1,061 on B → A. The A → B p95 changes went in opposite directions (+39 and −13). B → A p95 improved by 241 and 269. Adding the combined opening further improved A → B p95 by 48 and 241, while B → A p95 rose by 186 and 261 relative to the flag. Both combined p95 averages were below 0202. Two blocks on one host with varying load cannot establish a lasting regression or a general end-to-end gain. The mixed fixed result for the combined opening also argues for keeping it optional.

The next measured target is adopting verified buffers. The [ownership walk](../../../src/crdt/verificationOwnership.ts) has to distinguish shared backing storage from retired buffers before erasing them. Its cost stayed near 44 / 22 ms despite the other savings. Measure the walks and shared references before changing them. Preserve erasure of dropped bytes, isolated caller projections, full prefix checks and independent precommit verification.

## Reproduction and limits

Use [phase 764](../2026-12-11-send-storage/README.md) with the warmed four-card fixture and order `abba` for each fixed comparison. For simultaneous runs follow [phase 800](../2026-12-12-send-preparation/800-method.md) with `LAB_PREPARATION_DETAIL=1` for the diagnostic build, automatic history and retention on, and no earlier optional patches. Use 0202 for the original, 0204 for Flag, and the standalone phase 804 experiment on 0206 for Combined. The intervening changes after 0204 add evidence only. Keep the build and its timing transform together. Each live trial has a matching `-host.json` file. Run `node check-loads.mjs` here to check the fixed and live files without rebuilding.

| Account Worker SHA-256 | Fixed | Simultaneous |
| --- | --- | --- |
| 0202 | `c7a518e82e5166e8bac53a0a53ae669e6c97189a601a6acac946a43b692cc4b4` | `28673448073b6444fd4e526b9c955e0d3c40f3140e9fa81d9811a84f74edcca8` |
| Flag | `a7da47d013ad1d122cc23f4f18dab8c4aeb7f4243cfde266f49ef07c8d315e0f` | `9c380ccf524c2801bab188908370ba6ec7de4cc92e18441d0ef615d048d0af0e` |
| Combined | `a0435328c772c609bcbc109180acc2df50578b0f270c5ddd1acd98860fefb057` | `d68d9a074298e2c3c2c794c1c20fe89882bb3f59ab6087f9c05ca07815beb0f3` |

Focused results on Flag include the 101 tests in phase 803 and 106 cases in the eight delivery and scheduling files, which overlap. Combined passed 117 in those eight files. Both passed the same 12 native delivery, signing, recovery and reconciliation controls and 28 registration and inventory checks. The main series includes four new verification cases, bringing the general inventory to 3,209. The main inventory was regenerated after updating the two case-count assertions. The runtime census matched. The preparation and pickup probe controls passed. Release planning still lists 619 unresolved obligations out of 1,197. No full release campaign, real accounts, phone measurements or service request logging.
