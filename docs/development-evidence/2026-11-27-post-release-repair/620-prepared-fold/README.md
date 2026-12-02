# Phase 620 — Prepared checkpoint verification at the fold fence

**WAITING under rule 3(d).** One generated, physically reduced joined store at each depth, each with 1,024 subsequent records. Both typing arms submitted 600 keys at 100 ms intervals. No typing arm took a fence during typing. Each took one fence afterward and installed. There were zero post-entry aborts, including zero caused by unsent writing, in the four depth runs. Each duration below is wall-clock time in the renderer.

| Original saved rows | Input | Whole fence (ms) | Longest key wait (ms) | Install after last key (ms) |
| ---: | --- | ---: | ---: | ---: |
| 36,864 | single | 104.6 | 116.4 | — |
| 36,864 | typing | 345.9 | 34.1 | 5566 |
| 44,900 | single | 103.6 | 115.6 | — |
| 44,900 | typing | 347.0 | 15.5 | 3458.4 |

Time since the preceding milestone, in milliseconds. The last interval includes publication and releasing the input fence.

| Through milestone | 36,864 single | 36,864 after typing | 44,900 single | 44,900 after typing |
| --- | ---: | ---: | ---: | ---: |
| storage-task-entered | 0.5 | 0.1 | 0.4 | 0.2 |
| readiness-checked | 7.5 | 18.5 | 7.7 | 19.9 |
| state-loaded | 3.9 | 5.1 | 3.8 | 5.1 |
| verified-bytes-compared | 0.2 | 0.1 | 0.0 | 0.1 |
| retired-cut-checked | 8.3 | 3.8 | 4.1 | 4.5 |
| rows-loaded | 3.6 | 4.4 | 3.3 | 4.7 |
| cuts-and-sync-checked | 1.2 | 5.0 | 1.0 | 8.4 |
| write-readiness-checked | 7.8 | 23.4 | 7.4 | 19.8 |
| witness-prepared | 1.0 | 0.9 | 0.9 | 1.0 |
| commit-callback-entered | 2.2 | 1.2 | 1.9 | 1.3 |
| commit-authority-and-state-checked | 4.6 | 5.4 | 4.6 | 6.1 |
| append-completed | 1.8 | 1.4 | 1.8 | 1.3 |
| durable-readback-completed | 61.5 | 274.2 | 66.2 | 274.0 |
| input-released | 0.5 | 2.4 | 0.5 | 0.6 |

The owner verifies the signed checkpoint against its current membership outside the hold. It keeps the verified plaintext privately for just this receive operation and opening. Inside the fence it compares the entire sealed input, the authority invalidation token, the previous installation and the duplicate policy. A mismatch discards the result and returns to discovery for fresh preparation. A closed owner erases the plaintext. The commit still checks live authority, storage state, cut, journal and readiness, then authenticates durable readback before releasing writing to the page.

Eight focused installation tests passed, including the unchanged full verifier and controls for a mutated signature, substitution with another independently valid snapshot, authority/predecessor change and lock/reopen. The unfaulted retired-cut integration also passed. A separate small control with known unsent writing declined before taking the fence. Hiding the page after entry aborted the install. See [individual timestamps and outcomes](runs.json).

**Decision requested.** May durable readback verify and extend the exact previously authenticated reduced view with just the atomic install's appended rows, falling back to complete replay on a different revision, authority, or row inventory? The current full readback was the largest remaining interval. A smaller readback must still prove the committed receipt, covered update and installed frontier before publication. The measurements do not establish that this would meet 100 ms. Keeping the current path accepts the measured holds. No phone or real user history was measured.
