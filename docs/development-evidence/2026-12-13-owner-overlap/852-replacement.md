# Phase 852 · A replacement inherits obligations

13 December 2026. [Model](Replacement.lean) · [Output](replacement.txt)

**Retire callbacks with the owner. Reconcile durable obligations with the successor.** Lock need not stop an external acceptance. Nor can it rewind a native transaction whose commit was issued. A design that merely discards every late result needs a durable way to recover each such decision.

Start after the outbound attempt has been saved and both network operations have been issued. A publisher has one frozen position. Its authenticated reply can be lost. Retry of this exact attempt is idempotent. Allow the first acceptance to occur after a replacement checked its own stream and found nothing. Independently a peer page can reach local commit, display and acknowledgement. Closing cuts off publication but lets outstanding native storage settle before the old callback retires. The fresh owner reopens the durable result. Compare [owner lifetime](../../../src/crdt/writeSession.ts), [channel](../../../src/crdt/workerChannel.ts) and [delivery](../../../src/crdt/accountDelivery.ts). The model specifies obligations for a candidate implementation. In particular a force-closed tab may leave recovery to the next opener.

The intact model visited 144 states without violating the six guards or the terminal obligation. Each deletion independently produced the intended witness.

| Removed | First loss |
| --- | --- |
| Wait for callback retirement before releasing ownership | The owner releases with unfinished local work. |
| Match the old reply to the live owner | A replacement credits a callback from another lifetime. Even a genuine acceptance cannot authorize that callback. |
| Keep the undecided attempt through lock | No local evidence of either the attempt or a decision. |
| Reconstruct the committed page on reopen | Saved and visible diverge. |

Three false invariants also fail with all guards present. The original delivery can land after retry starts, a local transaction can be committing as lock begins, and a cancelled callback can leave a visible page after replay. No successful callback is required to explain the last case.

This is a finite acyclic transaction with one replacement, one successful reopen and eventual resolution of remaining calls. Terminal checking here gives no starvation result under endless lock or failure. Exact identity, authenticated successful replies, recoverability of the durable record and permission to retry are premises. No inference about deleted keys, revocation, altered bytes or the implementation of storage isolation. A replacement with changed authority must run today's checks afresh. From the same built Veil root as 851 run `lake env lean /absolute/path/to/Replacement.lean`. Expect one clean exploration and seven intentional counterexamples.
