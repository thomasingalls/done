# Phase 581: one new compose or paste carries at most 262,144 UTF-16 units

Base `06e26af1d` (phase 578). The working copy was created at `60413e4c8` (main) and switched to
`06e26af1d` on the coordinating session's instruction before any work. Nothing committed.

## The decision this builds

The operator decided on 2026-11-12 to lower the one-action text ceiling from 1,048,576 characters
to 256 KiB, for after the next release. `docs/decisions.md` has no entry with their words: the
decision is recorded only as paraphrase, in the backlog's TEXT-CEILING and in the message of
commit `422ff6c36`. It is attributed here as the backlog records it, with no quotation.

## What changed

- `src/crdt/actionSize.ts:21` `MAX_ACTION_TEXT_UNITS` is `256 * 1024` (was `1024 * 1024`).
  `:23` adds `OVER_TEXT_CEILING_MESSAGE`. `:13` `ActionTooLarge` takes an optional message; with
  none it keeps the earlier sentence.
- `src/crdt/admittedWorkspace.ts:722` (compose, in `submit`) and `:1072` (paste or insert, in
  `text().input`) throw `ActionTooLarge(OVER_TEXT_CEILING_MESSAGE)`. Both run on the page before
  anything is queued. The 4 MiB reservation guard (`:733`) is unchanged and keeps the earlier
  sentence.
- `src/ui/workspaceUi.tsx:170` shows the error's own message for an `ActionTooLarge` from a
  command, instead of one fixed sentence. The editor already showed `error.message`
  (`src/editor/admittedEditor.ts:41`), unchanged.

**Unit.** 262,144 UTF-16 units: the brief's default, the unit the bound has always counted
(`String.length`), and 256 KiB read as 256 × 1,024 of them. A byte bound would change what the
number means; that is the operator's choice (see the measurement).

**Only new actions on this device.** The constant is read only by those two checks and by
`workspaceUi.tsx` and `admittedEditor.ts` (which import the sentences, not the number). Nothing on
the receive, replay (`prepareWorkspace` re-prepares queued intents with no ceiling), reduction or
import path imports `actionSize.ts`. The Worker bundles contain the module, but no Worker code calls
the workspace's `command` or `text().input`; they prepare intent bytes the page queued.

## The sentence (new product text, for the operator's approval)

"That text is over 262,144 characters, too long for one action. Split it into smaller cards, or
paste it into a card in parts."

- Shows in the workspace status line when a composed card is over the ceiling: the draft stays in
  the compose field, editable (seen in the browser run).
- Shows beside a card's or Goals' editor when a paste or typed insert is over the ceiling: the
  card keeps its text; the pasted text stays on the clipboard.
- "Characters" means UTF-16 units: an emoji counts as two. The earlier sentence ("That text is too
  long for one action. …") is unchanged everywhere else.

## The wait at the ceiling (one run each)

Headless Chromium, packaged build, one device, a fresh generated account per case, timed from Enter
until the compose field cleared and "Waiting to save…" was gone, as phase 548 timed its cards.
Shared Mac, load 3.6 to 5.2. [Raw](./browser-runs.txt), [spec](./browser-spec.ts.txt).

| Card | UTF-8 bytes | Saved after | Against the 15 s aim |
|---|---|---|---|
| 262,144 single-byte | 262,144 | 18.9 s | about a quarter over |
| 262,144 units, three-byte | 786,414 | 30.9 s | about twice |

**For the operator.** Both are over the 15 s the decision aimed at; three-byte text about twice.
A 256 KiB byte bound (262,144 UTF-8 bytes) would allow 262,144 single-byte characters (18.9 s,
measured) or 87,381 three-byte characters (not measured). Neither the unit nor the number was
changed. For comparison only (different build and two devices): phase 548 saved 200,000
single-byte characters in 14.5 s.

The first attempt's timings were lost: both saves finished, then the spec waited for a status line
the page shows only when it has something to say. The read was fixed and the run repeated once.

## Tests (each with the wrong variant it catches)

`test/oversizedActions.test.ts`, on the reference, local-snapshots and account-text preparations;
the ceiling and both sentences are literals, so a build still on the old values fails.

| Test (line) | What it trips | Variant caught |
|---|---|---|
| ceiling is 262,144 (524) | the constant | V1 old constant |
| one unit over refused, compose, Goals paste, card paste (528) | 262,145 units, and a surrogate pair across the boundary; projection, disk, journal and outgoing feed unchanged; queue active | V1, V2 no bound on insert, V3 refusal saves a prefix, V6 code points, V9 sentence |
| earlier sentence for an input the queue could never hold (554) | a Goals copy of 2.1 MB, which has no text ceiling | V10 guard says the new sentence, V11 guard removed |
| exactly 262,144 save whole and reopen whole (573) | compose and Goals paste ending on a surrogate pair at the last unit | V7 `>=` |
| saved text over the ceiling opens, shows, edits and syncs (600) | a stored 1,048,576-unit card and 262,145-unit Goals; edits reach a second device | V4 bound on receive, V5 bound when shown |
| received action over the ceiling accepted whole (631) | a 1,048,576-unit card written by another writer, one update | V4 |

`test/oversizedActionsUi.test.tsx`:

| Test (line) | What it trips | Variant caught |
|---|---|---|
| over the text ceiling: draft kept, exact sentence (105 loop) | the page's status line | V8 fixed earlier sentence |
| queue could never hold: earlier sentence (105 loop) | the default refusal keeps its sentence | V9 |
| paste over the ceiling beside the editor (147) | the paste handler's refusal, exact sentence, editor text kept | V12 editor shows earlier sentence |

All 12 variants were caught ([variants.json](./variants.json), [script](./variants.py.txt)), each
against only the file or files covering its product file.

The old case composing 700,000 three-byte characters now meets the text ceiling first, so it was
changed to a Goals copy of the same text, which keeps the reservation guard covered.

## What ran

- `pnpm exec vitest run test/oversizedActions.test.ts test/oversizedActionsUi.test.tsx`: 305
  passed, 63 s, at the final code. These are the files that name the constant or the sentence.
- `pnpm typecheck`; `oxfmt --check` and `oxlint` on the five changed files: pass.
- `pnpm build`, then the browser spec above under the shared lock (two attempts, see above).
- No node test asserts the ceiling or either sentence, so none ran. No existing browser spec covers
  oversized actions (`text-admission.spec.ts` covers Undo across received edits), so none ran.

## Decided without asking

- The unit (the brief's default) and the sentence's wording (the earlier reader's draft, kept).
- The ceiling sentence is a literal with the number written out, not built from the constant; the
  tests pin both, so a change to one alone fails.

## Found and left

- `src/editor/admittedText.ts:320` keeps its own 1,048,576-unit insert bound with a developer
  message. That surface is used only by `test/admittedText.test.ts` and two browser harnesses
  (`test/editor-admission/browser.mjs`, `test/pending-projection/browser.mjs`), not by the app.

## Not established

- The wait on a phone, on a second device receiving the card, or for a paste into a card (the
  browser run timed compose only). One run each on a loaded machine.
- Whether 262,144 units is the number the operator wants, given the measurement.

## At review

By the coordinating session, 2026-11-29. The sentence, the unit and the number all await the operator.

**Read.** The product diff (three files, about thirty lines) and the two places the ceiling is checked. The ceiling is read only on the page, before anything is queued; nothing on the receive, replay, reduction or import path imports `actionSize.ts`; the queue-reservation guard keeps the earlier sentence.

**Own wrong variants.** Three (X1 to X3), written from the code before reading the builder's script (`review-controls.py.txt`, `review-controls.json`): a compose measured in UTF-8 bytes; a paste or insert measured in UTF-8 bytes; a ceiling of 256,000. The delivered unit files caught all three.

**Merged** into the main working copy on top of phases 579 and 582, which were not in the builder's copy. The diff applied unchanged and the five files' hashes are the hand-back's (`review-sha.txt`).

**Run again,** on the merged code: the two unit files, 305 passed.

**Timed again, at three sizes,** because the builder's two figures were taken while other builders' tests were running (load 3.6 to 5.2) and the operator has to choose a number. One compose each on the packaged build of the merged code, headless Chromium, one device, a fresh generated account per case, under the shared lock with nothing else running (`review-timing-spec.ts.txt`, `review-timing-rows.jsonl`, `review-timing-run.log`):

| Characters (UTF-16 units) | Single-byte text | Three-byte text | Load while timed |
|---|---|---|---|
| 262,144 | 18.9 s | 29.7 s | 4.1; 3.6 |
| 200,000 | 11.2 s | 17.4 s | 3.2; 3.3 |
| 160,000 | 7.5 s | 11.1 s | 3.0; 2.8 |

The builder's figures at 262,144, under load: 18.9 s and 30.9 s.

**Bookkeeping at review.** The runtime census was recorded again (532 sources, three with new hashes, none with a domain label or cryptographic call of its own changed). The inventory still has 787 test files, 781 required; the plan 1,151 obligations, 574 unresolved. The first run of the nine checks failed in the adapter tests: the two oversized-action files are in the reviewed general-test selection, the phase adds 15 cases to them, and the recorded case count had to move from 3,137 to 3,152 (`test/release-validation/general-tests.test.mjs` and `generated-tests.test.mjs`). The count was corrected and the checks run again, when all nine passed on the tree as saved.

**Not run again:** the builder's twelve variants. No node file ran for this phase, and no existing browser file covers oversized actions. The full unit suite runs once before merge, by the operator's decision.

**For the operator.**

1. **The number and the unit.** As built, one save at the ceiling takes 18.9 s for single-byte text and 29.7 s for three-byte text on a quiet desktop; the decision aimed at about 15 s. Of the sizes timed, the largest whose slower case is within 15 s is 160,000 (11.1 s). The three sizes fit the square of the length closely; by that fit, about 185,000 characters would put three-byte text at 15 s and about 231,000 single-byte text (estimates, not runs). A bound in UTF-8 bytes would limit three-byte text to a third as many characters and leave single-byte text where it is. Keeping 262,144, lowering the number, or counting bytes is the operator's choice; it is one constant (`MAX_ACTION_TEXT_UNITS`) and the number in the sentence. These are single runs on one desktop; a phone will be slower.
2. **The sentence:** "That text is over 262,144 characters, too long for one action. Split it into smaller cards, or paste it into a card in parts." It counts UTF-16 units as characters, so an emoji counts as two.
3. **Your 2026-11-12 decision is recorded only as a paraphrase** (the backlog and one commit message), so this phase attributes it that way.
4. Not measured: a paste into an existing card at the ceiling, a phone, and how long the other device takes to receive such a card.

**Files added at review:** `review-sha.txt`, `review-controls.py.txt`, `review-controls.json`, `review-controls.log`, `review-timing-spec.ts.txt`, `review-timing-rows.jsonl`, `review-timing-run.log`, `review-timing-status.txt`. `for-decisions.md` and `for-backlog.md` are kept as the builder wrote them; their text is merged into `docs/decisions.md` and `docs/product-backlog.md`.
