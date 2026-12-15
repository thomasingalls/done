# Phase 850 · Should we keep Lean 4 and Veil for sync concurrency?

**Use it for the next design boundary.** The pilot found the known bugs, demonstrated a starvation condition that a bounded pair cannot expose, and checked a small refinement proof against the same transitions used in the model. The useful unit of investment is one reviewable product rule, an implementation witness and a deliberate failure. Keep the existing JavaScript controls independent. No product dependency, scheduler change, CI gate or permanent tool choice in this series.

12 December 2026. Patches 0248–0251 follow the [phase 844 concurrency contract](../2026-12-12-sync-concurrency/844-design.md). The [complete transcript](transcript.txt) contains deliberate failures. The [runner](check.py) rejects missing controls, unexpected verdicts, unexpected axiom lists in the sampled proof output and tool failures. It does no state exploration.

## Five design questions before implementation

| Question | Evidence and consequence |
| --- | --- |
| 1. What must an observer see? | [847 · Attribution](847-safety.md). The receive outcome belongs to the publisher and attempt that earned it. Restoring aggregate accounting converts an unanswered read to progress in four transitions. Keep the original serial driver as an oracle. |
| 2. What must stay ordered? | [847 · Barrier](Barrier.lean). A five-transition prefix deadlocks if a staged page excludes its prerequisite flush. Keep one authoritative owner. Transport overlap must leave storage available to earlier local work. No permission to overlap authority changes or native decisions. |
| 3. What must eventually finish? | [848 · Repeated work](848-starvation.md). Alternation, preserved wakes and retained opportunity suffice for the modeled shared turn under three weak fairness assumptions. Capacity returning intermittently is insufficient. Verify each contested resource, then their composition. |
| 4. Can alternative designs share a specification? | [849 · Simulation](849-refinement.md). Lean checked two policies against the same observable rule. The unsafe combination has a reachable counterexample. An implementation still owes a mapping for each visible event, hidden step and live obligation. |
| 5. Is the assurance worth maintaining? | Keep the small protocol and traces with the decision. Recheck directly on a relevant change. Tie every implementation claim to a product control that fails under removal. The next acceptance criterion is a real owner schedule that agrees with the model, plus a measured opportunity to overlap. |

## How much assurance?

[Veil](https://github.com/verse-lab/veil/tree/v4.36.0) provides the [state exploration](https://github.com/verse-lab/veil/blob/v4.36.0/docs/ModelChecker-Guide.md), [temporal search](https://github.com/verse-lab/veil/blob/v4.36.0/docs/TemporalChecker-Guide.md) and [symbolic queries](https://github.com/verse-lab/veil/blob/v4.36.0/docs/DSL-Reference.md) used here. The finite instances ran without a search depth cap or state constraints. Two symbolic questions asked whether specific orderings are possible. Separate obligations about the FIFO used inductive verification with SMT proof reconstruction. The [handwritten proof](Refinement.lean) checks an initial state and preservation of one observation contract. The temporal runs are finite-instance checks over infinite executions. No unbounded proof of liveness was attempted.

Read the raw trace alongside the action guards. A passing search alone cannot detect an omitted action, an abstraction that erased an outcome, or an impossible environment. The explicit search uses state fingerprints. We did not independently verify their injectivity or audit Veil's implementation. The symbolic witnesses force both sides of the registration boundary to occur. A deliberately false temporal property produces a busy fair loop. The unsafe progress policy has a separate Lean witness. We did not encode cryptographic correctness, service or database internals, tab replacement, arbitrary publishers, lost-reply recovery or CRDT convergence in these new models.

Independent cross-check on Node 26.15.0. The unmodified [driver probe](../2026-12-12-sync-concurrency/driver-boundary.mjs) reproduced all 15 classifications, retained fork and regression controls. The JavaScript pair and handoff searches each produced byte-identical output to their prior evidence. The two sets of models share human assumptions. No Veil verdict was fed into the JavaScript checks. No full suite, live account, network experiment, browser performance measurement or TLA+ comparison run.

[The libsignal work](https://google-deepmind.github.io/code-verification/) is a useful precedent for separating the reviewed statement from the implementation bridge. It supplies explicit AArch64 semantics for a particular compiled artifact. Here the bridge stops at a Veil model. A replayable product trace is the inexpensive next way to find an incorrect abstraction. It would still leave unobserved implementation behaviors unproved.

## Practical assessment

The models read as named actions and short guards. Counterexamples in the safety checker give named steps. Temporal output shows repeating state sequences, so small descriptive fields matter. The 77-line attribution, 106-line barrier and 117-line repeated-turn files include the controls and commands. The separate 143-line proof contains substantial generated-type and equality plumbing. Changing an action shape or Veil version can break that adaptor even when the abstract rule need not change. Stable vocabulary and pinned tools are more valuable than proving every local scheduling detail.

The native solver and generated declaration interfaces are the main friction. Plain `lake env lean` without the CVC5 plugin aborted on the symbolic example. `lake lean` supplied it. With two Boolean parameters preceding two enums, the solver found a satisfying execution but the trace renderer could not build the theory value. Declaring the two policy choices as immutable theory fields restored the trace. The final barrier explicitly sets `veil.smt.trust false` before the module. An earlier diagnostic that set it only after specification generation emitted a solver trust warning. Warnings fail the runner. Assertions on exact trace labels and printed axiom names are deliberately version-sensitive.

This is adequate for a design tool with an owner and a pinned version. Reconsider TLA+ if small model changes repeatedly require generator workarounds, the team cannot independently review the transition rules or temporal search becomes the limiting cost. No evidence here of comparative speed. Avoid writing an additional temporal checker.

## Local cost and reproduction

Single Apple Silicon Mac, macOS arm64, Lean 4.36.0, four Lean threads, interpreted checks and sequential safety search. One final serial run with built dependencies and fresh temporary Lean output. Wall times include process startup, imports and elaboration.

| Check | Wall time |
| --- | ---: |
| Progress and compiled import for its proof | 19.54 s |
| Barrier including symbolic traces and inductive checks | 11.09 s |
| Recurring workload including counterexamples | 9.99 s |
| Projection proof and failure witness | 4.95 s |
| Total | 45.57 s |

Largest reported child RSS 2,070.9 MiB. The Python runner reports a high-water value for a child. Aggregate concurrent memory was unmeasured. No machine isolation or scaling claim. The temporary setup occupied about 5.5 GiB including the 608 MiB compressed archive, 3.0 GiB unpacked Lean and 1.8 GiB Veil with dependencies. Download of the arm64 archive took 10.92 s, extraction 6.41 s. The first dependency build ran 215.18 s before failure. The cached retry ran 31.54 s. These exclude clone, troubleshooting and model development. The Lean archive SHA-256 was `49acada8749ad1343eff1224a3d2510ac61ed53363d37b5e738e8c587e7deabd`.

Start here with Lean 4.36.0 and its bundled Lake available. The [pinned checkout](https://github.com/verse-lab/veil/commit/d618dab314bf67d96f78e1ef226e9b2eb45f9080) contains the dependency manifest. The pilot used the matching [standalone Lean archive](https://github.com/leanprover/lean4/releases/tag/v4.36.0) in a temporary directory. On this Mac place /usr/bin before the unpacked Lean bin directory so CVC5's C++ build uses Apple's clang. The bundled clang failed to find cstdint.

```sh
lab="$(mktemp -d)"
export LEAN_NUM_THREADS=4
git clone --depth 1 --branch v4.36.0 https://github.com/verse-lab/veil.git "$lab/veil"
(cd "$lab/veil" && lake build Veil)
python3 check.py "$lab/veil"
```

The runner accepts an existing built checkout as its only argument. It checks the revision. Use a clean checkout. The command leaves the toolchain outside the app. Models and decisions remain usable separately from a build cache.

## Next bounded step

Reproduce the queued-flush and delayed receipt schedules with the real Window and Worker in a generated account. Check what happens when the owner retires between samples, including cold replay. Compare against the observable rule at each step. Measure valid overlap windows under the current serial scheduler, accounting for shared capacity and both requests' lifetimes. If the windows are material, trial one existing peer request beside one already durable upload under a single owner. If they are scarce, try the cheaper tie-break first. Keep implementation, broader proofs and any Worker split out of this pilot.
