# Phase 855 · What can actually overlap?

**Keep the single owner and leave the dispatcher unchanged for now.** Across both runs, **0 of 399** matched ordinary uploads would have reached the network before the peer response, assuming the next send took the same time if moved earlier. That remained zero even allowing the entire corresponding fetch, before accounting for eligibility or a busy owner. Part of preparation can fit. Moving it wholesale would typically leave unfinished storage work ahead of the returning page.

13 December 2026. Design investigation, patches 0252–0256. [Reproduction](reproduce.md) · [Packet checks](check.py) · [Earlier concurrency contract](../2026-12-12-sync-concurrency/844-design.md)

## Correctness findings

| Question | Result |
| --- | --- |
| [851 · Do repeated grants compose with the page handoff?](851-composition.md) | Under explicit weak fairness for generic actions and settlement of issued work, both lanes recur in the narrow model. In a wider design without the Window continuation, new pages can indefinitely overtake a barrier. Freezing storage behind a staged page can deadlock even the narrow design. |
| [852 · What survives replacement?](852-replacement.md) | A new owner must reconcile the old durable obligation. It must not credit the old callback. 144 states clean, four independent removals detected and three reachability witnesses. |
| [853 · Can the actual Window and Worker complete these orders?](853-browser.md) | Both positive handoffs completed. Closing before display retained the saved page offline. A service acceptance whose reply processing was interrupted did not duplicate the upload on reopen. The classifier still credits unrelated progress in the independent injected interleaving. |
| [854 · Is the proposed entry useful on this workload?](854-method.md) | Send eligibility often intersects a simple peer read. The sender is still doing local work when that time runs out. |

On a built checkout the final Veil rerun took 20.18 s for the recurring handoff and 16.66 s for replacement, sequentially. The negative checks are part of those times. The independent JS models and application are unchanged. This work connects selected traces to the implementation. It does not prove that the queues refine the model for arbitrary schedules. There is still no basis for overlapping the current unmodified classifiers.

## Timing on the unchanged scheduler

Two fresh near-due pairs. Two desktop Chromium profiles concurrently enter one card each every 400 ms for 120 s. Simulated 40 ms propagation per direction, then drain and 45 s quiet. A begins with the deeper own stream. All 1,200 cards arrived. One completed reference equality observation per device per run. Approximate whole-machine busy fractions 64% and 67%. No claim about phone performance or unloaded timings.

**Read columns by local owner.** A row describes a peer read by that owner followed by its own send. The time entries are medians, in ms, over the same matched pairs. Values in separate median columns need not sum.

| Run, owner | Single peer reads | Send due during fetch | After screens, free turn | Matched uploads | Remaining read | To dispatch | Envelope part | Both requests would overlap |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| [1 A](first.json) | 148 | 103 | 99 | 99 | 69.3 | 274.7 | 182.6 | 0 |
| 1 B | 188 | 108 | 96 | 95 | 69.7 | 204.7 | 130.9 | 0 |
| [2 A](repeat.json) | 149 | 103 | 103 | 102 | 68.7 | 284.2 | 195.3 | 0 |
| 2 B | 181 | 116 | 104 | 103 | 66.7 | 214.3 | 133.8 | 0 |

- Of 666 fetched peer reads, 430 met a send deadline. Remove 17 interrupted opportunities, two allowance exclusions and three with other activity. At 128 of the remaining 408 a storage job was already queued or running at eligibility. This cost 1.09 s total. Six lost the entire opportunity. Three of the remaining 402 lacked a matching next successful upload in the measurement window.
- At most two active or lingering scoped places were observed at dispatch per owner. Maximum paired serialized charge was 1,066,732 bytes including the inbound reservation, actual submit body and a full decision allowance. These generated cards are small. A future sender must check the actual budget again. This is neither a heap bound nor a prediction of server load.
- Sum over four owner windows, about 481 device-seconds. A send was due behind a receive for 108.65 s. The matched free transport intervals sum to 25.99 s. Only 7.84 s of this time could be occupied by work up to the start of envelope preparation if costs shifted unchanged. There is no estimate of net gain in those figures.
- The envelope phase took 65.84 of 99.29 s before dispatch, including the durability barrier. In 362 pairs moving the sender earlier could reach that phase. In **390 of 399** there would be a queued or active owner operation spanning the return, with a capture operation among them in 360. Median time to the last outstanding settlement was 118–129 ms on A and 71–73 ms on B in those cases. A request returning does not immediately need storage. Neither the residual nor the available preparation time is measured added or saved latency.

## The next choice

**Measure the narrower tie decision first, still on the serial scheduler.** All 642 complete grants observed with both lanes due went to send. The [dispatcher](../../../src/crdt/accountSyncDriver.ts#L285) alternates based on the previous lane. A receive sweep can also explicitly give way to a due sender. This workload reaches ties following receives. It does not show a permanent send preference. Distinguish such an owed turn from an incidental tie before changing any choice.

**Read these rows by card direction.** Delivery is trusted Enter to remote display. The final two columns cover the receiving device's wait with receive due behind a newly chosen send after observing a content signal during pickup. The count is cards, not independent tie decisions. The mean is over all 300 cards, including zeros.

| Run, direction | Accepted positions | Median delivery ms | p95 ms | Cards meeting that wait | Mean ms |
| --- | ---: | ---: | ---: | ---: | ---: |
| 1 A → B | 164 | 1,093 | 1,736 | 73 | 81.89 |
| 1 B → A | 176 | 1,121 | 1,758 | 70 | 108.09 |
| 2 A → B | 160 | 1,104 | 1,802 | 61 | 73.12 |
| 2 B → A | 172 | 1,111 | 2,002 | 65 | 116.55 |

Count actual choices with a fresh unconsumed hint, no explicit yield, retry, hold or owed sender. A signal names no card and does not guarantee a useful read. If enough survive, compare **one** earlier read with the ordinary policy, preserving the displaced sender's next eligible turn across hints. Measure both directions, useless reads, local send debt and input. Model that fairness rule before any product experiment. If few survive, look inside the envelope operation for separable preparation that can be discarded or yielded before the owner is needed. Keep the earlier envelope candidate separate.

The present measurement tests only send during an ordinary peer fetch using the next send's observed cost. It does not settle a reverse entry, a pre-existing ready submission, a higher-latency connection, an unusually fast machine, or independent computation outside the owner. None of those alternatives justifies duplicating the authoritative ledger or changing publication order on this evidence.
