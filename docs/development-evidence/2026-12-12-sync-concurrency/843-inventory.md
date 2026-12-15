# Phase 843 · What one sync turn protects

12 December 2026. Read the selected Account runtime on signed `60a15362392dc8796d6d56fbc410589a8ffecf38` with measurement patches 0241–0243. [Phase 842](../2026-12-12-card-turn-waits/README.md) measured an average 352.5 ms of eligible waiting per card across two desktop runs. That includes useful opposite-lane work. It is neither CPU time nor a predicted saving. The old reducer rejects overlapping grants.

## Why look beyond the scheduler

The [September contract](../../account-outbound-composition.md#scheduling-and-shutdown) requires a single pass. Its [evidence](../../account-conformance-runs/2026-09-11-account-sync.md) covers a single creating member, both lanes using the same custody owner and witness. The [removal control](../../../test/account-sync/controls.test.mjs#L158) counts calls after an explicit receive retry during send. The [generated model](../../../test/accountSyncDriver.test.ts#L272) treats a maximum of one as an invariant. They establish the implementation follows that rule. They do not settle which narrower rule would preserve the behavior. Keep the serial path and these controls intact as a reference.

There are three different orders here. The service can commit before a reply reaches the browser, including when that reply is lost. The local owner decides when it has durable evidence. The editor publishes a verified handoff later still. A single order for whole HTTP calls would obscure these differences. A valid local order alone would also leave the cross-device identity-conflict problem open. This investigation changes none of those rules.

## One demonstrated dependence

Run `node driver-boundary.mjs` in this directory in a checkout with the project dependencies. The [probe](driver-boundary.mjs) bundles the unmodified [receive driver](../../../src/crdt/accountReceiveDriver.ts#L209) in memory. It supplies synthetic owner ports starting at self 4 and peer 6. Only a received page increments the peer. Move one verified self increment relative to the before/after status pair.

| Peer outcome | Self before | Self during | Self after |
| --- | --- | --- | --- |
| Empty | idle | progress | idle |
| Unknown | unknown | progress | unknown |
| Expired | expired | progress | expired |
| Received and saved | progress | progress | progress |
| Rejected for size | blocked | blocked | blocked |

All 15 outcomes and positions matched the table. A retained fork still blocked with the self increment and a genuine aggregate regression still threw in a separate control. No Yjs, cryptography, browser or service was exercised. The first loader attempts stopped before executing any fixture because the installed TypeScript package lacks the old compiler API and standalone transpilation left a relative import. The retained probe uses the repository's Vite bundler.

[The status reader](../../../src/crdt/accountReceive.ts#L2610) reports [a sum](../../../src/crdt/accountReceive.ts#L1706) of self and peer prefixes. [Verified delivery decisions advance self](../../../src/crdt/accountSyncState.ts#L35). Consequently a send between those two reads could give a failed peer check credit for progress. In the [scheduler](../../../src/crdt/accountSyncDriver.ts#L351) that would update last success, clear failure state and choose the progress delay instead of backoff. The peer position has not been forged. The same issue exists even if the two status reads and the intervening write each use a perfectly exclusive local transaction.

The experiment injects the interleaving that the present production scheduler prevents. It does **not** show a released failure. Separately, a delayed lower observation delivered after a higher one could trigger the [regression check](../../../src/crdt/accountSyncDriver.ts#L335) in a split implementation. Reaching that ordering through the real owner has not been demonstrated.

## Dependencies to keep or replace

| Boundary | Current mechanism | What overlap must preserve |
| --- | --- | --- |
| Scheduling and observation | [One work promise and active lane](../../../src/crdt/accountSyncDriver.ts#L144), synchronous observers, [wakes](../../../src/crdt/accountSyncDriver.ts#L486), [sweep](../../../src/crdt/accountSyncDriver.ts#L587) | A later wake survives completion. No duplicate grant, lost retry, cleared halt or mistaken idle. A stale completion cannot clear the other operation's ownership. |
| Intent to publish | [Durable barrier, capture and allocation](../../../src/crdt/accountEnvelopePreparation.ts#L155) and [invocation grant](../../../src/crdt/accountEnvelopePreparation.ts#L213) | Journal before dependency, earliest unresolved position first, one consumption per committed grant. Reuse the persisted submission exactly. Receiving a page does not itself allocate an outgoing seal. |
| Commit authority | [Storage tail](../../../src/crdt/accountCapture.ts#L342), [precommit](../../../src/crdt/accountDelivery.ts#L267), [inbound commit](../../../src/crdt/accountReceive.ts#L3079) | Serialize the entire protected check and write. Reacquire current state and authority, preserve the union witness, independent proposal checks, transaction guards and authenticated readback. A verified lease cannot escape into a network wait. |
| Submission | [Selection, transport, reply](../../../src/crdt/accountDelivery.ts#L358), [delivery state](../../../src/crdt/accountReceive.ts#L3916) | Recheck exact pending submission and any intervening decision. The existing early return for an already accepted position is **not** a check that a delayed new proof agrees. Keep self repair exclusive until contradictory and duplicate results are distinguished. |
| Receiving | [Selector and signing](../../../src/crdt/accountReceive.ts#L1721), [one outstanding set](../../../src/crdt/accountReceive.ts#L1878), [network and speculative tails](../../../src/crdt/accountReceive.ts#L1942), [single flight](../../../src/crdt/accountReceive.ts#L4505) | One receive flight per owner including fallback, diagnostics, pages and cached originals. Exact request, cursor, links, publisher, stamp, authority, expiry, limits and signatures remain mandatory. Never count unrelated durable progress. |
| Self repair | [Own response](../../../src/crdt/accountReceive.ts#L2709) and [separate decision write](../../../src/crdt/accountReceive.ts#L4531) | No self-read racing submit for the same position. An unanswered submit may have committed. Reconcile through the existing authenticated route before claiming progress. |
| Authority and conflicts | [Discovery and adoption](../../../src/crdt/accountReceive.ts#L3553), [fork and publisher stops](../../../src/crdt/accountReceive.ts#L337), [login and hints](../../../src/crdt/accountReceive.ts#L5156) | Keep adoption exclusive. A durable fork stops both directions. An attributable identity contradiction stops that publisher, while unrelated traffic can continue. Retire obsolete work without losing surviving evidence or dispatching under an old owner. |
| Publication | [Prepared handoff](../../../src/crdt/accountReceive.ts#L2789), [final application](../../../src/crdt/finalApplyGate.ts#L41), [prior ordering defect](../../account-history-receive-ordering.md) | No publication before durable readback. Preserve FIFO, ordered suffix, journal, page fences and undo. A new storage request can invalidate final permission even without a write. Prevent repeated invalidation by new sync work. |
| History and retention | [Maintenance quiet](../../../src/crdt/accountReceive.ts#L5138), [holds](../../../src/crdt/accountSyncDriver.ts#L43), [history arbitration](../../../src/crdt/historyBesideSync.ts#L153) | No new false quiet point between dispatch, completion, staged promotion and drain. Keep independent history pacing, actual pending-promotion checks, drain of allocated positions and idle-only deferrals. |
| Resources and close | [Task lifetime](../../../src/crdt/writeSession.ts#L139), [transport](../../../src/account/scopedTransport.ts#L274), [budget](../../../src/account/requestPacing.ts#L29), [shutdown](../../../src/crdt/accountSyncDriver.ts#L565) | Shared session, request and memory bounds. Recheck at actual dispatch including grant renewal and retries. Abort all flights and drain native work, owner continuations and handoffs before releasing the permit. |

This is a source inventory of the composed Account path. No assumption that a new Worker, a different IndexedDB connection, a monotonic maximum or a shared aggregate alone supplies those guarantees. Setup, service internals, manual receive-only callers and a general convergence proof are outside the claim.
