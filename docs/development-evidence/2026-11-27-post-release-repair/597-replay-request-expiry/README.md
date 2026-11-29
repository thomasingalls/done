# Phase 597 — Replay request expiry

Starting revision `a1f5ba17f`. The phase 595 review found that a device resuming from suspension could fail a history command while fetching the accepted writing for its snapshot.

The three replay reads now check the owner lifetime and elapsed wall time after signing, immediately before handing the request to the transport. A draft is usable for ten seconds from creation, inclusive. An older draft or a clock reading earlier than creation restarts the build with a new nonce, expiry and signature inside the same pacing admission. The main history exchange uses the same age predicate and retains both durable-progress checks. The existing transport and page verifiers still govern the dispatched request, its reply, and the accepted cuts. Grant acquisition and network transit can still consume time after handoff.

## Replay controls

| Path | Injected condition | Result |
| --- | --- | --- |
| Accepted positions (`read-v2`) | Advance the clock 31 seconds during signing | The command completes. The same prefix and limit go out once with the new nonce and expiry. |
| Previous checkpoint | Advance the clock 31 seconds while signing the dedicated latest-checkpoint fetch | The command completes with a fresh signature. Its request count equals its admission count. |
| Carried source | Advance 12 seconds, then roll back 90 seconds during the next signature | Three distinct signed messages, one source fetch, verified handoff writing recovered. |
| Carried source at the cutoff | Advance exactly ten seconds | One signature and one fetch with twenty seconds remaining. |
| Retired owner | Retire during signing and advance past expiry | The retirement error propagates. One signature, zero exchanges and zero position reads. |

Before the change, the position read failed inbound expiry verification, the previous-checkpoint request failed its transport lifetime check, and the carried source reached dispatch with its original expiry after the twelve-second delay. The passing owner tests also exercise capacity refusal, pacing hold-back, lost replies, progress changes during signing, and owner cleanup.

The broader client run exposed a separate fixture dependency in the phase 566 exact-size check. On the signed starting code, a base Yjs writer ID of 10,000,000 made the fixture's byte-count remainder one. An ID of 1,500,000,000 made it zero and the test passed. Only this test now requests the fixed five-byte writer ID. It still verifies an installation exactly at the limit.

## Checks

- Vitest history command steps and read pacing passed all 89 cases.
- Node history source, multi-page source, replay-bound source and client suites passed all 43 cases.
- Application TypeScript project, formatter checks for changed code, and Git whitespace checks.

These are generated-account correctness checks. The release-validation campaign and production activation remain separate.
