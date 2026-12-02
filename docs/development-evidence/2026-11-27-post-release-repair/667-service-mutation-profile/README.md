# Phase 667 — Where the service spends the signed request lifetime

Each timed operation starts with 35,000 accepted positions. The older admitted snapshot covers 34,999. Pruning can therefore retire 34,999 ciphertexts in the one existing transaction. For the traffic arm a fresh fixture is built separately for each operation. It offers distinct Yjs cards at 50 ms intervals and awaits each signed upload. The quiet arm uses one account for the three operations in sequence.

The fixture makes the actual scoped HTTP call and measures the completion of the service promise even if the client has already given up. It reconciles the catalog after publish/admit and counts the physically converted rows after prune. The cleartext, requests, signed receipts and credentials stay in the generated account. Only aggregate times, counts and outcomes are recorded.

Run from the repository root with Node's native TypeScript loader. For the quiet run:

```sh
HISTORY_TIMING_ROWS=35000 HISTORY_TIMING_PROFILE=1 node --import ./test/account-history/mutation-stage-profile.mjs --test test/account-history/timed-mutations.node.mjs
```

For each of publish, admit and prune repeat with `HISTORY_TIMING_TRAFFIC=1` and `HISTORY_TIMING_ACTION` set to the action. The test-only Node load hook inserts clock reads at checked source boundaries. The production process has no instrumentation or request log. Elapsed segments include time spent waiting for crypto or SQLite and any concurrent uploads that run during an await. They cannot be interpreted as CPU self-time. The transaction comparison includes constructing the expected capture outside the transaction and comparing the actual capture inside it. The final write interval may end in rollback after an expiry.

| Action | Traffic | Full ledger check | Retire ciphertext | Compare and prove appends | Other domain work | HTTP reply / domain end | Committed | Cards |
| --- | --- | ---: | ---: | ---: | ---: | --- | --- | ---: |
| Publish | quiet | 16.38 | 0.00 | 0.81 | 0.08 | 10.00 (history-timeout) / 17.28 | yes | 0 |
| Publish | cards | 19.78 | 0.00 | 3.38 | 0.11 | 10.00 (history-timeout) / 23.27 | yes | 419 |
| Admit | quiet | 16.30 | 0.00 | 0.86 | 0.08 | 10.00 (history-timeout) / 17.24 | yes | 0 |
| Admit | cards | 18.39 | 0.00 | 2.87 | 0.11 | 10.00 (history-timeout) / 21.36 | yes | 390 |
| Prune | quiet | 16.45 | 20.11 | 0.97 | 0.44 | 10.00 (history-timeout) / 37.98 | no | 0 |
| Prune | cards | 18.19 | 24.14 | 3.27 | 0.52 | 10.00 (history-timeout) / 46.12 | no | 878 |

Times are seconds. All six clients timed out. Both publishes and admits committed. Both prunes reached the final check after the 30-second signed lifetime and left the ciphertext intact. The census consumed 105.5 seconds across the six calls, the largest shared cost. At quiet prune the combined retirement step took 20.11 seconds. The traffic prune was additionally instrumented inside that step: 7.05 seconds preparing and signing, 17.02 seconds verifying the replacement bytes, and 0.07 seconds of iteration. The quiet run recorded the combined retirement step only. The setup signed the predecessor outside the timer. The new first-publish counter is available for the candidate rerun.

The repair will target the repeated full census first. On prune the retirement work is independently large enough to exceed the HTTP wait. Changing the request lifetime would leave both costs in place. These are one-observation desktop timings, with uncontrolled host load. [Raw observations](observations.json).
