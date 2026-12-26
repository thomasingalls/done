# Phase 868 · A clean comparison can expire before commit

**Typing after verification changed the answer.** With only the [initial comparison](867-comparison.md), both owners let a signed snapshot delete the B that a person had just typed. With an ordered journal drain and an exact check of the comparison inputs, all six changed attempts stopped before reservation. Both unchanged attempts installed.

26 December 2026 · patch 0269 · [experiment](race.mjs) · [turn instrumentation](turn.mjs) · [output](race.txt).

## Experiment

Start from an ordinary or a physically reduced store without B. The already admitted snapshot includes the insertion and deletion of A at 73:0. The comparison initially returns covered. Submit one local B! through the editing command and wait for actual acceptance, outside the storage queue. Check that the live master text contains B! before allowing the installer to continue.

| Change after successful comparison | Ordinary and reduced together | Outcome |
| --- | ---: | --- |
| None | 2 | Equal basis. Installed snapshot 2, position 2. |
| Colliding input in the prepared task | 2 | Stale. Fresh check refused. |
| Colliding input after preparation, just before requesting the queue head | 2 | Stale. Fresh check refused. |
| Independent input, writer 74, in the prepared task | 2 | Stale. Fresh check installed. |
| Control with only the first comparison | 2 | Both committed, displayed ! and exported ! after reopening. |
| Control draining the journal but disregarding a changed comparison basis | 2 | Both committed. The ordinary owner closed before promotion. Both cold views and exports omitted B. |

The stale arms compared cold text, export and both publishers' actual prefixes, links and installed metadata with the original after abort. The journal drain legitimately persists the local typing. It would be wrong to require the whole database to stay byte-identical across this operation. The fresh retry here used a reopened owner. In the transcript, the last two booleans indicate commit and promotion. An underscore stands for the unchanged handoff text. The period is the second snapshot's trailing edit.

## Order tested

1. After authenticating the proposal and checking the cuts, run the full trial comparison during preparation. Copy the exact ordered records being compared and the verified baseline anchor, when present. Keep the result with the [existing single-use checkpoint proof](../../../../src/crdt/preparedHistoryFold.ts) within this operation. Settle the preparation with an empty handoff first. Holding the storage queue while asking the page to flush could deadlock.
2. Enter the [real page journal fence](../../../../src/crdt/admissionQueue.ts). It drains earlier accepted edits at its own queue head and serializes subsequent input. A prior call to whenDurable alone would leave another admission interval. The test uses the page's actual journalFence, since the page-only ordinary enqueue alone does not force that flush.
3. Re-enter the installer under the fence. Take the proof only for the same bytes, authority incarnation, previous installation and duplicate policy. The ordinary authority, history eligibility, cuts and sync checks still run. Check the baseline revision and hash and compare the exact ordered kind, generation, sequence and plaintext of every opened physical row. If different, settle empty. Otherwise recheck liveness and continue through the existing atomic update and heads append, authority and installation recheck, readback and ordered promotion. Release owned copies on exit.

This is a deliberately expensive reference under the page composition. It demonstrates the ordering requirement. It does not show that copying a deep history or comparing every row under a page fence is affordable. A production candidate could bind a private monotonic identity to the exact authenticated evidence and invalidate it on any input change. It would have to prove that a stale identity cannot survive a change, a lock, an authority transition or replacement of a baseline. No performance claim is made here.

The [Worker implementation](../../../../src/crdt/workerWorkspaceQueues.ts) enters the [Window journal fence](../../../../src/crdt/windowWorkspaceQueues.ts) via a different handoff. We read that path only. This experiment targets installations that would otherwise commit during prepared receive. It does not exercise a required immediate fold, expiry during a real Worker flight, faults in the storage transaction or production timing.

## Reproduce

Same dependencies and generated [setup](867-comparison.md). The [additional loader](race-load.mjs) changes only the test bundle.

```sh
p=docs/development-evidence/2026-12-26-encrypted-crdt-convergence/precommit
CUT_CASE=race node --import "./$p/race-load.mjs" --test --test-name-pattern='^creation across cuts$' test/account-ceremony/content-transfer.test.mjs
```
