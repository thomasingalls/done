# Phase 767. Verify the proposed delivery at the reserved sequence

On the same four saved cards at position 1,003, **mean local work per send fell from 521 to 433 ms**. The precommit checks together fell from 87 to 19 ms. The record-copy counter fell from 8,820,824 to 16,506 bytes. That counter covers copyRecords only. It excludes structured clones, ephemeral parsing buffers and any work inside IndexedDB.

[Simultaneous writing](768-writing.md) · [Verification controls](769-checks.md)

## Where the copies came from

Both submission persistence and reply persistence reserve a sequence and seal a row. Each precommit callback freshly checked authority, loaded all opened records, copied the entire verified Account view, and speculatively extended it. Verification after durable storage ran separately. An ordinary delivery proposal changes one position. It cannot change a previous position's source, envelope or receive evidence.

The selected path is limited to this one transition in a composed incremental Account owner. It runs inside the existing beforeCommit callback on every attempt. No earlier send selection, service result, status, counter or proposed view can authorize a write.

1. Recheck authority. Use a fresh carrier load, including the counter MAC, store shape, bounded rolling audit, complete-view validation and ordinary invalidation rules. On the warm path the retained plaintext rows are still compared exactly. The synchronous lease is bound to the current validated view. The selector receives only the row count and last sequence alongside that view.
2. Require the reserved sequence to follow every stored row, retain the inbound extent and proof-byte checks, and compare the indexed witness to the authenticated counter. Select a detached position, its envelope sequence, predecessor link, witness and applicable decision state. A ready position has no refusal, final head or conflict. Only a submission at this position can cause a duplicate submission, and any prior response at the position sends the operation down the complete path. No lease or borrowed bytes cross an await.
3. Independently decode and check the new canonical delivery row, placement, installed epoch and authority. Recompute the extended witness from those bytes. The existing replay loop starts at the authenticated predecessor link, with a fresh empty expectation map. It derives the subject from the persisted envelope, checks the envelope sequence and authenticates the proposed submission or reply. The original owner-scoped proof memo rules apply. This branch cannot allocate an envelope or retire an attempt. It has no new spool rows to verify.
4. Discard the temporary result and erase its detached buffers, including on failure. Recheck the live spool witness. Keep the existing counter, reservation and compare-and-write checks and verify the resulting durable view independently. A repeat of the callback starts again with authority and a fresh selection.

A missing capability, baseline-backed history, retry, unavailable predecessor, out-of-order position or exceptional state keeps the record path. A newly proved conflict also goes back through the complete path so full replay can consider self-receipt evidence. A failed authentication, expired lease or invalid proposed row throws. None is treated as permission to proceed. No storage, wire, service, scheduling or audit policy changes.

## Fixed history

[Run aggregates in execution order](fixed.json). The baseline is the runtime through patch 0167, including the exact scan from 0166. Use [the phase 764 procedure](../2026-12-11-send-storage/README.md) with the same saved offline profile, phase 686 service copy, build flags and LAB_FIXED_ORDER=abba. Both runs of each arm submit the same ordered source references. Fresh service start contributes to the loopback transport wait. Times in milliseconds, with overlapping timers.

| Build | Whole send | Transport | Local | In carrier loads | Both proposal checks | Full-record loads | Copied record bytes |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Control 1 | 1,243.1 | 696.3 | 546.8 | 283.9 | 90.0 | 2 | 8,820,824 |
| Candidate 1 | 1,110.6 | 672.8 | 437.8 | 270.1 | 20.2 | 0 | 16,506 |
| Candidate 2 | 1,088.6 | 660.2 | 428.4 | 259.3 | 18.6 | 0 | 16,506 |
| Control 2 | 1,139.1 | 643.6 | 495.5 | 269.0 | 83.2 | 2 | 8,820,824 |

All four had 17 warm loads in the same order, 11 authority checks, 272 physical rows audited, 11 unchanged comparisons and six prefix checks. Only the two speculative loads switched from copying every record to selecting a detached answer. Whole-send results include service startup and cannot isolate client cost. The local reduction was 109.0 ms in the first pair and 67.1 ms in the reverse pair. The two-writer comparison determines whether the saving survives contention.
