# Amendment to phases A–G — General-purpose encrypted multiplayer CRDT

[Explicit creation reference experiments](README.md) · [Convergence design](../README.md) · [Product boundary, PRD §2.2](../../../PRD.md#22-one-person-per-workspace-many-isolated-people-per-service)

## 1. Change of objective

The objective of this investigation is to establish whether we can build a **general-purpose, end-to-end encrypted, offline-first, multiplayer CRDT with independently verifiable admission and convergence guarantees.**

`done` is its first intended consumer.

The distinction matters. We are willing to undertake additional design and experimental work where doing so establishes properties useful beyond the immediate requirements of `done`.

This does not change the product requirements of `done`. Its single-person workspace remains an intentional product constraint. There is no instruction here to introduce collaboration features into the application.

The experimental protocol should be capable of supporting a future application in which independently owned devices, operated by different people with potentially conflicting interests, participate in editing the same encrypted document.

## 2. Architectural direction

We should investigate a reusable replication protocol with the following conceptual separation.

| Layer | Responsibility |
|---|---|
| Application | Document semantics, user experience, application-specific permissions and workflows |
| Replication protocol | Operation identity, causal references, admission, convergence, evidence retention and recovery |
| CRDT implementation | Representation and integration of compatible concurrent operations |
| Authority and key management | Membership, credentials, authorization, key distribution and rotation |
| Persistence | Durable local acceptance, recovery, checkpoints and history replacement |
| Transport | Encrypted delivery, synchronization and availability |

These are conceptual boundaries. They do not prescribe packages, interfaces, processes or an eventual repository structure.

Use Yjs as the first concrete CRDT implementation. Preserve the opportunity to identify which guarantees and mechanisms are generalizable beyond it. Do not incur the cost of supporting a second CRDT merely to demonstrate abstraction.

Avoid introducing dependencies on `done`'s particular document structure, account lifecycle, UI, service implementation or storage conventions into the core specification unless an underlying requirement makes that dependency necessary.

## 3. Participants and trust

The experimental model should distinguish at least the following identities.

- A human or independently managed principal.
- A device belonging to a principal.
- A credential authorizing a device or participant.
- A writer lifetime or creation domain.
- An individual creation occurrence.
- A shared document or authority scope.

One principal may have multiple devices. Different principals may have different permissions. Restored copies may possess identical credentials and local histories.

The model must permit independently administered participants who do not necessarily trust one another to implement the protocol correctly.

We should distinguish the guarantees available under progressively stronger conditions.

| Participant behaviour | Required investigation |
|---|---|
| Honest and cooperative | Ordinary encrypted offline collaboration |
| Honest but interrupted | Crash, restart, duplication, delayed delivery and restoration |
| Faulty | Malformed operations, inconsistent histories, reused identifiers and incomplete evidence |
| Deliberately adversarial | Incorrect claims, contradictory histories and attempts to obstruct other participants |

State explicitly which guarantees depend on an honest participant, an honest authority, a non-equivocating service, eventual delivery or another assumption.

Do not silently promote an assumption into a demonstrated guarantee.

In particular, the protocol cannot establish a person's intent. A participant legitimately authorized to delete writing may deliberately exercise that authority. Our interest is in ensuring that operations have unambiguous effects within the authority actually granted to their authors.

## 4. Desired properties

Retain the original A–G properties, extending their scope to independent authors.

1. **Exact targeting.** An admitted operation never inadvertently affects a different creation from the one it names.
2. **Common validity.** Replicas given equivalent authenticated evidence independently reach equivalent admission decisions.
3. **Convergence.** Replicas that receive the same admissible operations converge on equivalent shared state, including relevant hidden CRDT state.
4. **Idempotence.** Duplicate delivery, retries and re-encryption cannot repeat an operation's effect.
5. **Offline availability.** A participant can create and durably retain local writing without contacting a service or another participant.
6. **Preservation.** Losing eligibility for shared admission cannot silently destroy locally authored writing.
7. **Authorization.** An operation's authority to create or affect shared state can be independently established under explicit membership rules.
8. **Fault isolation.** A faulty participant should not unnecessarily prevent unrelated valid writing from progressing.
9. **Progress.** Valid operations eventually take effect once their dependencies are available and the stated fairness assumptions hold.
10. **Retention equivalence.** Supported history replacement preserves the decisions that future admissible operations require.
11. **Confidentiality.** The replication service need not learn document contents or the meaning of individual creation references. Any additional metadata disclosure must be identified and justified.

Where these properties cannot simultaneously be achieved, establish the incompatibility through a concrete counterexample or argument and bring the resulting choice back to the operator.

## 5. Amendments to phases A–G

Retain the existing phase structure and completed experiments. Extend them incrementally.

| Phase | Existing objective | Additional multiplayer objective |
|---|---|---|
| **A. Executable reference** | Explicit creation references with complete retained history | Establish which mechanisms depend on a common account owner. Exercise independent authors and multiple devices per author. |
| **B. Convergence comparison** | Compare admission policies under different delivery orders and conflicting histories | Include legitimate concurrent work by independent participants, alongside faulty participants and restored copies. Establish which failures remain isolated. |
| **C. Formal refinement** | Extend Lean and Veil to cover concrete naming and resolution rules | Express the central properties independently of a common human owner. Identify the minimum authority, trust and fairness assumptions required for each result. |
| **D. Offline durability** | Journal replay, crash boundaries, batching, undo, retries and rotation | Investigate offline work across independent device restoration, credential changes and membership transitions. Preserve local writing when shared authorization changes. |
| **E. Encrypted exchange** | Independently verified encrypted originals between generated devices | Exercise distinct principals with independent credentials, including recipients without access to the author's local state. Establish what the service must know and what remains encrypted. |
| **F. History replacement** | Reduction, checkpoint installation, pruning, joining and restoration | Investigate the evidence required by new, returning and independently administered participants. Establish when a checkpoint can be trusted without trusting its producer. |
| **G. Cost and format decision** | Measure computational, storage and bandwidth costs | Assess the feasibility of a reusable implementation, its application-independent interface, its trust requirements and the cost of using `done` as its first consumer. |

There is no requirement to repeat completed work where the existing evidence already answers the expanded question.

## 6. A second experimental configuration

Maintain two explicit configurations as the investigation develops.

### Configuration 1 — `done`

- One human principal.
- Multiple authorized devices.
- Existing Account authority and recovery assumptions.
- Existing offline editing and preservation requirements.
- Representative `done` documents and operations.

### Configuration 2 — Multiplayer

Start small.

- Alice has two independently operating devices.
- Bob has one device.
- Carol has one device.
- All three principals are initially authorized to edit the same document.
- At least one device operates offline.
- One device is subsequently restored from an earlier state.

Exercise concurrent insertion, deletion, dependent operations, independent identical typing, delayed delivery, duplicate delivery, conflicting creations and disputed histories.

Introduce membership changes, revocation and differing permissions as the investigation reaches those questions.

Use ordinary shared text and nested document structures for this configuration, independently of `done`'s application semantics.

The multiplayer configuration should challenge assumptions in the protocol. Merely providing alternative names for existing devices would miss that goal.

## 7. Formal methods

Continue with Lean 4 and Veil, keeping the existing JavaScript experiments as independent evidence.

The most valuable durable outcome of the formal work would be an executable specification of the protocol's guarantees that survives changes to the implementation, persistence architecture, Worker arrangement and eventual application.

- Separate assumptions from derived properties.
- Distinguish shared admission from local preservation.
- Model participant faults explicitly.
- Identify safety properties that require no fairness assumptions.
- State progress assumptions independently of safety.
- Retain understandable removal controls and counterexamples.
- Distinguish bounded exploration, machine-checked proof and demonstrated implementation correspondence.

Avoid making the general specification depend on a particular solution to authority management before we understand what the convergence mechanism actually requires from it.

## 8. Scope discipline

This amendment broadens the intended destination. It does not authorize an unbounded research programme.

- Continue in the isolated experimental directory.
- Use generated data only.
- Continue with bounded phases and sequential patchfiles.
- Keep production verification, stored formats and the account service unchanged.
- Prefer established cryptographic primitives and libraries.
- Keep the existing experiments intact as independent comparisons.
- Defer production migration, packaging, public APIs and application collaboration features.

Where a broader requirement can be addressed by making an assumption explicit, do that before building additional machinery.

Where a proposed abstraction has only one known implementation and no demonstrated benefit, defer it.

## 9. Immediate next step

Before extending phase C substantially, review the existing A and B experiments against this amended objective. Include any phase C and F findings already available.

Address these questions in a short assessment.

- Which existing properties already hold independently of a common human owner.
- Which rely on `done`-specific assumptions.
- Which additional multiplayer counterexamples would most effectively challenge the proposed construction.
- Which authority and service guarantees the protocol requires.
- Whether any fundamental design choice should be reconsidered before further formalization.

Then continue the proposed phase C and bounded phase F investigation, incorporating those findings.

**The criterion for success is that we could eventually use the resulting protocol to build a different encrypted collaborative application, without having to redesign its fundamental rules for operation identity, admission, convergence and preservation.**

`done` should provide our first demanding real-world application of those rules.
