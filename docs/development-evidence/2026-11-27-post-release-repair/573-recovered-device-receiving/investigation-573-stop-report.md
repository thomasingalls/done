> Filed by the coordinating session on 2026-11-28. This is the building agent's hand-back for phase 573, unchanged below the line except that the paths of its probe now also exist in this record under `probe/` (the scratch copies can be cleared by a reboot). The agent was briefed to relabel a recovery marker's live baseline `recovery-checkpoint`, and to stop without building if that label reached anything stored, hashed, signed or sent. It stopped. The coordinating session then read `baselineScope` and its check in the code and the probe's log, and agrees with the finding; it ran nothing itself. Nothing was built and no product file changed.

---

# Phase 573: stopped before building. The relabel would break devices that have already recovered.

**Two of the brief's stop conditions are met, so I built nothing.** Question 1 is yes: the baseline kind goes into a hash that each device stores and checks against an HMAC. Question 4 cannot be shown. The opposite holds: a recovered device that has a stored local baseline would have that baseline refused once it is relabelled.

The worktree is unchanged: `git status` is clean at `f6142f6b1`. There is no record, no decisions entry and no backlog edit. No product file changed, so there are no sha256 values to report. I ran no unit, node or browser test and built no variants. I ran one probe from scratch, outside `test/`. No tool call was refused.

## Question 1: what depends on the kind (stop condition)

The label reaches:
- **A hash in each device's stored local baseline.**
- `baselineScope` (`src/crdt/localBaselineAuthority.ts:63-80`) digests `b.baseline`, which is the whole `{kind, id}`, together with `baselineHeads`.
- That digest is written into the local baseline's `authority` field (`src/crdt/localBaselineReplay.ts:591`). The payload is HMAC-authenticated.
- On every read it is compared: `b.authority !== (await baselineScope(c))` then `refuse('scope')` (`localBaselineReplay.ts:744-752`).
- **The resumable preparation context.** `preparationContext` (`src/crdt/retentionPreparationBinding.ts:43,50`) puts `baselineScope` and `b.baseline` inside an HMAC that is stored with the preparation data. A mismatch only marks it `'stale'` (`src/crdt/retentionPreparationStorage.ts:276-279`), so this one is harmless.
- **An in-memory pin** at `src/crdt/localBaselineReuse.ts:54`. It lasts one owner lifetime and is never persisted.

The label does not reach:
- **The wire.** No request carries it.
- **Inbound receipts.** They store `baseline.id` only (`src/crdt/accountInbound.ts:496, 675, 715`).
- **The history-install check and the history catalog request.** Both use the id only (`src/crdt/historyInstall.ts:118`, `src/crdt/accountReceive.ts:1805`).
- **Other verifier logic.** `captureContext` (`accountInbound.ts:158-173`) is the only place that reads the kind.

The live context does flow into that stored hash, for joined devices too:
- At startup: `inbound: b.base` (`src/crdt/joinedAccount.ts:~1151`).
- In the live receive owner: `initializeJoined` sets `base = {...v.base}` (`accountReceive.ts:635`), and the local-baseline closure passes `inbound: base` (`accountReceive.ts:513-535`).
- In-session membership changes keep `base.baseline` as it was (`accountReceive.ts:2672-2676, 2862`).

**What I ran.** One probe, `kind-scope.probe.test.ts`, under a scratch vitest config:
- It uses the repository's real `memberFixture` with real crypto.
- It prepares a local baseline under `content-checkpoint`, then replays the same stored bytes with only the kind changed to `recovery-checkpoint`. Both kinds are valid there: epoch 3, with history.
- Result: the stored `authority` is `efc9df47…` and equals the `content-checkpoint` scope; the `recovery-checkpoint` scope is `657bc9aa…`.
- The control replay under the same label passed. Under the new label: `LocalBaselineError: Local baseline refused: scope`. The test took 81 ms.
- Caveat: the fixture's installation is `'original'`, not `'joined'`. The digest includes the kind whatever the installation is.

Files:
- Probe: `/private/tmp/claude-502/-Users-thomasingalls-Code-done--claude-worktrees-l2-onboarding-863db1/a2cb3ea1-c2ed-4b47-b08f-dc5bb9d6e506/scratchpad/573b/probe/kind-scope.probe.test.ts`
- Config: `/private/tmp/claude-502/-Users-thomasingalls-Code-done--claude-worktrees-l2-onboarding-863db1/a2cb3ea1-c2ed-4b47-b08f-dc5bb9d6e506/scratchpad/573b/probe/vitest.probe.config.ts`
- Log: `/private/tmp/claude-502/-Users-thomasingalls-Code-done--claude-worktrees-l2-onboarding-863db1/a2cb3ea1-c2ed-4b47-b08f-dc5bb9d6e506/scratchpad/573b/probe/kind-scope.log`

**What the refusal does on a device** (read, not run):
1. Opening goes through `verifyCompleteLocalBaseline` (`src/crdt/contentStore.ts:454-515`, then `src/crdt/localBaselineShadow.ts:151-210`, whose comment reads "Persisted anchors are authoritative").
2. The error is rethrown at `contentStore.ts:586-592`.
3. A reduced device (counter v5) has deleted the rows before its cut, so there is nothing to fall back to.
4. So the device's writing would not load: worse than today's "Receiving: blocked".

## Question 4: devices already recovered in the field

The released build has local baselines on:
- `BASELINE_INSTALL=1`, `RETENTION=1`, `RETENTION_AUTO=1`. Sources: `docs/development-evidence/2026-11-27-release-repair-publication/record-evidence.py.txt` and its `candidate-build.json`; the default in `vite/accountRetentionFlags.ts`.
- A device builds its local baseline automatically at 1,024 physical records (`docs/account-local-retention-activation.md`).

So relabelling would refuse the stored baseline of any device with a recovery marker (v3) that has built one. That includes:
- (a) Devices recovered from a paired account (epoch 4 or later). They receive normally today, so they reduce normally.
- (b) Never-paired recoveries that followed the 571j run F workaround (added a device, reopened). They then pass at epoch 3 and can reduce under `content-checkpoint`.
- (c) Possibly never-paired recoveries that are still blocked:
- With no stored inbound receipts, ledger verification never calls `captureContext` (`src/crdt/inboundLedger.ts:930`).
- So reduction may still run on them. I did not establish whether it does on a blocked lane.

Whether any of the operator's devices is a recovered one is unknown; I touched no real account.

## Question 2: why each epoch rule exists

- **`content-checkpoint`.** Added 2026-10-07 in `684f4f067` as `a.tip !== 3`.
- At that point a content checkpoint came only from the add-a-device certification. Genesis is epoch 1, admission 2, certification 3, so a handoff baseline before epoch 3 cannot exist.
- `50ddd68fc` (2026-10-08) changed it to `a.tip < 3`, so that later membership epochs keep passing.
- **`recovery-checkpoint`.** Added 2026-10-09 in `730ecc0f7`.
- Recovery creates `p.epoch + 1` (`account-protocol/recoveryTransition.ts:228`), so epoch 2 is the earliest.
- That commit's doc text (`docs/account-history-management.md`) says the never-paired recovery walkthrough used it at epoch 2 for history replay.
- **History required for both.** Every kind other than genesis is only meaningful with an admission history: `captureContext` checks reader and publisher against it (`accountInbound.ts:174-186`).

## Question 3: where a recovery marker becomes an inbound context

- **`joinedContext`** (`src/crdt/joinedAccount.ts:594-684`, label at line 652). It is used by:
- opening and the live receive owner (above);
- `src/crdt/membershipSource.ts:129-156`, the history source and add-a-device source, which swaps in the installed membership's authority when there is one.
- **Rotation**, `src/crdt/accountRotation.ts:223-236`. It is also fixed to `content-checkpoint`, but its authority is the rotated epoch: 3 when rotating from 2. So it passes today.
- **Found, not traced:**
- `src/crdt/replacementSource.ts:103-155` labels a recovery reading `content-checkpoint` when building a replacement checkpoint.
- `src/crdt/historySource.ts:182-215` already uses `recovery-checkpoint` with id `recovery.head`, for history replay.
- **Broken today from epoch 2:** only receiving the device's own stream, per 571j. 571j's runs show adding a device works. Recovering again lands at epoch 3 or later.
- I ran none of these steps.

## Question 5: the id and heads

The verifier does not read the id or heads by kind: `captureContext` checks only the id's 32-byte hex form, and `inboundLedger.ts:319` looks up cuts by publisher. A recovery marker's id (`recoveryCheckpointDigest`, `joinedAccount.ts:130-135`) is stored in its receipts, so it must not change. It differs from history replay's `recovery.head`. The heads are `intent.heads`; replay uses `epoch.heads`, which are the same plus zero entries for the device's own stream and pending members (`recoveryTransition.ts:240-248`). Both id and heads also feed `baselineScope`, so they too must stay as they are.

## Options I see (mine; for the operator to decide)

1. **Relabel, and keep the local-baseline scope and preparation digests on the label the device stored.** This changes local-baseline verification code, which is more than relabelling. It needs its own review: the stored scope would no longer tell the two kinds apart for joined devices.
2. **Relabel, and accept that recovered devices with a stored local baseline stop opening** until they are recovered again or added again.
3. **571j's relaxation.** It leaves every stored digest unchanged, but it is the rule change the brief forbids, and it lets `content-checkpoint` at epoch 2 through for every joined device.

## Not established

- A whole-device open after relabelling. I only ran the probe at the replay layer.
- Whether reduction runs on a device whose receiving is blocked.
- How many devices in the field are recovered and reduced.
- How `replacementSource`'s contexts pass at epoch 2.

## For the security reviewer first, if this is built later

1. `baselineScope` (`localBaselineAuthority.ts:63-80`) and its check (`localBaselineReplay.ts:744`), and any compatibility mapping added there.
2. That `recovery-checkpoint` is set only from a v3 marker that has been verified (`joinedAccount.ts:630-652`), and that rotation (`accountRotation.ts:223-236`) and `replacementSource.ts:147-155` agree with it.
3. The two different ids for a recovery baseline (`joinedAccount.ts:130-149` against `historySource.ts:212-215`): harmless today only because no rule reads the id by kind.
