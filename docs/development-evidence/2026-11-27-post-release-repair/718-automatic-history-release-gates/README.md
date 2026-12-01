# Phase 718 · Automatic history release gates

All five automatic-history gates passed in a single 8.4-minute Chromium run. It used the product source in the [tested image](../717-automatic-history-release-image/README.md) with the normal threshold, both capacity limits and automatic history enabled. This separate instrumented build ran the two generated devices over loopback at normal CPU speed with no added latency. The materialized lab sources matched a fresh materialization byte for byte. The phase 686 fixture, existing scorer and tolerances were used. Nobody pressed a History command. The broader release-validation campaign was outside this run.

| Gate | Observation |
| --- | --- |
| Start after save and recheck | Six starts per device, zero violations. |
| Automatic creation, independent verification and pruning | A created snapshot 2 in 12.2 s, B verified it in 11.7 s, B confirmed pruning in 2.7 s and A resumed in 1.8 s. Zero parked, failed or halted commands. Snapshot 2 required 879,040 install bytes. |
| Local card timing | Worst gated card on A took 541 ms against 1,200 ms. On B it took 499 ms against 1,182 ms. These timings run from the scheduled card entry to its appearance in the DOM. |
| Peer arrival | Worst gated arrival took 11.85 s against 24.08 s. For the 1,925 cards whose peer continuously showed the same day, median was 3.78 s and p95 was 7.54 s. |
| Request allowance | Zero HTTP 429s across 2,250 observed requests. |

The scorer saw both devices display all 2,281 newly entered cards exactly once across five days. The two retained snapshots had distinct producer and verifier credentials. The account ended with exactly 80 original-stream and nine peer-stream retirements at the older cut. The lab ended after the quiet observation. These measurements cover a generated desktop workspace on loopback. Same-day arrival remains measured in seconds.

[Score](score.json) · [Ledger counts and card census](outcome.json) · [Peer observation windows](arrival-windows.json). Phase 717 exercised the exact immutable image and the production-size slice boundary. The 89 retirements in this browser fixture fit in a single slice. The two-slice returning-reader case, mid-request expiry and lost final response are recorded separately there.

## Reproduce

Follow the phase 686 scored-cycle instructions on the patched source, including its 12-minute typing ceiling and 15-minute timeout. Use the phase 680 instrumented Vite configuration with all six candidate build switches described in phase 717. Score the trace with `test/automatic-history-lab/score.py` and `arrival-windows.py`. The two-device profiles and raw trace stay outside version control.

To rerun the production-size service boundary, set `PRUNE_LAB_REFERENCE` to a dependency-equipped checkout of `56672b3cd`, `PRUNE_LAB_OUTPUT` to a fresh scratch JSON path, `PRUNE_LAB_ROWS=2051`, `PRUNE_LAB_STABLE_READER_TURN=1` and `PRUNE_LAB_FAULTS=1`. Run `node --test test/account-history/prune-slice-lab/prune-step-lab.mjs` with the product defaults.
