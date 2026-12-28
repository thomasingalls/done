# Phase 1029 · A reader without Bob's memory

Patch 0430 · [Reader](Fresh.scala) · [Harness](Separate.scala)

A [new epoch](https://www.rfc-editor.org/rfc/rfc9420#section-2) can change who gets new secrets. Does the experiment actually work for a new reader starting without the old verification cache?

**Four fresh JVMs independently reconstructed the expected decisions and display.** One each for deletion, exclusion, unknown target and withdrawal, through Carol's late batch. Generate a reader-only JAR containing the public graph and packet operations, join and delivery logic and pinned list interpreter. Assert absent at runtime the fixture, author proof driver, complete-history implementation and local replacement implementation. The bootstrap binds the sorted credential slots using the same scope expression without importing the old implementation.

1. Provision the root and author public keys, expected verifier fingerprint and new epoch key over a test pipe. The reader works in a temporary directory containing the JAR, proof executable and verification key. No proving key, original statements with payloads, local pin, old epoch key or expected results are passed. This checks data and executable dependencies. No hostile process sandbox is claimed.
2. Dana generates her own challenge. The old participants produce their separate grant and observation. The releasing party now checks both signatures and request binding before opening anything, in addition to its own evidence agreement. A grant signed by Bob fails before disclosure. The reader checks the signatures, grant scope, proofs and exact result without the parent's cache.
3. Send shuffled encrypted structure, receipt, permitted openings and Carol's late delivery. The only other output from Dana is a test fingerprint of her result. The parent compares against the expected claim and ordered text, cross-checked against both old implementations. No result fingerprint belongs on a public relay.
4. A separate past read permission is modeled by possession of the old key alone. Its holder can still open the old input including x where present. Every new delivery failed under that key. Carol's continuing right is unchanged. This tests static separation of key capabilities. Revoking a writer, actual secret distribution, erasing historical keys and enforcing deletion of readers' copies remain outside this result.

Run `bash run.sh Separate Faults`. Repeating the cold check with an authorized reader who missed a control is a separate question. See [the incomplete cut](1026-cut.md).
