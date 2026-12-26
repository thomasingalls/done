# Phase 857 · What should converge in an encrypted Account?

**Keep Yjs. Make an edit's identity and the objects it refers to unambiguous before replicas depend on it.** The part worth designing is the rule for admitting encrypted edits to shared history. A second Worker could improve scheduling. It cannot supply information missing from the edit.

26 December 2026 · patch 0258 · design investigation only. [Phase 856 experiment and reproduction](856-dependent.md) · [phase 753 prevention and repair](../2026-12-03-history-followups/753-identity-repair.md) · [product backlog](../../product-backlog.md) · [earlier concurrency work](../2026-12-12-veil-concurrency/README.md).

## Three different promises

| Promise | Required observation | Limit |
| --- | --- | --- |
| Local ordering | After a crash, an edit depends only on a recoverable prefix. An upload or read completion belongs to the right owner, publisher and attempt. | Two correct local orders may still disagree. |
| Common validity | For a fixed authenticated history and rules, replicas derive the same valid operations independent of discovery order. A reference resolves to the same creation at each replica. | Signature and receipt verification establish transport facts. They do not decide which creation a reused Yjs ID names. |
| Convergence | Given a common starting state and the same valid operations with their dependencies, replicas that finish processing them agree on shared CRDT state, including relevant deletion and pending state. | This says nothing about undelivered operations, local drafts, selections or a service showing different histories to different readers. |

**A matching screen can hide a disagreement.** In phase 856 either disputed letter followed by the deletion displayed the same empty prefix. One receiver applied that deletion to a different creation. A check of final strings alone would count this as success. Conversely, devices with different disputed prefixes have different admitted sets. Their divergence does not refute Yjs convergence for valid updates.

The [product boundary](../../PRD.md) preserves offline work, authenticates the transport and uses established CRDT and cryptographic libraries. [TRD §§4.8 and 7.4](../../TRD.md) distinguishes actor, credential, random Yjs writer and signed stream position. The [body validator](../../../src/crdt/accountInbound.ts) checks actor, size and decoding. The [envelope](../../../account-protocol/envelope.ts) does not say which version of a referenced item the sender saw. The [ordinary preflight](../../../src/crdt/accountReceive.ts) checks overlapping claims against retained evidence. It can stop a conflicting publisher, yet a different publisher can name the same clock without introducing a conflicting struct. A legitimate delete need introduce no struct at all.

## The smallest impossible promise

Suppose two offline replicas can each permanently authorize a different creation at the same identity from local evidence alone. Deliver both authorizations to both replicas. No merge can keep both final authorizations, preserve one meaning per identity and make both replicas agree. At least one premise has to change. A tie-break can select a winner after discovery, but then an earlier decision was provisional. Dependent edits may already be visible or durable.

There is a second problem even if a winner is chosen. Consider a third device issuing exactly the same deletion in two worlds. In one it saw A, in the other B. Its credential, previous outbound history, actor and target interval can be identical. The current body gives a receiver with A the same evidence of the intended target in both worlds. No receiver-only inspection of these bytes can recover that fact. A new signature over the same fields would leave the ambiguity intact. A new rule could still prescribe a deterministic outcome, at the cost of choosing what to do with ambiguous edits.

This is about preserving meaning in the presence of a collision or inconsistent replica. A device with valid editing rights can intentionally delete a valid item. Nothing here proves the human's intent or prevents such an edit.

## Candidate for future writing

Start with a fixed, non-equivocating authenticated authority history, initial checkpoint and publisher prefixes. Preserve today's stronger signed-fork response if that premise fails. The starting state also needs a shared interpretation of retained IDs. A checkpoint that has already erased which version a later operation saw cannot establish that fact retrospectively.

1. **Give creation an exclusive domain.** Explore an authority-approved disjoint allocation per writer lifetime before offline creation, including a way to allocate fresh sessions offline. Authorize new clock ranges only in the allocated domain. A second publisher cannot redefine a creation. Within one publisher a later signed position cannot redefine its earlier prefix either. Also check contradictory claims inside one position. Treat exact carried content, legal splits and retransmissions as such. Arrival time never grants ownership.
2. **Check the meaning of references.** Allow cross-device inserts and deletes, origins, right origins, parents and delete ranges. For a creation already guaranteed unique, the existing ID might suffice. Where two histories can still assign it different meanings, evaluate a binding to the specific creation in the author's authenticated causal past. A bare vector of clock counts can match both worlds. Include locally authored predecessors that have no service position yet. A later encrypted retry of the same original must retain its meaning.
3. **Keep incomplete evidence distinct from a contradiction.** A device may receive a dependent edit before its parent. Keep it pending until its evidence is available. If the required predecessor is proved invalid, prevent substitution of an unrelated local creation at that clock. Preserve disputed writing for explicit repair. Specify what a reader does with an invalid but service-accepted position before changing any cursor or snapshot rule.
4. **Separate local durability from shared admission.** Keep the journal before local application, current ownership, fresh membership and revocation checks, signed per-publisher continuity and the independent snapshot replay. A person can save work offline. Showing that work locally cannot spend a remote acceptance or prove that peers have admitted it. Only independently validated, compatible operations are candidates for concurrent merge.
5. **Preserve the proof through the lifecycle.** A receiver must check actual contents after decryption. A blind service can enforce public allocation or continuity rules, with a privacy cost to evaluate. Joining, recovery, pruning and [exact snapshot replay](../../account-history-management.md) must preserve enough evidence to reach the same decision. Simply skipping a service-accepted position would change the current contract. There is no authorization here to do that.

The idea of validating an operation against explicitly named predecessors comes from [Kleppmann, Making CRDTs Byzantine Fault Tolerant, §§3.1–3.4](https://martin.kleppmann.com/papers/bft-crdt-papoc22.pdf). The application above is a hypothesis. The paper does not establish these properties for this product.

## Where the design can fail

- **Reset and clone.** [The queue](../../../src/crdt/admissionQueue.ts) draws a fresh writer on open and can replace it after a remote advance. The current 32-bit path, exhaustion, device reinstallation, two clones of the same credential, restored counters and offline writers crossing rotation all matter. Exclusive ranges by device alone cannot prevent two restored copies spending the same range. Per-publisher order can reject a second claim later. That still leaves a losing local branch and its dependents to preserve.
- **Legacy history.** A first carrier may legitimately include another writer's structs. It cannot become the author by observation. Preserve the existing admitted `AX!` case, disputed originals and local work, with export and explicit settlement as in phase 753. Existing unsigned provenance cannot be filled in by guessing. Future prevention alone cannot repair old references.
- **Liveness and cost.** Do not assume that missing evidence will arrive, that an admitted checkpoint includes every dependency proof, or that a disputed device will cooperate. State the delivery and fairness assumptions for any progress claim. Bound pending work, retained proof bytes and replay cost. Keep network waits out of local input.
- **Stronger assumptions.** The experiment does not show that a new graph, global ordering, durable allocation service or per-character signature is necessary. A generation with genuinely unique creation IDs could remove most reference ambiguity. The remaining question is which failures that generation actually excludes.

## Next bounded experiment

Use the project's existing Lean 4 and Veil approach for one small, executable comparison. The abstract observation is the **creation** affected by each edit, plus visible text, pending work and preserved local branches. Keep the two legacy worlds indistinguishable to the verifier. Give only the model's oracle access to the intended predecessor. Use one disputed slot, two creators, one dependent writer and a duplicate delivery. Include an authorized ordinary third-party delete as a required success.

Compare current first-observation handling, exclusive allocations with a restored writer, and a dependency tied to a specific creation. Let discovery order vary independently of the sender's history. Require that a delivered valid delete eventually affects its named creation once its dependencies arrive and processing gets a turn. Require unconditionally that it never affects a different one. Test the latter with no fairness assumption. A design that holds all edits forever fails the first obligation. Remove the allocation check and the dependency distinction independently and look for concrete counterexamples. Keep phase 856 as independent application evidence.

Stop there before choosing a format. The decision for any product experiment is what to do with previously visible local operations whose shared authorization fails later. No new implementation, recovery policy or rollout is adopted here.
