# Phase 629 — Experimental fold readback beside full durable replay

Both readers installed every timed snapshot. Both refused each injected disk change before publishing. The operator accepted the phase 620 held window for this release. The experiment is confined to test builds. The product continues to run the full durable readback.

The experimental reader rereads the physical stores and encrypted baseline. It authenticates the allocation and baseline, compares the sealed rows and chunks with the owner's write-through copy, and requires the same authority and anchor. It recognizes exactly one appended content row and its history-install event. It extends the previously checked spool witness, rechecks the installation and its covered writing through normal inbound verification, and compares the resulting witness to the stored counter. Unsupported shapes fall through to full replay. A changed row cannot acquire the old row's verification. The ordinary integrity and reduced-store readers in the product contain none of this experiment.

| Saved records before reduction | Install condition | Full readback | Experimental readback | Full input hold | Experimental input hold |
|---:|---|---:|---:|---:|---:|
| 36,864 | Single key | 59.5 ms | 46.7 ms | 94.5 ms | 85.8 ms |
| 44,900 | Single key | 73.5 ms | 45.8 ms | 120.3 ms | 85.2 ms |
| 36,864 | After sustained typing | 276.3 ms | 150.8 ms | 350.1 ms | 226.3 ms |
| 44,900 | After sustained typing | 293.2 ms | 144.9 ms | 373.3 ms | 223.0 ms |

Each generated device was physically reduced, then grew 1,024 saved records before the waiting fold. There was one installed fence in each of the eight runs. Readback spans append completion to authenticated readback completion. Input hold spans fence entry to release. Each experimental run required proof that it actually used the suffix reader. These are individual Chromium runs with fake IndexedDB. Both readers still took over 200 ms in the post-typing case. [Fence timelines and outcomes](timings.jsonl).

## Agreement controls

- Both arms passed the baseline reuse suite, including eight seeded mixed histories with two installations each. The reference replay sees the same rows and allocation as the suffix reader after each step. The checks compare the ledger, exact projected rows and subsequent peer and own appends. Existing cases cover authority changes, old-row replacement, allocation changes, late verification, pending sources and signed delivery contradictions.
- With an independently recomputed event witness, both arms refused missing installed content, an incorrect admission signature, changed checkpoint ciphertext and a different reader. On physical storage, both refused a changed old ciphertext, a missing new content row, a changed heads ciphertext, a changed baseline chunk, and a changed allocation MAC. Each disk change happened after commit, before readback. The fixture checked the publication boundary. [Disk refusal pairs](faults.jsonl).
- Both arms passed the existing retired-cut, missing-card and concurrent-key journey through cold reopen. The independent installation suite passed its eight cases. A separate physical run invoked both readers on the very same post-commit snapshot, checking the baseline identity, suffix boundary, authority epoch, logical rows and verified ledger before releasing the fence. [Same-store check](same-store.jsonl).

The agreement is bounded by these fixtures. Equivalent verdicts for all possible stores and an upper bound on foreground delay remain unproved. This experiment grants no new permission to install or delete.

Run the existing baseline reuse suite with the default Vitest configuration and again with `FOLD_READBACK=suffix` and `--config test/fold-readback/vitest.config.mjs`. For native runs select `retired checkpoint cut on a physically reduced device` in `test/account-ceremony/content-transfer.test.mjs`. Set `FOLD_MEASURE=single` or `typing`, `FOLD_DEPTH`, `FOLD_READBACK=full` or `suffix`, and an absolute `FOLD_RESULTS` file. The five disk faults use `FOLD_FAULT=old|missing|head|chunk|counter` separately at depth 14 and suffix 8. `FOLD_COMPARE=1` enables the untimed same-store differential.
