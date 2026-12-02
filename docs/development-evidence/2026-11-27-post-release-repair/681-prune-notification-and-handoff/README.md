# Phase 681. The automatic prune’s own notification and release handoff

The phase 679 trial injected a scheduler hint after the retry floor. This follow-up connects the generated account’s scoped HTTP handler to a notification receiver. Every committed control notification requests an immediate normal scheduler recheck. The established back-off still applies. The fixture injects one independent wake 65 s after the original timeout if the result is still unknown. The handler and scheduler are real. The hook passes directly to the Worker’s equivalent hint method, without a WebSocket or browser.

## Result with the route hook attached

At 35,000 positions the service converted 34,999 rows. Its own prune generated **zero** control hints. The HTTP handler compares the checkpoint catalog before and after the operation. Retirement of covered delivery rows leaves that catalog equal. With no independent history wake, the 60-second retry floor passed without an inspection. History showed “Automatic history is waiting to check again.” A normal content-only notification would wake the receive lane, not History.

| Event | Seconds since opening the scheduler |
|---|---:|
| First signed prune | 10.165 |
| Client timeout | 20.165 |
| Service commit | 25.371 |
| Controlled independent recheck hint | 85.209 |
| Second signed prune, same admitted pair | 92.940 |
| Authenticated confirmation, saved attempt cleared | 100.577 |

Zero signatures overlapped an in-flight prune. Confirmation took 15.368 s after the external hint and 75.206 s after the commit. This does not promise a 75-second recovery on an idle device. An entirely quiet device has no time bound for showing confirmation under the existing event-driven policy. The completed service prune persists. [Measured trace](scheduler-route-hints.json).

The second request cannot overlap the first in this scenario: the first signed request has a 30-second lifetime and the scheduler waits at least 60 seconds after timeout before reinspection. The observation of zero overlap describes these trials. A deadline alone does not cancel CPU work in every conceivable service stall. The final transaction still checks expiry. No client or service retry rule changed.

## Checklist before full regression

| Item | Evidence and remaining boundary |
|---|---|
| D12, restart and prune | First publish and admit fit the scoped wait at 35,000 and the first prune fits its signed lifetime. The first subsequent mutation did a cold check. [672](../672-cold-census/README.md) |
| D12, size | 56,000 converted rows committed in a warm trial and 60,000 expired without converting any. Each attempt starts the conversion again. Decide whether this is an accepted first-release limit or whether the candidate requires bounded preparation and reuse before its atomic prune. The numbers are from generated data on one desktop. [678](../678-prune-capacity-and-reconciliation/README.md) |
| D6, D10, A16, D1 | Sole-producer proof and exact cancellation, bounded unlocked replay, no repeat reduction on unchanged inconclusive evidence, and the approved notices are implemented. [674](../674-sole-replay-discard/README.md), [675](../675-unlocked-exact-cut/README.md), [676](../676-reduced-source-retry/README.md), [677](../677-history-wording/README.md). |
| D4 | The normal threshold builds with the flag enabled and the isolated service/two-browser setup works. A complete automatic create, independent verify and prune cycle remains to be scored. [680](../680-automatic-history-lab-preflight/README.md) |
| A21, A4–A10, publication | Independent consolidated review, full candidate regressions, physical-device evidence and release handoff remain open. The ordinary build still requires explicit opt-in. |

### Scope of the replay ruling

An unlocked exact-cut operation retains its authenticated prefix in memory and restarts after close. Persisting a partial replay across close is on the post-release backlog. The approving device for a replacement calls the same repaired reader in `src/crdt/membershipSource.ts`. Fourteen focused membership source, replacement replay and reading checks passed. The 4,097-position run exercised checkpoint preparation/admission and recovery; it did not enroll a new device through the entire UI at that depth.

The first joining device can also save a tuple of ordinary inbound receipts while opening the certified editor. `src/account/contentReader.ts` enforces a 4,096-event bound there, and `src/crdt/joinedAccount.ts` enforces it again on cold parsing. The later-device reader has a corresponding aggregate bound in `src/crdt/membershipReading.ts`. An accepted history snapshot can supply a later starting point. Without one covering enough of the backlog, a fresh join can still reach this separate bound. This is a source trace, not an observed 4,097-event enrollment failure. Raising only the writer limit would produce a saved tuple the previous reader rejects. A separate investigation can test whether the ordinary receive owner can take over from a verified dependency-complete prefix before the tuple fills. No stored tuple or reader fence changed here.
