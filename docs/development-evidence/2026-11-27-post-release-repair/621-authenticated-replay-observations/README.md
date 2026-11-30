# Phase 621 — Observations available inside ordinary authenticated replay

A test build captured decrypted receipt updates and installed snapshots before the replay erased their buffers. It collected unallocated and allocated capsule updates after spool verification, which independently compares every update of every own attempt with its original source. The experiment ran the identity comparator before constructing the ordinary ledger view. The product has no new read policy in this patch.

| Saved records | Existing open | Open with collector | Added time | Collect capsules and compare | Copied original payload |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 36,864 | 16.089 s | 16.250 s | 161.9 ms | 235.0 ms | 163,328 B |
| 44,900 | 19.797 s | 19.974 s | 177.3 ms | 316.3 ms | 199,048 B |

Each arm used the same generated sealed database in fake IndexedDB and returned the same writing. One pair per depth. CDP heap samples in the raw results cover the whole open, including IndexedDB and replay. They cannot isolate comparator peak memory. Copied payload bytes exclude decoded Yjs objects. Append cost and comparator-specific peak remain unmeasured.

**Receipt fork requiring a policy decision.** The two focused real-signature cases in `test/local-baseline/replay-observation-boundary.test.mjs` offer two different envelopes at position one. The existing receiver persists the second receipt as evidence, stops that stream and deliberately does not apply the second envelope. The complete replay of the authenticated receipt pair returned the expected stream conflict both times. When the second update used different clocks, requiring coverage of both envelopes returned `missing`. When it claimed different live text at the same clocks, it returned `coverage-identity-conflict`. Looking only at the updates the receiver applied returned `covered` in **both** cases. This would hide the second contradiction. No stored format or package setting was changed.

The open question is whether a forked envelope kept solely as evidence must have its writing in the local document. Verifying its identity claims while requiring replay coverage only of admitted writing preserves the existing readable stream-conflict state in the first case. Requiring replay coverage from both envelopes closes the editor in that case. The previously approved conflict sentence describes the second case only. This question is independent of the planner's stricter deletion checks.
