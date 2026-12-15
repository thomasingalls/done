# Phase 853 · Real page, Worker and storage boundaries

13 December 2026. **Both dependency orders completed. Durable work survived two owner losses.** Disposable copies of the generated near-due pair, Chromium, loopback, actual app and account service. [Probe](force.config.mjs) · [Assertions](force.spec.mjs) · [Result](force.json).

The [Worker](../../../src/crdt/workerWorkspaceQueues.ts#L122) has already completed verification and preparation when it posts the page. A generated-only hook holds it there for one case. A separate data-free lab command calls the existing Worker port's `workspace.whenDurable()`. This supplies the sender's actual dependency without implementing a concurrent sender. It cannot grant a storage operation. Only the diagnostic bundle has these hooks.

1. Pause the target verified page before registration. Enter a real local card on B, request durability and pause the dirty foreground flush at the Window head. Allow the peer page to register. It observes that flush ahead of it. Release the flush. It finishes, the barrier completes and the target applies. A blanket storage freeze here would withhold the very operation the page needs.
2. Hold the next target after Window registration. Issue a second Worker durability request. It attaches outside the FIFO. On release the page applies before the barrier completes.
3. Close B after the third target's frames reach the Window and before they display. Reopen offline from disk. Find each of four distinct cards exactly once. Compare every earlier row in content, heads and outbound by version, generation, sequence, kind and SHA-256 over nonce and ciphertext. All 2,724 rows were retained. No recovery fetch could explain the result.
4. Send on B. Wait for successful acceptance at the disposable service but interrupt before processing the transport result. Close B. Reopen online, check preservation of the encrypted rows, wait for the writing and add one more card. Six markers once each on both devices. Exactly two new accepted uploads on B across the two cards. The test allows either retry or self observation. It does not distinguish them or assert an identical local evidence encoding after reconciliation.

One test, 35.2 seconds. An initial gate on one particular network fetch did not fire. An untargeted registration gate also let an offline check run before its intended marker was present. A subsequent trace showed another handoff ahead of that marker. Require the exact generated card at both boundaries. This is important even when the test sends only one card at a time. The untargeted failure does not establish a lost commit.

## Independent checks

Seven existing files, 95 tests passed in 3.25 s. Among them are cancellation during application, duplicate handoff, replay, original undo and the real native-check acknowledgement boundary with a test owner. The [unmodified classifier probe](../2026-12-12-sync-concurrency/driver-boundary.mjs) also reproduced the false attribution. With a self advance **during** the call, empty, expired and unknown peer outcomes all became progress. With it before or after, those outcomes remained idle, expired and unknown. Rejection, retained fork and regression controls held. This last injection uses synthetic operations with the actual classifier. The unchanged product dispatcher cannot run two full passes in that gap. Do not treat it as a reproduced production fault.

These are selected executions of the positive protocol. No harmful lock, corrupted database or altered driver was introduced into the bundle. This is neither an implementation refinement proof nor a test of a future scheduler. The row check observes encrypted records and the ordinary authenticated cold reader. It does not independently reconstruct every ledger position, prove the in-flight response was processed exactly once, or simulate a power loss.

See [reproduction](README.md).
