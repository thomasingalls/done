# Phase 989 · Which facts can a receiver leave out of replay?

Patch 0390 · [Lean 4.36 proof](Isolation.lean) · [candidate comparison](restriction.test.ts)

[973](../unseen/973-heads.md) required closure over observations. [984](984-continuation.md) has a second input outside the author's original command history. A signature elsewhere can contradict a retained position. Does projecting only a command's history agree with selecting from a full projection?

**Yes under two explicit hypotheses.** The input is an ordered list of already checked events with fixed historical observations. For any deterministic decision that can read the event and previously active observations of that event, and a separate predicate excluding disputed positions:

1. Include every observation of each selected event, transitively.
2. Agree on the conflict predicate at every retained position. One of the signatures establishing that predicate may be outside the subset.

Under these conditions, filtering the full output yields the same **ordered** list as projecting the filtered input. The induction handles arbitrary starting accumulators. An excluded row cannot affect a later retained decision given the first condition. The second keeps the local fork stop from changing. Both removal examples are executable in Lean. `Isolation.restrictProjection` reports propext and Quot.sound. No assumptions about eventual delivery or fairness.

The TypeScript test enumerated 128 subsets of seven certificates per scope. The 72 closed subsets across the two scopes agreed on ordered identity. Losing the outside conflict changed the selected result. Omitting the parent in a nonclosed source changed the child result. This checks the actual candidate fold. No automatic extraction or general proof of the TypeScript implementation, Yjs or signature validation. The theorem does not authorize applying a late dispute to the author's historical verification. Historical and current checks can intentionally use different conflict sets. It also excludes display decisions that consult additional facts, including the [visibility hold](987-visibility.md).
