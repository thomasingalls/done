# Phase 660 — Typing at the second local history reduction

Across twelve generated desktop Chromium runs, **12 of 12 boundary keys were accepted within 100 ms**, and **8 of 12 whole holds finished within 100 ms**. Every measured operation replaced an already verified revision 1 baseline with revision 2 using the branch's current writer. Every instance of the boundary key was present after a durable flush, close and cold reopen.

## Measured times

Each value is one installed commit on a fresh browser profile. The three numbers in each repeated condition keep their trial order. The larger previous history is a single control at each depth. All comparisons use unrounded observations.

| Rows already reduced | New rows | Whole hold, ms | Holds <100 ms | Key wait, ms | Keys <100 ms |
| --- | --- | --- | --- | --- | --- |
| 1,162 | 1,024 | 82.4, 57.7, 66.2 | 3/3 | 57.9, 36.0, 44.9 | 3/3 |
| 1,162 | 2,048 | 81.4, 76.8, 78.8 | 3/3 | 48.1, 45.0, 45.8 | 3/3 |
| 1,162 | 4,096 | 132.0, 129.1, 129.9 | 0/3 | 76.6, 75.4, 74.4 | 3/3 |
| 36,874 | 1,024 | 69.6 | 1/1 | 51.0 | 1/1 |
| 36,874 | 2,048 | 96.3 | 1/1 | 57.9 | 1/1 |
| 36,874 | 4,096 | 147.3 | 0/1 | 96.9 | 1/1 |

**Whole hold** starts as the Window admission queue begins draining for the journal fence and ends when the Window releases input after readback and rebinding. **Key wait** starts in the Window's key handler and ends when the actual editor input ticket is accepted. The Worker signalled immediately after enqueueing the replacement chunk writes and before clearing any old store in the strict IndexedDB transaction. By then the full physical census, exact comparisons and last input-cancellation check had run. A key placed at that boundary waits for the remainder of the hold and for admission under the new journal binding. The handler entered 0.4–2.2 ms after that marker, inside the held interval on every run. From the Window receiving the signal to acceptance the waits were 36.4–97.2 ms. These measurements cover admission. They do not measure display paint or a key arriving during the earlier, cancellable census.

## Fixture and checks

Each trial grew a fresh single-member Account with the same signed own-stream workload. Each fresh trial created a native store, promoted it, grew the predecessor, and ran the real Account owner through its first reduction. The harness required a revision 1 receipt and zero remaining ordinary rows before adding any new records. The larger predecessor used 4,096 accepted positions, and the smaller one used 128. Their first conversions were fixture setup. Only the subsequent revision 1 → 2 replacement contributes to the table.

The suffix continued the same publisher's positions and acceptance hash chain. It used the real encrypted row layout and authenticated baseline counter, and included own submissions, acceptances, content and received receipts. Each complete position contributed nine rows. At the three depths that is 113, 227 and 455 signed positions respectively, plus 7, 5 and 1 idempotent update rows to reach the exact requested counts. The fixture counted content, heads and outbound rows on disk before opening the measured Worker.

After the second open, the ordinary scheduler ran behind the usual quiet/readiness checks. The measured build used the branch's destructive replacement transaction, full readback and journal rebind. A Window broadcast called the composed editor's insertion path once the Worker had enqueued the first replacement chunk. The harness required a successful commit, exact text plus one `k` in the open editor, acceptance after fence release, the same text on cold reopen, revision 2 on disk, and no old rows below the new baseline. The raw traces' `count` is the harness default for its separate typing-burst mode. Each trace's `keys` contains the one actual boundary edit.

All trials ran serially. For the smaller predecessor, three rounds rotated the depths through 1k/2k/4k, 2k/4k/1k, then 4k/1k/2k. The larger predecessor controls followed. Network synchronization was offline during measurement; the signed fixtures stand in for previous traffic. This is one desktop and a compact synthetic text. The observations do not establish phone timing, behavior with large real documents, a tail percentile, or how often a person types during the switch.

## Decision and scope

At 1,024 and 2,048 new rows, every observed whole hold and boundary key met the target. At 4,096 new rows, all four whole holds exceeded it. The closest key to the limit was the single 4,096-row observation after the large first reduction, at 96.9 ms. That leaves 3.1 ms of observed margin on this desktop.

The operator allowed a longer delay for the separate deep first conversion. The 100 ms comparison here still applies to routine repeat reductions. Neither a longer numerical allowance nor the backlog size at which to apply it was selected. No product writer, scheduler interval, integrity check or format changed in this phase. The [first-conversion switch prototype](../659-small-switch-reopen/README.md) and [ten-second planner cuts](../656-planner-cut-attribution/README.md) remain separate.

## Reproduction

Run one command per trial with unique output paths. Use depths 1024, 2048 and 4096. Set `REDUCTION_PREDECESSOR_POSITIONS=4096` for the larger predecessor or omit it for the 128-position predecessor.

```sh
REDUCTION_ALREADY_REDUCED=1 REDUCTION_DEPTH=1024 REDUCTION_TARGET_SAVE=1 \
  REDUCTION_COLLISION=exchange REDUCTION_OUTPUT=/tmp/repeat-1024-1.json \
  node --test test/account-maintenance-depth/browser-holds.node.mjs
python3 test/account-maintenance-depth/summarize-repeat-reduction.py \
  docs/development-evidence/2026-11-27-post-release-repair/660-already-reduced-boundary/*.json
```

The shared fixture’s existing trim-and-reopen check passed separately with two generated positions.
