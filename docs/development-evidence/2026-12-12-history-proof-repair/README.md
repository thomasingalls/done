# Phase 818 · History progress no longer forces an ordinary replay

12 December 2026 · patch 0219

[Receipt admission](816-receive.md) · [History refresh](817-history.md) · [Recompute the tables](check-repair.mjs) · [Original finding](../2026-12-12-submission-readback/815-boundary.md)

**All four repaired History refreshes kept the live proof. None triggered a replay in any measured caller.** The original four refreshes lost it and led to 3,545.2 ms of full replay across the four device runs. The maximum measured submission readback fell from 1,190 to 38.8 ms. Only one original readback contained that stall. The original owner paid for three more replays in capture. The important result is eliminating that work wherever it landed.

All 2,394 submitted cards appeared locally and on the peer after draining. The two pairs do not show a consistent improvement in overall arrival p95. A → B improved by 207 ms in the first pair and worsened by 196 ms in the second. B → A worsened by 13 and 66 ms. Host load varied. A → B p95 differed by 354 ms between the two original runs. This sample supports fixing the specific long stall and admission bug. It does not establish a general speedup or a regression in typical delivery.

## Individual submission readbacks and peer arrival

Milliseconds. Each row gives the readbacks on the named sender and the arrival of that sender’s cards on the opposite device. A run's host busy percentage covers both devices and the service.

| Run | Host busy | Sender | Cards | Reads | Read p50 | Read p95 | Read max | Enter to peer p50 | Enter to peer p95 |
| --- | ---: | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| [Original 1](hfold1.json) | 56.88% | A | 299 | 161 | 19.8 | 22.7 | 1,190.0 | 1,088 | 2,015 |
| | | B | 299 | 185 | 12.2 | 15.0 | 18.8 | 1,043 | 1,786 |
| [Repaired 1](hfnew1.json) | 51.11% | A | 299 | 163 | 19.0 | 24.2 | 38.8 | 1,076 | 1,808 |
| | | B | 299 | 186 | 11.6 | 15.1 | 18.2 | 1,018 | 1,799 |
| [Repaired 2](hfnew2.json) | 53.10% | A | 299 | 165 | 19.0 | 22.4 | 30.4 | 1,063 | 1,857 |
| | | B | 299 | 185 | 11.7 | 14.8 | 17.2 | 1,052 | 1,784 |
| [Original 2](hfold2.json) | 45.12% | A | 300 | 165 | 18.5 | 22.2 | 24.6 | 1,025 | 1,661 |
| | | B | 300 | 191 | 11.4 | 14.5 | 16.6 | 1,029 | 1,718 |

There was one read over 100 ms in 702 original reads, zero in 699 repaired reads. Neither arm had a physical fallback within submission readback. The 1,170.8 ms replay inside the worst original read overlapped pickup of six incoming cards, four among the slowest fifteen. It contributed a mean 293.86 ms of clipped overlap across those fifteen cards. The other History replays were 634.6 ms on B in Original 1, 1,109.9 ms on A and 629.9 ms on B in Original 2.

## Remaining work

- B still had one capture replay per trial with an intact proof, classified as `other-event` by the incremental verifier probe. It took 386.9 and 344.2 ms on the original, 332.1 and 344.1 ms repaired. This is a separate reason to decline an extension. None of those checks was bypassed.
- One incomplete audit attempt took 32.3 ms across the original runs. The repaired runs showed 28 incomplete attempts totaling 731.0 ms in the full-check timer, all ending during initial inspection. The longest was 58.2 ms. Mean clipped overlap of these attempts with pickup among the slowest cards was at most 4.29 ms per direction per run. These figures exclude work outside the full verifier. They measure elapsed time. The probe did not measure input holds.
- The [ordinary owner](../../../src/crdt/accountReceive.ts) resets its semantic audit counters after a full non-audit check. Removing a full replay can therefore bring forward pressure from appended rows. The [start policy](../../../src/crdt/warmAuditStart.ts) can start work at high pressure even during active input. The [maintenance guards](../../../src/crdt/contentMaintenance.ts) can still interrupt. The trace establishes the extra attempts. It cannot identify the precise interruption reason or say when the next quiet audit finishes. A useful next test would track audit starts, work before inspection, reason for interruption, progress saved and time to completion through a quiet period. Preserve audit coverage and foreground priority.

## Method and boundaries

Run order was original, repaired, repaired, original in one session. Each run started fresh disposable copies of the same generated phase 686 near-due account, two desktop Chromium profiles and a loopback service. Automatic service History, local reduction and resume were enabled. Each device submitted one card every 400 ms for 120 s. The harness delays transport by 40 ms per direction. No separate envelope, receive-scheduling, acknowledgement or phase 807 cleanup candidate was included. No typing was used to generate depth.

Follow the [phase 813 method](../2026-12-12-submission-readback/813-method.md) including its diagnostic flags. Run the existing standard observer on the original tree and the updated observer on the repaired tree. The original bundle is the saved, hash-checked Standard from phase 813, unchanged in application logic through patch 0216. Use the same current aggregation for both. The old bundle emits a proof reset tagged History. The repaired bundle instead records whether a proof was present and survived the authenticated refresh. An absent event in the old bundle cannot show retention.

| Diagnostic Account Worker | SHA-256 |
| --- | --- |
| Original | `67200f9d13244b57b708ec520fadc9e9f2b0c31bc0f154c5ebac2bcfafc40d77` |
| Repaired, 0218 | `39ff8e0dc5adcaa694d051b8943c66ecb79b81cb00efa69b71064293af6581a5` |

Readback starts after submission persistence and ends when the delivery owner recovers the saved bytes. Full verification can instead land in capture or another caller. Count all measured full checks by reason and operation, including those outside readback. The slowest five percent are chosen by Enter to peer DOM. Overlap is clipped to the service-acceptance to peer-page interval and averaged over those cards. A single long operation can overlap several cards. The readback on A can hold up B → A.

The reported times include waiting, scheduling and cooperative yields. This is a timing comparison on two generated desktop profiles. It cannot establish a phone speedup or the rate of this problem in a live account. The comparisons use synthetic markers and summary data only.

## Checks and limitations

Run `node check-repair.mjs` in this directory. The checker reconciles local and remote card counts, host conditions, readback counts, stage sums, peer replay matching and overlap. Preparation still used seven verified loads and four authority checks for the envelope, three loads and three authority checks for submission. The checker tests the four recorded trials, including presence of a refresh in every device run.

On 0218 the combined 21-case command from [816](816-receive.md) passed. The [resume control](resume-control.mjs) substitutes a page resume event for direct invalidation during refresh on that same generated owner. It passed and triggered exactly one subsequent rebuild. Four rotation and interrupted-install controls also passed. The latter run printed the duplicate Yjs import warning. No changes were made to dependencies. Fixture-only removal of incoming comparison made all four History dispute tests fail again. The grouped case returned received instead of retry-single and all three single cases recorded the disputed position.

```sh
spec=test/account-ceremony/content-transfer.test.mjs
node --import ./docs/development-evidence/2026-12-12-history-proof-repair/resume-control.mjs --test --test-concurrency=1 --test-name-pattern='History-only refresh cannot reuse evidence when authority is invalidated' "$spec"
node --test --test-concurrency=1 --test-name-pattern='history maintenance preserves admitted ancestry across rotation|an offline third device misses rotation and prune|retained generation-one reader adopts admitted history|rotation retains old accepted history' "$spec"
# Expected failure in all four cases, in the generated bundle only.
IDENTITY_QUARANTINE_CONTROL=admission node --test --test-concurrency=1 --test-name-pattern='a History write before a disputed receipt' "$spec"
```

Final focused Vitest run, 271 passing tests in 12 files. No full suite, deployment, personal data or production repair of already admitted disputes.

```sh
./node_modules/.bin/vitest run --maxWorkers=2 test/{accountAuthority,verifiedRecords,accountReceiveDriver,localBaselineWarm,historyCommandSteps,historyCommandProgress,warmAuditScheduler,warmAuditStart,warmAuditPressure,automaticServiceHistory,workerActivity,runtimePorts}.test.ts
```
