# Phase 678. Capacity of a warm prune and confirmation after a timeout

At 35,000 positions the first prune after restart fits its signed lifetime. After that commit the first history mutation was cold and took 8.333 s, including 6.822 s of ledger checking. See phase 672. The ordinary client, the service and a fresh scheduler test different clocks.

## Warm cut size

Each signed cut ran once from its own copy of an authentic 72,001-position ledger, on one desktop. Conditions were quiet in the account. Other synthetic checks used the machine during some points. This brackets the cliff in this run, without defining an exact portable maximum.

| Rows to convert | Seconds | Rows committed |
|---:|---:|---:|
| 48,000 | 23.182 | 48,000 |
| 56,000 | 26.701 | 56,000 |
| 60,000 | 31.534 | 0 |
| 62,000 | 30.779 | 0 |
| 64,000 | 30.905 | 0 |
| 68,000 | 32.783 | 0 |
| 72,000 | 34.170 | 0 |

The first sampled failure was 60,000 rows. A retry of the same pair still has all that work to do. The run did not test account typing during those larger cuts. An operational limit and a before-release design for bounded progress are distinct choices.

## Automatic scheduler on the warm 35,000-position service

Time starts at scheduler creation. At 10.197 s it signed the prune. Its scoped request timed out at 20.198 s. The service committed 34,999 rows at 28.253 s. The client entered idle with reason `connection`, shown as “Automatic history is waiting to check again.” The 60-second retry floor alone did not start a command. An external hint at 85.201 s started inspection, whose own read timed out at 95.213 s. At 210 s the client still had its saved admission. One prune signed, zero overlapping prunes. Phase 679 follows that post-prune catalog read. This exercise used the real scheduler, signed transport and SQLite service, with a generated account and an in-memory local progress adapter.

## Two pre-existing narrow-test failures

Both failed on an isolated export of the series base 7a9a5953e. The source assertion for the scheduler's one refusal callback also counted an unrelated typed local named `refused`. Match a callback field and still require the exact predicate. The v22 upgrade fixture expected version 25 although a new database is version 26. Compare the upgraded schema to the version of a fresh database from this implementation, retaining the existing row and constraint checks. The corrected files passed 69 scheduler tests and 11 recovery-commit tests. No production schema or callback behavior changed.
