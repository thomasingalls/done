# Phase 659 — Small baseline switch, semantic reopen and journal rebind

**The proposed switch still misses the 100 ms input budget at both depths.** The two writes settle in about 1 ms. The key waits for the storage owner to adopt the reduced view, retire its predecessor, and acknowledge the new journal binding. The production writer remains unchanged.

## Boundary measurements

One generated first conversion per arm and depth, on desktop Chromium with native IndexedDB and strict write durability. Times are milliseconds. Each arm ran alone. The primary run order was full at 36,864, fold offered at 44,900, full at 44,900, then fold offered at 36,864. The last two columns measure different intervals. The whole hold starts at the Window queue's admission drain and ends at release. The key wait starts when the edit handler runs and ends when its admission ticket resolves.

| Saved records | Reader | Strict switch | Logical reload | Candidate replay | Journal rebind | Switch through rebind | Whole hold | Key wait |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 36,864 | Full | 0.9 | 84.4 | 4.7 | 0.9 | 141.2 | 149.3 | 147.8 |
| 44,900 | Full | 1.0 | 116.4 | 5.9 | 0.9 | 176.4 | 314.8 | 185.5 |
| 36,864 | Fold offered | 0.9 | 93.5 | 6.4 | 1.3 | 151.0 | 268.1 | 158.5 |
| 44,900 | Fold offered | 1.0 | 101.9 | 5.2 | 0.9 | 155.4 | 258.1 | 161.6 |

The Worker signals immediately after enqueuing the first switch writes. The Window submits one master-text insertion through the composed editor's input API. Its handler ran 0.4–0.6 ms after the first write in the four primary runs. Some handlers ran shortly after the transaction had already settled. All ran before rebind and all tickets resolved after release. From the Window receiving the signal to acceptance, the full-reader waits were 148.0 and 185.9 ms. Each number describes one observation.

## Where input waits

Intervals below partition the whole hold. Rounding can move the total by a few tenths of a millisecond.

| Contiguous interval | Full, 36,864 | Full, 44,900 | Fold offered, 36,864 | Fold offered, 44,900 |
| --- | --- | --- | --- | --- |
| page and Worker before strict transaction | 7.9 | 138.3 | 117.0 | 102.6 |
| strict switch | 0.9 | 1.0 | 0.9 | 1.0 |
| read and authenticate active head | 0.4 | 0.6 | 0.5 | 0.5 |
| invalidate old view and change mode | 16.1 | 24.3 | 24.5 | 18.8 |
| reread and compare selected inventory | 0.9 | 1.0 | 1.1 | 1.0 |
| reload persisted logical state | 84.4 | 116.4 | 93.5 | 101.9 |
| independent candidate replay | 4.7 | 5.9 | 6.4 | 5.2 |
| repeat authority and journal checks | 1.4 | 1.9 | 2.0 | 1.7 |
| remove saved preparation | 0.6 | 0.7 | 0.9 | 0.8 |
| dispose preparation, proofs and owner view | 17.8 | 21.9 | 17.6 | 21.2 |
| handoff to Window | 13.1 | 1.8 | 2.3 | 2.4 |
| Window journal rebind | 0.9 | 0.9 | 1.3 | 0.9 |
| release page admission | 0.2 | 0.1 | 0.1 | 0.1 |

- Before the transaction, the page drains the editing queue and takes its journal fence. The Worker reacquires the storage turn, checks reduction eligibility, outstanding attempts, current authority, journal and plan, and checks for input before entering the switch. This interval includes scheduling.
- Immediately before writing, the strict transaction compares the reserved counter, staged head, current active head and empty live suffix, checks tracked writes and last-minute input, and commits the authenticated counter and active head together. The next read compares the committed head and counter and verifies the head MAC before the logical reader selects its range.
- Invalidation releases the predecessor's private storage view. The inventory read compares committed counter, chunk keys, sealed bytes and physical live rows with the expected graph. The reload authenticates and replays the stored baseline and live suffix under fresh authority, adopts the resulting Account ledger and rebuilds the verified continuation. Independent replay then checks the prepared candidate with the current counter and authority.
- The final authority and journal checks guard the transition back to the editor. Cleanup removes superseded preparation data and erases detached proof and row buffers. Handoff delivers the new context. The Window checks the binding, opens and reads the new journal, replaces its former journal owner, and releases input. The final accepted edit exercises that binding.

### Where the logical reload spends its time

Two additional full-reader runs used nested timing points, one per depth. The inner spans overlap their parents. They must not be added to the four-run table. Both controls also checked the new journal revision against the committed pointer and verified the previously displayed writing plus the boundary key.

| Diagnostic full-reader repeat | 36,864 | 44,900 |
| --- | --- | --- |
| invalidate predecessor view | 16.8 | 19.9 |
| live suffix census | 0.6 | 0.7 |
| initial authority context | 1.3 | 1.7 |
| physical chunks and authority | 2.4 | 2.2 |
| decrypt and authenticate carrier | 2.6 | 2.1 |
| persisted semantic replay | 3.2 | 2.9 |
| final authority context | 2.0 | 1.1 |
| release ordinary proof | 0.6 | 0.9 |
| erase superseded verified buffers | 42.4 | 56.4 |
| adopt reduced receive ledger | 42.4 | 56.4 |
| clear memo | 43.6 | 31.6 |
| clear inbound coverage | 1.2 | 1.4 |
| validate Account ledger | 87.8 | 90.5 |
| build verified continuation | 0.5 | 0.4 |
| Entire logical reload | 104.8 | 104.5 |
| Whole hold | 281.5 | 296.6 |
| Key wait | 161.5 | 165.9 |

The two largest measured operations inside Account validation were retiring buffers from the superseded receive ledger (42.4 and 56.4 ms) and clearing the previous verification cache (43.6 and 31.6 ms). Together that was 86.0 of 104.8 ms and 88.0 of 104.5 ms in the two logical reloads. The replay of the persisted baseline itself took 3.2 and 2.9 ms. Separately, invalidating the old storage view and final owner cleanup took another 34.9 and 41.5 ms in those repeats.

The ledger replacement walks retained and superseded objects to protect buffers the new view still owns while erasing detached bytes. The memo invalidates in-flight proofs and wipes its copies of previously verified inputs and results. An unsafe shortcut could erase live writing in memory, reuse stale verification, or keep old plaintext accessible. The next bounded experiment should revoke access to the old state immediately, then measure erasure in bounded batches under exclusive ownership of the detached buffers. It must preserve alias safety, timely erasure on lock or close, and fail-closed handling if readback or rebind fails. Keep the disk replay and candidate comparison inside the fence. Also instrument the pre-switch admission, readiness and scheduling interval separately. At 44,900 records this interval alone took 138.3 ms in the primary full run. Faster disposal after publication cannot remove that hold. [Verified buffer ownership](../../../../src/crdt/verificationOwnership.ts) · [Verification memo lifetime](../../../../src/crdt/verificationMemo.ts)

## What the suffix comparison can decide

In both fold arms the real `canReadFoldSuffix` predicate returned false. The full verifier ran once and decided the result in each arm. There was no thrown suffix error that required a second load. The fold proof pins the previous baseline hash, revision, sealed chunks and authority. Its verified extension covers an appended content/install pair. A first conversion installs a different baseline and journal era, invalidates the old view and has an empty live suffix. Reusing the earlier proof here would need a different argument. All four rows timed a full replay. [Fold eligibility and install extension](../../../../src/crdt/foldReadback.ts)

## Measured fixture and reproduction

The generated Account starts with exactly the indicated number of saved records. Before taking the final editing head the experiment uses the allocator and seal/sign path, checks the full predecessor against the plan, groups the exact retired rows in sets of 128, and stages the selected chunks and authenticated manifest head in an auxiliary object store. The strict transaction, committed head read, logical reload, independent candidate replay, actual Window journal rebind and boundary key are inside the measured journey. A separate physical count after acceptance found all 36,864 and 44,900 retired rows in place. The selected baseline occupied one chunk in each case (16,211 and 17,997 payload bytes in the primary full runs). Progress-save chunks belong to a different object.

This tests a logical reopen inside the live exclusive owner. The harness selects the new range in memory only after verifying the stored head. These runs do not implement a production cold-start classifier, physical reclamation, rollback, quota recovery, or a reader fence for other app versions. They did not exercise a 16/17-chunk transition, a long-gap replacement, multi-tab contention, steady typing, or a phone. Timing the switch grants no permission to change when untracked changes to retired bytes are detected. The independent [ten-second planner study](../656-planner-cut-attribution/README.md) was not rerun.

Run each condition serially from the repository root with the package dependencies and Playwright Chromium installed. The fixture uses a fresh loopback origin and generated keys. To repeat the diagnostic, add `SMALL_SWITCH_DETAIL=1` to the full arm at each depth.

```sh
SMALL_SWITCH_READER=full REDUCTION_DEPTH=36864 REDUCTION_TARGET_SAVE=1 \
  REDUCTION_COLLISION=exchange REDUCTION_OUTPUT=/tmp/full-36864.json \
  node --test test/account-maintenance-depth/browser-holds.node.mjs
```

Set `SMALL_SWITCH_READER=fold` for the eligibility arm, and `REDUCTION_DEPTH=44900` for the larger store. Use a distinct output file for each run. To derive the durations from the six retained raw files, run the summarizer with their paths.

```sh
python3 test/account-maintenance-depth/summarize-small-switch.py \
  docs/development-evidence/2026-11-27-post-release-repair/659-small-switch-reopen/*.json
```

All six native runs completed with a boundary key accepted after release. The focused fold eligibility test and all six input-cut queue tests passed separately.
