# Phase 941 · Which parts of the encrypted CRDT survived?

Patch 0342 · [starting questions](../mailbox/README.md) · [new tests](../intent.test.ts)

**Keep the logical identity and incremental verification experiments. Reject the current editing representation.** An encrypted collection of explicitly named operations can keep both restored branches in these trials, handle delayed prerequisites and independently recompute shared eligibility. A second implementation agreed with the reference. Yet both put text at the wrong cursor position and ignored a later move. The experiments separate convergence, authorization, preserving private work and reproducing what the author meant.

## The most informative failure

Start with p. Two writers each insert immediately after p. X acts and Y sees it before acting, giving pYX. Reverse who acts first and the expected text is pXY. The left-only commands have the same contents and per-author positions in both executions. The corresponding moves name the same two destinations but omit which earlier placement was superseded. No deterministic materializer of those facts can always recover both intentions. [Phase 940](940-intention.md) includes the smaller single-author control. Native local editing got all 128 insertions right. The trial missed 49 of 96 non-appends and 16 of 32 second moves. Those are counts on fixed fixtures. The failure concerns this private candidate only.

## Results in the requested order

| Question | Strongest evidence | Scope |
|---|---|---|
| [1. Restored branches](926-branches.md) | 720 orders, one shared prefix, both restored inserts, exact deletion and author undo | Closed command vocabulary. Perfect duplicate identities collapse. |
| [2. Application references](927-links.md) | Missing or altered endpoints failed. All 24 cycle orders kept both moves | Exact node incarnations do not convey placement history. |
| [3. Stability](928-close.md) | Lean and all 256 vote patterns. Two competing certificates require two double signers in the example | Three independent approvals of four keys is an assumption to test, not a deployment choice. An unavailable group can stall. |
| [4. Withdrawal](929-dependents.md) | Saving a minimal prerequisite set for ! redisclosed erased b | An explicit copy can duplicate if the original qualifies later. |
| [5. Initial authority](930-invite.md) | Delivered a real generated content key, refused a substituted successor and a lone introducer | A genuine but obsolete roster could answer a fresh challenge. The newcomer needs an independently current anchor. |
| [6. Current-only join](931-start.md) | Two rendering procedures, independent cut, encrypted projection without the deleted character | Fresh naming loses old targets. Limited mapping discloses identity. The recipient relies on incumbent checks. |
| [7. Live replacement](932-replace.md) | Two successive replacements, 220 position and membership answers matched, including a late sibling | Retained semantic history still grows. An unavailable page can block an unrelated lookup sharing it. |
| [8. Private preservation](933-durability.md) | Ten interrupted transactions and concurrent recovery. One copy for the same author intent, two across authors | Requires independent export and confirmation in this trial. No autonomous safe retirement deadline. |
| [9. Overload](934-capacity.md) | Healthy edit through on turn 11 only with independent scheduling and an exact missing-root exception | One fixed roster, small messages, per-offer bound, no guarantee over adversarial transport or unbounded dependency depth. |
| [10. Incremental reader](936-reader.md) | 2,040 comparisons with full replay, 2,928 sampled decisions independently matched Lean | Complete state and display comparisons use shared rendering. Independent intent cases expose the common error. |

## How the evidence fits together

- [Proof and model](935-model.md) establish which inputs can be reused and expose stale publication and starvation witnesses. [Executable comparison](937-compare.md) checks command dependencies and admission at 408 sampled prefixes. These have different premises and do not establish end-to-end equivalence.
- [Combined trial](938-combined.md) executes a signed invitation, encrypted delivery, a denied parent, private preservation, two authenticated replacements, a late sibling, intentional copying and a certified selection. The trusted head and archive anchors are explicit inputs. The service does not order the writing. A durable voting discipline, discovery of newer authority, complete delivery and decisions about late work still need a mechanism.
- [Costs](939-cost.md) show one admission check for an ordinary append. At 64 fields the local median was 0.050 ms on cards and 0.046 ms on outlines with a warm reader. Full graph rendering alone took 0.447 and 0.481 ms. These are small generated operations after replacement, excluding crypto, disk and UI. Full replay is the experimental oracle, not the current app.
- A new enrollment, a returning writer, a member who has lost permission and a verifier with prior evidence have different obligations. Neither current plaintext nor a certificate over it proves that every excluded operation was handled correctly.

## Recommended next comparison

Keep this series frozen as a negative and positive reference. Compare two alternatives on identical observed author histories.

1. Typed commands carrying their **observed gap** (left and right creation names with start and end sentinels) and **observed placement** (which earlier move the author saw). Derive required references from each command at the recipient.
2. Native Yjs origin information with separately checkable typed application references. Test where restoration forces reconstruction of colliding native slots. Preserve original bytes as independent evidence and distinguish which effects the reader can actually verify.

Require ordinary edits and moves to agree with the author before comparing simultaneous edits. Then run genuine concurrency, endpoint removal, withdrawal, restoration, undo, missing dependencies and replacement. Include independently verified scope and author binding and check that exposing a gap does not expose a forbidden historical neighbor. Every proposal needs an explicit rule for an observer who cannot learn one of its prerequisites. Defer format, migration, production semantics and performance commitments.

## Reproduce

From the repository root with the clean [pinned Lean and Veil checkout](../formal/895-branches.md) as VEIL_CHECKOUT, run

```sh
x=docs/development-evidence/2026-12-26-encrypted-crdt-convergence/explicit
./node_modules/.bin/tsc -p "$x/tsconfig.json"
./node_modules/.bin/vitest run --config "$x/vitest.config.ts" --no-cache
python3 "$x/intent/check.py" "$VEIL_CHECKOUT"
```

Append `intent.test.ts --disableConsoleIntercept` to Vitest to isolate this series and show the counts and local measurements. The earlier [mailbox checks](../mailbox/README.md) remain separate. TypeScript and 89 tests in 11 files passed, including 16 new tests. Some of these passes require reproducing the failures described above. Three new Lean statements checked, with three expected Veil counterexamples. Node reported that localStorage was unavailable. The new storage tests use explicitly generated fake IndexedDB instances.

The unchanged earlier ten removal controls, formal models and returning-reader proofs passed separately. The earlier independent comparison matched 845 observations and detected 837 changed decisions. Those numbers apply to that earlier model only.

Only generated data, test harnesses and evidence in patches 0327–0342. No live service requests, production changes, previous experiment edits, format adoption or commits.
