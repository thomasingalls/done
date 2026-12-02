# Phase 603 — Coverage on the actual local retention candidate

The phase 602 dry run can distinguish two reasons to keep a predecessor **before the first reservation**. On an honest history, the proposed candidate can lose the only surviving evidence for a UTF-16 split. On a conflicting history, the candidate can look internally consistent after retiring the two signed observations that disagree. Both cases reached a plan under the current product checks. The stricter verdicts below come from a test observer. [Phase 602 design](../602-retention-pre-deletion-design/README.md) · [Phase 601 cold captures after exchange](../601-owner-coverage-captures/README.md)

## What the dry run checks

The fixture uses the Account storage owner, generated writing, signed envelopes and encrypted rows in fake-indexeddb. The observer forwards the owner's actual call to `planLocalRetention`. If the planner returns a capability, its native replay, exact snapshot and retained-obligation comparison, and deletion-disposition checks have succeeded. The observer takes a detached copy while the capability is live. It checks that the plan names the same encrypted inventory the owner supplied and derives the physical survivors by subtracting the exact deletion keys. Today's plan requires an empty survivor set. [Test observer](../../../../test/coverage-identity/planner-dry-run.ts) · [Owner cases](../../../../test/coverageIdentityOwner.test.ts)

For the source check, the observer decrypts the planner's inventory and replays each available representation. A non-deleting predecessor supplies both the complete physical history and the authenticated pointer plus suffix. Each must cover its own originals. A combined comparison also checks overlapping observations across the two. For the candidate, a separate reader verifies the encoded bytes against the candidate anchor and the cut's allocation and authority. Its evidence consists of the candidate snapshot, authenticated carried originals and actual survivors. The transfer comparison can use both sides. The candidate-only comparison has fresh state and gets only the candidate reader's frames.

Each replay independently enumerates required capsule, envelope and installed-checkpoint records from the verified census and decoded baseline. The observer copies each decoded update before the native verifier erases it. It matches records by artifact kind and exact input bytes and requires all update indices in each. An omitted record, an omitted index or an unmatched decoder result prevents eligibility. Repeated opens of the identical wire bytes supply the same observation. No original comes from the fixture author's expected text.

## Observed results

| Predecessor and proposed cut | Source | Transfer | Candidate only | Dry-run decision |
| --- | --- | --- | --- | --- |
| Direct reduction retires both original emoji deletions | covered | covered | unresolved | Keep predecessor |
| Same history compacted first | covered | covered | covered | Eligible |
| Direct reduction carries one original deletion | covered | covered | covered | Eligible |
| Conflicting signed originals still present after compaction | conflict | conflict | covered | Keep source conflict |
| Non-deleting pointer plus peer suffix, with the conflicting originals still on disk | physical conflict, logical covered | conflict | covered | Keep source conflict |
| Non-deleting pointer with journal era and an ordinary peer suffix | both covered | covered | covered | Eligible |
| Partially consumed capsule, on first conversion and again after a peer suffix | covered | covered | covered | Eligible with consumed index 0 |
| Verified installed checkpoint after compaction | covered | covered | covered | Eligible with checkpoint retained |

Here `conflict` denotes `coverage-identity-conflict`. Eligibility describes only the sampled plan. Both good reduced emoji baselines passed a later rebase with a signed suffix. An already inconclusive baseline plus suffix still lacked enough evidence to authorize a **new** cut.

- A pending dependent edit gave `pending` on both complete and reduced storage. The native planner returned `skipped/ineligible` before producing a candidate. Both became eligible after the signed dependency arrived. Independently, an unsettled outbound position with covered content kept its native ineligibility.
- Dropping the carried capsule's second update from candidate collection gave three positive coverage comparisons. The missing index still disqualified the sample. Dropping all envelope observations from source collection also disqualified an otherwise positive sample.
- Across these preparations, the observer checked that the Account database opened only read-only transactions and compared every store's keys and values before and after. That includes the allocation counter, encrypted rows, baseline chunks, pointer and journal era. On a passing split-phase preparation, an intervening durable append made the *same* capability fail with `MaintenanceInterrupted` before the mutation callback. The post-append disk image was identical after refusal. Fresh planning succeeded.
- Three existing Chromium controls exercised real exchange boundaries. Renderer death after reservation preserved the predecessor and burned only the reservation. Renderer death after commit recovered the replacement and returned `already-removed` on retry. Aborting the exchange after its first store clear rolled back the deletion and a fresh owner completed it past the burned reservation. These controls exercise the existing writer. [Chromium controls](../../../../test/local-baseline/removal.native.mjs)

## Reproduce

Run from the repository root with the locked dependencies.

```sh
node_modules/.bin/vitest run --maxWorkers=1 test/coverageIdentityOwner.test.ts test/coverageIdentityReference.test.ts test/baselineReplayCoverage.test.ts test/localRetentionStorage.test.ts test/retentionPreparationOwner.test.ts test/contentCompaction.test.ts test/localBaselineWarm.test.ts test/localBaseline.test.ts
ACCOUNT_BASELINE_INSTALL=1 ACCOUNT_BASELINE_READ=1 ACCOUNT_RETENTION=1 node --test --test-name-pattern='renderer death after (reserved|committed)|native abort after first proved-complete' test/local-baseline/removal.native.mjs
```

142 tests passed across eight Vitest files, including 13 owner cases. All three selected Chromium controls passed. The application TypeScript project and formatter checks passed. These small generated histories establish behavior at the preparation boundary. Production cost at account depth is unmeasured.

**Next bounded step.** Exercise ordinary content compaction's actual proposed merged row and surviving originals in the same test-only fashion. Compaction can retire individual content frames before the retention planner sees them. Existing unresolved baselines still require a separate compatibility decision about opening, editing, syncing and recovery. This phase establishes no new restriction on those operations.
