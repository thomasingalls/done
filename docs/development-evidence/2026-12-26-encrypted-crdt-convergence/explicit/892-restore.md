# Phase 892 · Which copy did the peer delete?

**A byte-for-byte match at my publisher position is insufficient when a sibling can type the same thing independently.** Capturing an occurrence distinguishes the two in this experiment. If the sibling inherits the very same occurrence and repeats every relevant bit, there is no distinction left to check.

Patch 0293 · [five generated regression cases](restoration.test.ts) · [review questions](../hold/review-0277-0286.md) · [prepared-position control](../hold/889-review.md).

## One credential, two copies

A peer deleted the B it saw in the accepted `B!`. The insertion bytes, deletion bytes, publisher, writer and position were identical across the two histories. Run both arrival orders, then reconstruct a fresh reader from copies of the observations in publisher order.

| Which local insertion survived restore? | Phase 889 weighing with private IDs and own-stream evidence | Explicit shared | Experimental local projection | Shared cursors A, B, C |
| --- | --- | --- | --- | --- |
| The one accepted, acknowledgement lost | `!` | `!` | `!` | 1, 0, 1 |
| A separately captured identical insertion | `!` | `!` | `B!` | 1, 0, 1 |

The explicit reader kept each local original available as a copy. Only a full match counted as admitted. No native pending state. The independent insertion remained separate on reconstruction. The [existing hold](../hold/weigh.mjs) can see that the same device offered that content. It cannot identify which occurrence. This comparison uses its decision function, without a browser or the app's transport.

## More boundaries

- A sibling occupied a prepared position using a different writer. The hold and explicit reader both protected the local `B!`. With a later local question mark the branch remained `B!?`. A deletion of a never-uploaded A waited, unrelated writing arrived and the deletion became disputed when the B appeared at its slot. The dependent local question mark stayed available through both admissions.
- Replacing a disputed letter with C supplied a deletion and insertion in one transaction. Neither part entered shared state. The local C remained readable.
- [Phase 884 counterexamples](../hold/886-review.md) as original transactions. Two different self-deleted letters still disagreed and the next live letter could not jump the block. The two half-deleted emoji produced **equal Yjs state bytes**. A deletion of the surviving half with a different original was still refused. The genuine one applied. Both cases settled equally in reverse and forward delivery.

The conservative projection in these tests shows the entire separate branch until every local original is shared. It can temporarily hide independent peer edits in that view. It is an observation to test preservation, not a proposed user experience. Reconstruction uses the complete original input in memory. It does not test a real journal, recovery, storage reduction, a pruned service, snapshot installation, export UI or an encrypted exchange. None of those paths changed. Thirteen focused tests and strict type checking passed.
