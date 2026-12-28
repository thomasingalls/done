# Phase 933 · What survives release?

Investigation 8 · [interruption tests](durable.ts) · patch 0334

One generated private record stored as authenticated ciphertext in fake IndexedDB per device. The device reconnects on every operation. Revision comparison and record replacement share the write transaction. Test an abort before commit and a lost completion after commit at local save, withdrawal, restoration, explicit release and retirement. In all ten cases readback located either the previous record or the exact replacement. Retry ran only on the former. A stale revision failed. Of two simultaneous commits against the same revision one succeeded.

The prior branch still replayed as b! through release. For retirement the fixture required explicit release, an exact copy confirmation and readback of an independent encrypted copy of the complete private branch. The local branch was removed only in this test and b! was recovered from the other store. Missing export or wrong confirmation failed. This moves the remaining preservation obligation to the other copy. The trial assumes an authorized export, genuine confirmation and retained keys. It gives no unconditional deletion deadline.

Two independently restored devices using the same author identity, exact target and deterministic recovery intent produced one ! when merged. Releasing as a different author produced two. Deduplication of intentional recovery is distinct from deduplication of delivery. The test reuses in-memory keys and simulates acknowledgement. No browser-kill, rollback resistance, physical disk or real authority transition claim.
