# Phase 993 · Which claimant wins?

Patch 0394 · [four executable controls](competition.test.ts)

[Candidate 1](983-isolation.md) excludes conflicting claims symmetrically. [930](../intent/930-invite.md) cannot establish that a remote authority has never signed something else. Test both a restored copy of the old key and a restored copy of the new one. Is either an implicit winner?

* Across both rosters, enumerate all 120 deliveries of two starts, two approvals and one dependent edit. Reopen each prefix with its final packet duplicated. All 1,200 prefixes matched a direct oracle over presence of the exact request and its approval. Native state-update bytes matched for each expected projection within each roster. A lone fully known pair shows `z` (possibly `z!`) or `y`. With neither or both pairs complete it shows neither. This checks these histories, not arbitrary hidden state.
* A second same-credential petition, a self-approval and a later frame modified with the old key did not displace valid work. The mismatched proof never counted as a slot collision. A substitution at native 76:0 retaining the first request's link failed. A genuine competing approval withheld both starts, blocked Alice's dependent insertion and allowed A2 to continue `u!`.
* The first version of the dependency control used B, already disputed at B/1 in the base fixture. That produced another fork. Using A at a free position isolates the loss of a real dependency.
* Cloning the current key too let two individually valid second edits collide. Only the common `z` remained. The trial has no second recovery generation.

The experiment needs a non-equivocating approver for stable progress. Until all evidence arrives, two peers may see different branches. A bare decision naming a missing request waits. Complete contradictory authorizations stop the new writer when discovered. No tie-break by arrival, public-key order or hash. Nothing proves a conflicting grant does not exist elsewhere.
