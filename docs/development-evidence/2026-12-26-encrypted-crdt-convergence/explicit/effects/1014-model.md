# Phase 1014 · A check independent of the adapter

Patch 0415 · [Lean 4](Effects.lean) · [authenticated comparison](Cuts.scala) · [runner](run.sh)

[The earlier gap theorem](../candidate/1004-gap.md) requires native prefix closure. What can we show when the effect determines the required facts? The new specification separates admission, the target identified by the command and visibility. It does not import the Scala decisions or encode the example text as an admission table.

* `locality` derives by induction that two inputs agreeing on presence, grant answers and exclusions for the recursively required keys give the same decision. `stableTarget` lifts that to admission with the named target. The target function models a fixed authenticated claim. The proofs do not establish that the real adapter resolves it correctly.
* `independent` proves positive admission of a direct root when present, allowed and unexcluded. `realLoss` blocks a dependent insertion on a denied anchor even when its own conditions hold. Concrete examples change a real dependency, a required observation and visibility. No fairness assumption.
* The scope is a well-formed, finite chain with genuine IDs and valid source claims. This is a specification for the three-edit trace and similar chains. No proof of the underlying interpreter, causal graph completeness, cryptography, equivocation policy, cursor generation, liveness under attack or Scala refinement. A type could be defined with too few dependencies. The semantic and removal controls are separate evidence against that error.

## Finite comparison

In each contract enumerate eight bits. Bits 0–2 deliver x, z and r. Bits 3–4 deliver A2 and C's certificates. Bit 5 selects which of two freshly generated worlds has A2 authorized for P. Bits 6–7 deliver the exclusion of x and owner withdrawal of P. The cited withdrawal context is absent here, exercising the conservative hold. [1013](1013-loss.md) also tests its historical verification. Some masks have the same observable inputs, especially when A2's certificate is missing. This is an exhaustive truth table for these switches, not a workload distribution.

Lean predicts three individual verdicts and the displayed text for every row. The independent editorial prediction compares the subsequence of rxz selected by the verdicts, or a withheld field. The adapter opens signed encrypted packets in forward and reverse order, runs the export, and also compares rows and heads between schedules. All **768** prediction rows agreed, with **1,536** reconstructions. The prediction and observation CSV had SHA-256 `b9d03f1dbe743353c41258336fd7eef34afe6d193cdf187bd9c86c7f00cc6319`.

| With r and Carol's certificate present | Admitted | Waiting | Blocked | Visible r |
|---|---:|---:|---:|---:|
| Direct | 64 | 0 | 0 | 32 |
| Heads | 2 | 56 | 6 | 1 |
| Cursor and heads | 2 | 56 | 6 | 1 |

The two stronger contracts coincide on honest source claims in this table. Their distinction is observable on a false index or poor ordering input in [1009](1009-three.md). Admission alone never authorizes display inside a withdrawn field.

Reproduce with `bash run.sh Compare` to run Lean and compare, or `bash run.sh Cuts` to emit the CSV. Lean 4.26.0-rc2 here. The finite comparison is exhaustive without a scheduling model. There is no new Veil liveness claim.
