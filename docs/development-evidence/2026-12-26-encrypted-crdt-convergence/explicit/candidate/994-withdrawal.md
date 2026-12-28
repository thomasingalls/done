# Phase 994 · Withdrawal remains a required counterexample

Patch 0395 · [checks](withdrawal.test.ts) · [original failure](limits.test.ts) · [existing trial policy](987-visibility.md)

An authority change can disturb an otherwise unrelated note. Does the withdrawal survive the change to writer lifetimes?

1. Replay [986](986-limits.md). The note only observes B's anchor. An owner action really depends on it. The owner withdraws the note and B equivocates. The note survives and the withdrawal loses its eligible predecessor. The new start includes the verified B fork pair and Carol can publish `z!`. At five cuts in two arrival orders for each principal configuration, projecting eligible events alone shows `hidden`. The historical guard withholds the note, identifies the exact withdrawal and excludes editing and removal through the candidate writer.
2. Now B is honest. The owner's edit uses the **new** writer's anchor. After withdrawal, a competing authorization for C2/1 arrives. Either half alone leaves the withdrawal active. A complete rival pair blocks it. In both roster configurations and either arrival order the same positive control again exposes the text. The guard keeps the withdrawal evidence through reverse-order reopen.

The check requires seeing the failure without the guard. A solution that forgets historical commands when the authority equivocates loses this evidence. We still cannot anticipate an unseen withdrawal, recover a permanently withheld prerequisite, resolve conflicting owner instructions or erase plaintext from entitled readers. Preserving evidence can suppress a note indefinitely. No new disclosure policy was selected.
