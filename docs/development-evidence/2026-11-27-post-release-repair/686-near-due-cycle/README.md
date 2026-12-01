# Phase 686. Automatic history from a saved near-due account

## Starting state

Two generated, locked Chromium profiles and their matching SQLite service start with one independently admitted snapshot. Its signed cuts are A80 and B9. The service already has A1000 and B101, so 1,012 uploads lie beyond those cuts, 12 below the normal trigger. The first snapshot needs 6,636 bytes to install. This fixture exercises a small installation at a realistic trigger. It does not replace the oversize case in phase 684.

The inputs were the matching phase 565 lab captures named `seed` and `snap-1000`. The [builder](../../../../test/automatic-history-lab/near-due.mjs) submits archived uploads to the earlier service via its normal decision owner up to A80/B9 and requires identical signed response bytes. The [seed admission](../../../../test/automatic-history-lab/admit-seed.spec.ts) uses both browser profiles with automatic service history off to create and independently verify the first snapshot. The final assembly checks every column of each earlier decision against the later store, both signed head links against their exact decision, the two distinct credentials, catalog tip and exact distance. It moves only the genuine checkpoint, admission and catalog into a disposable copy of the later capture. Both browser profiles come unchanged from that later capture. It publishes the fixture directory only after assembly succeeds. Thus setup does not simulate the second Create, Verify or Prune, or seed a client-side acknowledgement of the first admission.

The reusable snapshot is saved outside version control in `.dev/lab-fixtures/phase686-near-due/` in this worktree. It contains synthetic credentials and is for localhost only. A scored run copies it before opening it. The small public description is [fixture.json](fixture.json).

## Reproduction

To rebuild the fixture, set ARCHIVE to the original phase 565 lab directory, FIXTURE to a new disposable directory, and LAB_BUILD to an absolute packaged build with automatic service history off and membership continuation enabled in the service. Run these from the repository root with Node's TypeScript support. Ports 54611 and 54624 must be free.

```sh
node --experimental-strip-types test/automatic-history-lab/near-due.mjs prepare "$ARCHIVE" "$FIXTURE"
LAB_PREFIX="$FIXTURE/prefix" node_modules/.bin/playwright test --config test/automatic-history-lab/seed.config.ts
node --experimental-strip-types test/automatic-history-lab/near-due.mjs assemble "$ARCHIVE" "$FIXTURE"
```

For the scored run, use the [phase 680 materializer and instrumented build flags](../680-automatic-history-lab-preflight/README.md). Set LAB_BUILD to the instrumented build, LAB_SNAPSHOT to the saved directory and LAB_OUT to a new absolute scratch JSON path. Use the normal 1,024 threshold, default typing and day cadence, a loopback service, a twelve-minute typing ceiling and a fifteen-minute test timeout. No History buttons are pressed. The observer records the actual installation size and independent admission at the end. Events otherwise sharing a Worker clock millisecond get an ordering increment within that millisecond. The scorer and its tolerances are unchanged.

```sh
LAB_MAX_TYPING_MS=720000 LAB_TIMEOUT_MS=900000 node_modules/.bin/playwright test --config scripts/performance/lab594/playwright.config.ts
python3 test/automatic-history-lab/score.py "$LAB_OUT" --json score.json
python3 test/automatic-history-lab/arrival-windows.py "$LAB_OUT"
```

## Scored cycle

All five gates passed on the first scored run, which took 8.4 minutes. A created snapshot 2 in 13.8 s, B independently verified it in 13.2 s, and B received a positive prune result in 3.0 s. Its scheduler reported sequence 2, pruned true, no pending proposal and no saved admission. A resumed and cleared its saved step. The service went from zero retired positions to 80 original and 9 peer positions, exactly the older cut. Snapshot 2 required 987,041 bytes of the 4,194,304-byte install budget. Typing stopped after the confirmed prune and the normal 70-second quiet observation. The final census found all 2,269 cards once on each device across five lab days.

| Gate | Result |
|---|---|
| Start after save and recheck | Pass. Six starts per device, zero violations. |
| Automatic Create, Verify and Prune | Pass. One of each, zero failed, parked or halted commands. |
| Local card timing | Pass. A's worst gated card took 609 ms against 1,454 ms. B's took 527 ms against 1,530 ms. These are slot-to-DOM measurements. |
| Peer arrival | Pass. Worst gated arrival 13.125 s against 23.659 s. For the 1,902 cards with the peer continuously on the same day, median 3.911 s and p95 8.314 s. |
| Request allowance | Pass. Zero 429s in 2,214 browser-observed requests. |

[Full score](score.json) · [Service counts and scheduler replies](outcome.json) · [Peer observation windows](arrival-windows.json). This is one loopback run with two generated devices. The starting account was already enrolled. This run exercises a prune of 89 positions. It does not characterize very large prunes, installation past the size limit, a first join, or latency on a phone.
