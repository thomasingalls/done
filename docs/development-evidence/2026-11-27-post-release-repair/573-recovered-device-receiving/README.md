# Phase 573 — receiving after recovery of a never-paired account

Based on `f6142f6b1`. Its packaged reader reproduced `receive:integrity` on the recovered device's signed self-read at epoch 2. Its paired-account recovery at epoch 4 is a working control.

## Receive rule

The membership verifier retains the signed recovery checkpoint digest on the exact historical verified membership, in memory. The composed owner may use its existing `content-checkpoint` baseline for an epoch-2 self-read when the request's exact authority belongs to that history, the recovery digest equals the live baseline ID, and the certified reader is the publisher. The original signature, route, lifetime, generation, prefix and envelope checks still apply. An ordinary pending enrollment at epoch 2 lacks that proof.

An empty reply records no receipt. For a real entry, the owner checks the local envelope and records the signed delivery decision through the existing self-reconciliation path. The ordinary inbound receipt writer and reader retain their epoch floor. The marker, baseline kind, ID, heads and stored authority digest keep their previous meanings. The build's preparation-verifier identity changes, so an unfinished reduction can restart.

## Checks run

- A signed fixture accepted an empty self-read under the exact recovery head, including a lookup of epoch 2 after a subsequent admission. It refused pending enrollment, another digest, the old reader, the wrong publisher, a different head, an expired request and a bad page signature. Two deliberately incorrect variants each failed a focused test. One checked only that a recovery digest existed. The other let the ordinary receipt path use the exception.
- The packaged browser recovered a never-paired account with previously accepted and pruned writing. The service accepted a marked edit while the test dropped every submit reply. The device read that exact position on its own signed stream, advanced its accepted position, and received a subsequent empty page. The test also exercised exact snapshot creation, enrolling another device and reopening. The paired recovery journey exercised detachment, rotation and a second recovery.
- The two-reader tests used the same disposable browser storage, origin and backend across cold opens. The previous writer produced a version-5 reduced store for each recovery, from never-paired and paired accounts. The previous reader, repaired reader and previous reader again authenticated the same stored baseline pointer. Both accounts retained the old writing and the edit confirmed by self-read on the repaired build. Downgrading the direct recovery brought back the previous receive refusal. The paired control remained able to receive.
- TypeScript passed. Seven focused Vitest files passed (51 tests). The client and service recovery Node checks passed 13 of 14. In `test/account-recovery/read.test.mjs` the case that restores a deleted service row and expects `state-changed` received `unavailable`. Running that case alone on the untouched predecessor produced the same refusal at the same assertion. This phase changes no service code. Phase 572's service review is still open.

### How the reduced fixtures were made

On each freshly recovered device the preceding build's reducer returned `skipped / durable-attempt`, even with its upload confirmed. The completed recovery ceremony still occupied the approval progress slot. These runs establish compatibility with a reduced installation. They do not establish that an ordinary fresh recovery automatically reduces in this state.

The fixture verifies that the retained ceremony completed and matches the active joined authority. Under the normal slot permit it sets that test ceremony aside, runs the predecessor's own reducer and restores and reads back the ceremony through authenticated custody. The seed contains an extra test entry point. Both packages used as readers are ordinary builds. The test blocks the service worker on the recovered fixture to select each reader deterministically and checks the actual page asset across swaps.

### Repeating the package comparison

Use a disposable checkout of `f6142f6b1` and the repaired source, each with its normal build dependencies. Set the following on both builds:

```sh
export VITE_ACCOUNT_LEDGER=incremental VITE_ACCOUNT_RANGE_RECEIVE=1
export VITE_ACCOUNT_RETENTION_AUTO=1 VITE_ACCOUNT_RETENTION_RESUME=1
```

1. In the clean predecessor checkout, run `pnpm exec vite build --outDir /absolute/path/previous`. Preserve that output as the unmodified reader.
2. In the same disposable checkout, copy the repaired tree's `test/packaged-account/fixtures/recovery-reduction.ts` to the same relative path. Add `import '../../../test/packaged-account/fixtures/recovery-reduction';` to `scripts/performance/send-cost/driver.ts` for this seed build only. Run `pnpm exec vite build --config scripts/performance/send-cost/vite.config.ts --outDir /absolute/path/seed`.
3. In the repaired checkout, run `pnpm exec vite build`, then:

```sh
RECOVERY_PREVIOUS_BUILD=/absolute/path/previous RECOVERY_SEED_BUILD=/absolute/path/seed \
  pnpm exec playwright test --config playwright.packaged-account.config.ts \
  recovered-baseline-rollback.spec.ts recovery.spec.ts
```

The comparison runs against locally generated accounts with virtual passkeys. No live device or service participated.
