# Phase 846 · Which work can overlap?

**Start by preserving one authoritative writer and allowing a narrow overlap between an already issued peer read and an eligible upload in the lab.** Before changing the scheduler, measure whether those windows are frequent and reproduce the problematic schedules through real owner operations. Keep the current scheduler as the reference. No product change, rollout, performance claim or new operator decision here.

12 December 2026. The [measured waits](../2026-12-12-card-turn-waits/README.md) motivate the question. They include storage, CPU, timers and transport. A second Worker cannot by itself remove a single-flight rule.

| Question | Evidence | Conclusion |
| --- | --- | --- |
| What did the original rule buy? | [843 · Dependencies and driver probe](843-inventory.md) | The rule protects genuine shared-state assumptions. A real classifier with synthetic ports counted an expired or unanswered read as progress when a different stream advanced. |
| Where could it be relaxed? | [844 · Proposed contract](844-design.md) | Start with one owner, one ordinary peer request and one submit. Leave self repair, authority transitions, journal ownership, mutations and final publication ordered. |
| Is the smaller rule internally consistent? | [845 · Explicit-state model](845-pair.md) | In the narrower arm 2,242 states and 3,650 transitions satisfied the checked properties. Eleven separate weakenings produced short counterexamples in both arms. |
| Can the page and Worker make progress? | [Wait model](handoff.mjs) and [traces](handoff.txt) below | Preserve the path for earlier local flushes. Blanket storage exclusion can deadlock the proposed design. |
| Does any of this make delivery faster? | Unmeasured | Count opportunities and actual queue blockers first. Preserve the existing serial comparison and isolate any tie-break experiment. |

## A refinement to the design

**Protect the staged handoff from new sync work. Keep storage available for work its completion depends on.** This distinction applies to both the proposed scheduling guard and the underlying Worker implementation.

1. Sending waits for [workspace durability](../../../src/crdt/accountEnvelopePreparation.ts#L155) before entering its storage operation. In the Worker this crosses [the bridge](../../../src/crdt/workspaceBridge.ts#L211). The [Window barrier](../../../src/crdt/admissionQueue.ts#L1260) waits outside the FIFO if a receive is already registered. Otherwise it can put a flush in the FIFO. That [flush](../../../src/crdt/admissionQueue.ts#L655) itself needs the [Worker storage queue](../../../src/crdt/accountCapture.ts#L633).
2. A peer page can complete verification, native commit and readback while that barrier is pending. The [Worker](../../../src/crdt/workerWorkspaceQueues.ts#L122) releases the preparation task before asking the page to finish. The [Window](../../../src/crdt/windowWorkspaceQueues.ts#L100) registers the receive, streams the frames and puts final application in its ordered queue.
3. Suppose the flush is already ahead of the page. A proposed blanket lock that stops **all** storage until final application prevents that flush from completing. The page cannot reach the front of the queue, so the lock cannot clear. The short counterexample is `send.needsBarrier → window.queueFlush → owner.commitReadback → window.register → window.queueRemote`.
4. Admit the already required flush, including its existing journal and authority checks. Reserve the next applicable sync step for the handoff. The [acknowledged Worker finish](../../../src/crdt/acknowledgedReceive.ts#L17) holds its native task for a specific nested call. It awaits [workspaceApply](../../../src/crdt/workerWorkspaceQueues.ts#L215), which [uses the current FIFO head](../../../src/crdt/windowWorkspaceQueues.ts#L124) directly. Do not make that nested call wait for a fresh FIFO job, a new storage turn or the send. Keep both context checks, the acknowledgement and the cold-replay failure path. The Worker protocol differs from the in-process immediate-apply optimization.

## Second model

The [small wait model](handoff.mjs) explores both orders of the Window's registration and a granted sender's need for a barrier. One flush F and one application P suffice. The state records the sender phase, receive phase and literal Window queue. The Worker may have committed while Window has yet to register. Earlier local work or RPC delivery may delay the flush. When registration wins, the later barrier waits outside the queue. The model also includes serial fallback. Every transition strictly advances the sum of phases, bounded by ten. Exhaust reachable states and flag any stalled state short of both completions. No timers, retries, message loss, lock, storage failure or continuing user input are assumed in this model.

| Rule | States | Edges | Stalled states |
| --- | ---: | ---: | ---: |
| Keep dependency path open | 33 | 39 | 0 |
| Block all storage while staged | 33 | 36 | 1 |
| Hold the storage turn across the sender's barrier | 11 | 10 | 2 |
| Requeue nested apply behind its own FIFO head | 24 | 27 | 4 |

The latter three are deliberately flawed alternatives. These counts describe the finite designs, not incidences in the app. Neither model proves that the real queues implement its assumptions. The two graphs are **separate abstractions** and have not been composed into an end-to-end proof.

## What formal methods add here

Keep the executable transition systems and the independently specified outcome table close to the design. The value is a concrete order of events a reviewer can challenge and a developer can replay. The product probe confirms one consequence without changing production. Model-checking the entire application, cryptography or Yjs would obscure the ownership question.

The next useful formal extension would allow repeated rounds, coalesced hints, replies expiring under load, retry deadlines, multiple owner incarnations and recurring maintenance holds. At that point use a temporal model with explicit fairness assumptions and search for cycles in which a continuously eligible lane never runs. The current strictly increasing ranks cannot answer that question. Keep the distinction between an operation continuously enabled and one enabled only intermittently. Do not assume the very scheduler fairness being tested.

## Next bounded experiment

- Reproduce the earlier-flush, later-barrier and retiring-owner schedules with real Worker and Window boundaries. Check the original content, positions and retained evidence through cold reopen. Inject the self acknowledgement during an unknown, expired and empty peer read and require the precise lane-local outcome. Protect the existing per-publisher integrity failures.
- In the unchanged generated two-writer workload count how often a single primary peer HTTP wait remains open when a send is due. Exclude self repair, speculative probes, maintenance, control changes, fallback and unavailable shared capacity. Count surviving interval length and queue occupancy on both devices. Charge the real request and memory budget, and report how many opportunities remain after the sender prelude. No need for a new worker or an extra network request to count those windows.
- Compare a bounded candidate only if those windows are material. Keep the phase 842 instrumentation assumptions separate. A concurrent trace must identify every operation with its own lifetime. Retain the single-pass oracle, test both directions, and measure additional requests, storage contention, editor input, retries, memory and peer latency. If safe windows are scarce, prefer the isolated priority comparison. No reason yet to duplicate the verified ledger or distribute keys across new workers.

## Reproduction and limits

From this directory in the applied checkout with the project dependencies, run `node driver-boundary.mjs`, `node pair.mjs` and `node handoff.mjs`. Compare the latter two outputs with [pair.txt](pair.txt) and [handoff.txt](handoff.txt). The three scripts passed focused lint and formatting. The existing serial scheduler, receive driver, final-apply gate, acknowledged receive and Worker workspace queue tests passed (76 tests in five files, single Vitest worker). No full suite, live account, service run or release campaign. The proposed rules and negative controls are design evidence only.
