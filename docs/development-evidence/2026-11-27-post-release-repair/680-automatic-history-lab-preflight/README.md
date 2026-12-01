# Phase 680. Prepare the two-device automatic-history lab

D4 calls for the service to run outside the process that drives the browsers and for typing to span several days. The fixture starts the packaged development service as a child process on a copied account database. Two generated, persisted Chromium profiles type through the editor. They move days at a common wall-clock interval, then inspect each active day on both devices for missing or duplicate cards. The current Worker probes surround the production calls and preserve the scheduler’s exact command target. A conditional fence reply can decline. Its timestamp alone does not measure held input.

The preflight enabled automatic history at the normal 1,024-upload threshold. It accelerated only the lab’s day changes and stopped after a short typing window. Both devices showed all 122 distinct cards exactly once across four calendar days. There were zero typing, request or page errors in the recorded fields. Playwright completed in 48.6 s. [Recorded outcome](smoke.json). The earlier preflight saw 121 cards on both devices. These runs establish the fixture and its accounting. They did not wait for a second admitted snapshot or a prune and do not close D4.

## Reproduce the setup check

Use a disposable checkout with its installed dependencies and a copy of the generated phase 594 two-device seed. Set `LAB_SNAPSHOT` to its absolute directory containing `service/`, `A/`, `B/` and `seed.json`. Set `LAB_BUILD`, `LAB_OUT` and `LAB_ARTIFACTS` to absolute scratch paths for the instrumented build, result JSON and browser artifacts, respectively. Ports 54611, 54624 and 54625 must be available. The lab copies the seed for each run. Its materializer refuses an existing output directory.

```sh
python3 test/automatic-history-lab/prepare.py
VITE_ACCOUNT_LEDGER=incremental VITE_ACCOUNT_BATCH=coordinated-2000 \
VITE_ACCOUNT_RETENTION_AUTO=1 VITE_ACCOUNT_RETENTION_RESUME=1 \
VITE_ACCOUNT_RANGE_RECEIVE=1 VITE_ACCOUNT_HISTORY_AUTO=1 \
node_modules/.bin/vite build --config scripts/performance/lab594/vite.config.ts --minify false --outDir "$LAB_BUILD"
LAB_CONTROL=1 LAB_B_FALLBACK_MS=5000 LAB_CONTROL_TYPING_MS=18000 \
LAB_DAY_MS=8000 LAB_TIMEOUT_MS=240000 \
node_modules/.bin/playwright test --config scripts/performance/lab594/playwright.config.ts
```

The three focused start-criterion tests pass. The 18-second control intentionally lacks an ungated typing interval for one of the devices. The full scorer requires one to calculate its comparison and cannot score this trace.

For a candidate run, use the normal day interval (120 s), the operator’s normal threshold, sufficient typing time for the second snapshot to become due, and the phase 640 scorer. Check for actual creation, independent admission and pruning before interpreting the scored windows. The final per-day census can establish delivery after settlement. For a card that first appears only when revisiting a past day, its DOM timestamp cannot distinguish navigation delay from sync delay. Report those separately when interpreting peer latency.
