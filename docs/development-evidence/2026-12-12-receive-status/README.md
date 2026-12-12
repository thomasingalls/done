# Phase 811 — What held up the first peer read?

**Keep the current receive status check.** The previous 438.2 ms observation did not recur. Initial status calls took 9.65 ms on average at B and 12.06 ms at A, with a maximum of 50.2 ms. During the slowest arrivals the receiver was busy sending its own writing for roughly three fifths of the wait for the incoming page. That competing work deserves the next measurement.

[Plan](809-plan.md) · [Probe, controls and reproduction](810-method.md) · [Check the saved results](check-status.mjs) · [Earlier comparison](../2026-12-12-verified-buffers/README.md)

## Two writers

Each 120-second run started with fresh copies of the same generated profiles and service. A had 1,000 prior uploads, B had 101. Both Chromium writers entered a card every 400 ms. A loopback gateway added 40 ms per direction to service traffic including notifications. Observed mean delays were 41.32–41.85 ms outgoing and 41.07–41.11 ms incoming. Both builds include the maintenance flag repair. Standard uses the runtime at 0209. Shared adds only the phase 807 experimental buffer traversal. The diagnostic probes are on both builds. Trial order reverses phase 808. The short pilot is excluded.

Pairs of numbers are A → B / B → A. Times are milliseconds from Enter to the first observation in the other editor. Busy is the fraction of host CPU time in use across all cores, including unrelated work.

| Run in order | Host busy | Cards per writer | Uploads | Median | p95 |
| --- | ---: | ---: | ---: | ---: | ---: |
| [Shared 1](rsopt1.json) | [48.71%](rsopt1-host.json) | 300 | 171 / 193 | 1,032 / 1,032 | 1,810 / 1,722 |
| [Standard 1](rsstd1.json) | [48.61%](rsstd1-host.json) | 299 | 168 / 189 | 1,052 / 1,034 | 1,790 / 1,834 |
| [Standard 2](rsstd2.json) | [47.50%](rsstd2-host.json) | 300 | 168 / 189 | 1,029 / 998 | 1,879 / 1,896 |
| [Shared 2](rsopt2.json) | [43.45%](rsopt2-host.json) | 300 | 175 / 191 | 980 / 991 | 1,575 / 1,752 |

All 2,398 entered cards appeared locally and remotely after draining. There were 1,444 accepted uploads. Each had seven envelope loads and three submission loads, with four and three authority checks respectively. No combination of reads or weakening of verification was tested.

On this quieter host, Shared reduced B → A p95 by 112 and 144 ms. In phase 808 it increased B → A p95 by 31 and 291 ms with host busy at 76.32–84.43%. A → B was mixed in both rounds. The new probe, run order and machine conditions differ between rounds. These four pairs cannot establish the effect on arrival latency or assign it to load.

The reduction in verified view adoption time repeated in every pair. In this round the two trial means averaged 43.08 → 27.80 ms per upload on A and 21.33 → 13.38 ms on B. Total envelope and submission preparation including adoption fell from 228.71 to 211.55 ms on A and 158.07 to 146.60 ms on B. Keep Shared separately applicable while investigating the remaining stalls.

## Where the first status read spent time

Each call counts once even if multiple cards waited for it. The receiver is opposite the sender (`from`) in the checker. The means below are weighted by calls. The p95 column gives the range of four separate trial percentiles. Small components including projection, scheduling outside the queue and settlement are in the JSON.

| Receiver | Calls | Mean ms | Trial p95 ms | Max ms | Queue | Authority | Store shape | Rolling audit | Validate |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| A | 881 | 12.06 | 23.9–35.3 | 50.2 | 0.68 | 1.94 | 3.56 | 0.61 | 5.15 |
| B | 1,112 | 9.65 | 14.4–17.9 | 49.6 | 0.17 | 2.39 | 2.24 | 0.62 | 4.13 |

A's longest call in Standard 2 spent 15.7 ms behind a journal flush, 0.2 ms in other queue time, 2.8 ms on authority, 4.3 ms on store shape and 26.2 ms validating. No observed status call took the full physical read path. The probe also counted 190 other pre-fetch and 2,178 post-fetch calls. The trace ends with sync still running. Incomplete sweeps at that boundary need not have a matched post-fetch call.

The [phase 808 observation](../2026-12-12-verified-buffers/README.md) was the mean overlap with all initial sweep intervals for 15 slow B → A cards in one trial. One pause can affect several cards. The old aggregates cannot identify what ran during that pause. In this round each card's clipped component sum reconciled to its original sweep time within 0.002 ms before rounding.

## What the slowest cards waited for

Take the 15 slowest cards by total arrival in each direction in each trial and average their elapsed overlaps. Each entry below averages two such means, in ms per card. Pickup runs from service acceptance to the page carrying the position reaching the receiver. Sending includes a send already under way at acceptance, later sends chosen when both lanes were due, and other sends. Preparation is part of sending and overlaps those categories. The own-stream read is separate. The table omits other receive and scheduling work.

| Direction and arm | Pickup | Initial sweeps | Sending | Already sending | Later, both due | Preparing sends | Own reads |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| A → B Standard | 809 | 17.1 | 476 | 146 | 300 | 199 | 140 |
| A → B Shared | 774 | 18.5 | 475 | 199 | 276 | 176 | 108 |
| B → A Standard | 929 | 20.2 | 598 | 182 | 416 | 323 | 83 |
| B → A Shared | 953 | 20.5 | 567 | 192 | 375 | 318 | 88 |

One specific next probe is the [saved submission readback](../../../src/crdt/accountDelivery.ts) on A. For B → A the four runs' `preparation.duringPickup["submission.submissionReadback"]` values in order were 209.65, 31.53, 102.75 and 21.36 ms per slow card. The p95 of A's individual readbacks was only 19.3, 22.3, 22.7 and 18.2 ms respectively. The two measures have different denominators. A slow card may span more than one send and several cards may share one unusually long readback. Record individual maxima, the number of distinct sends and affected cards, and separate warm validation, any full replay and scheduling delays before changing the [alternating scheduler](../../../src/crdt/accountSyncDriver.ts). Giving every tie to receiving could delay outgoing edits.

## Checks and scope

Run `node check-status.mjs` in this directory to check the four saved aggregates, paired host samples, coverage, completed sends, load and authority counts, timing sums and consistency with the original pickup results. The status, pickup and preparation controls passed. Phase 808's checker still gave its original results. Focused lint and formatting, the 555-file census, inventory and 28 registration and inventory checks passed. Planning still reports 619 unresolved obligations of 1,197. No full unit, native or release campaign, real accounts, phone or CPU throttling. The series adds diagnostics and evidence only.
