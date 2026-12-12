# Phase 833 · Observe the send at each authenticated load

The diagnostic [Worker hooks](../../../test/automatic-history-lab/send-shape-probe.mjs) attach to the two actual preparation tasks. They tag the three precommit sites separately. A weak map assigns short-lived ordinals to the retained counter object and the carrier view token, scoped to one outgoing step. The recorder samples only after the actual loaded counter has authenticated and matched the retained counter. No hash, key, counter value, task, row or account identifier is in the recorded summaries. It does not alter a production entry.

- Same means the identical retained token and counter objects across checks. New counter means the token survived and the counter object changed. New view means the token changed, whether the counter changed or not. These observations cannot prove disk immutability. Changes in each store's count are measured separately in content, heads, outbound order.
- A grant is entry into the storage queue's running operation after its predecessor settled. Count grants between the envelope and signing jobs. Count calls of the receive owner's authority check between load starts. An invocation may use an existing authentication proof. It need not imply a new key operation.
- Time the whole shape check, plus the intervals ending when the three count callbacks run. Callback intervals include dispatch and waiting. They do not measure native CPU alone. Whole load time includes the shape check, counter authentication, rolling audit, semantic verification and projection. These timers are nested.
- [The reducer](../../../test/automatic-history-lab/send-shape-summary.mjs) accepts the ten ordered observations on a fresh allocation that returned a ready submission. Existing submissions and idle or incomplete preparations have no ten-check result. The ordinary preparation probe independently counts the completed calls. The generated steady-writing run checks actual service acceptances and all card arrivals separately. The [controls](../../../test/automatic-history-lab/send-shape-controls.mjs) cover other tasks, the turn boundary, clocks, omission, shape and counter inconsistencies.

## Runs

Use the [fixed fixture](../2026-12-11-send-storage/README.md) with `LAB_SEND_SHAPES=1` for build and test. Use the same automatic history, retention, resume, ledger, batch and range settings as [phase 820](../2026-12-12-warm-audit-retries/820-method.md). Use `LAB_FIXED_PROBE=1 VITE_ACCOUNT_LEDGER_PROFILE=1` at build time with the arrival config. Leave all pickup and other diagnostic switches off for this fixed build. Use `LAB_FIXED_ORDER=aa` and the saved four-card offline profile for two separate restores. No simulated link delay on the fixed fixture. The comparison of exact ordered source hashes and indexes against the seed stays local to the harness.

For the intervening edit control, use a separate fixed build and test with `LAB_SEND_SHAPE_GAP=1` as well, order `a`. The driver waits after the returned envelope, outside the queue. The page enters another card. The test Worker resumes the driver when the owner extends its view after the durable content commit. The controller checks that the signing selection saw a new view and changed store counts. These artificial waits are excluded from normal timings.

For continuous writing use the [phase 831 procedure](../2026-12-12-warm-audit-scheduling/README.md), adding `LAB_SEND_SHAPES=1` at both build and run. Use the original near-due seed, no fixed profile, no deliberate gap. Both profiles write for 120 seconds. Check independent audit equality after drain. Worker SHA-256 values:

| Build | SHA-256 |
| --- | --- |
| Fixed | `d167a8aa4f2cd7ff242e5bee7e625e5a3c7767e14d522bf97904dea728bca4e0` |
| Fixed with intervening edit | `883b13584232fca355ca83803b35a4e80e844f0c1271d1e7676ae5fe4c60548b` |
| Simultaneous | `66be9633ae027744a9175733d9b95b0599e398354a5daf3f9a5d7f43e2112c22` |

## Damage and controls

In [warmContent](../../../test/warmContent.test.ts), delete interior content row 117 of 128 using a second connection. Compare both end keys and the entire stored counter immediately before and after damage. All three are unchanged. The real carrier refuses the next projection on shape before the caller can see it. Exercise this inside an unchanged view, after a durable spool reservation before commit, and after the heads commit before readback. The refused precommit leaves the prior spool witness. The refused readback leaves the new witness. This tests the real storage boundary with generated evidence, not a fully signed network operation.

79 tests passed across warmContent, localBaselineWarm, publicationMetadataSelection and envelopePreparationProjection. Type checking, formatting, focused lint, timing controls, the 555-source runtime census, inventory and 28 registration and inventory tests passed. The wider plan still lists 619 unresolved obligations out of 1,197. No full suite or deployment.
