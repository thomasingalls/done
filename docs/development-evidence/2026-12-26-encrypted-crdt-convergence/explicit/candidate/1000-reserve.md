# Phase 1000 · A spare native address under one authorization

Patch 0401 · [reader and writer](detached.ts) · [replay](isolation.ts) · [trial](reserve.test.ts)

[942](../collision/942-baseline.md) distinguishes a native address from an occurrence. [999](999-detached.md) cannot keep a single native history contiguous. The [existing source verifier](983-isolation.md) keeps both historical checks and eligibility. Can one signing lifetime and publisher chain span two independently contiguous native histories?

**Yes in this bounded case, with a different grant up front.** Both approving parties bind a spare native client 77 as well as 76. The ordinary grant is still available and cannot be extended by altering local state. The signed petition remains free of document content. The trial covers the first insertion at position 2 losing a direct left or right anchor to equivocation. It allows exactly one transition, an insertion at position 3. It cannot cover arbitrary loss at any position.

| Signed position of C2 | Evidence required | Integrated native effect after the dispute |
|---|---|---|
| 1 | Original credential, proof by fresh key, A approval of the exact request with reserve | None |
| 2 | Valid initial insertion of `z` after A2's `x` at the named source | Retain signed original and original address 76:0, exclude its writing |
| 3 | Same keys, exact earlier position ID, a signed conflicting pair including a real anchor, exact projected source, new insertion `r` | 77:0 |
| 4 | Same keys, uninterrupted continuation, inherited dispute evidence and native links | 77:1 for `!` |

A private symbol carries the restart reference from the authenticated receiver. The earlier packet must pass historical verification first. Include it in the observed history for the fork and source checks, excluding it from the effective source only if independent projection does so. A competing claim at C2/2 blocks the restart itself. The ordinary publisher rule remains in use for all other histories. The new comparison requires the grant and every active position from 3 on. Only the temporary native command context uses the spare label to check clock allocation and Undo. Published writer, positions and identities are unchanged. No translation or re-signing of prior edits.

Two focused controls passed. Both rosters verified `r!` in reverse with a duplicate and no old private child. Undo gave `r` and a peer reply on the other branch gave `r!?`. A recipient had all four positions with no pending Yjs updates. Original packets still replayed `q` and `xz` separately. A modified petition and a claimed local reserve on a single-address grant failed. Test the proof and publication boundaries independently before taking this as a recommendation.
