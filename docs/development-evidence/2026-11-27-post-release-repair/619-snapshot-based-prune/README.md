# Phase 619 — Automatic prune after snapshot admission

The November 27 ruling was “Yes, snapshot-based”. With the automatic controller present, the device whose signature the service accepted can prune after the second admitted snapshot. The same condition applies after a manually requested Verify. The ordinary packaged configuration keeps `VITE_ACCOUNT_HISTORY_AUTO` off. Manual maintenance on that configuration retains its existing behavior.

## What authorizes a prune

The owner preserves the admitting device’s existing encrypted attempt until the service confirms pruning the exact snapshot pair. The scheduler learns the latest checkpoint hash within that owner operation. Each attempted prune independently reads and authenticates the current catalog, both checkpoint admissions, their parent relation and the latest snapshot's install size. Each admission uses the membership at that checkpoint, including the existing single-member rule. The service applies its existing two-snapshot coverage cut and retains the acceptance proof. There is no per-device read frontier.

A competing verifier can sign the same checkpoint. Its signature cannot schedule a prune unless it matches the accepted admission. When the catalog has advanced, the scheduler reconciles the stale attempt against the signed latest checkpoint. A proposal pending above an unchanged pair can still proceed after the prune. A lost reply can repeat a service request for the same immutable pair. Clearing the saved admission uses the existing authenticated compare-and-replace and cold readback. After confirmation, reopening alone schedules no further prune for that pair. A device that missed the original admission with automation disabled acquires no new automatic obligation retroactively. All persistent fields and service requests already existed.

## Catch-up evidence

| Interleaving | Observation |
| --- | --- |
| Prune inside a live read | A signed read at cursor zero had already been constructed. Before the service answered it, two admissions and a prune retired position one. The response was unavailable and the saved reader stayed byte-for-byte at its previous state. On retry it installed snapshot two, read position three as its only suffix receipt and reproduced all three edits on a second cold replay. |
| Offline approved device across rotation and prune | In a three-device account A and B admitted two snapshots while C was offline. A removed B and rotated, pruned the old pair, then sent a generation-two suffix. C discovered and verified the new membership from its old head and opened the survivor wrap with its own private key. Its retained first-generation key opened the installed cut at position two. The rotated key opened position three. C verified the stored receipt and retained its independent local writing. |
| Snapshots on opposite sides of a rotation | The first snapshot covered a subsequently removed publisher’s accepted writing. The second used the new key. Prune retired the covered ciphertext and preserved the exact response and the survivor’s new-generation ciphertext. The old key failed to open the latest snapshot. The new key reopened the expected document. |

The first case drives the retained reader and its actual save and restart interface. The offline case drives the returning device’s authenticated discovery, wrap, install and receipt verification directly on the cold-replayed document. It does not time the editor or run a packaged-device walkthrough. All accounts and writing were generated. The service fixtures ran against disposable SQLite. The tests added no service logging.

## HIST-CANNOT-CATCH-UP design

The receiving device can show its last verified writing and keep the journal, source capsules and receipts when history recovery is blocked. Express the reason in the existing History or sync detail on that device. Do not infer that another device has missed a checkpoint from time elapsed or membership alone. A device that can establish locally it missed two snapshots can offer its device-management action without blocking pruning on peers.

1. Start with fresh authenticated membership and catalog data. Compare the local publisher prefixes with the signed cuts. After an unavailable page, leave its cursor unchanged and try the current installable snapshot. Retry ordinary connectivity, session and catalog races through their existing paths. A single unavailable response cannot prove the device has permanently fallen behind.
2. Verify the checkpoint admission under its original authority and open it with its certified generation key. For a missed rotation, verify the successor chain from retained authority and open the surviving credential’s wrap. A verified removal follows the detached-device path. Keep separately the reasons for an oversized install, an unavailable certified opener and a retired cut that the retained evidence cannot establish. Only report recovery blocked when the current authorized path has been checked. If evidence cannot distinguish a temporary failure, show the last known reason and allow retry.
3. For guided re-sync, preserve the current encrypted state and all locally durable unsent writing. Prepare an independently verified replacement view from the signed snapshot and its suffix. Reconcile local sources under the normal retry and admission rules. Require verification and cold readback of the result, including those local edits, before offering any switch away from the preserved copy. Keep the original when reconciliation or the cut proof is inconclusive. An independently usable export or preserved copy is needed before a person elects to detach or remove a device.
4. Closing or locking during recovery must leave the previous verified state openable. A later retry repeats the authority checks. This is a design for a future guided flow. UI wording, a destructive recovery action and rules for already-reduced inconclusive baselines have no approval here.

## Checks

135 focused Vitest checks passed across the scheduler and command composition. The single test that enables the experimental flag was excluded. Five generated scheduler/owner cases passed, as did four receive and rotation cases and three service prune/restart controls. The TypeScript build passed. Restoring the three production files from before phase 619 made both tested controls fail. The old owner lost its signed admission after verification and a losing verifier scheduled a prune after reconciling another actor’s successful admission.

- [Scheduler and owner tests](../../../../test/account-history/automation.test.mjs)
- [In-flight read and offline rotation cases](../../../../test/account-ceremony/content-transfer.test.mjs)
- [Existing prune and restart controls](../../../../test/account-history/pruning.test.mjs)
