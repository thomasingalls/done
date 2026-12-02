# Replaying the review controls

Use an isolated copy of tree `f195fe767610f7451244e4bebfee85883d7c5028` with its locked dependencies. The review used Node v26.13.1 and Vitest 4.1.10. Set the following build identity if invoking the test runner directly.

```sh
export APP_BUILD_REVISION=d2d4d73ee9c42b8e8a353336125322757a278565-dirty
export APP_BUILD_DATE=2026-11-29
```

## Service Discard

Append `service-scheduler-cases.mjs.txt` to `test/account-history/automation.test.mjs` in the isolated copy. The cases use generated credentials, the in-process service and the product scheduler.

```sh
node --test --test-name-pattern='^review:' test/account-history/automation.test.mjs
```

Both pass by asserting the observed cancellation. See `service-control.log`.

## Owner, queue and pacing

Append each control to its target in the isolated copy. The snippets use helpers already in those files.

| Control | Target |
| --- | --- |
| prepared-undo-case.ts.txt | test/workerWorkspaceQueues.test.ts |
| pacing-clock-case.ts.txt | test/historyCommandSteps.test.ts |
| scheduler-case.ts.txt | test/automaticServiceHistory.test.ts |

Use `node_modules/.bin/vitest run --maxWorkers=1 TARGET -t 'review:'` for a targeted run. See `prepared-undo.log` and `pacing-clock.log`. The clock case introduces a wall-clock jump during signing. It does not require a 31-second wait.

`focused-tests.log` records the eight suites for worker workspace queues, acknowledged receive, recovered reduction attempts, reduction input cuts, reduction input cut queue, history read pacing, history command progress, and automatic service history. Only the scratch scheduler case had been added at that point. `owner-steps.log` records ten selected coordination and oracle controls in `test/historyCommandSteps.test.ts` and `test/historyFoldOracle.test.ts`. A reported duration in any test log is a runner statistic.

## Readback and coverage

From `docs/development-evidence/2026-11-27-post-release-repair/593-install-readback-design`, copy the filed Vitest config, readback probe and coverage-note probe into `scripts/proto593/`, dropping their final `.txt` suffix. Use the readback config to run the original comparison.

```sh
PROTO593_FILE=scripts/proto593/readback.probe.ts PROTO593_SPEC=0 PROTO593_ONLY='^ordinary-receipt-after-delivery-conflict|^honest$' node_modules/.bin/vitest run --maxWorkers=1 --config scripts/proto593/vitest.config.ts
```

Append `mixed-readback-case.ts.txt` to that copy of the readback probe. Select only the new case.

```sh
PROTO593_FILE=scripts/proto593/readback.probe.ts node_modules/.bin/vitest run --maxWorkers=1 --config scripts/proto593/vitest.config.ts -t '^review:'
```

For the positive control, duplicate the resulting file as `fallback-control.probe.ts`. Replace `const install = records.slice(before.length).some(isInstall);` with `const install = records.some(r => r.seq > (before.at(-1)?.seq ?? 0) && isInstall(r));` and change the new case's final agreement expectation to true. Run the same command with the new filename. Compare `mixed-readback.log` and `fixed-fallback-control.log`. On exceptional paths the prototype's default output label can be “full” without a completed full fallback. Compare the verdicts and errors.

For the original coverage control, set `PROTO593_FILE=scripts/proto593/coverage-note.probe.ts` and run the same config without a title filter. For the additional order and compaction controls, copy `coverage-orders.test.ts.txt` as the complete file `test/reviewCoverage.test.ts` and run it with the ordinary Vitest config. See `coverage-probe.log` and `coverage-orders.log`.

These are small Node controls. They use no real account or browser profile and make no timing claim about phase 594.

