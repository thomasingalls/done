# Can we preserve the local branch before installing a signed snapshot?

**Yes in the generated collisions, provided the comparison still describes the page's writing at commit and a refusal prevents dependent delivery.** A single check in the installer failed both tests in isolation.

26 December 2026 · branch `codex/encrypted-crdt-convergence` · base `85d057d436bc06320a89a832acafa85e34152283` · patches 0268–0271. Test-only. No format, migration, production code, policy or deployment change.

| Investigation | Result |
| --- | --- |
| [867 · Before reservation](867-comparison.md) | 4 conflicts plus 4 cold retries left the stores unchanged. 12 other returns installed. |
| [868 · Typing after a clean check](868-typing.md) | 6 changed attempts deferred. Fresh comparisons blocked 4 conflicting returns and accepted 2 independent ones. Removing either safeguard reproduced the wrong deletion. |
| [869 · Previous installations](869-replacement.md) | 3 conflicts retained snapshot and position 1. All 3 controls advanced. Already affected views stayed affected. |
| [870 · Ordinary delivery after refusal](870-sweep.md) | With fallthrough, a different publisher's deletion removed B in 4 of 4 selected schedules. A separate experimental stop prevented all four. |

## Requirements supported by the experiments

1. Compare individual claims before the first reservation. Include the authenticated local baseline, retained originals, physical suffix, installed history and the unmerged candidate. Check the prior inputs separately so an old dispute is not blamed on a new checkpoint. The ordinary append index agreed here. The reduced path needs equivalent evidence. The two-document comparison from [866](../continuity/866-returning.md) remains a useful control.
2. Keep the comparison bound to the exact candidate, authority, previous installation and local inputs. While holding the page's real queue head after earlier input is durable, validate that the basis has not changed. Discard stale preparation, release the queue and compare again outside. Preserve independent authority, cut, witness, transaction, readback and publication checks. A successful comparison grants no authority.
3. Distinguish no work, stale preparation, a known conflicting candidate and a prior dispute. A new check must precede further potentially dependent delivery after invalidation. Do not equate rejecting the checkpoint with rejecting all its effects. A page from another publisher can independently carry them.
4. Preserve a safe earlier projection for the person, including export and unchanged positions. These experiments show prevention before acceptance. They do not recover already affected writing.

## What remains open

The next decision concerns what to do when the device knows there is a contradiction but cannot identify which subsequent updates depend on it. A conservative hold keeps the demonstrated dependency out at the cost of delaying other peers. Selective continuation needs evidence that the next page is independent. A volatile hold alone cannot guarantee protection after restart. Before implementing, test returning without the offending snapshot, a later replacement cut, a delayed or unavailable catalog and a reader that encounters the deletion first. Keep sending, automatic maintenance, the existing signed-fork rule and recovery of locally retained originals in scope for that decision.

The experiments deliberately force writer reuse. They give no incidence estimate. They cannot distinguish two independently recreated byte-identical originals, restore missing associations or prove safety for every Yjs type. The [format question](../offline/README.md) remains separate. These page-only probes do not establish production cost or a Worker implementation.

## Evidence scope

Seven focused Chromium cases exercised generated credentials, actual signed decisions and fake IndexedDB. Each section gives the command and output. All assertions passed, including negative controls that deliberately reproduce bad outcomes. Outputs omit only Node's two-line host localStorage warning. Existing experiments, application and service files are unchanged.
