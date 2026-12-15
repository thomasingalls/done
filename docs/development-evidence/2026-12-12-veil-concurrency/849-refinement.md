# Phase 849 · One Account rule across two scheduling policies

**A common specification is feasible at the observation boundary.** [Refinement.lean](Refinement.lean) checks a forward simulation for the [phase 847 Veil model](Attribution.lean). Serial admission with aggregate accounting and overlapping admission with peer-specific accounting both preserve the same projected Account transitions. Overlap with aggregate accounting fails on a reachable execution. This is a feasibility demonstration for one obligation.

## The abstraction

An observer sees two durable prefixes, the peer decision and the peer status reported to the scheduler. The decision is a specification observation, independent of the status. It stands for an already checked fact at the owner and need not be public UI. The contract contains no Worker, FIFO, timer, sampled sum or lock.

| Concrete label | Permitted abstract change |
| --- | --- |
| Begin peer read | Stutter. Private samples are invisible. |
| Own receipt | Increment self only. Cannot satisfy a peer obligation. |
| Resolve peer read | Record its outcome exactly once. Increment peer only for a durable page. |
| Report to scheduler | Report exactly that decision once. Preserve both prefixes. |

A private sample invariant connects the two descriptions. During a read the peer prefix is its starting value plus the peer acceptance, if any. Self still equals its sample **only when exclusivity is enforced**. The proof carries that fact from initialization through each transition. It does not impose it as a premise on concurrent executions.

## What Lean checked

- `initial` projects the initializer and establishes the invariant.
- `forward` preserves it and checks the observable change for each label of the generated `NextTr` relation. The only policy restriction is serial admission or peer-specific accounting.
- `fromRelation` transfers this to the actual Veil relational system using its generated transition equalities. This avoids trusting a second transcription of the concrete transition rules. The two presentations of equality on the result enum coincide by subsingleton.
- `wrongCredit` constructs the reachable start, sample, own receipt, unanswered peer and incorrect report in the excluded configuration. The last step violates the same abstract rule. This is a checked negative witness in addition to the concrete search.

Lean reported only `propext`, `Classical.choice` and `Quot.sound` for these theorems. There is no solver axiom, `sorryAx` or native decision shortcut in their reported dependencies. This says something about the proofs. It does not certify the translator, the executed checker, or completeness of the specification.

The preservation step quantifies over arbitrary model states meeting the invariant. The protocol is still one pair and the initializer has fixed counters. This proves neither general encrypted replication nor equivalence of two implementations. The two policies share a Veil transition system. No actual multi-Worker implementation was run or translated. A forward simulation only constrains permitted effects. Deadlock, starvation, unnecessary refusals and implementations that never finish require independent obligations.

## How to reuse it

Keep `Account`, `Event` and `allows` independent of worker layout. The pilot reuses the result enum generated in the same Veil module. Split that vocabulary into a common Lean module when there is a second concrete model. A serial owner projects its internal samples away. An outbox/inbox design must separately hide dispatch, transfers and speculative work, then show that every authenticated decision, refusal and publication maps to the same contract. The proof adaptor should be replaceable if the DSL changes.

For the next real boundary, use a test-only observer with opaque owner generation, attempt, publisher and receipt IDs, before and after prefixes, deadlines, decision and publication order. Compare observations at each effect, including a failed or unanswered operation. A matching final document cannot identify a wrong retry decision. Replay the short counterexamples through the real driver and native owner. Also require positive schedules in both commit orders. No runtime logging.

Extend the contract in response to concrete risks. Preserve the journal suffix and staged page through a barrier, keep evidence after a lost reply, reject stale generations after lock and respect service acceptance independently of local commit. Each new hidden step needs a progress argument if it can repeat forever. Keep real cryptographic verification, IndexedDB abort/readback, authority replacement and cold recovery as implementation tests until they have their own justified abstractions. A recorded trace can falsify conformance, but a passing set of traces cannot prove all TypeScript executions refine this model.
