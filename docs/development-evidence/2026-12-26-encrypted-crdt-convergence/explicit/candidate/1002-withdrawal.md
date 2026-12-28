# Phase 1002 · Both withdrawal controls with the spare client

Patch 0403 · [new checks](restart-withdrawal.test.ts) · [earlier controls](994-withdrawal.md)

[987](987-visibility.md) prevents a historically valid withdrawal disappearing when its dependency is lost. Does admitting a successor on a spare address break that protection?

* B's anchor becomes disputed after a note, a real dependent owner insertion and the withdrawal. Check immediately, after the witnessed restart and after appending again. The author can publish `r!`. Editing or removing the withheld object from that view fails.
* An independent note survives a dispute. A now depends on the new `r` and then withdraws the note. Test a late competing approval and, independently, a late collision with the original position that justified the restart. Each suppresses the new stream and the owner's eligible command. Historical verification of the withdrawal still succeeds.

In all 20 checked states (five cuts, two roster configurations, forward and reverse reconstruction) raw native projection exposes `hidden`. The guarded display withholds the note and lists the exact owner evidence. Seven tests passed across the new and two previous visibility files. This is still a trial display for entitled readers. No permanent resolution policy, guarantee for an unseen withdrawal or erasure of data already shared.
