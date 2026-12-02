# Phase 566 — Check history says how much the latest verified snapshot needs to install, against the limit

A workspace whose document state passes about 1.33 MiB can no longer get a service history snapshot (HIST-INSTALL-LIMIT): installing one takes about three times the document's size, and devices running this build install at most 4 MiB (`HISTORY_INSTALL_LIMIT`). Until this phase the History maintenance view showed a size only in a refusal, after the limit was already passed, although every Check history already computed the latest verified snapshot's install bytes and discarded them while they were within the limit.

The coordinating session asked the operator, verbatim:

> "Add a line to Check history showing snapshot size against its limit?"

The operator answered, verbatim:

> "go ahead"

Those are the operator's only words on this phase. The coordinating session set the draft sentence, the honesty rules, the rule that a malformed size is dropped at the Worker boundary, "no new request, download or replay", display only, and the tests asked for. Every other choice below is this agent's and is listed under "Decided without asking".

**Base:** `60413e4c89fe6e673a248828ab111ec94f5a8861` (main after PR 66; tree `81cdb141cebd60dc8b74fad4fdf847ab201d885e`), branch `claude/history-size-and-sending`, worktree `l2-onboarding-863db1`. Nothing was staged, committed or pushed.

**Display only.** No stored format, wire format, service message, limit or scheduling change. No existing sentence is reworded. Nothing decides anything from the new figure.

## What the view now says

### Product strings added

One sentence, appended after the existing sentences of the status paragraph (after the positions sentence), when the status reports a latest verified snapshot that devices running this version can install:

- `The latest verified snapshot needs {size} to install on a device; this version installs snapshots of up to {limit}.`
  - `{limit}`: `4.0 MiB` (`HISTORY_INSTALL_LIMIT`, 4,194,304 bytes), from the status.
  - `{size}`, one of:
    - `{n} MiB`, to one decimal, as the existing refusal sentences print sizes;
    - `less than 0.1 MiB`, when the figure would read `0.0 MiB` (below 52,429 bytes);
    - `just under {limit}`, when the figure would read the same as the limit but is below it (from 4,141,876 bytes to 4,194,303);
    - `exactly {limit}`, at the limit (4,194,304 bytes, still installable).
- Past three quarters of the limit (more than 3,145,728 bytes), the same sentence is followed by:
  `Past that size, no new snapshot could be made, so older service history could not be removed. Your writing would not be affected.`

Examples, each asserted word for word:

| Install bytes | The view says |
|---:|---|
| 2,491 (the real fixture's first snapshot, in the real-path case) | The latest verified snapshot needs less than 0.1 MiB to install on a device; this version installs snapshots of up to 4.0 MiB. |
| 1,258,291 | The latest verified snapshot needs 1.2 MiB to install on a device; this version installs snapshots of up to 4.0 MiB. |
| 3,145,728 | The latest verified snapshot needs 3.0 MiB to install on a device; this version installs snapshots of up to 4.0 MiB. |
| 3,145,729 | The latest verified snapshot needs 3.0 MiB to install on a device; this version installs snapshots of up to 4.0 MiB. Past that size, no new snapshot could be made, so older service history could not be removed. Your writing would not be affected. |
| 4,141,875 | … needs 3.9 MiB … Past that size, … |
| 4,141,876 to 4,194,303 | … needs just under 4.0 MiB … Past that size, … |
| 4,194,304 | … needs exactly 4.0 MiB … Past that size, … |
| 4,194,305 or more | no size sentence: the existing refusal, unchanged ("The latest verified snapshot is too large for devices to install (just over 4.0 MiB; …") |

A full status after Check history, for example: "Verified snapshot 3 is saved. The service has accepted 12 positions (uploads from your devices) since the last verified snapshot. The latest verified snapshot needs 1.2 MiB to install on a device; this version installs snapshots of up to 4.0 MiB."

### When it appears and when it does not

- It appears on the statuses that already carry the positions sentence: Check history, and a Discard that ends by describing the state again (a saved snapshot that was blocked, superseded or stale, or a cancellation kept for later). Both already read the latest verified snapshot.
- Nothing new appears when there is no verified snapshot.
- Nothing new appears beside any too-large refusal: when the latest snapshot is too large, the maintenance path reports the refusal and no size; when another device's pending snapshot is too large, the status carries both, and the view shows the refusal only.
- Create, Verify, Resume and Prune results are unchanged and show no size (see "Decided without asking").
- The figure is the latest verified snapshot's. The sentence says so and claims nothing about the workspace as it is now.

## What is unchanged

- Every existing sentence, including the four too-large refusals and the three positions tiers (existing exact assertions pass unchanged).
- The actions offered (asserted: the same buttons with and without the size).
- No new request, download or replay: Check history makes the same two reads, `read:latest` and `read:pending`, and nothing is prepared or admitted for it (asserted through the real path).
- Automatic maintenance: its scheduler keeps only `sequence`, `pending`, `canDiscard` and `pruned` of each status (`capture` in `src/account/automaticHistoryMaintenance.ts`), so it never holds or acts on the size.
- The session bridge still refuses a malformed `tooLarge`, `positions` or `replay` (phase 544 and 547 rules).
- When a pending snapshot is too large, the latest snapshot's install bytes are now computed too (before, the expression stopped at the pending refusal). That is one more pure computation on a checkpoint already read and verified, with no I/O. When the latest snapshot is within the limit, its install bytes are computed once, as before.

## Where the status travels

Found by following every use of `HistoryMaintenanceStatus` and how `AccountHistory` gets `run` (`Menu.tsx` mounts it with `devices.history` from the window session's ports):

1. `runHistoryMaintenance` (`src/account/historyMaintenance.ts`, `describe`) produces `latestSize` in the Worker. `historyOwner.ts`, `accountReceive.ts` (`devices.history`, `runHistory`) pass the result through unchanged.
2. Worker to page: `executeAccountSessionCommand` returns it over the Worker channel (structured clone); on the page, `createWindowAccountSession`'s `devices.history` admits it through `history()` in `src/crdt/accountSessionBridge.ts`. This is the only copier on the way to `AccountHistory`.
3. `captureAccountSessionState` → `automatic()` → `history()` admits it the same way, but automatic maintenance never carries it (point above).

### Optional field

`HistoryMaintenanceStatus.latestSize?: HistorySnapshotSize`, `{ needed, allowed }`: install bytes per `historyInstallBytes`, and `HISTORY_INSTALL_LIMIT`. Reported only when `needed <= allowed`.

The bridge admits it through `snapshotSize`: a plain object with exactly `needed` and `allowed` as data properties, both non-negative safe integers, and `needed <= allowed`; it is copied and frozen. Anything else is dropped and the status arrives without it, so the page shows no size sentence. This follows phase 543's rule for presentation details (dropped, not refused), not phase 544's rule for `tooLarge` (refused), by the coordinating session's direction. An accessor property named `latestSize` on the status object itself still refuses the whole status, as for every field, since the generic field check runs first; structured cloning cannot produce one.

## The change

- **`src/account/historyMaintenance.ts`**: `HistorySnapshotSize`; `historySnapshotSize(checkpoint)`, null exactly when `historySnapshotTooLarge` is not; `describe` reports `latestSize` for a latest snapshot within the limit and computes the latest refusal only when there is no size.
- **`src/crdt/accountSessionBridge.ts`**: `snapshotSize` and the optional `latestSize` in `history()`.
- **`src/ui/AccountHistory.tsx`**: `historySnapshotSizeMessage`; `historyStatusMessage` appends it last, never beside `tooLarge`.

## Tests

Five new cases. Each was shown failing against deliberately wrong variants of the product code and passing as built: 24 variants, each applied to one product file, run against that file's test file, then restored with the file's sha256 checked ([mutations.json](./mutations.json), driver [mutations.py.txt](./mutations.py.txt)). Every variant failed at least one new case, and every new case was failed by at least one variant. The producer variants ran only this phase's case in `client.test.mjs` (`--test-name-pattern=phase 566`, about 6 s instead of 25 s), to keep runs short beside another agent's timed runs; the whole file ran as built before and after.

| Case | File | Rule | Failed by |
|---|---|---|---|
| says the latest verified snapshot's install size against the limit, and past three quarters only what would happen | `test/accountHistory.test.tsx` | far under; small, on both sides of 0.05 MiB; three quarters on both sides; where rounding meets the limit on both sides and one byte under it; exactly at the limit | U1–U7 |
| adds the size after the existing sentences, and never without a verified snapshot or beside a refusal | `test/accountHistory.test.tsx` | reading order; beside another device's pending snapshot; no verified snapshot: the existing sentence only; just over: the existing refusal word for word; a pending too-large refusal beside a latest snapshot within the limit: refusal only | U7–U10 |
| shows the size in the status after Check history and offers the same actions | `test/accountHistory.test.tsx` | rendered status paragraph; same buttons; only `inspect` sent | U4, U5, U7, U9, U10 |
| carries the latest verified snapshot's install size to the page, and drops a malformed one so no size is shown | `test/accountSessionBridge.test.ts` | kept, copied and frozen; exactly at its limit kept; 15 malformed values (negative, fraction, NaN, string, negative limit, unsafe integer, past its limit, extra key, missing key, accessor, null prototype, array, string, null, undefined) dropped with the rest of the status intact, both in `captureAccountSessionState` and through the command the page sends | B1–B7 |
| checking history reports the latest verified snapshot's install size against the limit, from what it already read, and none past the limit | `test/account-history/client.test.mjs` | the real maintenance path against the real service and real checkpoints: no size before any snapshot; after a real first snapshot, `latestSize` equals `historyInstallBytes` of the stored checkpoint (2,491 bytes) and `allowed` equals `HISTORY_INSTALL_LIMIT`; only `read:latest` and `read:pending` sent, nothing prepared or admitted; the largest installable snapshot (within 3 bytes of the limit) reported exactly; one character more reported as the existing refusal with no size | M1–M7 |

| Variant | File | What | New cases failed |
|---|---|---|---|
| U1 | `src/ui/AccountHistory.tsx` | no "just under": a figure that rounds to the limit's reads as the limit | size sentence |
| U2 | same | no "exactly": at the limit reads "just under" | size sentence |
| U3 | same | the close-to-the-limit sentence from three quarters inclusive | size sentence |
| U4 | same | the close-to-the-limit sentence one byte late | size sentence, rendered |
| U5 | same | no close-to-the-limit sentence | size sentence, rendered |
| U6 | same | a small snapshot reads "0.0 MiB" | size sentence |
| U7 | same | the sentence names the workspace instead of the latest verified snapshot | size sentence, composition, rendered |
| U8 | same | the size shown beside a too-large refusal | composition |
| U9 | same | the size placed before the positions sentence | composition, rendered |
| U10 | same | the size never shown in the status | composition, rendered |
| B1 | `src/crdt/accountSessionBridge.ts` | `latestSize` not admitted: the whole status refused | bridge |
| B2 | same | a malformed size refuses the whole status instead of being dropped | bridge |
| B3 | same | the size copied and frozen but not checked | bridge |
| B4 | same | a size past its limit admitted | bridge |
| B5 | same | the size neither copied nor frozen | bridge |
| B6 | same | only the type of each figure checked | bridge |
| B7 | same | any object admitted: extra fields, accessors, other prototypes | bridge |
| M1 | `src/account/historyMaintenance.ts` | the size never reported | real path |
| M2 | same | the plaintext reported instead of the install bytes (148 for 2,491) | real path |
| M3 | same | the size also reported past the limit, beside the refusal | real path |
| M4 | same | the size reported in place of the refusal | real path |
| M5 | same | a decimal 4 MB reported as the limit | real path |
| M6 | same | a size reported when there is no verified snapshot | real path |
| M7 | same | checking history reads the latest snapshot again to report its size | real path |

B3 was first written as "passed through unchanged", which the copy assertion caught before the malformed values; it was sharpened to the variant above and rerun alone. The recorded entry is the rerun.

No existing assertion was changed. The case denominator assertions in `test/release-validation/general-tests.test.mjs` (title and count) and `generated-tests.test.mjs` move from 3,134 to 3,137 for the three new cases in the reviewed file `test/accountHistory.test.tsx`.

## Runs

| Command | Result |
|---|---|
| `pnpm exec vitest run` on the six unit files that import a touched module directly, or through `accountWorkerOwner` ([list](./unit-neighbours-files.txt)) | 6 files, 60 passed: `accountHistory` 10, `accountSessionBridge` 16, `automaticServiceHistory` 16, `historyInstallBound` 3, `retentionSliceBudget` 12, `accountWorkerOwnerEntry` 3 ([log](./unit-neighbours.log.gz)); at the base the five direct importers gave 53 passed |
| `node --test --test-timeout=120000 test/account-history/client.test.mjs` | 15 passed, as built before and after the variants (14 at the base) |
| the mutation driver, two full passes and the B3 rerun | as built 10, 16, 15 and 1 passed; all 24 variants failed at least one new case; every file restored with its hash checked |
| `pnpm exec tsc -b --noEmit --force` | exit 0 |
| `pnpm exec oxfmt --check` and `pnpm exec oxlint --react-plugin` on the eight changed source and test files | pass (`oxfmt` first reflowed two of the new test cases); lint pass |
| `node scripts/account-crypto-prep/run.mjs --record`, then `pnpm account:crypto-prep` | recorded; 6 passed |
| `node scripts/release-validation/check.mjs --record` and `plan.mjs --record`, recorded again after the denominator edits, then both without `--record` | passed; 1,138 obligations, 561 unresolved; plan exit 0 |
| `pnpm validation:inventory` | 10 passed |
| CI's release execution adapter files (`node --test --test-concurrency=2 …`, as in `ci.yml`) | 178 passed, including the 3,137-case denominator |
| the ten contract checks, `vectors:check` to `wasm:verify` | all exit 0 |
| `pnpm build` and `pnpm trace:check` | run last, after these records; results in the hand-back |

**Overlap with another test process.** Another agent ran timed Vitest measurements (`scripts/performance/ledger-bound`) in a different worktree throughout this phase, as a series of runs. Its processes were running at the start of: the first run of the two changed unit files, the typecheck, every run of both mutation passes and the B3 rerun (five processes each time, recorded per run in `mutations.json`), and the adapter run; they were running at the end of the first `client.test.mjs` run and of the neighbour run, which started with none. The census, inventory, plan and contract-check runs were not logged individually; the other agent's runs were active at 19:55, 19:59 and 20:02, around them. The neighbour run was repeated once with a verbose reporter to count cases per file (60 passed again), which added about two minutes of load. These results are pass or fail and no test timeout was reached; the other agent's timings may have been perturbed.

**Not run for this phase:** the full unit suite, the browser suites, and the other `test/account-history` node files (`race`, `refusals`, `replay-bound`, `cache-scope`, …). Those compare only projections of a status (`pending`, `saved`, `canDiscard`, `positions`), never a whole status, so an added optional field cannot change their results; that is a reading of the code, not a run.

## Bookkeeping

See [evidence.json](./evidence.json) for the figures.
- **Runtime census** (`run.mjs --record`), after review of the three changed sources: exactly their three hashes moved. No source, label, template, group or entrypoint was added or removed: 527 sources, 201 labels or templates, 36 groups, 15 manual entrypoints.
- **Planning inventory** (`check.mjs --record`): declarations `test/accountHistory.test.tsx` 7 to 10, `test/accountSessionBridge.test.ts` 15 to 16, `test/account-history/client.test.mjs` 13 to 14; test files 774 and required 768, unchanged; file hashes for those three and the two denominator files.
- **Manifest** (`plan.mjs --record`): obligations 1,138, unresolved 561, unchanged; the `accountHistory` stage expects 10 cases.
- **Denominator:** 3,134 to 3,137 in `general-tests.test.mjs` (title and count) and `generated-tests.test.mjs`. Reviewed Vitest files 124, general stages 309, reviewed Vitest stages 143, unchanged.
- **Construction registry:** unchanged.
- `docs/decisions.md`: a 2026-11-27 entry for phase 566.
- `docs/product-backlog.md`: HIST-INSTALL-LIMIT says the size is now shown and what remains.
- `docs/progress.md` and `docs/completed.md` are left to the coordinating session.

## Decided without asking

- **A close-to-the-limit sentence, past three quarters**, as the positions sentence warns past three quarters of its bound. The figures alone do not say what the limit means; this says only what would happen past it, in the phase 547 sentence's own terms, with no advice (nothing on a device shrinks a snapshot) and no alarm words. Unlike the positions warning it says nothing like "make one soon", since there is nothing to make.
- **"just under", "exactly" and "less than 0.1 MiB"** for the three figures one decimal place cannot say honestly: one that rounds to the limit while below it, one at the limit, and one that rounds to zero. The real fixture's first snapshot (2,491 bytes) reads "less than 0.1 MiB"; small workspaces are the common case.
- **Placed last**, after the positions sentence, so no existing sentence moves.
- **Shown where positions are shown** (Check history and a Discard that re-describes), not after Prune, Create, Verify or Resume. The prune path also computes the latest snapshot's install bytes (to refuse pruning past a too-large one); adding the size to the prune result is one line, left out to keep this phase to Check history as asked. After pruning, Check history shows it.
- **The maintenance path reports `latestSize` whenever the latest snapshot is within the limit**, even when another device's pending snapshot is too large; the view, not the producer, keeps it from being shown beside the refusal.
- **A size past its limit is malformed at the bridge** and dropped, so the page can never print a size sentence for a snapshot that is too large.
- **The real-path case lives in `test/account-history/client.test.mjs`**, the existing home of phase 544's real-path cases, because it runs the real service and real checkpoints. Of the Vitest fixtures named in the brief, `test/historyInstallBound.test.ts` creates real checkpoints but has no service to sign the catalog pages the maintenance path verifies, and `test/accountHistory.test.tsx` has no checkpoints. That file is run by hand, not by CI's unit step; the Vitest cases cover the message, the view and the boundary.
- **The field name `latestSize`**, so that it reads as the latest snapshot's wherever it travels.

## Limits

- The figure is the latest verified snapshot's. A workspace that grew past the limit since then shows the last snapshot's size until creating a snapshot is refused, and the close-to-the-limit sentence cannot appear before a snapshot near the limit exists.
- The limit itself is unchanged; HIST-INSTALL-LIMIT stays open.
- Not seen in the packaged application or a browser; the rendered case uses the component in jsdom.
- The full unit suite was not run.

## At review

The coordinating session read the three product diffs and the new cases on 2026-11-27 and ran the following on the final tree, on this Mac. Where a figure here differs from one above, this one stands.

- **Its own controls,** four wrong variants, each applied to one product file and restored with the file's hash checked:

  | Variant | File | Result |
  |---|---|---|
  | the size reported is the pending snapshot's when one is waiting for verification | `historyMaintenance.ts` | no case failed as delivered; the added real-path case now fails |
  | a snapshot exactly at the limit gets neither a size nor a refusal (`>=` for `>` in `historySnapshotSize`) | `historyMaintenance.ts` | no case failed as delivered; the second added real-path case now fails |
  | the size sentence is shown beside a too-large refusal | `AccountHistory.tsx` | the composition case fails |
  | the bridge copies the two figures swapped | `accountSessionBridge.ts` | the bridge case fails |

- **Two cases added** to `test/account-history/client.test.mjs`, which now has 17. No product code changed for either: the code was right and untested.
  - *the size reported is the latest verified snapshot's, not that of a larger snapshot waiting for verification*. A snapshot 300,000 characters larger, still installable, waits for verification; Check history reports the verified snapshot's install bytes.
  - *a latest snapshot that needs exactly the limit is installable: its size is reported and nothing is refused*. The first review left this open, because the delivered case's largest installable snapshot is a byte under the limit: install bytes move in steps of three, and with a one-digit sequence number this fixture cannot land on 4,194,304. The operator asked whether it merited a little work. It did: the tenth snapshot of a chain has one more digit and lands exactly on the limit. The case asserts its install bytes equal `HISTORY_INSTALL_LIMIT`, that its size is reported and that nothing is refused. It also pins the same boundary for the refusal, which no earlier case reached.
- **Unit files.** The six files that import a touched module: 60 passed. `node --test test/account-history/client.test.mjs`: 17 passed, in about 28 s.
- **Where the real-path cases run.** `test/account-history/client.test.mjs` is a planning obligation of release validation, which is paused, and hosted CI's steps do not name it; it was run by hand here. The same is true of phase 544's real-path cases in that file.
- **Figures at review.** `test/account-history/client.test.mjs`: 16 declarations as the inventory counts them. The case denominator stays at 3,137, since that file is not a reviewed Vitest selection.
- **Overlap.** A second agent of the coordinating session was taking timed measurements in another worktree during these runs. These results are pass or fail only.
- **Not repeated:** the agent's 24 variants.
- **Not run:** the full unit suite, any browser suite, and the change in a browser or the packaged application.
- **The wording** was put to the operator before the commit, with the three-quarter sentence, "just under", "exactly" and "less than 0.1 MiB" named as the agent's additions. The operator answered "this is all fine, text-wise".
- `docs/progress.md`: the seat document now covers PR 66's merge, this phase and the start of the sending investigation.
- **Run last,** after these record edits and required before the commit: formatting and lint on the changed files, typecheck, build, the contract checks, the release inventory and plan, the release adapters, the crypto-prep check and the trace check.
