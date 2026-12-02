# Phase 650 — Progress-save removal controls

Six independent changes in a disposable source copy each made the named focused assertion fail. The original code was restored between runs. See [the exact test names](mutation-results.json). The storage tests exercise generated owners with fake IndexedDB.

| Removed | What the failing test observes |
| --- | --- |
| Source-write marker | A row occupying an old reservation appears after sealing without changing the counter. The original prefix no longer qualifies. The test requires the head to stay unpublished. |
| Previous-head comparison inside the auxiliary transaction | A stale writer overwrites the winner of a racing save. |
| Fresh authority at reservation | The allocator advances despite a changed authority. |
| Journal check at reservation | The allocator advances despite a changed journal. |
| Fresh authority at publication | The stale operation publishes an auxiliary head. |
| Journal check on entering publication | The test distinguishes declining the effect before opening the auxiliary database from opening it and aborting later. The second journal check inside the transaction also stays in place. |

The unchanged implementation passes the focused storage, owner, scheduling, capacity, current-slice, budget and fence-collision suites. Additional cases prove an appended high suffix can keep the sealed delta, a later authenticated head survives a delayed readback, and two abandoned ranges park the scheduler across ordinary hints. Manual retry resets the allowance. Existing cases cover interruption during sealing, strict transaction abort, damaged chunks and a lost reply after a durable exchange. Native timing evidence and real-time cut behavior follow in phase 651.
