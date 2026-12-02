# Phase 671 · First history command after restart

At 35,000 accepted positions on the phase 670 code, a new owner took 33.922 s to process its first signed prune and committed zero replacements. A newly signed retry on the same owner committed all 34,999 in 16.204 s. The first predecessor publish during setup took 19.487 s. In the separate traffic condition, a warm prune committed in 23.440 s, after the client timed out at 10.005 s. It accepted 409 concurrent card arrivals. These observations repeat the earlier cold failure without changing the verifier. A focused test overlapped part of this reference run. The independent phase 670 run gave 33.313 s and 15.859 s for the two attempts.

## Candidate and comparison

Batch the independent signatures within a private capture of the ledger. Verify every row. Each receipt can suggest the predecessor for a later row; only the ordered authenticated walk may establish it. Keep the scope, parent issuance, refusal closure, epoch boundary, witness and transaction checks. Compare fresh and warm owners to the pinned verifier including the resulting database bytes.

Use the opt-in restart probe with three independent SQLite copies. Each first mutation uses its own new AccountCore, network login and scoped grant. Measure both the real 10-second HTTP result and completion in the core under its original signed lifetime. Count the rows physically replaced and measure the next mutation on the same owner. No service request logging. Generated credentials and writing only.

The reference run used the phase 670 timed-mutations probe with HISTORY_TIMING_ROWS=35000, HISTORY_TIMING_ACTION=prune, HISTORY_TIMING_TRAFFIC=1 and HISTORY_TIMING_PROFILE=1. The new probe runs with HISTORY_RESTART_ROWS=35000 and node --import ./test/account-history/mutation-stage-profile.mjs --test test/account-history/restart-deadline.node.mjs.
