# Phase 675. Replay to the chosen cut within an unlocked operation

The preparing device and the admitting device independently replay their chosen cuts. Freeze the head and link per publisher. Each turn allows 128 verified positions across publishers, each existing signed page is clipped to the remaining target and turn. Yield and check the owner lifetime again. Keep the cumulative byte budget, independent signatures, exact final links and Yjs dependency checks. A later service head cannot extend the chosen snapshot. Recovery takes the first authenticated head for each publisher; its service-side commit still compares every head to current verified history and rechecks captured state in the final transaction. The 4,096 bound for checking an installation against retired history is separate.

The operator chose to restart partial replay after lock or close. Only a finished checkpoint or admission uses the existing durable step. Durable partial replay is a post-release investigation in the product backlog.

## Measurements

One generated signed-page client replay from genesis per depth, one publisher, in-process page producer and no network pacing. Timed from entering the reader to equality with the expected document, excluding fixture construction. Concurrent synthetic service work was running. These numbers do not estimate elapsed time on a phone or a paced connection.

| Positions | Signed pages | Client replay |
|---:|---:|---:|
| 8,192 | 1,024 | 4.717 s |
| 16,384 | 2,048 | 9.435 s |
| 35,000 | 4,375 | 20.100 s |

Reproduce with `HISTORY_EXACT_REPLAY_SIZES=8192,16384,35000 node --test --test-name-pattern='measure an unlocked' test/account-history/replay-bound-source.test.mjs`. Real two-device tests created and independently admitted first and subsequent snapshots at 4,096 and 4,097. Additional controls interrupt at a turn boundary, repeat from the original start, supply a later signed head and mutate the caller's cut. A separate recovery test appends another accepted edit after the first page. The existing commit control rejects an upload accepted after replay without disconnecting the former writer. Use `HISTORY_DEEP_RECOVERY=1` for the larger recovery case.

The real recovery-source fixture at 4,097 also passed in the full-depth run. Position 4,098 was accepted after the first publisher page and excluded from the frozen result. The deep case took 540.279 s including account construction with a fixed test clock. This is a correctness run, not a paced recovery time. All six recovery-source tests passed.
