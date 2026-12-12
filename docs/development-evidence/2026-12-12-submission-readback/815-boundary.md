# Phase 815 — A custody refresh can leave receive without its preflight proof

**Priority for the next repair.** A device can record new writing it should have refused, then treat the dispute as part of already admitted history. The same invalidation accounts for the [long submission readback](README.md). Confirmed with generated, signed accounts on the patch series and on the source of the released build `bc3c6d25491fee2524225283fcca7991a1b3f2c5`. No personal workspace or deployed service was tested. No production code was changed.

[Reproducer](history-window.mjs) · [Recorded results](boundary-results.json)

## The two paths

1. An inspection can save a newly observed catalog. [History maintenance](../../../src/account/historyMaintenance.ts) saves only a changed catalog. A [write step](../../../src/crdt/historyBesideSync.ts) refreshes custody even when an attempted write fails after a reservation. The [receive owner's refresh](../../../src/crdt/accountReceive.ts#L1273) verifies the new record, then calls [invalidateAuthority](../../../src/crdt/accountReceive.ts#L554). This clears the ordinary identity proof and checked row count while retaining the verified ledger.
2. On the next load, an [exact match](../../../src/crdt/verifiedRecords.ts#L225) can reuse that ledger with the proof still absent. When a write changes the rows, [incremental verification](../../../src/crdt/accountReceive.ts#L1082) requires the proof and falls back to full replay. In the controlled send, inspection between preparing the envelope and preparing the submission produced refresh → readback → full. Without inspection the trace contained only readback. Both returned ready. The full check restored the proof.
3. For incoming writing, the [single](../../../src/crdt/accountReceive.ts#L2699) and [grouped](../../../src/crdt/accountReceive.ts#L3010) checks call `identityProof?.contradicts` before storing a receipt. A missing proof skips that comparison. The other checks still run. A subsequent full replay can detect the dispute, but it runs on the committed rows. The [existing-history rule](../../../src/crdt/ordinaryIdentity.ts) preserves writing already admitted and records the dispute. At that point a newly committed contradiction looks like a legacy one.

The necessary workload is a contradiction about the same Yjs identity and clocks in authenticated updates. Ordinary concurrent edits can legitimately change the same text without such a contradiction. This is separate from two signed receipts at the same publisher position. The timing runs used ordinary edits, and all 2,398 arrived. They do not measure how frequently contradictions occur.

## What was observed

The control scenarios use the existing [publisher fixture](../../../test/account-membership/identity-quarantine.mjs) with genuine owner commands and fake IndexedDB. The original cases passed 4/4 on both revisions. In the changed-catalog arm the first inspection runs between the first admitted update and the disputed one. In the unchanged-catalog arm an additional inspection before the first update primes the catalog. In both arms the later inspection uses the same automatic command. The device starts that command with a proof.

| Incoming case | Unchanged catalog, proof retained | Progress saved, proof cleared | Disputed publisher position after offline reopen in the latter arm |
| --- | --- | --- | ---: |
| A followed by BX at the same clocks | Refused, position 1, shows A | Recorded, shows AX | 2, still AX |
| Valid prefix followed by conflicting tail in a batch | Retry individually, position 1 | Whole batch recorded | 3 |
| First publisher A, then conflicting B | B refused at position 0 | B recorded | 1 |
| First publisher B, then conflicting A | A refused at position 0 | A recorded | 1 |

All four changed-catalog tests **failed** their refusal assertion on each revision. All four unchanged-catalog tests **passed** on each. All changed-catalog cases reported the saved-dispute status both live and after closing and reopening the editor offline. The offline check uses a new owner over the same fake IndexedDB in the same page. This is not a browser crash test. The visible X in the first case comes from the portion of the second update beyond the conflicting clock. The required behavior is to refuse that entire new envelope.

## Reproduce

Use the repository's Node and Chromium setup. Run from the checkout being tested. The diagnostic script can be an absolute path from a separate checkout. It loads only the named fixture helpers through Node module hooks. The timing observations inserted into the generated test bundle expose proof presence, operation names and the existing cursor selector. The command is injected into the test sequence. No assertion is disabled. The fixture leaves the background scheduler off and invokes the real owner's automatic inspect command directly to control ordering. The timing experiment separately has automatic scheduling enabled. No proof or network payload leaves the fixture.

```sh
probe="$PWD/docs/development-evidence/2026-12-12-submission-readback/history-window.mjs"
cases='ordinary Account quarantines a contradictory publisher — (AB|BA|live|batched)$'
target=test/account-ceremony/content-transfer.test.mjs
node --test --test-concurrency=1 --test-name-pattern="$cases" "$target"
LAB_HISTORY_BOUNDARY=submission node --import "$probe" --test --test-concurrency=1 --test-name-pattern='ordinary Account quarantines a contradictory publisher — (AB|BA)$' "$target"
LAB_HISTORY_BOUNDARY=unchanged node --import "$probe" --test --test-concurrency=1 --test-name-pattern="$cases" "$target"
LAB_HISTORY_BOUNDARY=receive node --import "$probe" --test --test-concurrency=1 --test-name-pattern="$cases" "$target"
```

The last command should reproduce four failures before repair. The submission control was run on the series only. The released-source comparison used an archive including the cryptographic fixture references, the same dependency tree and its own test helpers. An earlier incomplete archive omitted the reference files and failed before the tests began. The saved results include only completed runs.

## Proposed repair, not implemented

- Keep the complete fresh custody read, MAC and payload checks, reservation monotonicity and all invalidation of stale authority, final-apply permission and maintenance work. Give a successful, narrowly verified history-only refresh its own treatment for the ordinary content proof. Reuse it only for the same live owner, exact previously verified rows and unchanged content authority. Verify the retained proof's lifetime, including protection against late results. A generic checked transition also covers real authority changes and is too broad.
- Make the preflight requirement explicit in both ordinary receive paths. If the proof is unavailable, re-establish it from the authenticated **pre-append** rows before deciding on the incoming writing, or defer the receive without advancing. Keep the existing rules for inconclusive coverage, stored legacy disputes, signed forks and reduced owners. The latter already have a different proof model. Never weaken the independent precommit and durable readback checks.
- Turn these cases into permanent controls, including the saved cursor on offline reopen. Add controls for a history reservation interrupted before progress publication, unexpected custody changes, actual membership rotation, resume and lock. Preserve full replay on real invalidation and the independent audit. Do not silently roll back writing already recorded. Later local edits may depend on it.
- Recheck individual readbacks and full replay counts at every operation in the simultaneous fixture. Moving the work to another caller would leave the underlying cost intact.

The present investigation does not test a fix, changed authority, a reduced baseline, interrupted writes or already-affected account repair. It establishes a reason to address the proof lifetime before optimizing more storage or changing scheduler fairness.
