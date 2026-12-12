# Phase 781. Separate delivery operations during a send

[Phase 780](README.md) found the most remaining work in the reply path on A. Without altering scheduling or authorization, split the two main delivery operations on a separate diagnostic build. Attribute only the duration **after the incoming commit** and within the previously chosen send. A stage that finished earlier contributes zero. Keep the distinction between time per incoming card and work per full outgoing send.

## Observation points

[Lab-only transform](../../../test/automatic-history-lab/delivery-work.mjs) · [Overlap arithmetic](../../../test/automatic-history-lab/send-overlap.mjs)

Each extra marker carries a time, event kind and fixed label. The fixture discards individual events after computing aggregates. The transform inserts observations at existing boundaries in the disposable Worker. It never requests another load or authority check. It fails on unmatched or ambiguous anchors. Sending many observations can itself add latency. Keep the results separate from the original client timings.

| Field | From the previous boundary through |
| --- | --- |
| Entry | Starting the owned storage load, including the wait to enter its task |
| Load | Entering the callback for the validated lease |
| Projection | Returning the detached delivery census and state from that load, including callback and task overhead |
| Current | Completion of the current authority check |
| Position | On submission, checks for position and existing entries, another authority check and signing. On response, eligibility and matching the exact submitted bytes |
| Chain | Reconstructing the expected subject and predecessor |
| Decision | Finishing verification, duplicate and conflict handling up to persistence |
| Witness | Encoding and extending the prior witness |
| Append | Reaching the precommit callback after reservation and sealing |
| Recheck | Authority check in that callback |
| Proposal | Independent verification before commit |
| Commit | Witness recheck, completion of the append and cleanup |
| Readback | Returning from the operation including fresh saved-state selection and cleanup |

The end markers are the existing next-operation starts. In the generated successful-send path the submission and record sequences must appear in order. A lost, unexpected or reversed interior marker must fail a measured sequence. Missing detail for a group with work is also checked in the retained arithmetic. Synthetic cases clip an in-progress position check or chain check and reject missing and duplicate stages. A retry or failed operation may have a different sequence. Do not use this probe to infer a timing for such a path.

## Reproduction

Use the [previous seed, settings and measurement order](779-boundaries.md). Add `LAB_SEND_DETAIL=1` for the diagnostic build only, alongside `LAB_PICKUP=1`. All work occurs on disposable copies. The separate Worker SHA-256 is `a1584f1a9c5a3cf2213586b796592f67045fac1e03d0dd7fe1eca32c57bb33a3`.

```sh
LAB_SEND_DETAIL=1 LAB_PICKUP=1 VITE_ACCOUNT_LEDGER_PROFILE=1 VITE_ACCOUNT_LEDGER=incremental VITE_ACCOUNT_BATCH=coordinated-2000 VITE_ACCOUNT_RANGE_RECEIVE=1 VITE_ACCOUNT_HISTORY_AUTO=1 VITE_ACCOUNT_RETENTION_AUTO=1 VITE_ACCOUNT_RETENTION_RESUME=1 ./node_modules/.bin/vite build --config test/automatic-history-lab/arrival.config.mjs --outDir ../flight-detail-live
node test/automatic-history-lab/pickup-controls.mjs
node docs/development-evidence/2026-12-12-receive-scheduling/run-trials.mjs pilotdetail/flight-detail-live/30/pickup
node docs/development-evidence/2026-12-12-receive-scheduling/run-trials.mjs detail1/flight-detail-live/120/pickup detail2/flight-detail-live/120/pickup
```
