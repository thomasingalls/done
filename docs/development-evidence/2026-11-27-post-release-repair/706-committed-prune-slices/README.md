# Phase 706. Committing part of a prune

**Keep this as a prototype.** At 35,000 accepted positions the first 2,048 retirements were visible in 6.91–7.64 seconds. All 18 signed requests completed in less than ten seconds. An upload submitted during the sliced prune took 85.27 seconds even with all returning-reader probes removed. The all-at-once comparison took 50.16 seconds for that upload. Both accepted it. This is a material obstacle to using slices during everyday sync.

One signed generated ledger, two independent admitted checkpoints, 34,999 eligible rows, native SQLite copies, initially cold service owners. Direct local domain calls, no simulated network delay. Each traffic arm submits one real card at a time, beginning 50 ms after start and scheduling the next only when the previous submission has returned. Only one completed before the arm ended. The card wait includes time scheduled but unable to dispatch. It measures service acceptance, not editor input or a sustainable arrival rate. The saved cut does not expand when the card arrives.

| 35,000 positions | First retirement observed | Requests | Longest request | Sum of prune calls | Legacy reader probes | Whole run incl. card drain | Longest upload |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Atomic, quiet | 19.87 s | 1 | 19.83 s | 19.83 s | 7.14 s | 27.01 s | — |
| Slices, quiet | 6.91 s | 18 | 6.88 s | 37.28 s | 118.63 s | 158.34 s | — |
| Atomic, active writer | 24.58 s | 1 | 24.54 s | 24.54 s | 7.57 s | 55.60 s | 55.54 s |
| Slices, active writer | 7.63 s | 18 | 7.59 s | 41.87 s | 121.37 s | 203.84 s | 203.78 s |
| Atomic, active writer, probes removed | 24.24 s | 1 | 24.20 s | 24.20 s | — | 50.23 s | 50.16 s |
| Slices, active writer, probes removed | 7.64 s | 18 | 7.61 s | 41.71 s | — | 85.33 s | 85.27 s |

The returning-reader arm yielded 100 ms between calls. The isolated upload arm gave one second between slices, as proposed for the client scheduler. Those two changes preclude attributing their difference solely to the reader. A few short build/type checks shared the host with the latter run. Each number is one observation. The largest process-wide high-water mark was roughly 2 GiB and includes fixture provisioning and all cores. The byte and row caps bound the replacement work per slice. The existing physical ledger capture and census still scale with depth.

**Integrity and compatibility.** The opt-in request signs the exact checkpoint pair. Its progress reply signs the request hash, catalog and remaining count. The existing prune request still means complete retirement. The test service computes the physical digest from already verified bytes and the exact replacements that committed. The digest is volatile. A cold owner performs full verification. Prune does not return a signed success before commit. No schema change or progress table. The budget admits at most 2,048 replacements per request, stops taking further work at four MiB of input or after 3.5 seconds of preparation, and permits one fitting authenticated record to make progress even when it consumes the budget. The census and commit fall outside that timer.

Every committed prefix in the four deep arms had a reader from before this experiment verify the admitted checkpoint and read the first retained successor. A read below the floor returned unavailable. On the small ledger a restart preserved the committed prefix, expiry immediately before commit produced no page or conversions, and a repeated request after losing the final reply confirmed zero remaining. A separate differential compared the terminal verdict and seven SQLite tables against the verifier at 5b215616c61f8dabed06f3df918917f12a208400 at five starting prefixes. All five intact pairs agreed. The 20 damaged pairs agreed on refusal and kept their exact bytes. Damage covered an old submission, an old response, a missing old row and a missing witness. A changed old response after warming the same owner also refused. This scope measures one original publisher and two retained checkpoints.

**Next discriminator.** Every prune attempt invalidates the account's live delivery tips, including the attempt after the last partial commit. History's physical digest accelerates the next prune, but the competing upload uses the delivery census. Measure that upload's census starts, completions and restarts against a no-prune cold upload. Then test preserving a verified delivery tip across the service's own exact rewrites. A tip may be reused only with the same authority, witnessing and quarantine rules. Repeat isolated upload and the returning-reader and damaged-ledger comparisons before deciding whether to adopt slices.

## Reproduce

From the repository, run `python3 test/account-history/prune-slice-lab/prepare.py /tmp/new-prune-lab`. Change into the disposable directory. Set `PRUNE_LAB_REFERENCE` to the absolute path of this checkout. The tests use Node with TypeScript stripping and SQLite. Set each output to a new absolute scratch path. The earlier product implementation supplies the returning reader. Git must retain the pinned verifier object.

- Matrix: `PRUNE_LAB_ROWS=35000 PRUNE_LAB_OUTPUT=/tmp/prune-matrix.json node --test test/account-history/prune-step-lab.mjs`. For the two no-reader conditions also set `PRUNE_LAB_ISOLATED_TRAFFIC=1`.
- Restart, expiry and lost final reply: use 149 positions, `PRUNE_LAB_SLICE_ROWS=48` and `PRUNE_LAB_FAULTS=1` with that driver.
- Differential: `PRUNE_LAB_SLICE_ROWS=20 PRUNE_LAB_PAIRED_OUTPUT=/tmp/prune-pairs.json node --test test/account-history/prune-step-paired-lab.mjs`.

The service experiment changes only copies of account-service/historyCheckpoint.ts, account-service/delivery.ts and account-protocol/historyExchange.ts. Nothing in the application or deployed API imports it. No service request logging. [Matrix](matrix.json) · [Isolated upload](isolated-upload.json) · [Faults](faults.json) · [Pinned comparisons](differential.json).
