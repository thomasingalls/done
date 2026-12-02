# Independent client and service upgrades

Three generated two-device Chromium journeys passed with virtual passkeys, normal sign-in and native browser stores. All three checked writing in both directions, two successive producer/peer snapshot admissions, pruning, and locking or navigating away and reopening both copies with their writing. The test only starts when explicit old and new package paths and a released service source are supplied.

| Client(s) | Service | Result |
| --- | --- | --- |
| Candidate, automatic history enabled | Export of 5d0705fc2 | Passed, 29.9 s |
| Published client dc6003f2d | Branch | Passed, 25.5 s |
| Published producer and candidate peer in one account, then reversed | Branch | Passed, 31.7 s |

The old producer additionally saved an unsent edit. The new peer refused verification and did not display it. The old producer discarded the exact proposal and restored normal delivery. The peer saw the edit by sync. New proposals verified successfully in both directions. No actual account, service request logs, rollout or publication were involved.

The [fixture](../../../../test/packaged-account/mixed-maintenance.spec.ts) uses two separately packaged asset sets on one loopback origin and selects the second profile's assets before it starts enrollment. The initial harness stalled in enrollment before reaching history. Using the product gateway's forwarded-header allowlist and the visible Check again control let all three journeys finish. Both were changed together, so the result does not attribute that setup stall to one cause.

The released client came from the retained deployment package. The tested branch client used the source based on 605053c68 with the status and pacing changes of this series, with HISTORY_AUTO and resumable automatic local retention explicitly enabled in the packaged build. Normal build defaults were untouched. The ordinary small-account trips exercised manual snapshot commands. The scheduler threshold and the large history cases are separate evidence.

The final packaged rerun after the panel subscription, explicit receive retry and observer-isolation patches passed all three cases again (32.4, 29.0 and 33.3 s). It used the same published client, with the old service extracted from the specified commit. The candidate build included automatic service history in this test only.
