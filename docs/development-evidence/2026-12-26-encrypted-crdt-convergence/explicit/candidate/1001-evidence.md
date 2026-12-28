# Phase 1001 · A missing packet does not justify a restart

Patch 0402 · [checks](evidence.test.ts)

[1000](1000-reserve.md) passed for an honest holder. [948](../collision/948-coherence.md) requires evidence compatible with the same original history. Test the prototype against a signer able to generate fresh valid signatures over modified statements.

* Withhold each of the request, approval, lost insertion, anchor and conflicting anchor in turn. Neither `r` nor its continuation becomes eligible. Supplying the missing original brings both back, with no second signature from A.
* A pair without an observed ancestor fails the declared-source check. Omitting both the predecessor and the pair reaches the ordinary publisher gap. An unrelated dispute, an incorrect predecessor, a repeated witness, a mismatched slot, an attempted reintroduction of the old contribution, old native address and false command all failed. A genuine third variant at the disputed anchor position leaves an existing valid proof intact.
* An originally impossible insertion cannot become restart evidence. A competing claim at C2/2 blocks the restart, even though its original writing is already absent. A restored copy continuing C2/3 on the old branch collides with the restart at that same logical position. A second grant excludes both. In forward and reverse order the historically valid restart stayed recorded while its writing was withheld. No further edit was issued by the disputed writer.

Three tests passed. Two initial expectations were too late in the checks. The unobserved fork pair fails before the prefix check and changed text fails structural matching before command replay. Separate controls exercise the prefix with the pair removed and replay with a changed index. No implementation change here. Absence of withheld evidence can still prevent progress indefinitely.
