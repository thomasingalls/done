# Phase 869 · Prior installations and existing disputes

**A refused replacement left the earlier checkpoint and receive position intact in all three conflict cases.** An already committed wrong deletion still affected the cold view and export. The trial check can prevent another installation. It cannot restore that earlier view.

26 December 2026 · patch 0270 · [replacement](prior.mjs) · [output](prior.txt) · [legacy](legacy.mjs) · [output](legacy.txt).

## Replacing a prior installation

Install the first signed snapshot with A at the start. Close and reopen. Type B! at the end. The producer's next position adds a period there using writer 75. This time the conflicting insertion is in the second position, so refusing it must preserve a **nonzero** cut. Complete the second snapshot and prune the first position on the generated service. Restore each saved device and attempt installation using [the fenced comparison](868-typing.md).

| Device | Installed history available to the verifier | B! at writer 75 | B! at writer 74 |
| --- | --- | --- | --- |
| Ordinary | Prior installation in saved rows | Retained 1 | Advanced to 2 |
| Reduced after typing | History and writing carried in baseline | Retained 1 | Advanced to 2 |
| Reduced before typing | History in baseline, writing in suffix | Retained 1 | Advanced to 2 |

The numbers apply to both the installed snapshot sequence and the first peer's position. The second peer stayed at zero. The refusal compared the previous hash, anchors, cuts and publisher prefixes and links, and all fake IndexedDB stores before and after the live operation. Cold editor text and master.md kept B! in all six runs. Only successful installs appended the period. These are inclusion checks for prior evidence. They do not prove that the prior installation alone supplied a unique conflicting observation.

## Reopening an existing dispute

Create the [phase 866](../continuity/866-returning.md) collision with the comparison disabled, including the deletion inside snapshot 2. Confirm commit before reopening with the experiment enabled.

- The ordinary owner had retired. Its cold projection was read-only without sync. B was already absent from the editor and export. There is no new installer operation here.
- The reduced owner opened writable with sync. B was also absent. Offer a signed third snapshot containing a further edit. The independent check of the **existing** evidence already returned coverage-identity-conflict. The trial withheld snapshot 3. It retained snapshot 2 and its positions even on another reopen.

The latter result distinguishes an existing problem from one introduced solely by the new candidate. It gives no basis to assign fault to its producer. No disputed text was reconstructed from raw records and no recovery or retrospective editing policy was chosen.

## Reproduce

Use the [generated setup](867-comparison.md).

```sh
p=docs/development-evidence/2026-12-26-encrypted-crdt-convergence/precommit
for k in prior legacy; do
  CUT_CASE="$k" node --import "./$p/race-load.mjs" --test --test-name-pattern='^creation across cuts$' test/account-ceremony/content-transfer.test.mjs
done
```
