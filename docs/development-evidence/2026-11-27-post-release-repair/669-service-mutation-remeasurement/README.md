# Phase 669 — Service history commands after the prefix repair

The baseline is [phase 667](../667-service-mutation-profile/README.md). These are the same six scoped HTTP conditions on the [phase 668 repair](../668-service-history-ledger-reuse/README.md), each starting at 35,000 accepted service positions. For each account the predecessor was published and admitted by this service before the measured command. The first predecessor publish therefore gives a separate cold, direct-domain measurement at 34,999 positions. Its timer excludes request creation and network transport. All reported full-size trials ran at normal desktop speed against disposable SQLite.

Tables give seconds to the service outcome even when HTTP returned earlier. The traffic pump creates distinct cards, targets a start every 50 ms, and waits for each accepted upload. The shared event loop can delay it during a synchronous comparison. Actual accepted counts are included.

| Action | Traffic | Full ledger check | Retire ciphertext | Compare and prove appends | Other domain work | HTTP reply / domain end | Committed | Cards |
| --- | --- | ---: | ---: | ---: | ---: | --- | --- | ---: |
| Publish | quiet | 0.08 | 0.00 | 0.88 | 0.11 | 1.07 (received) / 1.07 | yes | 0 |
| Publish | cards | 0.08 | 0.00 | 1.77 | 0.12 | 2.00 (received) / 2.00 | yes | 6 |
| Admit | quiet | 0.07 | 0.00 | 0.96 | 0.08 | 1.12 (received) / 1.12 | yes | 0 |
| Admit | cards | 0.08 | 0.00 | 1.69 | 0.09 | 1.86 (received) / 1.86 | yes | 3 |
| Prune | quiet | 0.07 | 22.16 | 0.85 | 0.60 | 10.00 (history-timeout) / 23.68 | yes | 0 |
| Prune | cards | 0.08 | 25.88 | 3.41 | 0.65 | 10.00 (history-timeout) / 30.01 | no | 543 |

The physically checked warm ledger took **70–82 ms** across the six commands. The first predecessor publish on a fresh service owner took **17.75–18.60 seconds**. A restart, eviction or legitimate rewrite of the prefix can therefore still make a first command outlive the 10-second client wait. Each command continues to read the complete ledger and perform the final transactional comparison.

**5/6 committed** before the 30-second signed expiry and **4/6 clients received the reply**. During prune on the quiet store, preparing and verifying the replacement receipts took 6.66 and 15.42 seconds. With cards those stages took 7.80 and 18.00 seconds. The distinct-card counts depend on the command duration and on how long the service monopolizes the event loop. They are observations of achieved traffic, not a sustained acceptance-rate guarantee.

The quiet measurements were repeated on the final refusal-handling code. The earlier preliminary trial is excluded. The three traffic processes also loaded the final repair. This is one reported observation per condition, not a deadline guarantee. See [the six final observations](observations.json) and [the verifier comparison and deployment inventory](../668-service-history-ledger-reuse/README.md).

The next service target is the work to produce and independently verify each compact receipt on a first large prune. The existing contract still requires the exact two admitted cuts, the fresh witness, and the final authority and storage checks. An HTTP timeout leaves the outcome unknown until it is reconciled.
