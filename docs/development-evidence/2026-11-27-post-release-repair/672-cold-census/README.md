# Phase 672 · Cold service verification

At 35,000 positions the first signed prune committed all 34,999 replacements in 22.360 s. On the prior implementation the same-depth first attempt expired at 33.922 s. These were separately generated accounts. The reference measurements and fixture are in [phase 671](../671-cold-history-deadlines/README.md).

| Fresh owner, except last row | Client result | Full ledger verification | Domain finished |
| --- | --- | ---: | ---: |
| Publish | reply in 7.151 s | 6.142 s | 7.151 s |
| Admit | reply in 6.719 s | 5.799 s | 6.719 s |
| Prune | timeout at 10.000 s | 5.983 s | 22.360 s |
| First mutation after prune, same owner, exact admitted checkpoint retry | reply in 8.333 s | 6.822 s | 8.333 s |

The post-prune mutation was cold. The prefix digest no longer matched the physically rewritten rows. It verified the stored retirement receipts from the beginning. An idempotent admission still read and checked the complete ledger. [Stage timings](observations.json).

Only a full history mutation without a usable remembered prefix uses the grouped verifier. Each group admits up to sixteen rows and one MiB of row bytes (one larger row runs alone). A decoded predecessor is only an input for speculative signature work. Each proof runs through the existing submission or stored-retirement verifier and the signed position verifier. The ordered walk checks the predecessor against the preceding authenticated acceptance, applies refusals, authority boundaries and SQL column checks, extends the commitment and checks the signed witness. Every started proof settles before leaving a group. No speculative verification authorizes signing or a database change.

The pinned comparator ran 60 conditions on first use and the same 60 with prior verification, against both implementations, including damaged bodies, receipts, SQL columns, witnesses, changes between checks, genuine refusal/retry and expiry at commit. Replies, issuance and durable database evidence matched. The focused service, prefix, pruning, append and comparison run passed 225 tests. The service TypeScript check passed. The full-depth run preceded a type correction that captures the response bytes immediately before decoding their predecessor hint and passes that same copy into signature verification. The final focused tests include the correction.

**Deployment inventory.** This phase changes only `account-service/delivery.ts`. The cumulative service repair since phase 666 also includes `deliveryVerification.ts`, `historyMutationPrefix.ts`, `historyCheckpoint.ts` and `prunedDecision.ts` in the same directory. The schema, protocol, expiry, scoped timeout and service logging are unchanged. Timings are one quiet desktop trial per command. Service time after an HTTP timeout is observed via the fixture core and independently checked against the signed response and stored rows.
