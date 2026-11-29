# Backlog changes from phase 581 (for the coordinating session to apply)

Section "Long text in one action" of `docs/product-backlog.md`.

## TEXT-CEILING: mark built

Replace the entry's text with:

- **TEXT-CEILING — built in phase 581 (not yet signed).** One new compose or paste carries at
  most 262,144 UTF-16 units (256 Ki units), down from 1,048,576, and over it the page says "That
  text is over 262,144 characters, too long for one action. Split it into smaller cards, or paste
  it into a card in parts." (sentence awaiting the operator's approval). Saved text and writing
  from another device are not bounded. Measured once in headless Chromium at the ceiling: 18.9 s
  single-byte, 30.9 s three-byte, both over the 15 s aimed at; the unit and number are the
  operator's to confirm (see TEXT-SAVE-COST). [Record](development-evidence/2026-11-27-post-release-repair/581-text-ceiling/README.md).

## TEXT-SAVE-COST: add the measurement at the new ceiling

Append to the entry:

  Phase 581 measured one compose of exactly 262,144 units once each in headless Chromium on the
  packaged build, one device, a loaded shared Mac: 18.9 s for single-byte text and 30.9 s for
  three-byte text (786,414 UTF-8 bytes). Both are over the 15 s TEXT-CEILING aimed at; a 256 KiB
  byte bound would allow 87,381 three-byte characters (not measured). A paste into a card at the
  ceiling, a phone, and the second device's receiving time are not measured. Nothing shows
  progress while it runs.

## TEXT-OTHER: add

Append to the entry:

  The sentence counts UTF-16 units as "characters": an emoji counts as two, so text full of emoji
  is refused below 262,144 visible characters. `src/editor/admittedText.ts` keeps its own
  1,048,576-unit insert bound with a developer message; that surface is used only by tests and
  browser harnesses, not by the app.
