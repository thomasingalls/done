# Phase 692. Type at the start of Create below and above the installation limit

The two active runs used real signed history and the current 4,194,304-byte install preflight. Each started with the same two-device phase 686 snapshot. Device A bulk-added generated off-day cards through the normal editor command and encrypted delivery. B remained closed. Each measured arm received a fresh copy. The instrumented Create counted card IDs by their generated text prefixes in the independently replayed document before the size verdict. All expected cards and characters were there. An independent driver submitted the next trusted character 25 ms after scheduling Enter, irrespective of the state of compose.

| Observation | 110 cards, 12,000 characters each | 120 cards, 12,000 characters each |
|---|---:|---:|
| Encoded Yjs state | 1,368,812 B | 1,492,512 B |
| Install bytes required | 4,108,972 B | 4,480,072 B |
| Current size check | fits | refused |
| Exact-cut replay | 8.275 s | 8.294 s |
| Replay start to size decision | 8.65 s | 8.71 s |
| Enter dispatch to first card DOM, idle / active | 29 / 25 ms | 26 / 31 ms |
| Following trusted character present, idle / active | yes / yes | yes / yes |

The refused run spent about 95% of its time before extracting the final document. After replay, encoding, sealing, verifying the checkpoint and reaching the size check took 0.41 s. An early size check once the exact encoded payload exists could save part of that last interval. The service position count, source byte sum and visible text size alone cannot prove a snapshot is oversized. Replay can merge or delete text. These runs do not establish which part of the minutes-long phase 684 Create dominated on the original history.

All runs used desktop Chromium, normal CPU, loopback and no added latency. Both markers were submitted near replay start. This is one observation per arm. See the ordered [observations](observations.json), including compose emptiness, read-only state, warning state, trusted keys, first animation frame and journal write. No change to a reader or writer limit. This comparison varies total bytes for one document shape. It does not cover the memory high-water mark, installation, reduction or offline recovery.

## Reproduction

Build using the phase 691 Vite config and flags. Run Playwright with test/history-create-lab/playwright.config.ts. Provision twice with LAB_SNAPSHOT pointing at phase 686, LAB_SEED_SIZE=12000, LAB_SEED_COUNT=110 or 120, and LAB_SEED_OUTPUT pointing to a fresh directory. Set LAB_BUILD and LAB_ARTIFACTS as for phase 691. For each pair unset LAB_SEED_OUTPUT and use its generated snapshot as LAB_SNAPSHOT, setting a separate LAB_RESULT_PREFIX. Run metrics.py on the idle and create JSON files from each pair in that order. Keep the synthetic browser profiles and service keys outside git.
