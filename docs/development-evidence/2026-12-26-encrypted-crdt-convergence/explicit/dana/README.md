# Phase 1031 · What Dana can verify without old plaintext

Patches 0424–0432 · [Multiplayer amendment](../multiplayer-amendment.md) · [Assessment and sources](1023-boundary.md) · [Recorded results](results.txt)

**Proceed with separately verifiable structure for the direct-edit candidate. Decide which deletions must constrain a new grant before giving a real reader the keys.** A new participant independently checked the edited document relative to a supplied set, including the eligibility of Carol's late writing, without Bob's pin, old keys or historical letters. A second execution disclosed a deleted letter when the deletion was hidden from everyone involved in the grant. Later agreement repaired the document only. The reader retained the old disclosure.

That counterexample applies even with faultless proofs and honest reachable participants. A different concern is deliberate exfiltration by a previous reader who already knows the plaintext. No construction here prevents that. The positive result assumes honest handling of secrets at release, while treating the replacement computation and relay as fallible or adversarial.

## Decision and smallest next test

I recommend **an explicit disclosure boundary for the affected scope**. Require deletion, exclusion and withdrawal facts that have become effective for a grant to be covered before releasing the corresponding values. A participant who can verify a history should not automatically be allowed to decide what an unseen deletion means. Keep typing and durable local acceptance independent from the join decision. Keep structural evidence available without openings, and preserve a visible gap rather than substitute a different creation.

The outstanding choice is what makes a restriction effective **for a new reader**. Can it take effect at an agreed membership cut, with an earlier offline deletion potentially arriving too late to prevent disclosure? Or must every authorized deletion created before join count even if it is still offline? The latter can withhold disclosure indefinitely unless the protocol establishes closure over all relevant powers to delete. Restored copies, collusion and conflicting histories prevent simply trusting one reply per device. The trial's one observer is a deliberately conditional control. It does not implement that agreement.

The next candidate test after that choice should split P and Q. Give one authorized device an unreported deletion of x in P, and a restored copy a conflicting view. Have Dana request both fields during the partition. Test that an independently covered Q can open and accept new work, that a stale P report cannot release a forbidden value under the chosen rule, and that reconciliation preserves Carol's exact late target. Falsify the design if protecting P requires stopping Q despite independent authorization and no cross-field dependencies. A root per field alone cannot establish closure.

## Seven separate results

| Property | Evidence | What remains conditional |
|---|---|---|
| Authenticity | Separate membership signature, issuer signatures, additional participant's inventory observation. Wrong signer, changed context and stale challenge refused | Genuine roster, grant root, verifier parameters and protected epoch provisioning supplied independently of the relay |
| Semantic validity | Direct graph interpreter, signed scope, exact ancestry and one proof per hidden letter. Genuine out-of-scope edit denied | One immutable credential per slot, direct P/Q edits, monotone controls. No arbitrary rich-value semantics or evidence of honest user intent |
| Derivation | Four fresh reader processes reproduced the expected decisions and ordered text. Four 1018 faults rejected on fixed evidence | Requires public structure. A matching visible string alone is inadequate |
| Completeness | Four internally consistent altered sets refused with independent covering observation. All four passed with equally incomplete observations | No global completeness. A single authenticated observation reports just one view |
| Freshness | Dana issues a fresh challenge bound to the invitation and observation | The responder may be current about a stale set. No wall-clock, restored-reader rollback or global anti-equivocation guarantee |
| Confidentiality | No historical opening needed for the covered cases. Old key failed on new deliveries. Actual blind release leaked x, even after later convergence | Honest secret handling, fresh randomness, setup and implementation assumptions. Metadata stays visible to members |
| Future admissibility | Deleted, excluded and missing anchors produced accepted, blocked and waiting. 621-byte witness resolved a late target without the payload. Twelve packet orders agreed | Keep all structural facts and proofs or supply them later. Eventual delivery and retry required. Unknown evidence can delay a dependent |

## What changes at creation and at join

* **Original author.** Bind the exact creation and structural inputs to a randomized commitment to the letter. Sign this statement. Attach a proof that a valid letter opens it. Keep the letter and private randomness separate. The RGA carries a constant structural unit. Bob cannot retrofit this representation to a legacy signature.
* **Bob.** Verify old encrypted inputs, retain the signed structure and only current openings in the replacement. Seal and reopen it. Propose encrypted structure and a claimed interpretation. Malformed proposals and self-consistent substitutions have separate controls.
* **Membership authority.** Can grant Dana read access to a particular document, roster and epoch. Its signature supplies no ordering or computation result. Independent provisioning and pinned proof parameters are explicit premises. No key-management product is being proposed here.
* **A1.** Separately reports an observed set. Before releasing any openings, rechecks the proposal against its own evidence, including credentials, scope, withdrawal and expected values. In the trial A1 holds both reporting and release roles. The check fails if even unrelated Q differs. That whole-inventory barrier is a design cost.
* **Dana.** Checks the actual signed facts and type proofs, derives visibility and exact hidden state, compares the claimed result and observation, and checks current openings. Earlier signed edits can still target deleted anchors. Losing visibility of an anchor and losing its structural eligibility have different effects.
* **Carol.** Stays authorized throughout. Reopens an encrypted generated journal and drains eligible offline work without another publishing action. Neither exclusions nor lost evidence rewrite her original branch. Re-encryption and duplicates leave the final result unchanged. No change to a writer's authorization during return was assumed.

## Disclosure and costs

Dana learns the roster, fields, grants, operation counts, order, structural commitments, equality, graph edges, tombstones, policy actions and current openings. The structure can disclose relationships and the location or length of removed text. Visible context can imply missing content. Hiding an opening is narrower than hiding all historical information. Fact catalogs and references are encrypted to the group. The relay can observe packet count, length, timing, retransmitted bytes and any routing information. Previous readers keep old knowledge. See [the comparison by party](1023-boundary.md).

The new reader still needs linear structural history. This is replacement of old payloads with independently checkable evidence. It does not bound retained metadata or establish a storage saving. A binary type proof alone costs 244 bytes for one lowercase letter in this trial. The trial uses [gnark's trusted setup](https://pkg.go.dev/github.com/consensys/gnark@v0.16.5/backend/groth16#Setup). No proof batching, trusted hardware, external prover, deletion-receipt optimization or real deployment. Proof of a valid opening does not guarantee delivery of its matching encrypted payload. Withholding remains possible.

**Plaintext diagnostic.** The three dependency verdicts, exact restored-writer targeting, omission counterexample and convergence with equal evidence also apply to plaintext replication. The new capability is checking a hidden author's value predicate and a late target while old openings are inaccessible. The irreversible harm is giving a newly entitled reader information that later convergence cannot retract. Both depend on separating the right to verify structure from the right to learn a payload.

## Reproduce

Use the [pinned RGA export and Scala environment](../effects/README.md). Set `RGA` to the checkout and `CP` to the Scala 2.12.21 compiler, reflect and library jars. Put Java, Go and Lean on PATH. This run used Java 27.0.1.1, Go 1.27.5 and Lean 4.26.0-rc2. Go dependencies are pinned in [go.mod](proof/go.mod) and [go.sum](proof/go.sum). The first build may need module downloads. `go mod verify` passed in `proof/`.

Run `bash run.sh | diff -u results.txt -` with pipe failure checking. The runner checks the upstream source fingerprint, compiles the new files together with unchanged readers, creates new proving and verifying keys in a temporary directory, checks Lean and runs seven executable cases. Two fresh setups produced identical reported results. The three warnings in generated upstream set matches concern forms outside the finite positive sets used here. No server, personal account or application data.

| Phase | Question and test |
|---|---|
| [1023](1023-boundary.md) | Architecture, trust, prior art, exclusions and small falsifier |
| [1024](1024-proof.md) | Hidden letter predicate and altered inputs · `Proof` |
| [1025](1025-author.md) | Original signatures, exact identity and differential · `Scenario` |
| [1026](1026-cut.md) | Faulty or incomplete replacements · `Faults` |
| [1027](1027-return.md) | Restored Carol, automatic replay and structural repair · `Return` |
| [1028](1028-isolation.md) | Delayed and damaged packets, grant denial · `Isolation` |
| [1029](1029-separate.md) | Reader without the old code or memory · `Separate` |
| [1030](1030-release.md) | Actual leak and checked information boundary · `Split` and [Lean](Boundary.lean) |

Both the [complete reader](../effects/README.md) and [local replacement](../replacement/README.md) remain unchanged. The differential uses matched unit-valued events at the new IDs and the same underlying list semantics. It is independent of the new joiner for checking structural outcomes, with no claim of independent cryptographic verification. All changes in this series are isolated here.
