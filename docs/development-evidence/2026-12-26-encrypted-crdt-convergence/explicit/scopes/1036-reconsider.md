# Phase 1036 · Recover one class of split without a timeout override

Patch 0437 · [Reconsideration rule](Agreement.scala) · [Generated schedules](Reconsider.scala)

The [fixed vote experiment](../intent/928-close.md) refuses a second choice. That conservatively stalls [the split in P](1034-two-fields.md). Can the deleted row's receipt establish that one of those two choices could never have been certified? **Yes under the same fault and state assumptions.**

For any valid old registration and a closing vote set of three, the two sets of witnesses intersect at a position honoring both promises. It acknowledged before closing and retained the entire registered set. An inventory omitting any one of those rows cannot have three votes. This argument works even if the registration signatures are assembled into a certificate much later. A position cannot issue a new registration after voting.

Keep a voter's previous exact set and decision. To revise it require all of the following in one serialized operation.

1. Revalidate the exact registered rows and three different signatures on that set under the same pinned field and parent.
2. Require an acknowledged row absent from this voter's previously signed cut. A compatible receipt, more recent challenge, competing proposal or timeout is insufficient.
3. Recheck the new grant and interpretation. Require the new inventory to contain the previous inventory and the entire newly proven registration. Persist the replacement decision before signing. Keep registration closed forever on that parent.

Other parties can still possess the old signature. The old proposal is ineligible even with that signature counted. Apply the same rule to every further change. If any two proposals could actually win, an honest voter in their intersection would have had to leave a still-possible proposal. [Phase 1037](1037-invariant.md) checks this safety argument explicitly.

**Run.** Exercise all four sets of three registration signers crossed with no fault or one of four positions reset to an older authentic image. Let every position willing to vote stale do so and remove the faulty signer for the entire correction. All 20 corrected P grants completed. Twelve cases spent two old votes. Sixteen honest votes changed with evidence. Carol's dependent landed on the deleted x in all 20 and the reference outcomes agreed. A separate integrated split let Q exchange edits before and after the P correction under its original grant.

Two signatures, duplicate credentials, wrong inventory, wrong parent, identical prior coverage, a malformed replacement, a regressing proposal and late registration all failed. The initial votes still count. **Two different fully covered grants can still split two against two indefinitely.** This rule only assists when the missing registration and its rows become available and disqualify one side. It is not a view change or an agreement protocol for arbitrary splits. A witness retaining hashes cannot supply missing records by itself. The test harness returns the bytes when the partition heals.

Run `bash run.sh Reconsider`. The original `Votes` and `JoinFields` controls deliberately omit the new proof and keep their original blocking results.
