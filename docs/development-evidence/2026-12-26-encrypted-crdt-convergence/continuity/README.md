# Creation references across reduction, checkpoint installation and restore

**The association survives some cuts. The app cannot count on recovering it after every cut. Worse, even when both originals were available, a reduced reader let a deletion of A remove the returning device's B.** The current comparator could already see that contradiction before the installation.

26 December 2026 · branch `codex/encrypted-crdt-convergence` · base `85d057d436bc06320a89a832acafa85e34152283` · patches 0265–0267. The experiments and design notes are the only changes. No format, migration, repair policy or deployment is selected.

| Question | Answer in the generated cases | Evidence |
| --- | --- | --- |
| Can local reduction preserve an offline association? | Yes when both local originals are still unallocated. Once the parent was accepted its capture was retired. The last receipt still had its frame at the tip. One more upload displaced that receipt. | [864 · three physical reductions](864-reduction.md) |
| Can an existing or joining reader authenticate the cut without those originals? | Yes. Both opened snapshot 2 after the service pruned position 1. Neither needed a page for the covered prefix. A further local reduction retained the installation and a cut without a peer receipt. | [865 · installation and join](865-snapshot.md) |
| Does applying a snapshot preserve a returning editor's observed target? | No general guarantee. With a forced collision, the signed deletion removed B in both reduced runs and in the unreduced run with the deletion inside the snapshot. The saved originals survived but the displayed and exported text changed. | [866 · sixteen returns](866-returning.md) |

## What should survive a cut

There are two distinct requirements. A reader needs an authenticated starting document and a position from which to continue delivery. An edit that spans the transition also needs a stable interpretation of every dependency it originally observed. Validating the former alone permits a correct shared snapshot to be combined incorrectly with local writing.

For each surviving dependency, ask whether the before and after evidence identifies the same creation. A live local association or a verified correspondence to an accepted occurrence can answer that question. A shared checkpoint can supply a new starting vocabulary for future work **only if** edits from before it, including delayed offline edits, can still be checked in that vocabulary. A writer cannot silently relabel its private parent from the creation it sees after restoring.

The [phase 863 transfer result](../offline/README.md) applies when both ends check the frozen association and public names resolve consistently. The tests show where those hypotheses need work.

- **Explicit references.** A reference to a retired source needs either surviving evidence of the original or a verifiable correspondence across the cut. Knowing only that a checkpoint contains A at 73:0 cannot tell a joining reader which A a stale author saw. Exact originals kept by the experimenter are an oracle, never an input to the product or a promise of availability.
- **Implicit slots.** An assignment must be single-valued across restored copies. A sender must also exclude unresolved or contrary dependencies before releasing them. A receiver must check its own provisional branch before applying incoming effects. Even a completely honest remote deletion can be misapplied to a local collision. Waiting for the local author to send cannot protect that branch.
- **Unknown or contrary evidence.** Keep the pre-install view and original records recoverable. Do not feed the disputed effect to Yjs, certify it by advancing a cut or manufacture an association from a current document. An unknown historical association and a proved conflicting claim are different problems. An independent recreation with identical content tests that boundary. This investigation adopts no new equivalence rule.

## Recommended next work

First, characterize a **pre-commit contradiction check** for ordinary and reduced snapshot installation using the evidence already available. Include the two deletion schedules, previous installed history, the current admitted document, locally retained originals, intervening edits while a snapshot is prepared and an already disputed cold open. Preserve the existing authority, cut, journal and readback checks. The success criterion for the forced collision is that the earlier B! stays visible and exportable, no disputed installation or cursor is committed, and the distinct-writer control still progresses. A check must precede mutation even when the candidate itself deletes the disputed slot. The two-document experiment alone is insufficient to authorize a production change.

Second, retain the separate [dependent-only case](../856-dependent.md) where no conflicting insertion accompanies the deletion. A contradiction check cannot recover an absent observation. Before choosing a representation, compare the obligations for an edit that can be translated to a unique accepted origin, a missing origin and a losing local branch. Do not weaken the existing signed-fork rule or the requirement to preserve [already admitted dependent edits](../../2026-12-03-history-followups/753-identity-repair.md). Recovery for an already affected device remains separate.

This was a bounded investigation on generated Account stores. It tested owner operations and signed service decisions, with forced writer reuse, fake IndexedDB and explicit scheduling. It did not estimate incidence, simulate physical key loss, test every Yjs type, exercise production performance, run a new formal search or change the prior Lean, Veil or JavaScript evidence.
