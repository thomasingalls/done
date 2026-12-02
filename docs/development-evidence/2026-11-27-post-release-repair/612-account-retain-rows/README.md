# Phase 612 — Keep ordinary Account content until verified reduction

The older local-only Account editor and the captured, spooled, receiving and joined Account paths retain their content. Account custody selects this policy before opening the carrier, including before the spool counter exists. Capture returns its receipt under a live session and interruption check without entering the storage queue. The packaged Account page mirror already omits the optional trim capability. The Local owner continues to use its disk and journal union for compaction. The operator's two rulings are in the [decision log](../../../decisions.md).

| Saved records | Elapsed in trim callback | IndexedDB transactions | Row decryptions | Rows removed |
| ---: | ---: | ---: | ---: | ---: |
| 36,864 | 1.247 ms | 0 | 0 | 0 |
| 37,440 | 0.023 ms | 0 | 0 | 0 |
| 38,016 | 0.009 ms | 0 | 0 | 0 |

Each window took the product's 128-new-content-record trigger after a no-fire check at 127. Each added 64 accepted own positions and 64 peer positions, including their evidence. Timing covers the live storage callback, excluding the intentional maintenance idle delay, trigger instrumentation, fixture construction and admission of the frames. There was one observation per window. The native reduction then removed all 38,016 rows from that untrimmed image and verified its replacement. The fixture uses generated keys, real signatures and fake IndexedDB.

The two browser tests exercised the old Account editor and the receiving editor (four generated position pairs), required no IndexedDB transaction during ordinary maintenance and checked cold writing on the receiving editor. The retained receipt and transaction assertions distinguish the previous behavior. The old phase 607 timings describe its earlier commit.

Reproduce with `TRIM_DEPTH=36864 node_modules/.bin/vitest run --config test/compaction-guard/vitest.config.ts test/account-maintenance-depth/trim.test.mjs` and `OPEN_PAIRS=4 node --test test/compaction-guard/owner-open.mjs`.
