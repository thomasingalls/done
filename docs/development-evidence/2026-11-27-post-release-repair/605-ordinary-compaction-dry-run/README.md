# Phase 605 — Ordinary Account compaction before reservation

The saved-only observation rule preserved both half-deletion boundaries and exposed a conflicting receipt that arrived after the proposed trim. Small ordinary and promoted histories both permitted useful trims. A previous merged state is itself a potentially unique observation. Its cost appears starting at the second window. See the [phase 604 contract](../604-ordinary-account-compaction-guard/README.md).

## Three successive maintenance windows

| Store · window | Guard before → after (rows / bytes) | Rule 4 declined | Protected earlier states (rows / bytes) | Guard cold (s) | Unguarded after (rows / bytes · cold s) | No trim (rows / bytes · cold s) |
| --- | ---: | --- | ---: | ---: | ---: | ---: |
| Small 1 | 576 / 584,770 → 449 / 580,470 | No | 0 / 0 | 0.195 | 449 / 580,470 · 0.203 | 576 / 584,770 · 0.186 |
| Small 2 | 1,025 / 1,166,461 → 898 / 1,165,711 | No | 1 / 3,600 | 0.373 | 897 / 1,162,111 · 0.341 | 1,152 / 1,170,761 · 0.310 |
| Small 3 | 1,474 / 1,752,691 → 1,474 / 1,752,691 | Yes | 2 / 10,781 | 0.557 | 1,345 / 1,744,739 · 0.714 | 1,728 / 1,757,741 · 0.494 |
| Deep 1 | 36,864 / 37,672,894 → 28,673 / 37,392,145 | No | 0 / 0 | 58.104 | 28,673 / 37,392,145 · 58.296 | 36,864 / 37,672,894 · 18.472 |
| Deep 2 | 29,249 / 37,981,571 → 29,249 / 37,981,571 | Yes | 1 / 231,403 | 58.606 | 29,121 / 37,977,155 · 107.558 | 37,440 / 38,262,320 · 18.893 |
| Deep 3 | 29,825 / 38,570,976 → 29,825 / 38,570,976 | Yes | 1 / 231,403 | 60.597 | 29,569 / 38,562,144 · 109.898 | 38,016 / 38,851,725 · 19.330 |
| Promoted Local 1 | 273 / 44,373 → 146 / 40,920 | No | 0 / 0 | 0.010 | 129 / 39,043 · 0.008 | 273 / 44,373 · 0.013 |
| Promoted Local 2 | 402 / 84,181 → 275 / 81,752 | No | 1 / 2,435 | 0.016 | 257 / 77,440 · 0.021 | 529 / 87,634 · 0.024 |
| Promoted Local 3 | 531 / 125,016 → 404 / 123,866 | No | 2 / 6,149 | 0.022 | 385 / 115,840 · 0.023 | 785 / 130,898 · 0.033 |

Bytes are the stored nonce and ciphertext (including the authentication tag) across all content, heads and outbound rows. The count excludes the metadata row, keys, scalar header serialization and database-engine overhead. Rule 4 compares only content rows and their sealed payload. “Protected earlier states” counts unique state rows from earlier successful windows that the guard must keep, including protection needed by a proposal it declines. The [raw observations](windows.json) also include each baseline’s pre-trim inventory, every stage verdict and the total protected row count.

Each window feeds the same 128 new content records through the real admission owner’s receive accounting. Its 750 ms idle timer did not request maintenance after 127 records and did request it after the 128th. One callback marks the common cut for all three independent layouts. The real compactor reads/authenticates at the cut and computes the merged bytes. Its publication callback is intercepted before sequence reservation. A separate disposable database materializes each hypothetical post-image to support successive cuts and cold reads. The guarded algorithm never writes into the measured source owner. The unguarded arm retires the compactor’s original content set and the no-trim arm keeps every row. Protocol frames and added writing are identical across the arms. Each arm allocates new rows according to its own history.

The ordinary stores use the signed own/peer protocol fixture, with 64 additions on each stream per window. Cold time includes a fresh fake-IndexedDB census, row authentication/decryption, full Account ledger replay and snapshot construction. The deep store begins its first trim at 36,864 saved records. The later trimmed images inherit their smaller counts. The promoted fixture was captured from a real headless Chromium Local workspace after promotion, genesis, admission and handoff. It had 17 pre-existing content rows. Every subsequent edit was captured and appended through the Account capture owner. Its cold metric uses that earlier capture-only format’s source-capsule catalogue and ordered content replay. All three workloads compare the encoded post-replay snapshot across arms at every cut.

These are single Node runs of the storage fixture, not application startup or native IndexedDB latency. The first two small runs overlapped with deep setup. Warm OS caches, harness order and machine load were uncontrolled. No physical-device timing.

## Results by control

1. **Split emoji.** With neither half-deletion independently captured, deleting all old rows gave `unresolved`. The guard retained the exact earlier key and bytes for each bare half and returned `covered` on a fresh projected read. Capturing either half retired that half only. A repeated saved-only deletion resolved to the earliest surviving key.
2. **Conflicting receipt.** Authenticated deleted `XYZ` at the same clocks as a live `ABC` produced `coverage-identity-conflict` before trim whether the live insert was bare or captured. When the real signed receipt arrived later, the cold projected reader still detected the conflict in both guarded cases. The unguarded projection reported `covered` when the live insert had existed only in saved content.
3. **Ordinary, grouped, checkpoint, earlier state and promotion.** The eight-position binary receipt and installed signed checkpoint passed source, transfer, independent cold and coexistence checks. The repeated-trim runs exercised distinct prior states and actual promoted source frames. In the small and promoted runs every executed reference check was `covered`. The table reports rule 4 independently of those verdicts.
4. **Incomplete inventory and substitutes.** Omitting source index 1 from a two-update capsule refused collection even though index 0 had identical bytes. A projected collector marked incomplete also refused. An unanchored map key swap caused a conflict. A merged delete interval, a temporary journal-only copy and two rows both scheduled for deletion each failed the exact-survivor predicate. An extra unrelated item passed directional transfer coverage and failed independent exact replay.
5. **Ownership, coexistence and crash.** At reservation, publication, readback and deletion a detached single-use attempt rejected a changed authority, lifetime, baseline, journal, counter, ciphertext or late low key. Failed readback could not authorize deletion. The late row was also committed into a real vacant earlier reservation in fixture storage and appeared in a fresh plan. Fresh documents reconstructed source, reservation-only, coexistence and final layouts from sealed content and supported a subsequent edit/undo. A spent or stale plan could not authorize a retry. An active baseline bypassed the compactor. All 18 existing compaction controls also passed, including a real transaction abort in the existing Local path.

The ten focused guard controls passed. The deep cut omitted the expensive four-way test reference by permission. The deep guarded arm measures the layout selected by exact survivors and rule 4, with complete cold protocol collection and full-state replay equality. It is not a positive reference verdict or authorization to trim. The future native guarded writer does not exist, so its actual crash, abort, lost response, concurrent journal settlement and live editor undo remain untested. The projected layout controls exercise the possible settled states.

## Reproduction

From a disposable checkout with the repository’s locked dependencies and Playwright Chromium installed:

```sh
mkdir -p test-results/guard
node --test test/compaction-guard/promoted.mjs
config=test/compaction-guard/vitest.config.ts
node_modules/.bin/vitest run --config "$config" test/compaction-guard/controls.test.mjs test/contentCompaction.test.ts
for size in small deep mixed; do
  GUARD_SIZE="$size" node_modules/.bin/vitest run --config "$config" test/compaction-guard/campaign.test.mjs || exit 1
done
```

Generated keys and some Yjs client IDs vary. The record threshold and action sequences are fixed. No user data, signing keys or decrypted fixture exports are in the evidence packet.
