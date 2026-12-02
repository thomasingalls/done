# Phase 746 · Reuse the completed latest read on the next prune

At 35,000 generated positions, the first prune took 3.22 s after a cold latest read. The release took 15.94 s for the same prune and repeated all 35,000 row authentications. Both services committed the same three slice boundaries and retired 6,144 rows, with zero retirements past the expected prefix.

| Request or interval | Phase 745 release | Candidate | Historical rows authenticated, release → candidate |
| --- | ---: | ---: | ---: |
| Initial latest read | 13.59 s | 13.38 s | 35,000 → 35,000 |
| First prune | 15.94 s | 3.22 s | 35,000 → 0 |
| Second prune | 3.19 s | 3.12 s | 0 → 0 |
| Third prune | 3.39 s | 3.12 s | 0 → 0 |
| Complete three-turn sequence including inspection and two scheduled waits | 38.68 s | 25.36 s | 70,000 → 35,000 |
| Service peak RSS | 827.7 MiB | 846.4 MiB | — |

The cold read is the only candidate request above the client's 10 s wait. Each other read finished in at most 68 ms. These are service times in the client's order, with one observation per build on independently generated equivalent accounts, one process, 1 GiB and no swap. The harness lets a request return after the real client's timeout. It measures neither HTTP retry timing nor a production latency distribution. The row counter covers the historical authentication function. Cut, witness, request, commit and reply checks still run. [Release requests](../745-serial-ledger-counts/release.json) · [Candidate requests and SQLite counts](candidate.json)

The only changed service file is `account-service/delivery.ts`. After a complete cold latest-read census, the live owner remembers its verified prefix and the exact digest of the captured rows in the existing bounded map. A later mutation re-reads the rows, hashes their metadata and both blobs in order, and reconstructs its indexes only from a matching prefix under the current authority. The remaining rows and terminal witness follow the existing verifier. A partial read tip cannot seed the map. The owner lifetime and publisher stamp are checked again before saving the proof. The 64-entry bound, stored data, request contract and client timeout are unchanged.

The new native control compares a serial prune with a prune after clearing the owner, on intact rows, a changed unserved row beyond the pruning cut, and a missing witness. It checks signed replies and the exact persisted replacements. Both damaged stores refused with `ledger-integrity` and retired zero rows. The pre-repair service failed the intact reuse assertion. Removing the physical-digest comparison in an isolated test run failed the changed-row assertion. The three native History CI files passed all 152 tests, including their pinned-verifier and returning-reader cases. The Node service typecheck passed.

Reproduce with the phase 745 driver in candidate mode using this phase's delivery source. The measurement mounts only the row-counted service module over the phase 743 image. The formatting pass after timing changed only a line wrap. A new immutable release image has yet to be built. [Driver and limits](../745-serial-ledger-counts/README.md)
