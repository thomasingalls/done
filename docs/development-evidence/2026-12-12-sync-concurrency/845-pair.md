# Phase 845 · Finite model of peer read and submit

**The proposed owner can admit either commit order in this abstraction. Attributing receive success to aggregate growth fails even when a read starts first and only one durable writer exists.** See the [driver observation](843-inventory.md) for what was actually executed in product code, and the [design](844-design.md) for the larger obligations.

Run `node pair.mjs` here. [Model](pair.mjs) · [Counts and shortest counterexamples](pair.txt). Node 26.15.0, deterministic, no added packages. The first draft joined commit and readback. The retained model separates them and checks both entry policies.

## Question and bounds

Take one live incarnation, an already persisted exact submission S, and one independently admissible request R for a **different publisher**. Model one of each. The two starting positions are relative zeros. Self repair is outside this pair. Allow one retirement at any boundary. Do all interleavings give a prefix of permitted ordered decisions, correctly attributed status, and safe retirement? Could a lock between commit and readback lead to premature publication?

Use the product of four possible submit outcomes (acknowledged, accepted with lost reply, dropped, verified terminal refusal) and five read outcomes (verified new page, verified empty, unknown, expired, signed fork). These are abstract outcomes supplied by the existing verifiers. A fork stands for the independently authenticated conflicting record at a previously admitted position. All bytes, keys, contexts and checks on these inputs are abstracted away. A letter in the ledger identifies that pair's specific receipt or decision, not a row count. The current model cannot distinguish two payloads bearing the same abstract name.

## State and relation

- A state contains a phase per slot, the respective snapshot of evidence at preparation, the remote submit outcome, durable and verified ledger sequences, publication count, per-lane outcomes and delayed reports, peer visibility, retirement and release. The breadth-first visited key includes the environment. The environment is fixed within a path. No outcome is available to scheduling before issue.
- Each lane advances through waiting, prepared, issued, returned, committed, settled and drained. Return includes a timeout. The remote outcome summarizes what happened to the upload independently of what the sender learned. After retirement, a dispatched request can still return. This abstraction merges server completion and eventual transport settlement into one event. It cannot reason about the service's execution time or the release of server slots.
- In the wider arm either lane may prepare first. In the proposed narrower arm S can prepare while R is issued or after it drains. Both arms include actual overlap. Commit represents the local decision, possibly a no-op. The owner admits at most one protected commit through readback at a time. It publishes only a freshly verified observation. A later finish callback cannot set counters. A new peer page has a separate final application. Until application, keep the other lane outside the storage step. Invalidation permits cleanup and blocks new effects. A committed fork prevents new issue immediately and can complete its own readback.
- The independent transition table expects S to append acceptance A, nothing, nothing or refusal D respectively. Only the first gives progress. The two missing replies stay unknown. R appends a page P only for new writing, a fork F for signed disagreement and nothing otherwise. The outcomes are progress, idle, unknown, expired or blocked respectively. The checker compares the **entire ordered sequence at each step**. Only A and P count towards the published aggregate, and only after readback. A counter cannot substitute for the decision table.
- Check every edge for dispatch or settlement outside lifetime, mismatched decision or evidence, overlapping writes, unverified status, premature display, false quiet during an unpublished page and release with outstanding slots. In an uninterrupted, non-forked terminal pair both outcomes must exist and peer display must agree with the input. If retired, persistent evidence can exceed verified or visible state. Cold replay is an obligation on the implementation, not simulated by granting the retired owner a publish step.
- Every move strictly increases the sum of the two phase indices and the retirement and release bits, at most 14. Check that the only terminal states are drained and released and that an active valid owner with work has a successor other than retirement. This covers finite paths with eventual return or timeout and no stuttering. It does not prove a wall-clock bound or fairness under infinite arrivals.

| Entry | Environments | Reachable states | Transitions checked | Terminal states | Failed properties |
| --- | ---: | ---: | ---: | ---: | ---: |
| Either first | 20 | 3,070 | 5,354 | 207 | 0 |
| Peer first or serial fallback | 20 | 2,242 | 3,650 | 181 | 0 |

Counts belong to separate graphs with common states. Each reached overlapping issues, AP and PA, a fork after an acceptance, a remote acceptance unresolved locally, a lost reply alongside a displayed peer page, retirement between commit and readback and retirement between readback and application.

## Controls

Each of 11 one-rule changes produced the expected violation in **each** graph. The [trace file](pair.txt) preserves the shortest witness found in action count per variation.

| Weakened rule | First consequence checked |
| --- | --- |
| Use aggregate growth | A self acknowledgement makes an empty peer read look productive. The driver probe additionally exercises expiry and unknown. |
| Let a late callback publish an old report | The count can go backwards after two good commits. |
| Credit lost reply | An accepted but unanswered position acquires local decision evidence. |
| Publish before readback | The count exceeds the verified sequence. |
| Consume a readback after retirement | A closed owner's result escapes. |
| Install the prepared witness | An intervening append vanishes from the shared evidence sequence. |
| Omit dispatch check | A prepared operation issues after retirement. |
| Omit the current-owner check at commit | Work returned after retirement can settle. |
| Omit final application check | A staged page appears after close. |
| Treat settlement as quiet | Maintenance sees quiet with a durable undisplayed page. |
| Release early | The permit can disappear with a request still outstanding. |

The full pair deliberately excludes multiple sends or receives, reentrancy, a changing authority in a surviving slot, exact retry identity across restart, partial page admission, native transaction failures, actual page messages, full storage replay and contention with maintenance. Some protections are assumptions of the transition system, especially serial storage, current verifier correctness and availability of readback. The result is a check of the ordering design within those bounds. It gives no permission to remove product checks or credit an application performance result.
