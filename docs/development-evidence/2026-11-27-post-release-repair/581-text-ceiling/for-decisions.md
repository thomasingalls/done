# Decision entry from phase 581 (for the coordinating session to paste into `docs/decisions.md`)

### 2026-11-29 — One new compose or paste carries at most 262,144 UTF-16 units, with its own sentence (phase 581)

The operator decided on 2026-11-12 to lower the one-action text ceiling from 1,048,576 characters
to 256 KiB, for after the next release. Their words are not recorded verbatim: the decision is
recorded as paraphrase in the backlog's TEXT-CEILING and in the message of commit `422ff6c36`, and
is attributed here as the backlog records it. The release went out on 2026-11-27; the coordinating
session asked for this step on 2026-11-29. Its brief set the unit's default; the builder kept it.

A compose, or a paste or insert into a card or Goals, of more than 262,144 UTF-16 units is now
refused on the page before anything is queued (`MAX_ACTION_TEXT_UNITS` in `src/crdt/actionSize.ts`,
checked in `src/crdt/admittedWorkspace.ts` at `submit` and `text().input`). The unit stays UTF-16
units, as the bound has always counted, and 256 KiB is read as 256 × 1,024 of them; a byte bound
would change what the count means and is the operator's to choose (see the measurement below). The
refusal has its own sentence, pending the operator's approval: "That text is over 262,144
characters, too long for one action. Split it into smaller cards, or paste it into a card in
parts." The compose draft stays in its field; a refused paste leaves the card as it was. This
amends phase 548's "Say one sentence for every refusal" for this refusal only; every other
refusal keeps that sentence, including the 4 MiB queue-reservation guard, now reachable only by
commands without a text ceiling (a Goals copy of over about 2 MB, for example).

Only new actions on this device are bounded. Text already saved over the ceiling opens, shows,
edits and syncs; writing received from another device or an older build is accepted whatever its
size (both users are on the 2026-11-27 release, which allows 1,048,576). Nothing on the receive,
replay, reduction or import path reads the constant.

Measured once each in headless Chromium on the packaged build, one device, on a shared Mac: one
compose of exactly 262,144 single-byte characters saved in 18.9 s, and one of 262,144 units of
three-byte text (786,414 bytes) in 30.9 s. Both are over the 15 s the decision aimed at, three-byte
text about twice. A 256 KiB byte bound would allow 262,144 single-byte or 87,381 three-byte
characters. The unit and the number are left for the operator to confirm or change.

Not amended: the 16 KiB update limit and 1,000-unit slicing, Undo and Redo (TEXT-REDO), the
Goals limits (TEXT-GOALS-COPY), the 4 MiB reservation guard and its sentence, the developer-only
bound in `src/editor/admittedText.ts`. No stored format, wire message, service route or account
service change. [Phase 581 record](development-evidence/2026-11-27-post-release-repair/581-text-ceiling/README.md).
