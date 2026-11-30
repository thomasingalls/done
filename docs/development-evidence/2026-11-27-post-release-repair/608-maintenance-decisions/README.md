# Phase 608 — Scheduler visibility, conflict recovery and operator decisions

## Scheduler status design (item 9)

Use the existing History maintenance section in Data. Subscribe to the selected Account’s `devices.automaticHistory` and `devices.historyCommand` for the lifetime of that section. Both already cross the session bridge. Opening the view must issue zero maintenance or service requests. Closing an owner drops its status and progress. The status occupies the panel and cannot move an editor or interrupt typing. The automatic flag controls whether the automatic status exists.

| Existing observation | Presentation and behavior |
| --- | --- |
| Idle, or waiting without a specific reason | Show the scheduler state. The bridge lacks a next-start deadline and the individual unmet gates. An estimate would be misleading. |
| Running, with command facts | Use the current command, stage, units completed and total where supplied. Reuse the same progress formatter as manual commands. Its estimate requires enough samples. Prevent duplicate progress when manual and automatic work share a command. |
| Waiting for another device | Show that the other approved device must verify the snapshot while ordinary writing and sync can continue. |
| Connection, race, stale pending snapshot or refusal | Distinguish automatic retry from a proposal needing an owner action. Surface known size or replay bounds. A history refusal alone gives no basis for a network-login prompt. |
| Halted or closed | Show the bounded reason while the owner remains open. Remove the previous owner’s state on lock or account switch. The scheduler has no public immediate-retry method. Manual History controls retain their existing eligibility. |

**WAITING — wording.** Should routine waiting appear as a short state inside History, with an explanation only when another device or a person must act? Phase 579 already exposes command facts. More prominent notices add noise during normal waits; a panel-only notice can delay peer verification. Future view checks should cover opening during a run, a parked oversized proposal, manual/automatic overlap and switching accounts. This is a design. No UI was built or tested.

## Confirmed identity conflicts (item 6)

Proposed sentence for review: **“Two saved records disagree about the same edit. Keep this copy and open another device to check your writing.”** This refers only to demonstrated incompatible observations at the same Yjs clocks. A pending dependency, a candidate-only refusal and an already inconclusive baseline each have a different disposition.

An integrity refusal should preserve both observations, the journal and the last independently verified state. Reopening or syncing the same contradictory observations cannot select a winner. A different device can help only if it opens and verifies independently. Before suggesting replacement or clearing this device, identify locally durable edits absent from that copy and provide an export or other preservation path for them. **WAITING** on the wording and on any destructive recovery choice. A durable repair is not established by displaying the sentence.

## Decisions carried forward (item 10)

| Person-visible question | Earlier behavior or ruling | Cost of the choices |
| --- | --- | --- |
| When a maintenance start reaches its time bound during typing, may it wait for durability and a fresh catalog recheck? | Phase 580 bounds waiting for busy sync. Phase 594 saw delays up to 3.2 s for durability and a Prune 5.2 s late with a recheck. | Counting the first eligible turn describes current behavior. An unconditional clock deadline needs different scheduling while preserving both checks. |
| Keep the provisional 1,024 accepted-upload trigger? | The operator provisionally accepted 1,024. Phase 594 reached 996 at the last inspection in one run. | Lower values run more often and keep a shorter replay; higher values lengthen catch-up and spread maintenance cost out. |
| Ratify phase 590’s specific automatic-discard cases and phase 592’s rule for continuing a paused sequence after an unchanged recheck? | Own unsendable proposals may be discarded under the earlier ruling. Phase 596 binds the target to an authenticated hash. Phase 592 keeps a wait already served if the rechecked basis still matches. | Keeping these removes unnecessary intervention and repeated waits. Narrowing either can strand a proposal or delay work under frequent hints. |
| Which authenticated refusal is definite enough to discard automatically? | Phase 590 leaves the refused sole-device Resume parked. A transient refusal is insufficient. | An enumeration can unblock a truly unusable proposal. Classifying too broadly throws away recoverable work. |
| When the service holds the producer’s proposal as waiting, may the producer clear its local saved step? | The operator asked to retain the current default while considering this. Own saved state also identifies a later target for conditional cancellation. | Clearing frees local reduction but needs a way to identify the exact proposal again. Keeping it can delay reduction. |
| May a reduction progress save leave the admission fence? | The October decision requires maintenance final effects at admission head. Phase 585 measured the save holding the unit harness for up to 1.12 s. | Keeping the fence can delay typing. Changing it requires a fresh proof for the journal, owner and saved revision at publication. |
| Accept slower manual history commands immediately after unlock? | Phase 578 starts the request estimate empty on reopen because a remembered session may already have spent its allowance. | Keeping it protects ordinary sync. Starting with assumed credit can spend the same allowance twice. |
| How should an already-reduced device with an inconclusive baseline open, edit or recover? | Phase 599 adopted the evidence boundary. Phase 602 covers future deletions only. | Requiring independently retained evidence may leave a device unable to open. Granting access on less evidence changes what a successful open means. This question is separate from a demonstrated conflict and from refusing a new reduction. |

Sources: [operator decisions and history backlog](../../../product-backlog.md), [phase 594 measurements](../594-automatic-history-lab-gate-2/README.md), [coverage boundary](../599-coverage-same-identity-design/README.md), [session bridge](../../../../src/crdt/accountSessionBridge.ts), [scheduler](../../../../src/account/automaticHistoryMaintenance.ts), [History panel](../../../../src/ui/AccountHistory.tsx).
