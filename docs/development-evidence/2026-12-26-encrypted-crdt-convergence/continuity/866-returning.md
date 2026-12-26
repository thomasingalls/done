# Phase 866 · A returning device with an offline dependent edit

**On a reduced store, a valid deletion of A removed the returning device's unrelated B. It happened both when the deletion arrived later and when the snapshot already contained it.** In the latter case the unreduced owner also reopened without B, read-only. The effect survived cold reopen and appeared in the exported text. The generated originals remained on disk.

26 December 2026 · patch 0267 · [returning device](returning.mjs) · [embedded deletion](embedded.mjs) · [later delivery output](returning.txt) · [embedded output](embedded.txt) · [checkpoint setup](865-snapshot.md).

This is a controlled collision at one Yjs coordinate, with valid credentials and a non-forking service history. There is no estimate of real-world collision frequency. No real device or user data was used.

## Setup and controls

The producer creates A at writer 73, clock 0. While the first signed position remains readable, make four client images. Each starts from the same generated joined workspace. In each, a new writer 91 saves `!` immediately after its own first letter, offline. The test saves and closes the owner with those sources still unallocated. There is no command left only in the UI queue.

| Image | What the dependent edit actually followed | Independent check against the producer's first original |
| --- | --- | --- |
| Observed | A received through the peer's signed position 1 | Match |
| Recreated | Independently typed A at 73:0, with byte-identical update | Different occurrence under the conservative test definition |
| Conflicting | Independently typed B at 73:0 | Different creation and content |
| Distinct | Independently typed B at 74:0 | Still local. The accepted history lacks its parent. |

The exclamation frames in the first three images are byte-identical. The fourth differs. The [observer](../offline/basis.mjs) uses a known peer occurrence or a specific local capture and offset. The independent test knows position 1 from before pruning. It supplies **no such information** to the installer. Removing the parent leaves the observer pending. All four associations were reconstructible before installation after reducing these particular images, from either a still-retained peer tip or an unallocated local source plus the child. That is a narrower case than [a parent behind the frontier](864-reduction.md).

After snapshot 2 and a real service prune, restore each image twice. One arm retains its original rows. The other performs a physical reduction before installing the snapshot, reopens and checks the actual retained inputs. Both start installation with the same local writing. The app's existing comparator is also run separately on the reduced document and the re-opened snapshot as two saved observations. This independent verdict never changes control flow. It sees a proved conflict in both B-at-73 cases. All six reduced controls are covered.

## What was displayed and exported

Each table cell shows just the opening letters. The tests compare the entire text, including the original handoff and a trailing period unique to snapshot 2. A right arrow means the second publisher's signed deletion arrived **after** installation and a cold reopen. In the last two columns the producer's second position already deleted A, so the snapshot alone carries the effect. The two schedules use separately generated accounts.

| Before return | Later deletion, ordinary | Later deletion, reduced | Embedded, ordinary | Embedded, reduced |
| --- | --- | --- | --- | --- |
| Observed A! | A! → ! | A! → ! | ! | ! |
| Recreated A! | A! → ! | A! → ! | ! | ! |
| Conflicting B! | B! read-only, no later read | B! → **!** | **!** read-only | **!** |
| Distinct B! | AB! → B! | AB! → B! | B! | B! |

- All 14 successful installations yielded the same live and cold text. Their summed receive positions reached 2 on installation, then 3 where the later read ran. None of those owners had pending Yjs updates or an identity conflict status when checked. A distinct writer protected the independent B on all four paths.
- In both ordinary conflict arms the durable append had already completed when the writable owner retired. The instrumented promotion site was never reached. A new owner opened read-only. With the embedded deletion, that view had already lost B. The outbound keys and values were unchanged from the saved image. The test also generated a nonempty export archive. Read-only and retained evidence do not imply that export recovers the earlier text.
- On both reduced conflict arms the exact B and exclamation source bytes and capture IDs remained in the baseline. Attempting the next reduction returned an error with `coverage-identity-conflict`. Reopen confirmed revision 1 and the same displayed writing. The error stops a subsequent deletion of evidence. It comes too late to preserve the earlier view.
- The probe checked the exported `master.md` entry against the editor at the observation points. It did not use an export as an oracle for original authorship, extract an archive manually or attempt a repair.

The test deliberately asserts these outcomes as characterization of this revision. A repair should replace the affected assertions with preservation expectations. A green run reproduces the defect.

## Why the checks differ

[Ordinary verification](../../../../src/crdt/accountReceive.ts) maintains an [identity proof](../../../../src/crdt/ordinaryIdentity.ts). A checkpoint is a combined observation. The later contradiction here could not be assigned to a single publisher by that proof. The storage write preceded the owner's post-commit check. Reopening reconstructed the [read-only view](../../../../src/crdt/readOnlyAccountWorkspace.ts) from the now saved updates.

When replaying a reduced store the owner clears the ordinary index and uses [baseline verification](../../../../src/crdt/localBaselineReplay.ts) and its [incremental path](../../../../src/crdt/localBaselineReuse.ts). These paths still authenticate the records and check coverage. Applying an overlapping item to a document that already has that clock can leave the document unchanged. That check alone cannot show that A and B make the same claim. A subsequent deletion addresses only the clock. [Retention](../../../../src/crdt/retentionCoverage.ts) separately compares original claims, including installed history. This explains how the next reduction could detect the contradiction despite the immediately preceding successful open.

The separate [identity comparison](../../../../src/crdt/identityCoverage.ts) of the two unmerged documents caught the contradiction before the test called the installer. This is a feasibility observation for these inputs. It does not show that comparing two snapshots alone covers every carrier, erasure, pending frame or lifecycle boundary. In particular it accepted the independently recreated A. That case has equal content and a different local origin. Its interpretation remains a product choice.

## Reproduce

Use the [phase 864 setup](864-reduction.md). Run each case separately from the repository root. Each takes about ten seconds here.

```sh
p=docs/development-evidence/2026-12-26-encrypted-crdt-convergence/continuity
CUT_CASE=returning node --import "./$p/hooks.mjs" --test --test-name-pattern='^creation across cuts$' test/account-ceremony/content-transfer.test.mjs
CUT_CASE=embedded node --import "./$p/hooks.mjs" --test --test-name-pattern='^creation across cuts$' test/account-ceremony/content-transfer.test.mjs
```

The early diagnostic expected the ordinary installer to return a result and assumed a writable document on reopen. Both assumptions failed. An exploratory run with background sync still enabled had an ineligible reduction on the received-parent control. Its cause was not established. The recorded runs hold the automatic scheduler offline using the fixture's manual gate and call real owner operations in a specified order. They do not measure scheduling or predict how often this interleaving occurs. The two transcripts omit the host-localStorage warning.
