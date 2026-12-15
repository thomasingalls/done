# Reproducing phases 851–855

Use the applied series through this packet. Runtime source is identical to the phase 850 tree, `a9bb612b1ac87ae0152afd92f5da1a863ec35c04`. The unmodified app does not load any of these scripts. All probes stay outside normal test discovery. No CI or app dependency changes.

## Models

Use [phase 850](../2026-12-12-veil-concurrency/README.md) to set up a separate built Veil v4.36.0 checkout with Lean 4.36.0. No second compiler or search framework in the app. From the project root use the first command for checking retained figures and verdicts alone. The second runs Lean as well. These commands also work from the patch handoff with `p` pointing to the evidence directory.

```sh
p=docs/development-evidence/2026-12-13-owner-overlap
python3 "$p/check.py"
python3 "$p/check.py" "$lab/veil"
```

The check requires the intended **negative** verdicts too. Veil's counterexample mode can successfully exit after finding a violation. This convenience script does not check the truth of an implementation refinement relation or give an unbounded proof. Only the small instances and assumptions in the two models apply.

## Application checks

Use a disposable checkout, with project dependencies and Playwright Chromium installed. Node 26.15.0 on macOS arm64 for this run. Run in the repo root. These use [the existing classifier probe](../2026-12-12-sync-concurrency/driver-boundary.mjs) and focused tests, independent of the two new models.

```sh
node docs/development-evidence/2026-12-12-sync-concurrency/driver-boundary.mjs
./node_modules/.bin/vitest run --maxWorkers=1 test/accountReceiveDriver.test.ts test/accountSyncDriver.test.ts test/workerWorkspaceQueues.test.ts test/workerChannel.test.ts test/writeSession.test.ts test/acknowledgedReceive.test.ts test/windowWorkerLifetime.test.ts
```

For the packaged lab set `LAB_SNAPSHOT` to an **absolute** phase 686 generated near-due fixture path with its disposable service and both Chromium profiles. Never run on a personal workspace. The lab clones these profiles for every run. Do not retain or publish the fixture or its credentials. The helper creates `test/overlap-scratch` once beside the existing generated-account lab. Use an empty destination. After testing discard this copy before any unrelated test discovery. Use private loopback ports 54611 and 54624, one run at a time. Never distribute these bundles.

```sh
p=docs/development-evidence/2026-12-13-owner-overlap
out="$(mktemp -d)"
node "$p/prepare-lab.mjs"
export LAB_AUDIT_PROBE=1 LAB_READBACK_PROBE=1 LAB_STATUS_PROBE=1
export LAB_PREPARATION=1 LAB_PREPARATION_DETAIL=1 LAB_RECEIVE_ACTIVITY=1
export LAB_PICKUP=1 LAB_ARRIVAL=1 LAB_CARD_TURNS=1 LAB_ONE_WAY_MS=40
export LAB_STEADY_SECONDS=120 LAB_AUDIT_QUIET_MS=45000
export VITE_ACCOUNT_LEDGER_PROFILE=1 VITE_ACCOUNT_LEDGER=incremental
export VITE_ACCOUNT_BATCH=coordinated-2000 VITE_ACCOUNT_RANGE_RECEIVE=1
export VITE_ACCOUNT_HISTORY_AUTO=1 VITE_ACCOUNT_RETENTION_AUTO=1 VITE_ACCOUNT_RETENTION_RESUME=1
export LAB_BUILD="$out/force" LAB_OUT="$out/trace.json"
./node_modules/.bin/vite build --config test/overlap-scratch/force.config.mjs --outDir "$LAB_BUILD"
./node_modules/.bin/playwright test --config test/overlap-scratch/interleave.config.mjs

export LAB_BUILD="$out/serial"
./node_modules/.bin/vite build --config test/overlap-scratch/overlap.config.mjs --outDir "$LAB_BUILD"
LAB_OUT="$out/pilot.json" LAB_STEADY_SECONDS=30 LAB_AUDIT_QUIET_MS=6000 node "$p/time.mjs"
for name in first repeat
do
  export LAB_OUT="$out/$name.json"
  node "$p/time.mjs" && node "$p/reduce.mjs" "$LAB_OUT" >"$out/$name-summary.json"
done
```

The forced test bypasses the timing relay. Its data-free scheduling channel is scoped to the disposable browser profile. It injects an extra barrier, never a forged storage reply, acceptance or authorization. The measured bundle only observes the existing paths. Both builds use the lab's existing post-commit acceptance observation, with no request logging. The timing runs add the relay and use the same release settings, test instrumentation, host and cadence as the preceding scheduler study. Host activity is approximate, sampled across all cores over the complete command. Raw interval snapshots and generated marker joins stay local. The aggregate JSON files are the reducer's output. No claim that replaying a workload on this machine would reproduce its exact times.
