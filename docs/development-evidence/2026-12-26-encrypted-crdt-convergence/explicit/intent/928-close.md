# Phase 928 · What has to be coordinated?

Investigation 3 · [generated votes](closure.ts) · [Lean](Close.lean) · patch 0329

Keep accepting local edits without contacting a voting group. A provisional view can change as new evidence arrives. For a stronger promise, try closing one parent generation over the sorted identities of a complete replayable set. A closed inclusion decision survives later arrivals. Visible text may still change through subsequent edits. A late omission needs private recovery and a route into the next generation. The trial does not implement that route.

Four independently enrolled voting keys, threshold three. Among 256 possible pairs of signing decisions, 121 certify neither choice, 110 certify exactly one and 25 certify both. These are exhaustive combinations, not probabilities. Lean independently established that every pair of conflicting certificates requires at least two double signers. Real generated signatures exercised one lost signer, duplicate votes, changed parent and changed contents. Two signers acting twice produced two valid certificates. Without double signing, a two-against-two partition can still stall indefinitely.

A single shared sequencing service is unnecessary for this bounded safety property. There is still a coordination cost. Assume the parent, roster and authorization are trusted, the reviewers validate what they sign, and at most one key can sign twice even across restores. Four credentials on devices restored from the same backup may not give four independent failure domains. No election, anti-rollback mechanism, progress guarantee, minimum group size or recommendation to require four users. A one-owner app may need a different source of stability.
