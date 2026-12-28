# Phase 967 · Reconstruct a declared source

Patch 0368 · [reader and generated worlds](full.ts) · [focused checks](full.test.ts)

**Yes for a possible declared assignment, conditional on which facts count as observations.** [BFT RGA validity](https://github.com/LiangrunDa/bft-crdt-isabelle/blob/269dca1e84ec3f85ff4f7c9e2481ee06cb7e3b95/BFT_RGA.thy#L76-L103) already checks references in causal ancestry. [959](../bridge/959-coherence.md) checked a common native basis. Here the reader has never seen the offered basis and receives no address table. The decision is whether it can derive the assignment independently. A wrong but self-consistent assignment passing, or an optional late arrival forcing a rejection, would stop this approach.

## Inputs and policy under test

Start with the recipient's independently accepted set of originals, fixed permission for the four signing devices, common seed A/1 and preceding author event C/1. This is a private generated experiment. Registration order is a per-publisher chain, **not** the Yjs clock. A/2 through A/4 register competing saved continuations of A/1. They need no service ordering across publishers. The test assumes one settled registration per name and per publisher position in this universe. Two records at one position fail here. There is no global fork exclusion mechanism in this probe.

Use the existing generated envelope and [native allocator](../collision/translate.ts). Verify signatures, publisher, previous registration, dependency availability, acyclicity, grants and original links. The receiver derives its floor from those accepted rows independently of the command. An observed row requires its predecessor, raw references and signed acknowledgments. Acknowledgment means integrated in this monotone view for this experiment. A transport receipt by itself need not have that meaning. In particular a restored writer missing C/1 cannot continue by claiming a view without C/1. No branch or reauthorization policy is decided.

C/2 signs the floor, sorted set of exact registration IDs, digest of the alleged native assignment, V1 deletion and every creation label and offset in decoder order. Recover one closed source from the receiver's originals. Recompute the assignment. Test each deletion slot there, then resolve each named unit anew in the current destination. An insertion, empty effect, repeated slot or unclaimed deletion fails. Applicability here means an exact addressable deletion effect. The check makes no assertion about visibility, selected field, cursor or actual UI transaction. Inputs are small typed generated values. No parser hardening or general native correspondence claim.

| Change to the same basic case | Result |
|---|---|
| A/1–3 and C/1 selected, A/4 concurrent | Accept. Old pUx slot 2:0 resolves to U. Destination with unrelated earlier writer and late sibling becomes pzx after one and two deliveries. |
| C/1 now acknowledges B/1, which acknowledges A/4 | Refuse that selection. Including B/1 while omitting A/4 also fails. Native links alone would miss both observations. |
| All seven registrations and correct new assignment | Accept in both worlds. Missing requested B/1 at reader waits. |
| Wrong signed assignment and consistent native edit, or only wrong digest, delta, name, count, previous ID, chain, signer or altered ciphertext | Refuse each tested case. |

The old and new author events have distinct authenticated registration IDs when observations differ. Their Yjs bytes and creation labels are unchanged. Reversed delivery and an exact duplicate yield the same answer. The receipt check can wait on missing evidence indefinitely. No progress or rejection policy for permanently unavailable rows is implied.

Run from repository root with the commands in [the series record](README.md). Three checks passed including 966. Next compare against a finite answer key independent of the graph traversal, then remove the mapping and original payloads only if this decision holds up.