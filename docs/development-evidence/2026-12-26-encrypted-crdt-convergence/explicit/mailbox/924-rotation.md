# Phase 924 · What happens to someone else's edit across a withdrawal?

Combined follow-up to 3, 5 and 9 · patch 0325 · [rotation](rotate.ts).

Bob inserts b. Carol appends ! to that b offline. Alice revokes Bob and writes independently in the next period. Carol retains a separate grant. Her re-encrypted update has the same fact name and cannot have two effects. The environment supplied both key eras independently to an existing reader. No ordering receipt was needed.

Compare two alternative signed withdrawal policies, 24 delivery permutations each. In both, Carol's signature and edit permission remain valid. Alice's independent edit lands. The outcomes differ.

- Withdraw Bob's entire path. The earlier parent is ineligible, so Carol's authorized edit waits in every order. The projection currently reports missing evidence even when the parent is present and denied. More requests for the same evidence cannot resolve this.
- Preserve the exact signed authorization for Bob's b. All three effects are admitted once in every order. A recipient with only the new key still cannot reconstruct the old dependency from these messages.

An encrypted local branch reopened as b! under its prior facts in both variants. A wrong era, wrong key and missing historical key each failed the expected check. The generated setup did not give Bob a new key. This last point is a fixture assumption. Neither key delivery nor revoking access to old keys has been established.

This composes two earlier trials at one boundary. Authorization messages sign an exact mailbox fact name in the trial edit field and are supplied as a complete verified set to the projection. No deployment encoding, authority-message privacy, cross-epoch consensus or freshness claim. A contract has to distinguish a dependency still in transit, one permanently denied and one the recipient is forbidden to learn.
