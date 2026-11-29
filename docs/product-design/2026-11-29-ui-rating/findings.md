# Findings

Every finding from the 2026-11-29 review of `main` at `60413e4c8`. Ids are `<reviewer>-<n>`.
Severity: critical blocks or misleads; major hurts the everyday path or fails accessibility; minor is a
visible rough edge; nit is polish. Kind: defect, gap, polish, or decision (it touches something the operator
recorded). Size: S under half a day, M up to two days. "Plan" is the item in [README.md](README.md) section 5
that closes it. Measurements were taken against the running development build in headless Chromium unless
stated; code references are to that commit. Where a finding was re-tested in the second round, its last
line gives the verdict, the statement as corrected, and what the proposed change must not break.

## The day view and the core loop · 6.5

The structure, card typography, dark-theme parity, 44 px touch hit areas and the type-and-Enter path are
sound and consistent in all six profiles, which keeps this above 6. It is not 7 because the rough edges
sit on the everyday path: the main Done control is 11 px text at 3.49:1 with no emphasis, a full Next
refuses silently, Remove has no undo in view, phone cards are more than half controls, and action
labels, section headings and helper text all fail AA contrast. The stale banner, first-run note and
button focus rings still look default.

Keep:

- Card typography: first line 17px/550 at 16.79:1 over a dimmer body, static render matching the editor,
  identical in every profile (src/styles/cards.css:186-219; the 'Draft the Q1 plan outline' card in
  wide-light/10 and narrow-light/11).
- Recording by keyboard: the compose fields are plain textareas, present even when a collection is
  empty; Enter submits, the field clears and keeps focus (src/ui/Compose.tsx:28-76; measured live:
  activeElement stays TEXTAREA.compose-field, value empty).
- Touch hit areas on cards: every card action and the grip measure 44 px tall on Pixel 7 and 360 px, and
  label ink lines up with the card text (src/styles/cards.css:239-240, 298-302).
- The cap is shown before it is hit: an n/3 count on the Next heading that turns accent at 3/3 with
  aria-label '3 of 3', and the app refuses rather than rearranges (src/ui/Collection.tsx:197-208).
- Day navigation is short and reversible: one click on a sidebar day or a peek, Alt+Up/Down, and t back
  to today all worked live; the peek keeps focus so repeated steps need no re-aiming; the header stays
  pinned.
- Reordering: visible grip, the dragged card lifts with a shadow and accent border, and Arrow keys on
  the grip move the card while focus stays on it (measured live; src/ui/Card.tsx:439-459,
  src/styles/cards.css:172-180).

### day-1 · Done on a Next card is 11 px faint text, identical to every other action

major · defect · S · plan 3.1 · Card action row, all widths, both themes

- Measured: Live computed style: 11px, weight 400, #8b877f on #fdfcfa = 3.49:1 (dark #6f6c67 on #16161a
  = 3.45:1); AA needs 4.5:1. Box 46.3x28 px at 1440, 46.3x44 px on Pixel 7. Later and Done for now share
  the exact style. The card title is 17px/550 at 16.79:1.
- Effect: The control the README calls the main gesture is the smallest, faintest text on the card and
  looks the same as Later or Duplicate. People read three to five grey words to find it; low-vision
  users may not see it.
- Change: In Collection.tsx mark Done on Next cards as primary; in cards.css style
  .card-action[data-primary] with --color-text, weight 550 and a resting 1px --color-border outline,
  always first. Raise every .card-action label to 0.8125rem in --color-context-dim (5.15:1 light, 5.84:1
  dark). Keep the existing hover treatment.
- Code: `src/styles/cards.css:250-264`, `src/ui/Collection.tsx:114-146`, `README.md:3-4`

### day-2 · Remove looks like every other action and nothing on the day view undoes it

major · gap · M · plan 3.2 · After Remove and after Done, Scheduled and unlocked Done cards

- Measured: Live: after Remove, focus is on body, no status node appears, cards go 3 to 2; Cmd/Ctrl+Z
  leaves 2; Menu > Data > Undo restores it (2 clicks at 1440, 3 taps on Pixel 7). After Remove or Done
  the next card's same button sits under the unmoved pointer. Card transition duration is 0s.
  .card-action-danger exists in CSS but is never applied.
- Effect: A card vanishes instantly with no confirmation and no way back in sight; Undo is filed under
  Data in the menu. A double tap removes or completes two cards, because the next card slides under the
  finger.
- Change: After Remove, leave a quiet line where the card was: 'Removed "title". Undo', wired to
  execute({ kind: 'undo' }), cleared after about 8 s or the next action. Bind Cmd/Ctrl+Z outside editors
  in App.tsx. Apply the unused .card-action-danger class to Remove and separate it from Duplicate. Add a
  150 ms collapse so the next card does not jump under the pointer.
- Code: `src/ui/Collection.tsx:119-123`, `src/ui/Card.tsx:473-487`, `src/styles/cards.css:304-306`,
  `src/ui/Menu.tsx:406-420`, `src/ui/App.tsx:325-333`
- Second round: narrowed (S5). After Remove there is no acknowledgement and no undo control on the day
  view, and Cmd/Ctrl+Z outside an editor does not undo it. Workspace undo is in Menu, Data and the Goals
  '…' menu, and also on Cmd/Ctrl+Z whenever the caret is in Goals or an open card. Fix check: A
  Cmd/Ctrl+Z branch in src/ui/App.tsx before line 325 matches admittedEditor.ts:73, breaks no test, and
  must preventDefault and skip inputs and textareas. A 'Removed · Undo' line calling
  execute({kind:'undo'}) undoes the latest action, not this removal: show it only while snapshot.undo is
  unchanged. docs/PRD.md:441-447 records where Undo lives, so that line is the owner's decision.
  .card-action-danger (cards.css:304) has only a hover rule, so applying it changes nothing at rest.

### day-3 · Nothing explains a refusal when Next is full

major · gap · S · plan 3.3 · Next cap at 3/3: Scheduled and unlocked Done cards

- Measured: Live: the disabled Next label is 11px at 40% opacity = 1.54:1 (1.55:1 dark); its title is
  still 'Move to Next'; tapping it on Pixel 7 changed nothing and created no status or alert node. The
  only cap signal is the 12px count turning #b4552a (4.79:1).
- Effect: With three items in Next, every Next button is a pale grey word that does nothing. Nothing
  says why, or that moving one out with Later makes room. On a phone there is not even a tooltip.
- Change: Keep refusing. Swap disabled for aria-disabled on Next when full so a press is heard. Set its
  hint and label to 'Next is full (3 of 3). Move one to Later first.' On a press, pulse the Next heading
  and say that sentence in a polite live region. Show the word 'Full' beside 3/3 in Collection.tsx.
- Code: `src/ui/Collection.tsx:152-157`, `src/ui/Collection.tsx:197-208`, `src/styles/cards.css:77-79`,
  `src/styles/cards.css:266-269`
- Second round: confirmed (S7). With three cards in Next, every Next action on Scheduled and unlocked
  Done cards is a disabled button still titled 'Move to Next'; pressing it changes nothing and says
  nothing. The only cue is the 3/3 count turning accent-coloured. Fix check: Do not change the
  accessible name when full: test/geometry/task-ux.spec.ts:68-70 finds 'Move to Next: …' by exact name
  and expects toBeDisabled. aria-disabled passes that check, but cards.css:260-269 keys hover and
  opacity on :disabled and onClick must then refuse. Simpler: keep disabled, change only title, and add
  aria-describedby to a visible 'Full' beside the count in Collection.tsx:204, as a sibling, because
  test/geometry/cards.spec.ts:166 expects .collection-count to read exactly '3/3'.

### day-4 · On phones the action row is over half of a card, and wraps to two rows at 360 px

major · defect · M · plan 3.4 · Card density on Pixel 7 and 360x640

- Measured: Pixel 7 one-line card: 97.2 px tall, text 27.2 px (28%), action row 52 px (53%). At 360 px a
  one-line Scheduled card is 145.2 px with a 100 px action block (69%); Remove wraps alone. Desktop:
  82.4 px, row 37.2 px (45%). Cards fully visible on the first screen: 6 at 1440x900, 5 on Pixel 7, 3 at
  360x640.
- Effect: A phone screen shows three to five items, and most of each card is a row of grey words. On a
  small phone every Scheduled card carries two rows of controls, with Remove alone on its own line.
- Change: Under pointer: coarse, keep the one-gesture moves PRD §4.2 requires visible (Done, Later, Done
  for now; Done and Next on Scheduled) and put Tomorrow, Duplicate and Remove behind one 44 px 'More'
  menu. Let the 44 px hit areas overlap the card's bottom padding so the row costs about 32 px. Test at
  320 px so the row never wraps.
- Code: `src/styles/cards.css:225-241`, `src/styles/cards.css:298-302`

### day-5 · Keyboard: 16 Tabs to the first Done, focus dropped afterwards, two different focus rings

major · defect · M · plan 3.2 · Day view keyboard path

- Measured: From a fresh load at 1440: 14 Tabs to the first Next card, 16 to its Done, 38 to 'What got
  done?' (17, 19 and 41 in the phone layout). Order is surface, grip, Done although the grip is drawn
  last. After Enter on Done, activeElement is body. Action ring is the browser default 'auto 1px
  rgb(0,95,204)'; the card ring is 2px accent around the text area only (52% of card height). d, x and
  Delete on a focused card do nothing. By pointer the five everyday tasks are one tap each plus typing.
- Effect: The PRD calls desktop keyboard-first, but finishing an item takes sixteen Tab presses and then
  the focus mark vanishes. A focused card looks like a text box inside a card, and buttons get a blue
  ring from another palette.
- Change: Add one shell.css rule: button:focus-visible gets 2px --color-accent, offset 2px. Move the
  card ring to .card:has(> .card-surface:focus-visible). Render the grip after the action buttons. After
  Done, Later or Remove, focus the following card's surface, or the compose field if none. With a card
  focused and not editing, accept d for Done and l for Later; n focuses 'What got done?'.
- Code: `src/ui/Card.tsx:364-368`, `src/ui/Card.tsx:435-461`, `src/styles/cards.css:195-199`,
  `src/ui/App.tsx:325-333`, `src/styles/reset.css:33-40`
- Second round: confirmed (K3). Confirmed. After keyboard Done, Later, Next, Tomorrow or Remove, focus
  is on body; in Chromium the next Tab still continues at the following card. Card actions, the grip and
  the day peeks show the browser ring, not the 2px accent ring. Done is Tab 15 with one Next card and 16
  with two or more. Fix check: Ring: add :where(button):focus-visible to the reset layer so existing
  app-layer rings still win; .day-peek needs a negative offset because the viewport edge clips it. Do
  not render the grip after the actions: card-focus.spec.ts:99-100 expects Shift+Tab from the compose
  field to reach Remove. Refocus the next static surface only for keyboard clicks (event.detail 0) and
  never through autoFocusAt, which opens the editor (PRD lines 680-682). Letter keys are the owner's
  call.

### day-6 · Stale banner: 'To master', 11 px buttons, three rows on a phone, shown on every day

major · defect · S · plan 3.8 · Stale-Next banner, all widths

- Measured: Height 58.6 px at 1440 (text wraps to 2 lines in a 190 px box); 91 px at 1000, 412 and 360
  wide (10.8% and 14.2% of the phone viewport). Show wraps alone at 412; To master and Show wrap at 360.
  Buttons 11px at 3.2:1 on the surface colour (3.17:1 dark), 24.4 px tall on touch because
  --card-control-size is undefined outside .card.
- Effect: Most mornings start with a grey strip whose actions are tiny, low-contrast words. 'To master'
  names what the app calls Goals everywhere else. The strip also shows on the stale day itself, where
  Show does nothing, and on frozen days.
- Change: Reword to '1 unfinished Next item from yesterday, freezes in 2 days' with buttons 'Move to
  today's Scheduled', 'Move to Goals', 'Show'. Stack text then one button row at narrow; one row at
  wide. Give the buttons their own class: 0.8125rem, --color-text-dim, 1px border, 2.75rem tall on
  coarse pointers. Hide Show when the viewed date is the stale day.
- Code: `src/ui/StaleBanner.tsx:38-72`, `src/styles/shell.css:1326-1342`,
  `src/styles/cards.css:250-258`, `src/ui/App.tsx:480-481`

### day-7 · Section headings, counts, helper copy and breadcrumbs sit at 3.49:1; Next cards look the same as Scheduled

major · defect · S · plan 3.6 · Hierarchy between Next, Done and Scheduled

- Measured: Live: headings and the 0/3 count are 12px/600 uppercase #8b877f = 3.49:1; empty-state copy
  13px = 3.49:1 (dark 3.45:1). The card breadcrumb is 12px in the same token (code).
  --color-context-dim, already defined, gives 5.15:1 light and 5.84:1 dark. Card border against the page
  is 1.32:1; Next and Scheduled cards share every style.
- Effect: The three section names, the cap count and the helper sentences are the faintest text on the
  page and fail AA. After scrolling, only a 12 px grey label says whether these are the three Next items
  or the Scheduled tail.
- Change: Point .collection-heading, .collection-count, .collection-empty and .card-goals-context at
  --color-context-dim. Give the Next heading --color-text at 0.8125rem, and give Next cards one quiet
  distinction, for example a 2px --color-accent-dim inline-start edge. Leave Scheduled cards as they
  are.
- Code: `src/styles/cards.css:60-84`, `src/styles/cards.css:143-152`, `src/styles/cards.css:201-208`,
  `src/styles/theme.css:16-17`, `src/styles/theme.css:41-42`

### day-8 · Compose fields sit at the foot while new cards arrive at the top

major · decision · S · plan 3.5 · Done and Scheduled quick entry, phone and half-width

- Measured: Live with 3 Next, 3 Done, 3 Scheduled short cards: 'What got done?' ends 72 px below the
  fold on Pixel 7, 353 px at 360x640, 22 px at 1000x800, 0 at 1440x900. 'What's scheduled?' needs 515,
  940, 421 and 267 px of scroll. The added card lands at the top of its list, about 350 px above the
  field.
- Effect: On a phone, recording something unplanned starts with a scroll past everything already
  recorded, and the scroll grows as the day fills. The new card appears at the far end of the list from
  where it was typed.
- Change: Question for the owner: PRD §4.2 puts the fields at the foot; §4.1 later moved arrivals to the
  top. Would you (a) move each field directly under its heading, so entry and arrival are adjacent and
  Done's field is on the first phone screen, or (b) keep the foot and pin Done's field above the bottom
  peek on narrow? (a) gives up the log-grows-downward feel.
- Code: `src/ui/Collection.tsx:261-269`
- Recorded decision: docs/PRD.md §4.2 table lines 417-418 (compose field at the foot); §4.1 lines
  373-375 (arrivals at the top)

### day-9 · Add button is small, sits low and drops focus on touch; the field's focus state is a 1 px tint

minor · defect · S · plan 3.5 · Compose fields in Done and Scheduled

- Measured: Field 45.2 px tall; Add 48.5x30.8 px on every pointer, bottom-aligned so its centre is 7 px
  below the field's. Disabled Add is 1.92:1 (2.15:1 dark). Focused border #d9a68b is 2.09:1 on the page
  and 1.58:1 against the resting border; outline is none. After pressing Add, activeElement is body;
  after Enter it stays in the field.
- Effect: The touch route to submit is a 31 px tall button that looks misaligned and is nearly invisible
  until text is typed. It closes the keyboard after each entry, so adding three things means re-tapping
  the field each time.
- Change: In cards.css set .compose to align-items: stretch, give .compose-submit min-block-size 2.75rem
  under pointer: coarse and --color-text when enabled, and add a 2px --color-accent outline on
  .compose-field:focus-visible. In Compose.tsx keep a ref to the textarea and refocus it after an
  accepted submit. Position the 'Waiting to save…' status so it cannot squeeze the field.
- Code: `src/styles/cards.css:310-351`, `src/ui/Compose.tsx:28-41`, `src/ui/Compose.tsx:78-86`

### day-10 · First-run note and empty states: default-looking box, a dead button at desktop widths, writable-day copy on frozen days

minor · defect · S · plan 3.7 · Onboarding note and collection empty states

- Measured: The note's border is --color-text-faint (#8b877f), the darkest outline on the page (cards
  use #e0ddd6). Its two buttons are borderless 13px text, 28.8 px tall on touch. Clicking Open Goals at
  1440 left focus on the button and the layout unchanged (same code path at 1000). A frozen empty day
  shows '0/3' and 'The three most important things to focus on next.'
- Effect: A first-time visitor's eye lands on a plain outlined box with two unstyled words, and at
  desktop widths 'Open Goals' appears to do nothing. Next's empty line never says how an item gets
  there. A frozen day still invites focus.
- Change: Restyle .onboarding-note on --color-surface without the heavy border, with one bordered
  primary button and a text Dismiss, 44 px on coarse pointers. At wide and medium make the button focus
  the Goals editor. Change Next's empty line to 'Pick up to three from Goals or Scheduled.' On frozen
  days show 'Nothing recorded' and hide the count.
- Code: `src/ui/DayPanel.tsx:206-214`, `src/styles/cards.css:85-102`, `src/ui/Collection.tsx:210-217`,
  `src/ui/App.tsx:372-376`

### day-11 · 'Tomorrow' means the day after the one on screen; one destination is called Later, Scheduled and Scheduled today

minor · defect · S · plan 3.9 · Action names across cards, Goals footer, Unfiled and the banner

- Measured: Code: Tomorrow moves the card to addDays(date, 1) of the viewed day, so on yesterday's page
  it moves it to today. 'Done for now' carries the hint 'Done for now' (label repeated). The same
  destination is 'Later' on cards, 'Scheduled' in Goals and Unfiled, 'Scheduled today' in the banner.
  Hints exist only as title tooltips (measured in the live DOM).
- Effect: On any day but today, Tomorrow does not mean tomorrow. 'Done for now' and 'Later' have to be
  learned by trying them, and on touch there is no tooltip. One destination has three names.
- Change: Label the Scheduled move 'Next day' when the viewed date is not today. Give Done for now the
  hint 'Log progress in Done and keep the item in Scheduled'. Question for the owner on Later, which PRD
  §4.2 uses: keep the short verb, or say 'Scheduled' everywhere so the button names the section it
  fills?
- Code: `src/ui/Collection.tsx:134-146`, `src/ui/Collection.tsx:158-167`,
  `src/ui/StaleBanner.tsx:58-67`, `src/ui/UnfiledPanel.tsx:46-48`
- Recorded decision: docs/PRD.md §4.2 lines 424-436 name Later and Done for now; the Tomorrow label and
  the hints are not recorded

### day-12 · Day peeks are 12 px unlabelled slivers that show clipped fragments

minor · decision · S · plan 3.10 · Neighbouring-day peeks above and below the panel

- Measured: Live: 12 px of each neighbour shows at 45% opacity; the click target is 20 px tall (WCAG
  2.5.8 asks for 24 px), and on a phone the lower one is the bottom 20 px of the screen. Hover changes
  only the cursor. Keyboard focus draws the default blue ring around the strip. The accessible name is
  'Go to Yesterday'; nothing visible names the day.
- Effect: The strips read as the cut-off edge of another box, sometimes with a sliced text field inside,
  not as yesterday and tomorrow. Nothing invites a click, and on a phone the lower one sits in the
  system gesture area.
- Change: Question for the owner: PRD §4.5 specifies faded edges, and its diagram labels them. Would you
  raise --peek-height to 1.5rem, print the neighbour's short date centred in the strip at 0.6875rem in
  --color-context-dim, hide the neighbour's body inside the peek, and add a hover tint? It costs 24 px
  of day height.
- Code: `src/styles/tokens.css:43-49`, `src/styles/shell.css:339-382`, `src/ui/DayPlane.tsx:124-139`
- Recorded decision: docs/PRD.md §4.5 'Wide — three panels' (faded, rounded, dimmed panel edges);
  src/styles/tokens.css:43-49

### day-13 · Day header: the date is quieter than a card title, today is not marked, Frozen looks like a button

minor · polish · S · plan 3.7 · Panel header on today, another day and a frozen day

- Measured: Live: title 15px/600 while card titles are 17px/550. Today button 49.8x24 px with 12px text
  on every pointer; menu trigger 32x32 px on touch; the Goals trigger is 44 px. Frozen badge 54.3x24 px,
  12px at 3.2:1 (3.17:1 dark), a span whose explanation is a title tooltip. The header on today never
  shows the word Today.
- Effect: The day's own heading is quieter than the cards under it, and the only sign that a page is
  today is a missing button. Frozen is a grey pill beside two real buttons, explained by a hover tooltip
  touch and keyboard users never see.
- Change: Set .panel-title to 1.0625rem and append a dim 'Today', 'Yesterday' or 'Tomorrow' from
  relativeDay. Give .panel-action and .menu-trigger min-block-size 2.75rem under pointer: coarse. Draw
  Frozen without a pill, in --color-context-dim, and put 'Read-only: more than three days old' as
  visible text in the day body.
- Code: `src/ui/DayPanel.tsx:166-189`, `src/styles/shell.css:401-409`, `src/styles/shell.css:531-557`,
  `src/styles/shell.css:690-698`

### day-14 · A resting Done card's only control, Unlock, is at 1.42:1

minor · decision · S · plan 3.12 · Done cards at rest, touch especially

- Measured: Live: at 33% opacity the title is 2.07:1 (2.65:1 dark) and Unlock and the grip are 1.42:1 in
  both themes. On touch there is no hover, so they stay at that level until tapped.
- Effect: What got done is hard to re-read the same day, and on a phone the way to change a Done card is
  a label most people will not see. In dark mode the Done section nearly disappears.
- Change: Question for the owner: PRD §4.3 sets 33%. Would dimming by colour instead of opacity keep the
  intent? Title in --color-text-faint, Unlock and grip in --color-context-dim, border unchanged. Done
  still recedes behind Next, but the text clears 3:1 and the control clears 4.5:1.
- Code: `src/styles/cards.css:154-162`, `src/ui/Card.tsx:463-472`
- Recorded decision: docs/PRD.md §4.3 (Done cards rest at 33% opacity; a locked Done card shows only
  Unlock)

## Goals and the editor · 6.5

The desktop reading and writing surface is strong: line boxes are stable, cards match their editor
geometrically, and gentle context is legible. It is not 7 because everyday actions are rough: ticking a
checkbox shows raw syntax, a transfer gives no confirmation, list numerals and checkbox outlines fail
contrast, and on phones lines rewrap under the caret, lists lose their indent and controls are 24 to 32
px. It is not 6 because nothing looks unstyled or broken, the line-height rule held on every line I
measured at desktop width, and the breadcrumb, outline and menu model is coherent.

Keep:

- Line height never changes when syntax reveals: 0 px difference between caret-off and caret-on for all
  31 non-blank lines of a test document at 1440 (headings 1 to 4, tasks, nested bullets, quote, fenced
  code, rule, links). Comes from src/editor/livePreview.ts emitting marks unconditionally and
  src/styles/markdown.css keeping inline font-size at 1em; the rule is drawn as a background
  (markdown.css:105).
- Static card and mounted card editor share geometry exactly: 0 px difference in line tops and heights
  across 4 markdown cards, 20 lines (heading, task, quote, code, lists), because
  src/editor/staticRender.ts walks the same decoration set as the editor.
- Gentle context is legible and calm: dimmed text measures 4.72:1 in light and 5.37:1 in dark on the
  Goals surface, changes colour only, never reflows, keeps the caret line and selection clear, and
  returns to normal contrast when the caret is off screen (src/editor/gentleContext.ts,
  markdown.css:21).
- Per-crumb menus and the '...' menu have a complete keyboard model: first row focused on open, arrows,
  Home and End move, Escape returns focus to the trigger, and menus close on a document change
  (src/ui/GoalsNavigation.tsx:149, src/ui/GoalsActionsMenu.tsx:41). The breadcrumb follows scroll rather
  than the caret and the outline marks the current location.
- Base typography: 17 px system sans at 1.6 line height with a 40rem measure gives 80 characters per
  line at 1440 and 74 at 1000; quote, fenced code and rule read as blocks; the accent caret and warm
  palette are restrained (src/styles/tokens.css:17-26, src/editor/theme.ts:51-62).
- Transfer rules are sound: Move returns to Copy after one use, blank lines disable all destinations,
  the Next cap is enforced before the click, and cards carry their heading path such as 'Work > Release
  0.2' (src/ui/Goals.tsx:90-98, 141).

### goals-1 · Clicking a task checkbox shows raw `- [x]` instead of a ticked box; in a card it only opens the editor

major · defect · M · plan 1.12 · Goals editor and cards, all widths

- Measured: Playwright at 1440x900 and Pixel 7: caret on line 1, click the centre of the first box. Line
  5 becomes '- [x] ...', caret line goes 1 to 5, rendered boxes 5 to 4. Entering a task line moves its
  text 12.28 px (unchecked) or 16.42 px (checked). Static card: clicking the box sets data-editing=true
  and the text stays '- [ ] a task inside'.
- Effect: Ticking a task never shows the tick: the box you clicked turns into grey `- [x]` characters
  and the line slides right. In a card the box has a pointer cursor, but clicking it opens the editor
  and ticks nothing.
- Change: In admittedEditor.ts:262-268 submit the task action without moving the caret (or restore the
  prior selection in project()), matching the commands.ts comment 'leaves the selection where it was'.
  In Card.tsx onClick, when the target is `.cm-md-task`, toggle that line instead of calling open().
  Render the box at the same inline width as the `- [ ]` it replaces, so entering a task line stops
  shifting text 12 to 16 px.
- Code: `src/editor/admittedEditor.ts:262`, `src/editor/admittedEditor.ts:289`,
  `src/editor/commands.ts:42`, `src/editor/livePreview.ts:314`, `src/ui/Card.tsx:358`,
  `src/styles/markdown.css:121`
- Second round: confirmed (G1). Confirmed at 1440 and 412 wide. Clicking a Goals task box toggles it and
  puts the caret inside that line's brackets: the line shows raw `- [x]`, its text moves 12 to 16 px,
  and the next keystroke lands in the marker. In a Next or Scheduled card the click only opens the
  editor; in a Done card it does nothing. Fix check: Partly. The task command toggles the lines of the
  submitted selection and that selection becomes the accepted one (src/crdt/admittedWorkspace.ts:543),
  so it cannot be submitted 'without moving the caret'. Restoring the selection in project() for every
  change breaks test/admittedEditorProjection.test.ts:162; use a one-shot flag set at
  admittedEditor.ts:262, also stored in `selection` so the next key is not sent to the accepted caret.
  Cards: add a workspaceUi action like removeMasterLines; keep the Done guard. One box width cannot
  equal both `- [ ]` and `- [x]`; drop it.

### goals-2 · A transfer gives no confirmation, hides what is selected, and never names the destination day or why a button is disabled

major · gap · M · plan 4.1 · Goals transfer footer, all widths; worst on phones

- Measured: After Copy to Scheduled with 3 lines selected: footer text unchanged ('Copy to | Move to |
  Next | Scheduled | Done'), no status element inside .goals, native selection length 0 while the editor
  selection is still lines 5 to 7 and all buttons stay enabled. Frozen day in view: all three disabled,
  titles unchanged. Phone with tomorrow in view: the day header shows two clipped letters.
- Effect: On a phone a copy looks like nothing happened; the cards land behind the overlay. The
  highlight vanishes but the lines stay armed and stay shown as raw markdown, so a second tap
  duplicates. Nothing says which day receives them, how many lines, or why Next is grey.
- Change: Keep the footer. Add one status line inside `.goals-actions` (role=status): idle '3 lines to
  Sun 29 Nov'; after success 'Copied 3 to Next - Undo' for 4 s, reusing the transferError slot and
  timer; when disabled, the reason ('Next is full, 3 of 3', 'This day is frozen'). After success
  collapse the selection to a caret so the lines render again and the buttons disarm.
- Code: `src/ui/Goals.tsx:140`, `src/ui/Goals.tsx:90`, `src/ui/Goals.tsx:288`, `src/ui/Goals.tsx:313`,
  `src/styles/shell.css:1203`

### goals-3 · List numbers, bullets, checkbox outlines and revealed syntax are below 3:1 in both themes

major · defect · S · plan 2.1 · Goals editor and cards, light and dark

- Measured: WCAG ratios from computed styles. Light, on Goals surface #f4f2ee: list marker 1.92:1,
  checkbox outline 1.98:1, syntax mark 1.98:1, placeholder 3.20:1, link 4.40:1. Dark, on #1e1e23: list
  marker 2.66:1, checkbox outline 2.13:1, syntax mark 2.38:1, placeholder 3.17:1. The 11 px location
  line in crumb menus is 3.49:1.
- Effect: The '1.' and '2.' of a numbered list are content and are nearly invisible. An empty checkbox
  is a faint outline. The `[ ]` and `**` being edited on the active line are hard to see, more so on a
  phone outdoors.
- Change: In theme.css add `--color-list-mark` (light #9a5a3a = 4.82:1, dark #c9774a = 4.92:1) for
  `.cm-md-list-mark`; set `--color-checkbox` to #8b877f light (3.20:1) and #7d7a74 dark (3.88:1); point
  `.cm-md-mark` and `.cm-placeholder` at `--color-context-dim` (4.72:1 and 5.37:1); use #a84e25 for
  links on the Goals surface (4.97:1). Add a token-pair contrast test.
- Code: `src/styles/theme.css:16`, `src/styles/theme.css:19`, `src/styles/theme.css:21`,
  `src/styles/theme.css:29`, `src/styles/markdown.css:25`, `src/styles/markdown.css:59`,
  `src/styles/markdown.css:126`, `src/editor/theme.ts:95`

### goals-4 · On phones, putting the caret on a line with emphasis or a link rewraps it and moves the text below by 27 to 54 px

major · decision · M · plan 4.3 · Goals editor at narrow widths (303 px text column)

- Measured: Playwright, every line measured with the caret elsewhere and then on it. At 1440 no line
  changes height (0 px on 31 lines). On Pixel 7 a task line with bold grows 27.19 to 54.38 px, a
  paragraph 135.94 to 163.13, a link line 27.19 to 81.56; the following line moves 27.19, 27.18 and
  54.38 px.
- Effect: Tapping into a line makes everything below jump one or two rows, and jump back when you leave.
  This is 'text must never jump under the cursor', reached through wrapping instead of line height.
- Change: Question for the owner: PRD §4.8 reveals syntax on the whole caret line. Obsidian, the stated
  bar, reveals inline marks only for the span the caret touches. Would you accept span-scoped reveal for
  emphasis, code and links, keeping block marks line-scoped? It removes most rewraps; the cost is that
  other marks on the line stay hidden until the caret reaches them. A smaller step: keep a link's URL
  hidden until the caret is inside that link.
- Code: `src/editor/livePreview.ts:166`, `src/editor/livePreview.ts:239`, `docs/PRD.md:661`,
  `docs/TRD.md:569`
- Recorded decision: docs/PRD.md §4.8 line 661 (syntax visible on the line the cursor is on);
  docs/TRD.md §5.2 step 3
- Second round: narrowed (T4). Revealing syntax on the caret line rewraps any line that the extra
  characters push past a wrap point, at every width. It is common at phone width (27 to 54 or 82 px) and
  at 1440 happens only on long lines, mainly with links (54 to 82 px). Row height does not change. Fix
  check: Span-scoped reveal would remove most cases but contradicts docs/PRD.md:661, TRD §5.2 step 3 and
  test/livePreview.test.ts:15 ('reveals every syntax character on the cursor line').
  test/geometry/lineHeight.spec.ts:10-12 already records wrapping changes as legitimate and outside the
  test. livePreview.ts is shared with cards, so re-run test/geometry/cards.spec.ts pixel identity.
  Smaller step: keep line-scoped marks and reveal a link's URL only when the selection is inside that
  link; that removes the 54 px jumps.

### goals-5 · Wrapped list items return to the left margin and each nesting level indents only 8.7 px

minor · polish · M · plan 4.2 · Goals editor and cards; most visible on phones

- Measured: Pixel 7, first text glyph per visual row: wrapped task 113.48 then 93.00 px; wrapped bullet
  104.94 then 93.00 px (the line's left edge). At 1440 the text of nesting levels 1, 2, 3 starts at
  798.03, 806.73, 815.44 px, so 8.7 px per level.
- Effect: On a phone most list items wrap and the second row starts under the marker, so the list loses
  its left edge and items run together. Sub-items are hard to tell from their parents.
- Change: Emit a line decoration for every list-item line (livePreview.ts ListMark case) carrying its
  marker width and nesting level. In theme.ts, beside `.cm-md-quote`, give those lines
  `padding-inline-start` equal to the marker width and an equal negative `text-indent`, so wrapped rows
  align under the first word; widen each nesting level to at least 1.25em. Mirror on `.md-line` in
  cards.css. Constant in both states, so the line-height rule holds; add it to test/geometry.
- Code: `src/editor/livePreview.ts:254`, `src/editor/createEditor.ts:77`, `src/editor/theme.ts:63`,
  `src/styles/cards.css:34`

### goals-6 · Goals controls stay at 24 to 32 px on touch screens; the checkbox is 16 px

minor · defect · S · plan 2.3 · Goals header, footer and task checkboxes on phones

- Measured: getBoundingClientRect on Pixel 7 emulation with (pointer: coarse) true: Goals 50x24,
  chevrons 24x24, crumb labels 24 high, Close 48x24, Copy to and Move to 72x28, '...' 34x28, Next 52x32,
  Scheduled 86x32, Done 56x32, checkbox 16.1x16.1. Cards switch their controls to 44 px under the same
  media query. A tap 4 px below a box focused the editor and toggled nothing.
- Effect: On a phone the breadcrumb chevrons, Close, the Copy/Move switch and the three destinations are
  small, tightly spaced targets. A slightly missed checkbox tap puts the caret in the line instead of
  ticking it.
- Change: In shell.css add `@media (pointer: coarse)`: `.goals-breadcrumbs`, `.goals-crumb-label`,
  `.goals-crumb-menu` and `.goals .panel-action` to block-size 2.75rem (the header is 3rem), chevrons
  2.75rem wide; `.goals-transfer-mode span`, `.goals-more-trigger` and `.goals-action-buttons
  .card-action` to min-block-size 2.75rem. In markdown.css give `.cm-md-task::before` a transparent hit
  area as tall as the line and reaching into the left padding (the tick uses ::after).
- Code: `src/styles/shell.css:468`, `src/styles/shell.css:492`, `src/styles/shell.css:1176`,
  `src/styles/shell.css:1232`, `src/styles/shell.css:1259`, `src/styles/cards.css:298`,
  `src/styles/markdown.css:121`, `docs/TRD.md:1640`

### goals-7 · Opening a card changes its description lines from grey to full-contrast text

minor · defect · S · plan 4.8 · Cards, static render versus mounted editor, both themes

- Measured: Computed colour of line 2 of a three-line card: static rgb(87,84,78), 7.36:1; editing
  rgb(28,27,25), 16.79:1. Dark: 6.92:1 to 14.47:1. Geometry is identical: line tops and heights in 4
  markdown cards (20 lines) differ by 0 px between static and editing.
- Effect: Every multi-line card turns darker when you click into it and greyer again when you leave, so
  the card visibly changes even though nothing moves.
- Change: In cardTheme (src/editor/theme.ts:124) change `color: 'var(--color-text)'` to `color:
  'inherit'` so the editor takes `.card-surface`'s `--color-text-dim`; the first-line rule at
  cards.css:215 already restores the title colour. Add a computed-colour assertion per line to
  test/geometry/cards.spec.ts so the identity test covers paint as well as boxes.
- Code: `src/editor/theme.ts:124`, `src/styles/cards.css:191`, `src/styles/cards.css:215`,
  `docs/TRD.md:581`, `docs/TRD.md:1611`
- Second round: confirmed (G2). Confirmed in both themes. Opening a card leaves every line box where it
  was, but lines after the first change from --color-text-dim to --color-text (7.36:1 to 16.79:1 light,
  6.92:1 to 14.47:1 dark). Fix check: Works. With `.card-surface .cm-editor{color:inherit!important}`
  injected live, all four lines matched their static colours in both themes; the title kept --color-text
  and weight 550 through cards.css:215. No test pins the editing colour: test/geometry/cards.spec.ts
  compares line boxes only, so add the colour assertion as proposed. cardTheme is shared with
  src/editor/createEditor.ts:82, the same card surface. The change matches TRD 5.3 and 8.2.

### goals-8 · With the phone keyboard up, header and transfer footer take 141 px and leave 6 to 12 lines of text; there are no formatting keys

minor · gap · M · plan 4.9 · Goals on phones while typing

- Measured: Emulated resized layout viewport (index.html sets interactive-widget=resizes-content).
  412x480: header 48, footer 93, editor 339 px, 12 lines. 360x330: editor 189 px, 6 lines; the footer is
  28% of the screen. Text column is 303 px, 40 characters, at 412 and 284 px, 37 characters, at 360
  because the panel is min(21rem, 88vw).
- Effect: While you type on a small phone almost half the visible screen is the title bar and Copy/Move
  buttons you are not using, and every heading, list marker or checkbox has to be typed through the
  symbol keyboard.
- Change: Keep the footer where it is, but when the Goals panel is shorter than about 30rem (container
  query on `.goals`) collapse it to one 2.75rem row: mode switch, three destinations and '...' side by
  side. Use the saved row for the open UX-05 strip (heading, list, checkbox, indent, outdent) through
  the existing admitted commands. Consider letting the narrow panel use the full screen width.
- Code: `src/styles/shell.css:1121`, `src/styles/shell.css:1224`, `src/styles/shell.css:209`,
  `src/styles/tokens.css:41`, `index.html:12`, `docs/product-backlog.md:686`

### goals-9 · Choosing a heading leaves an 'Inside ...' panel open on top of the heading you just went to

minor · decision · S · plan 4.5 · Goals outline and per-crumb menus

- Measured: Long test document at 1440 and Pixel 7: after choosing the leaf 'Alpha two' in the full
  outline, the heading sits -0.86 px (desktop) and -7.19 px (phone) from the scroller top and a 96 px
  panel reading 'Inside Alpha two / No subsections here.' covers it. Choosing a parent leaves a 143 px
  panel over it.
- Effect: You pick a section and cannot see it: a panel saying 'No subsections here.' sits over its
  heading and first lines until you press Escape or tap elsewhere.
- Change: Question for the owner: PRD §4.9 keeps the menu open at the chosen heading's child level.
  Should that also apply when the heading has no children, and to the full outline? Proposed: close on a
  leaf, and when the menu does stay open pass a `yMargin` equal to the panel height so the heading lands
  just below it. Cost: none for drilling through parents; one fewer dismissal on leaves.
- Code: `src/ui/GoalsNavigation.tsx:135`, `src/ui/GoalsNavigation.tsx:258`,
  `src/ui/GoalsNavigation.tsx:273`, `src/styles/shell.css:619`, `docs/PRD.md:739`
- Recorded decision: docs/PRD.md §4.9 lines 739-741 (choosing a menu row keeps the menu open at that
  heading's child level; leaf menus report no subsections)

### goals-10 · Keyboard: focus drops to the page body after a transfer; the full outline has no arrow keys and a default blue focus ring

minor · defect · S · plan 4.5 · Goals footer and outline, desktop keyboard and screen readers

- Measured: Playwright at 1440: focus Scheduled, press Enter; document.activeElement is BODY at 60 ms
  and at 760 ms. Outline opened with Enter: focus stays on the Goals button, ArrowDown does nothing, 3
  Tab stops before the first heading. Per-crumb menus focus row 1 and accept arrows, Home, End. No
  :focus-visible rule exists for .goals-outline-item; the screenshot shows the browser's blue ring.
- Effect: A keyboard or screen-reader user who copies a line loses their place and hears nothing. The
  two heading lists behave differently, and the focused outline row is the one control with a blue ring
  instead of the accent ring.
- Change: In Goals.tsx stop setting `disabled` while `pending`: use `aria-disabled` with the existing
  `transferring` guard so the pressed button keeps focus. In GoalsNavigation.tsx, on opening the outline
  focus the `aria-current` row and let the arrow/Home/End branch of `keys` run for both kinds. In
  shell.css add `.goals-outline-item:focus-visible { outline: 2px solid var(--color-accent);
  outline-offset: -2px }`.
- Code: `src/ui/Goals.tsx:88`, `src/ui/Goals.tsx:258`, `src/ui/Goals.tsx:287`,
  `src/ui/GoalsNavigation.tsx:57`, `src/ui/GoalsNavigation.tsx:157`, `src/styles/shell.css:642`

### goals-11 · Links are styled as links but cannot be opened

minor · gap · M · plan 4.6 · Goals editor and cards

- Measured: The rendered link is a SPAN with no href and cursor auto. Cmd/Ctrl-click on it opened no
  page (1 page in the browser context before and after). Static cards contain 0 anchor elements.
- Effect: A web address saved in Goals or on a card is underlined in the accent colour and looks
  clickable, but the only way to follow it is to put the caret on the line, select the address by hand
  and paste it into the browser.
- Change: Add a Cmd/Ctrl-click handler in livePreview.ts that reads the Link node's URL child and calls
  `window.open(url, '_blank', 'noopener,noreferrer')` for http, https and mailto only, with `cursor:
  pointer` while the modifier is held. In static cards, and for touch, render the label as a real `<a
  target='_blank' rel='noopener noreferrer'>` inside the mark and have Card.tsx onClick ignore anchors.
- Code: `src/editor/livePreview.ts:211`, `src/styles/markdown.css:52`, `src/editor/staticRender.ts:87`
- Second round: confirmed (G4). Confirmed. A `[label](url)` link in Goals or in a card is an
  accent-coloured underlined span with no href; click, modified click, middle click and tap never open
  it. Bare URLs and autolinks are not styled as links and cannot be opened either. Fix check: Workable
  with conditions. Allow-list http, https and mailto before any href or window.open: this origin holds
  keys and card text arrives from synced devices, so a javascript: href would run script. The Mod-click
  handler must return true on mousedown, or CodeMirror adds a second cursor (allowMultipleSelections,
  admittedEditor.ts:120). One path for both surfaces: put the URL in the link mark's attributes in
  buildDecorations and copy it in staticRender's wrap(). Bare URLs and autolinks stay unstyled and dead
  under this fix. No test pins current behaviour.

### goals-12 · Header and footer do not share the text column's edge at wide, and deep breadcrumbs are clipped mid-word on phones

minor · polish · S · plan 4.4 · Goals pinned header and footer

- Measured: Left edge of 'Goals', first text glyph, first footer button: 752 / 786 / 752 px at 1440 (34
  px apart); 944 / 1122 / 944 at 1920 (178 px); 1200 / 1570 / 1200 at 2560 (370 px). Pixel 7 with a
  four-level path: trail 176 px wide, content 605 px, scrolled 429 px; the third crumb shows 99 of 160
  px, reading 'egistration docum'.
- Effect: On a large monitor the title sits in one corner, the text floats in the middle and the buttons
  sit in another corner. On a phone a deep location reads as a chopped word with nothing to show that
  more crumbs are hidden.
- Change: Wrap the contents of `.goals .panel-header` and `.goals-actions` in an inner box matching
  `.cm-content`: `max-inline-size: var(--measure); margin-inline: auto; padding-inline: var(--space-4)`.
  For the trail add a left `mask-image` fade whenever `scrollLeft > 0` and `scroll-snap-type: x` on
  crumb starts, or replace hidden ancestors with one '...' crumb that opens the outline.
- Code: `src/styles/shell.css:411`, `src/styles/shell.css:390`, `src/styles/shell.css:457`,
  `src/styles/shell.css:486`, `src/editor/theme.ts:59`, `src/ui/GoalsNavigation.tsx:72`

### goals-13 · Heading, quote and code-fence lines transfer with their markup and make odd cards

minor · defect · S · plan 4.7 · Goals transfer into Next, Scheduled and Done

- Measured: With the caret on '# Work' all three destinations are enabled; the resulting Scheduled card
  line has classes 'md-line cm-md-heading cm-md-h1' (25.5 px title against 17 px on other cards, no
  heading path). A '```js' line alone becomes a card of one code-block line. A '> ...' line becomes an
  italic quoted title with a bar.
- Effect: Sending a heading to a day produces a card with a title half as large again as its neighbours;
  sending one line of a code block produces a card that is three backticks and 'js'.
- Change: In masterLineBody.ts also strip a leading `#{1,6} ` and `> ` so the card title is the words,
  not the markup. Treat fence lines, rules and Setext underlines as markup-only so the destinations
  disable on them. Revisit when UX-10 (an item with its subtree) is built, which is where multi-line
  code or quote transfer belongs.
- Code: `src/lib/masterLineBody.ts:2`, `src/ui/Goals.tsx:90`, `src/styles/cards.css:215`,
  `docs/product-backlog.md:722`
- Second round: confirmed (G3). Confirmed. With the caret on a Goals heading all three destinations are
  enabled; the card body is the raw line (`# Work`) and renders at 25.5 px against 17 px. Transferring a
  heading is itself intended (PRD 4.10); keeping the `#` markup is what no document decides. Fix check:
  Stripping `#` and `>` works for both callers (Goals.tsx:91; src/crdt/moves.ts:395, 422, 435) and fails
  no assertion I found, but it changes the rule stated at test/moves.test.ts:138 and discards the
  heading level that backlog UX-21 would need. Keep destinations enabled on headings: docs/PRD.md:751
  and test/cardGoalsContextSource.test.ts:21 define that case. Making fence, rule and Setext-underline
  lines markup-only is safe and should include `---`. Whether to drop the `#` is the owner's call.

### goals-14 · Dark-theme code has no visible background, and five smaller rendering nits

nit · polish · S · plan 4.11 · Goals editor and cards

- Measured: Code background against the Goals surface: 1.03:1 dark, 1.05:1 light. Placeholder on Pixel
  7: 3 rows in a 61 px box, line-height 17 px on 17 px type. Card title weight 550 against bold 700:
  'bold words' is 87.2 against 90.2 px wide. H4 to H6 are 6.75:1 against 4.72:1 for dimmed text.
  `.cm-gentle-dim` has no transition.
- Effect: In dark mode a code block is only a change of font. The first-run hint on a phone is three
  cramped lines. Bold inside a card title cannot be seen. An active H4 looks dimmed. Strikethrough and
  link underlines run across the revealed `~~` and URL. Sections change contrast with a hard cut.
- Change: Set dark `--color-code-bg` near #2a2a31 (1.17:1) and light near #e8e4dc (1.13:1). Give the
  wrapped placeholder `line-height: 1.3` (theme.ts:71). Make card titles 600 and bold inside them 800.
  Give H4 to H6 `--color-text` so only gentle context dims. Apply strike and link underline to the
  content range, not the marks (livePreview.ts:205-213). Add `transition: color 120ms` to `.cm-line`.
- Code: `src/styles/theme.css:52`, `src/editor/theme.ts:71`, `src/styles/cards.css:218`,
  `src/styles/markdown.css:84`, `src/styles/markdown.css:39`, `src/styles/markdown.css:21`,
  `src/editor/livePreview.ts:205`

## Sidebar, settings and status · 5.5

The resting menu is calm and the failure sentences are honest, which keeps it above 5. It is not 6
because the status surfaces fail when they are needed: a sync failure covers 37% of a phone screen with
no close and hides the Goals transfer buttons; keyboard focus enters the hidden menu for nine Tab stops;
all explanatory text is 3.2:1; the form says "saved" untruthfully; Sync prints engine states and codes;
the update notice has no styles. It is not 5 because the structure, target sizes (40 to 44px), date
navigation and dark theme are sound, and most fixes are small.

Keep:

- Resting menu: one date line, three day buttons and four closed rows separated by hairlines, the same
  272px layout on desktop, tablet and phone, light and dark (shots/wide-light/20-menu-collapsed.png,
  shots/narrow-light/20-menu-collapsed.png, shots/wide-dark/20-menu-collapsed.png). Keep the
  closed-by-default restraint.
- The whole date control opens the native picker and shows a focus ring around the full control
  (src/ui/Menu.tsx:129-168; agents/menu/date-focus-wide.png). Day buttons measure 40px tall and section
  rows 44px on every profile.
- Failure sentences are specific and honest: they say whether to check the connection, say when nothing
  the person does will help, and say the writing is kept (src/ui/syncRefusalMessages.ts:14-33,
  src/ui/historyFailureMessages.ts:11-43, src/ui/NetworkLoginNotice.tsx:22-32).
- Plain, exact wording where it matters most: "Saved only in this browser. Sync is off.", "Opens
  automatically. Anyone using this browser can open your list.", and the Use another account versus Sign
  out explanation (src/ui/Menu.tsx:324, 353-355, 377).
- Sections are native details elements that stay mounted (src/ui/MenuSection.tsx:3-22). Measured: a name
  typed into the form was still there after collapsing and reopening Account, and Enter in the field
  saved it.
- Phone drawer basics are right: scrim, Escape, its own scroll container with overscroll containment,
  and 140px (Pixel 7) or 88px (360px phone) of page left to tap; the trigger carries aria-expanded and
  aria-controls (measured in the DOM).

### menu-1 · Sync failure notice covers the Goals transfer buttons on a phone and cannot be closed

critical · defect · M · plan 1.9 · Sync failure notice (.sync-notice), phone and desktop

- Measured: Set up a real account workspace, then aborted requests to /account/* in Playwright while
  navigator.onLine stayed true. The notice appeared after 32 s. Pixel 7 (412x839): box 380x336 at y=487,
  37% of the viewport; it overlaps the "What's scheduled?" field and its Add button, and with Goals open
  it sits over the transfer footer (seen in the screenshot). Desktop 1440x900: 448x360, overlaps "More
  Goals actions"; its own second Retry button is cut off by max-height 40vh. Buttons inside: Retry
  sending, Retry receiving; no close. z-index 100 against the menu's 3, so it also covers the open Sync
  section that says the same thing.
- Effect: On a phone with a weak connection, a panel takes the bottom third of the screen after 30
  seconds. It hides the Goals transfer buttons and the Scheduled field, cannot be closed, and stays
  until the service answers.
- Change: Stop covering the page. Show a failure as a dot on the menu trigger and a one-line notice on
  the Sync row, with the sentences and Retry inside Sync. If a floating notice is kept, limit it to one
  sentence with 'Details' and a close button, place it above the Goals footer, never over a field, and
  remove the Reason code.
- Code: `src/ui/SyncNotice.tsx:84-141`, `src/ui/SyncNotice.tsx:11-20`, `src/styles/shell.css:1396-1410`,
  `src/ui/workspaceUi.tsx:252`
- Second round: confirmed (S1). After 30 s of failed sync while the browser still reports online, a
  fixed notice appears. On a 412 px phone it covers the Goals transfer footer, the Scheduled field and
  card actions, has no close control and prints reason codes. It leaves by itself when sync recovers (26
  s after unblocking). An offline browser gets a top banner instead. Fix check: Removing the floating
  notice or the code breaks test/packaged-account/sync-status.spec.ts:36-45 (position fixed,
  'receive:integrity', Retry inside it), sync-login.spec.ts:28-36 ('Reconnect sync' inside it),
  test/syncNotice.test.tsx:146-178 and :487, and test/inbound-native/group-cut.spec.ts:70. Safer: keep
  .sync-notice fixed with the same text in the DOM, show one sentence and Retry, move times and code
  into a closed details, add 'Hide until this changes', and keep it off the bottom edge on narrow
  screens.

### menu-2 · Closed menu stays in the keyboard tab order, and opening it does not move focus into it

major · defect · M · plan 1.2 · Menu as an overlay at tablet and phone widths

- Measured: Chromium, 1000x800, menu closed: #menu has inert=false, aria-hidden absent,
  visibility=visible, parked at x=-272..0. The first 9 Tab presses all landed on menu controls at x
  between -256 and -17 (4 stops inside the date input, 3 day buttons, Account, Sync); no focus ring was
  on screen. Opened with Enter on the trigger: focus stayed on the trigger at x=9..41, which the 272px
  panel covers; the next 4 Tab stops were all outside the menu. After Escape focus stayed where it was,
  not on the trigger. The scrim's "Close" button has tabIndex 0 while the menu is closed. WCAG 2.4.3,
  2.4.7, 2.4.11.
- Effect: With a keyboard, focus vanishes for the first nine presses of Tab. After opening the menu, Tab
  goes to the page behind it, and the button that closes it is hidden under the panel.
- Change: While the menu is a closed overlay, set `inert` on `#menu` and `tabIndex={-1}` on `.scrim`. On
  open, move focus to the date control and make `.plane` and `.goals` inert; on close, return focus to
  `.menu-trigger`. Add a visible Close button at the top of the menu, because the trigger sits under the
  panel.
- Code: `src/styles/shell.css:194-202`, `src/ui/App.tsx:447-459`, `src/ui/App.tsx:478`,
  `src/ui/App.tsx:320-323`
- Second round: narrowed (K1). At 1000 and 412 wide the closed menu's 11 stops and the invisible scrim
  button are in the Tab order. Only below 768 does tabbing into closed Goals scroll .shell. The shift
  lasts until focus moves to a control outside the scrolled view: Shift+Tab into Today resets it; Enter
  on Close Goals or a click does not. Fix check: Simulated in the page: inert on the closed overlays
  gives 14 on-screen stops and scrollLeft 0; overflow: clip alone still leaves 18 invisible stops, so
  use both and skip aria-hidden. No test pins this; the helpers in test/geometry/openApp.ts and
  workflow.spec.ts:10 open the menu first. Lift inert while dragging (workflow.spec.ts:104). Alone it
  removes keyboard access to the narrow Goals footer and sends Tab after Escape to the top of the page,
  so land it with K2 and K7's focus return (App.tsx:320).

### menu-3 · Nothing shows at a glance whether writing is synced; the Sync row is blank even while sync is failing

major · gap · M · plan 5.1 · Collapsed menu, Sync section header, day header on phones

- Measured: Section header text read from the DOM of a connected account, once healthy and once after 32
  s of failed sync: ["Account","Sync","Data","Install"] both times. Only Data is given a header notice
  ("Maintenance paused", Menu.tsx:389). shell.css defines `.sync-dot` in three states and no .tsx file
  uses it (grep of src).
- Effect: To check that a phone's writing reached the other device, a person opens the menu, opens Sync
  and interprets "Sending: idle" and a clock time. While sync is failing, the Sync row looks exactly as
  it does when all is well.
- Change: Pass a `notice` to the Sync section as Data already does: a `.sync-dot` and 'Synced 9:06 PM',
  'Syncing…', 'Offline, will sync later' in muted text, or 'Not syncing' in the warning colour. On
  phones add the dot to `.menu-trigger` only for 'Not syncing'. A local-only list says 'This browser
  only'. The unused `.sync-dot` rules at shell.css:1060 already describe this.
- Code: `src/ui/Menu.tsx:363-390`, `src/ui/MenuSection.tsx:14-18`, `src/styles/shell.css:1053-1071`,
  `docs/PRD.md:299-303`
- Second round: narrowed (S8). The four section headers read the same when sync is healthy, failing or
  offline, and nothing outside the opened Sync section confirms that writing has synced. Failure is
  shown outside it only by the floating notice after 30 s online, and offline by a top banner. Fix
  check: A Sync-row notice for the failing state follows the recorded Data precedent ('Maintenance
  paused', docs/PRD.md sidebar section) and can reuse syncNeedsAttention. Routine labels break things:
  test/geometry/workflow.spec.ts:373 expects summaries to read exactly Account, Sync, Data, Install on a
  local list, so 'This browser only' fails it. A dot on the menu trigger conflicts with
  shell.css:1055-1058 and docs/PRD.md:300; that is the owner's call. Subscribe in a child component, not
  Menu, and widen MenuSection's notice from string.

### menu-4 · Sync and Data sections print engine states, counters and reason codes

major · defect · S · plan 5.2 · Menu > Sync, Menu > Data, sync notice, Account labels

- Measured: Inventory from the code and screenshots, each with a replacement. "Sending: idle | starting
  | working | retrying | offline | blocked | closed" → "All sent" / "Sending…" / "Could not send, trying
  again" / "Offline" / "Stopped". "Receiving: idle" → "Up to date". "Last accepted upload: 9:05:55 PM" →
  "Last sent: today 9:05 PM". "Last successful receive check" → "Last checked for changes". "None since
  opening" → "Not yet since you opened done". "Accepted position: 2", "Received positions: 2" → remove.
  "Reason: send:unreachable", "Reason: receive:network-unavailable" → remove; the sentence above already
  says it. "Account connected. Approved devices can sync writing." → "Syncing with your other devices."
  "Sync needs an account passkey check." → "Confirm with your passkey to keep syncing." "Local data:
  Best-effort | Persistent | Unknown" → "Storage: the browser may clear it | kept by the browser |
  checking…". "Export markdown" (it downloads a .zip, Menu.tsx:113) → "Download a backup (.zip)". "Could
  not save network login changes." → "Could not save the sign-in on this device." "Server sign-out is
  pending until a connection is available." → "The service will be told when you are back online." "Day
  rollover" → "New day starts at". "Gentle context" → "Dim other Goals sections". "Goals breadcrumbs on
  cards" → "Show where a card came from". "Hiding it keeps saved context." → "Hiding it deletes
  nothing." Three nouns for one thing: "workspace" (Lock workspace), "list" (open your list), "local
  copy". `time()` is `toLocaleTimeString()`, so no date is ever shown.
- Effect: A person reads "Sending: idle", "Accepted position: 2" and "Reason:
  receive:network-unavailable" and cannot tell whether their writing is safe. A last upload from
  yesterday shows only a clock time, so it reads as today's.
- Change: In SyncNotice.tsx map `lane.phase` to sentences instead of printing it. Remove the position
  lines and the Reason line from the default view; keep them behind a 'Details for support' disclosure.
  Format times without seconds and with the day when it is not today. Replace the strings as listed
  under measurement, and use one noun, 'list', for workspace, list and local copy.
- Code: `src/ui/SyncNotice.tsx:22`, `src/ui/SyncNotice.tsx:100`, `src/ui/SyncNotice.tsx:111-127`,
  `src/crdt/accountSyncDriver.ts:54`, `src/ui/workspaceUi.tsx:111`, `src/ui/workspaceUi.tsx:130`,
  `src/ui/Menu.tsx:256`, `src/ui/Menu.tsx:290-311`, `src/ui/Menu.tsx:376-399`,
  `src/ui/NetworkLoginNotice.tsx:14-17`, `docs/product-backlog.md:511`

### menu-5 · Explanations and status text in the menu are 3.2:1 against the panel

major · defect · S · plan 2.1 · .menu-note text in every section, both themes

- Measured: Computed in Chromium from the rendered colours: light rgb(139,135,127) on rgb(244,242,238) =
  3.20:1; dark rgb(111,108,103) on rgb(30,30,35) = 3.17:1; 13px, weight 400. WCAG 1.4.3 asks 4.5:1. The
  same class carries role=status and role=alert messages and the update notice. For comparison, row
  labels in --color-text-dim measure 6.75:1 light and 6.36:1 dark on the same panel. Input and button
  outlines are 1.21:1 against the panel in light and 1.23:1 in dark.
- Effect: The sentences that explain what a switch does, whether the list is protected and why sync
  failed are the faintest text on the screen in both themes, and harder still on a phone outdoors.
- Change: Set `.menu-note` to `var(--color-text-dim)`, which measures 6.75:1 light and 6.36:1 dark on
  the same panel, and delete the duplicate rule at shell.css:1113. Keep `--color-text-faint` for
  placeholders only. Give paused and error messages `--color-text`. Add a `--color-border-strong` token
  of at least 3:1 for input outlines.
- Code: `src/styles/shell.css:887-893`, `src/styles/shell.css:1113-1117`, `src/styles/theme.css:16`,
  `src/styles/theme.css:41`, `src/ui/Menu.tsx:275-279`, `src/ui/SyncNotice.tsx:106-113`,
  `src/ui/LocalHistoryMaintenance.tsx:276-281`

### menu-6 · Preferences form says 'saved' when nothing was saved and shows the wrong error for an empty name

major · defect · S · plan 1.14 · Menu > Account > Identity and preferences

- Measured: Driven in Chromium at 1440x900. Save pressed with no edits: "Preferences saved." appears.
  Typing a new name afterwards leaves "Preferences saved." on screen while the User row still shows the
  old name; the button is enabled and looks the same before and after an edit. Saving an empty name:
  nothing inline, the field has no `required`, and a bar fixed to the bottom of the page reads "That
  action could not be applied. Check the destination and whether the day is frozen." The two switches
  below apply at once; the three fields above need the button.
- Effect: A person edits their name, sees "Preferences saved." still showing and closes the menu with
  the change unsaved. Clearing the name brings up a message about frozen days. Three fields need a
  button and two switches do not, with nothing marking the difference.
- Change: Disable the button until a value differs, label it 'Save changes', clear `saved` on any edit
  and show 'Not saved yet' beside it. Call `execute(..., {feedback:'local'})` and put 'Enter a name'
  under the field. Move the two switches into a 'This browser' group whose single note says they apply
  at once.
- Code: `src/ui/Menu.tsx:88-109`, `src/ui/Menu.tsx:272-279`, `src/ui/Menu.tsx:284-317`,
  `src/ui/workspaceUi.tsx:152-164`
- Second round: confirmed (S4). 'Save preferences' reports 'Preferences saved.' when nothing changed and
  keeps showing it over later unsaved edits. Saving an empty Name or Device shows the frozen-day
  sentence in the page-level bar, away from the field, with nothing marked on the field. Fix check:
  Clearing saved on each edit and a local 'Enter a name' through feedback:'local' are safe. Do not
  rename the button: test/geometry/workflow.spec.ts:303,322,394, sidebar-polish.spec.ts:32,83,
  test/first-device-setup/setup.spec.ts:498,675,720,1103, packaged-account/welcome.spec.ts:86 and
  device-list.spec.ts:113 find 'Save preferences' by name. sidebar-polish.spec.ts:84 expects the
  section's one status to read exactly 'Preferences saved.', so reuse that element. Each of those tests
  edits a field first, so disabling Save until something differs passes.

### menu-7 · 'Local data: Best-effort' is the only sign the browser may clear the writing, and Install installs nothing

major · gap · M · plan 5.3 · Menu > Data first row, Menu > Install

- Measured: Fresh Chromium context: persistence is not granted and the only trace is "Local data
  Best-effort" inside the closed Data section. A grep of src/ui for 'persist' finds storage wording only
  in workspaceUi.tsx and InstallPanel.tsx. Clicking "Install" with no native prompt available added one
  line, "The browser did not grant persistent storage. Local storage is best-effort.", with no export or
  sync action beside it. PRD §7.10 asks for this condition to be "Prominent, persistent, names the
  reason and the action", with export named first.
- Effect: A person whose browser has not promised to keep the data sees nothing unless they open Data
  and know what "Best-effort" means. Pressing Install seems to fail and leaves no next step.
- Change: When persistence is not granted, show one line outside the disclosures, under the day buttons:
  'This browser may clear this list' with three actions: Download a backup, Set up sync, Ask the browser
  to keep it. Remove it once granted. Where no install prompt exists, title the section and button 'Keep
  on this device' instead of 'Install'.
- Code: `src/ui/workspaceUi.tsx:300-321`, `src/ui/Menu.tsx:391-397`, `src/ui/InstallPanel.tsx:29-37`,
  `src/ui/InstallPanel.tsx:49-57`, `docs/PRD.md:2379-2385`, `docs/PRD.md:2413-2416`,
  `docs/PRD.md:2422-2425`, `docs/PRD.md:3046`
- Second round: confirmed (G7). Confirmed, and the first half is a recorded decision:
  docs/PRD.md:2422-2425 says Install checks storage and offers 'the storage check alone' where no
  installation exists. At rest 'Local data: Best-effort' in the closed Data section is the only sign;
  pressing Install adds one sentence. Fix check: Both proposals break tests and a recorded decision:
  test/geometry/install.spec.ts:27-29 and sidebar-polish.spec.ts:118 require a region and button named
  Install in the no-prompt state, and docs/PRD.md:2422-2425 and 3253 record the behaviour. A warning
  cleared only by a grant would be permanent in Chromium, which decides silently; PRD 7.10 calls that
  noise and lets export or sync clear it. Smaller fix: give Data the existing MenuSection `notice` when
  storage is Best-effort (src/ui/Menu.tsx:387-390) and name export and sync in the denial sentence.

### menu-8 · Every action is the same outlined box; 'Remove from this device' matches 'Export markdown', and disabled Undo and Redo look enabled

major · defect · S · plan 5.4 · All buttons in the menu

- Measured: The computed style of every `.menu-button` in the open menu reduces to one tuple: text
  rgb(87,84,78), fill rgb(253,252,250), border rgb(224,221,214), weight 400, left-aligned. "Remove from
  this device" carries the class `local-secondary`, which has rules only under `.local-startup` and
  `.setup-panel`, so it has no effect in the menu. Undo and Redo while `disabled` in a new workspace:
  same colour (7.36:1), opacity 1, cursor pointer.
- Effect: "Set up sync", "Reload to update", "Sign out" and "Remove from this device" carry equal
  weight, so nothing shows which action matters or which is risky. Undo looks pressable when there is
  nothing to undo.
- Change: Add variants in shell.css. Primary (accent fill), at most one per section: Set up sync, Reload
  to update, Reconnect sync. Danger (text `--color-danger`, 6.41:1 light and 7.90:1 dark on the button
  fill): Remove from this device, Sign out, Discard. A trailing chevron on buttons that leave the
  screen: Devices, Use another account. `:disabled` at 45% opacity with `cursor: default`.
- Code: `src/styles/shell.css:1003-1031`, `src/ui/DeviceDataRemoval.tsx:18`,
  `src/styles/local-startup.css:44`, `src/styles/account-setup.css:70`, `src/ui/Menu.tsx:406-421`

### menu-9 · Update notice has no styles of its own and is invisible on phones until the menu is opened

minor · defect · S · plan 5.7 · App update notice at the top of the menu

- Measured: No rule for `.app-update-notice` exists in src/styles (grep). The real component was shown
  by calling the module's exported `observeAppUpdate` with a stand-in registration that has a waiting
  worker, in the page only. Desktop: a 239x118 block with no border, fill or padding; text
  rgb(139,135,127), including the bold "Update ready."; 0px between the sentence and the button; the
  button is 129px wide where every other menu button is 239px. Pixel 7 with the menu closed: the notice
  is off screen and the trigger has no mark.
- Effect: On a desktop the update message is faint text pressed against a small button. On a phone or
  tablet nothing says an update is waiting unless the person happens to open the menu.
- Change: Add an `.app-update-notice` rule: column flex, gap `--space-2`, padding `--space-3`, 1px
  border, `--radius-2`, fill `--color-bg`, text `--color-text`, full-width primary button. At overlay
  widths put a small dot on `.menu-trigger` and change its label to 'Open menu, update ready'.
- Code: `src/ui/AppUpdateNotice.tsx:31-44`, `src/ui/Menu.tsx:127`, `src/styles/shell.css:887-893`,
  `docs/PRD.md:3253`

### menu-10 · Account is 1,097px tall with Lock near the bottom; Version, Undo and Redo sit where people would not look

minor · polish · M · plan 5.5 · Placement of items inside the four sections

- Measured: Local workspace with Account open, measured in the DOM: the section is 1,097px tall; the
  protection button ("Add an unlock code" or "Lock workspace") starts 999px down and "Remove from this
  device" 1,158px down, in a 900px desktop or 839px Pixel 7 viewport; the Sync header is pushed to
  1,231px. An account workspace adds the Account ID and Device code rows above that. "User: You" repeats
  the Name field about 150px below it. With every section open the menu is 1,926px, 2.3 phone screens.
- Effect: Locking the list, the action a protected user repeats most, takes the menu, Account and a
  scroll past preferences. Undo hides under "Data" and the build number sits under "Identity". Opening
  Account pushes Sync, Data and Install off the screen.
- Change: Keep the four sections. Inside Account order the groups: Protection, Devices and sign-in, Name
  and colour, then 'This browser' (the two switches). Drop the 'User' row and show the swatch in the
  Name field. Move Version, Account ID and Device code to a faint 'About' block at the foot of the menu.
  Put Undo and Redo beside the day buttons, outside the disclosures.
- Code: `src/ui/Menu.tsx:188-362`, `src/ui/Menu.tsx:193-206`, `src/ui/Menu.tsx:319-336`,
  `src/ui/Menu.tsx:406-421`, `docs/PRD.md:3248-3253`

### menu-11 · History maintenance text uses storage and protocol terms throughout

minor · defect · M · plan 5.2 · Menu > Data > History on this device and History maintenance (strings read in the code; not rendered in this build)

- Measured: Inventory from the code, each with a replacement. "technical history" → "the record of past
  edits". "smaller history snapshot" → "a compact copy of your list". "40.0 MiB" → "40 MB". "(1,200
  batches; up to 1,024)" → drop the numbers from the first line. "writing devices" → "devices". "The
  progress this device saves to resume history maintenance is full" → "This device has no room left to
  save its place". "(pass 2)" → drop. "A history check is queued. It will wait until you stop editing
  and the retry delay has passed." → "Will check again when you stop typing." "Check queued" →
  "Waiting…". Header "Maintenance paused" → "Tidying paused". Button "History maintenance" → "Tidy
  history on the service". "Create / Verify / Resume history snapshot" → "Make / Confirm / Finish the
  compact copy". "Prune covered history" → "Remove old history from the service". "positions (uploads
  from your devices)" → "changes". "would replay 40,000 positions" → "would re-read 40,000 changes".
  "did not accept this device's part in history maintenance" → "did not accept this device's check".
  Keep as they are: "Your writing is unchanged.", "This is not a problem with your connection.", and
  "step 1 of 3 … about 4 minutes left".
- Effect: When automatic tidying pauses, the header says "Maintenance paused" and the text speaks of
  snapshots, MiB, batches and positions. A person cannot tell whether their writing is at risk or
  whether they have to do anything.
- Change: Start every paused or refused message with the reassurance and the action: 'Your writing is
  safe. Nothing to do.' or 'Open your other device to finish.' Then give the cause in the plain terms
  listed. Use MB, and move pass counts and raw limits into a 'Details' disclosure. Rename the buttons as
  listed.
- Code: `src/ui/LocalHistoryMaintenance.tsx:43-72`, `src/ui/LocalHistoryMaintenance.tsx:146`,
  `src/ui/LocalHistoryMaintenance.tsx:156-161`, `src/ui/LocalHistoryMaintenance.tsx:235-253`,
  `src/ui/LocalHistoryMaintenance.tsx:313`, `src/ui/AccountHistory.tsx:22-28`,
  `src/ui/AccountHistory.tsx:39-53`, `src/ui/AccountHistory.tsx:134-196`,
  `src/ui/historyFailureMessages.ts:24-26`, `src/ui/Menu.tsx:389`

### menu-12 · Date control has four invisible keyboard stops, and one arrow key jumps a month and navigates at once

minor · defect · S · plan 1.2 · Menu date navigation

- Measured: Chromium: Tab stops 1 to 4 are all inside the opacity:0 date input, and the ring on the
  control does not change between them. With it focused, one ArrowUp changed the label from "Sun 29 Nov
  2026" to "Tue 29 Dec 2026" and moved the day view there, because onChange navigates and closes on
  every valid value. The three day buttons expose no aria-current or aria-pressed (all null in the DOM);
  the current day is marked by a 1px accent border and darker text.
- Effect: A keyboard user presses Tab four times with no visible change, and a stray arrow key sends the
  app to another month. Screen readers are not told which of Yesterday, Today and Tomorrow is showing.
- Change: Question for the owner: is typed date entry worth keeping? If yes, show the native field when
  it has keyboard focus and navigate on Enter or blur, not on each change. If no, make the control one
  button that calls `showPicker()`, at the cost of typed entry. Either way add `aria-current="date"` to
  the matching day button.
- Code: `src/ui/Menu.tsx:145-167`, `src/ui/Menu.tsx:173-183`, `src/styles/shell.css:772-789`,
  `src/styles/shell.css:1015-1018`
- Recorded decision: docs/product-backlog.md:787-791 (UX-16: the whole date control opens the native
  picker, "retaining native date selection and keyboard access")
- Second round: confirmed (K7). Confirmed. Focus stays on the covered trigger after a keyboard open.
  Escape leaves focus wherever it was: on the trigger if it never moved, otherwise on a control of the
  now off-screen menu. The first change in the date field closes the menu; later keystrokes keep
  navigating, including to years 0002, 0020 and 0202. Fix check: Deferring navigation to Enter or blur
  breaks date-picker.spec.ts:19-24 (Enter must open the picker) and :66-70 (fill navigates without
  blur); workflow.spec.ts:347-351 needs fill() to close the menu at 420. Safer: keep closing when no
  keydown preceded the change, close typed edits on blur, ignore years under 1000. If .plane is made
  inert, closeGoals (App.tsx:192-195) calls focus() on the trigger before React commits, which would
  silently fail; move focus after the commit.

### menu-13 · Uneven spacing, native colour and hour controls, and a default Courier face for IDs and codes

minor · polish · M · plan 5.6 · Menu > Account form and Editor group; Account ID, Device code, reason codes

- Measured: Text-box gaps measured in the DOM: each switch description sits 27px below its own switch
  label and 27px above the next one. Subheading to first content: 18px, 28px, 17px and 26px across the
  four Account groups. A `code` element in the menu computes to `font-family: monospace` although
  `--font-mono` is defined. The colour input is the native swatch (75.7x40) with the browser's grey
  inner frame; the select shows the native arrow and 24 options written "00:00". Menu inputs are 13px;
  iOS Safari zooms the page on focus below 16px and the viewport tag does not prevent it (not tested on
  iOS).
- Effect: Each description reads as belonging to the switch below as much as the one above. The Account
  ID and device code look pasted from a terminal, and the colour box and hour list look like unstyled
  browser parts.
- Change: Wrap each switch and its note in one block with 4px between them and 16px between blocks; use
  one subheading gap, `--space-3`. Add `.menu code { font-family: var(--font-mono); font-size: 0.75rem
  }`. Replace the colour input with six preset swatches plus Custom; give the select `appearance: none`,
  a chevron and labels such as '4 am'. Use 16px inputs at touch widths.
- Code: `src/styles/shell.css:862-885`, `src/styles/shell.css:910-923`, `src/styles/shell.css:959-981`,
  `src/ui/Menu.tsx:243-270`, `src/ui/AccountIdentity.tsx:4-7`, `src/styles/account-setup.css:88-102`,
  `src/styles/tokens.css:15`, `index.html:11-12`

### menu-14 · Shadows of hidden panels darken the left edge of the menu and both edges of a phone screen

minor · defect · S · plan 1.15 · Menu left edge on desktop; screen edges on phones with panels closed

- Measured: Pixels sampled from a 1440x900 screenshot at y=600: x=0 is rgb(225,223,219), x=10
  rgb(232,230,226), x=40 rgb(243,241,237), against the panel's rgb(244,242,238). With
  `.unfiled-panel{box-shadow:none}` injected in the page, every sample is 244,242,238. The unfiled panel
  is parked at x=-400..0 with a 40px blur. Pixel 7 with panels closed: x=0 is 198,197,190 and x=409 is
  235,234,232 against 253,252,250; both edges are clean once the shadows of `.unfiled-panel`, `.menu`
  and `.goals` are removed. No comment in shell.css says the edge tint is intended.
- Effect: A grey smudge runs down the left edge of the sidebar on a desktop and down both edges of the
  screen on a phone, all the time. It reads as a rendering fault.
- Change: Apply the shadow only while a panel is on screen: `.shell[data-unfiled='open'] .unfiled-panel
  { box-shadow: var(--shadow-panel) }`, and for `.menu` and `.goals` scale the alpha by progress, e.g.
  `0 0 40px rgb(28 27 25 / calc(0.18 * var(--menu-progress)))`. If a faint edge hint is wanted on
  phones, draw it deliberately and document it.
- Code: `src/styles/shell.css:113-128`, `src/styles/shell.css:194-212`, `src/styles/theme.css:32`,
  `src/styles/theme.css:57`
- Second round: confirmed (M3). Closed panels keep a 40 px shadow whose visible part is a gradient about
  30 px wide: on the left edge at every width (.unfiled-panel, plus .menu below wide) and on the right
  edge at narrow only (.goals). At wide the right edge is clean. Fix check: The `[data-...='closed'] {
  box-shadow: none }` rule clears the rest state, but sampled on close the shadow is gone at t=3 ms
  while 272 px of menu is still on screen. Adding `transition: box-shadow var(--duration-snap)
  var(--ease-snap)` to the three panels fades it with the slide (m3-fix.mjs). Place the rule after
  shell.css:194-212, which has equal specificity. No test or PRD line covers shadows. Scaling alpha by
  progress needs the token split in theme.css:32 and 57.

## Welcome, protection and account screens · 5.5

Not 6: beyond visible inconsistency there are behavioural defects. Back leaves the flow for the account
chooser, code fields are not focused on the unlock a protected user meets at every cold start, and the
focus ring on every filled primary button measures 1:1 (WCAG 2.4.7). Not 5: the shared panel, type scale
and dark theme are competent, buttons are 48-50px tall, the copy is honest at the moments that matter,
and code entry forgives case and hyphens. The roughest screens (Connect devices, Devices, boot and
failure states) are also the least visited.

Keep:

- First run asks nothing and opens straight into the list (verified live at /, PRD §6.1); protection and
  accounts only appear when the person asks for them from the menu.
- The standard gate panel is a sound base: 608px panel, 38.4px tight heading, accent brand (4.79:1
  light, 5.95:1 dark), calm spacing; dark mode holds on every account and protection screenshot with no
  dark-only breakage.
- Code handling is forgiving: one click selects the whole generated code (user-select: all, measured),
  lowercase without hyphens is accepted (src/crdt/custodyCrypto.ts:84-94), 'Show my code again' exists
  on the check step, and a mismatch in ProtectionFlow keeps the typed value and focus.
- Consequence copy is plain and placed where it matters: 'Your passkey signs you in. This code recovers
  your writing. You need both if you lose every device, and we can’t replace a lost recovery code for
  you.' (AccountSetupApp.tsx:473-476); 'Keep opening automatically' as the decline label; removal is two
  steps with a typed word and 'Keep my data'.
- The account wizard already moves focus to the step heading and marks the current step with
  aria-current (AccountSetupApp.tsx:211-213, 304); this is the pattern to extend to the other flows once
  the code-field case is fixed.
- Touch and form basics are right: every button measured 48-50px tall, inputs 50px at 17px (no iOS
  zoom), and the blurred backdrop is static sample text that is inert and aria-hidden
  (WorkspaceBackdrop.tsx:3-7).

### gates-1 · In-panel "Back" leaves the flow and opens "Choose an account"

major · defect · M · plan 1.13 · Sync setup steps, "Protection is enabled", lock screen (Back button at the top of LocalApp and Setup panels)

- Measured: Live at 1440x900 (back.mjs): clicking Back on "Protection is enabled", on "Unlock your
  workspace" and on "Create your passkey" each ended at /accounts with heading "Choose an account".
  After the first, the chooser read "No saved accounts are available."
- Effect: A person who presses Back to re-read the previous step is thrown out of setup. Their list
  closes, and they land on an account chooser that may say no accounts are saved.
- Change: Keep the rule that finished steps are not rerun, but stop labelling the exit "Back". In
  LocalApp.tsx and AccountSetupApp.tsx show Back only when visit() can display the previous step;
  otherwise show one "Leave setup" text button at the panel foot. Remove Back from the lock screen and
  "Protection is enabled", which already have "Use another account" and "Back to Today".
- Code: `src/ui/ceremonyNavigation.tsx:47-77`, `src/ui/LocalApp.tsx:437-441`,
  `src/ui/AccountSetupApp.tsx:293-297`
- Second round: confirmed (G5). Confirmed on all three screens: the in-panel Back closes the workspace
  and opens /accounts 'Choose an account'. It is browser Back by another name; finished steps are
  deliberately not rerun (src/ui/ceremonyNavigation.tsx:47), so the label is what is wrong. Fix check:
  Sound and safe if only the button changes. Browser Back's leave-not-rerun rule is pinned by
  test/first-device-setup/setup.spec.ts:901-1010 through history.back(); no test presses the in-panel
  Back. A side-effect-free check exists for setup (visitableSteps,
  src/ui/firstDeviceSetupWorker.ts:113); LocalApp's visit allows only fresh, save-code and confirm-code
  (localStartup.ts:153). Simpler: hide Back when the previous step is not visitable, since each such
  screen already has a named exit. The same button is at AccountEnrollmentApp.tsx:333 and
  AccountRecoveryApp.tsx:218.

### gates-2 · Code fields do not receive focus; the heading takes it or nothing moves

major · defect · S · plan 1.13 · Account unlock, recovery-code check, local lock screen, protection check, all LocalApp / ProtectionFlow / Connect steps

- Measured: document.activeElement after each step loaded: h1#setup-title on "Unlock Alex’s account" and
  on the recovery "Check your saved copy" (both fields carry autoFocus); BODY on "Unlock your
  workspace", on the protection check and on every LocalApp, ProtectionFlow and Connect step. After a
  wrong code on the lock screen: BODY. First Tab on the lock screen lands on "Back".
- Effect: Every cold start of a protected list or account begins with a click or two Tab presses before
  the code can be typed. On local steps, screen-reader users hear nothing when the step changes.
- Change: In AccountSetupApp.tsx skip heading.focus() when the step renders CodeEntry and focus the
  input instead. Add autoFocus to LocalApp's CodeForm and ProtectionFlow's input, and refocus after a
  failed unlock. In ProtectionFlow, LocalApp, AccountEnrollmentApp and AccountRecoveryApp focus the h1
  (tabIndex -1) on step change, as Setup already does.
- Code: `src/ui/AccountSetupApp.tsx:137`, `src/ui/AccountSetupApp.tsx:211-213`,
  `src/styles/account-setup.css:46-48`, `src/ui/LocalApp.tsx:95-105`,
  `src/ui/ProtectionFlow.tsx:110-119`
- Second round: confirmed (K4). Confirmed on five screens. On the two local screens focus is on body,
  and the lock field is two Tabs away, after Back. On the three account screens the field's autoFocus is
  overridden by the heading focus effect (AccountSetupApp.tsx:211-213), so focus sits on the h1 and one
  Tab reaches the field. Fix check: Works: skip heading.focus() on the three CodeEntry states; add
  autoFocus to CodeForm and #protect-code. No test pins heading focus or form markup. Keep the title
  announced with aria-describedby on the input. Do not add heading-focus effects to AccountEnrollmentApp
  keyed on polled state: device-enrollment/flow.spec.ts:730,771 and packaged-account/sessions.spec.ts:40
  require the input to keep focus through polling.

### gates-3 · Keyboard focus ring is invisible on filled primary buttons

major · defect · S · plan 1.13 · Every .setup-primary button: account setup steps, Choose an account, Devices, Connect devices, recovery

- Measured: Tabbed to "Use another account" (focusring.mjs): outline solid 2px rgb(253,252,250), offset
  3px, on a panel of rgb(253,252,250) at 90% alpha = 1:1. Dark theme: rgb(22,22,26) ring on the same
  colour = 1:1. The ring is currentColor, which on a filled button is the page background.
- Effect: Keyboard users cannot see which main button is focused on any setup step, the chooser or
  Devices. This fails WCAG 2.4.7 Focus Visible.
- Change: In local-startup.css:39-43 replace `outline: 2px solid currentColor` with `outline: 2px solid
  var(--color-accent)` for buttons and inputs, matching `.menu-button:focus-visible` in shell.css. Add a
  browser test that tabs to a `.setup-primary` button and asserts the outline colour differs from the
  panel background in both themes.
- Code: `src/styles/local-startup.css:39-43`, `src/styles/account-setup.css:63-66`,
  `src/styles/shell.css:983-988`
- Second round: confirmed (K5). Confirmed for every .setup-primary button measured, in both themes:
  focused and unfocused look the same. Unfilled buttons and inputs on the same screens show a clear
  ring. .welcome-primary has the same rule by code only; the Welcome screen could not be reached in this
  build. Fix check: Works: var(--color-accent) gives 4.79:1 light and 5.95:1 dark against the panel.
  local-startup.css:39 is in @layer app and no unlayered outline rule in account-setup.css competes. It
  also recolours the unfilled buttons' rings; to leave those alone, set outline-color only on
  .setup-primary and .welcome-primary. No test reads outline.

### gates-4 · Wrong-code errors: three presentations, far from the field; lock failure is unannounced and over-escalated

major · defect · M · plan 6.5 · Protection check, local lock screen, account unlock, recovery-code check

- Measured: Protection: alert in body colour rgb(28,27,25), 201px below the field, after Cancel. Setup:
  red rgb(180,35,24) (6.41:1), 181px below the field, after two text buttons. Lock: no role=alert
  element exists; the heading becomes "Could not unlock"; 0px between "Recover readable writing" and the
  "Unlock code" label. No input has aria-invalid or aria-describedby.
- Effect: After one typo the person hunts for the message at the foot of the panel. On the lock screen
  they are told the list may need repair and are offered a partial export and removal.
- Change: Use one pattern: message directly under the field in --color-danger, linked by
  aria-describedby with aria-invalid, field refocused. Lock screen: keep the heading "Unlock your
  workspace" and say "That code did not open this list. Check each character and try again." Move
  LocalRecovery and removal behind a "Trouble unlocking?" disclosure below the form, styled with
  .local-form.
- Code: `src/ui/ProtectionFlow.tsx:95`, `src/ui/ProtectionFlow.tsx:139`, `src/ui/LocalApp.tsx:30-34`,
  `src/ui/LocalApp.tsx:399-422`, `src/ui/AccountSetupApp.tsx:532-536`,
  `src/styles/account-setup.css:67-69`, `src/ui/LocalRecovery.tsx:13-19`,
  `src/ui/LocalRecovery.tsx:63-74`

### gates-5 · Progress strip covers 7 of 12 setup screens, starts after the unlock code, never shows what is done

major · gap · M · plan 6.3 · Sync setup from "Set up sync" to the connected list; Connect devices and Recover have no progress at all

- Measured: Walked live: 12 screens from "Sync across devices" to the list. The strip shows on 7 and on
  none of the 5 protection screens. Finished and upcoming steps compute identically: text rgb(87,84,78),
  underline rgb(224,221,214) (1.32:1 on the panel). Labels 12px, 11.2px at 420px and below. Two
  different screens are titled "Check your saved copy".
- Effect: While saving the unlock code a person cannot tell they are on step one of several, and later
  cannot tell finished steps from upcoming ones. Two passkey approvals in a row look like a repeat.
- Change: Add "Unlock code" as the first step and render the strip in ProtectionFlow when forSync and on
  "Protection is enabled". Give finished steps a check mark and --color-text; add visible "Step 2 of 5"
  text. Rename the checks "Check your unlock code" and "Check your recovery code"; mark approvals "1 of
  2" and "2 of 2". Reuse the strip in Connect and Recover.
- Code: `src/ui/AccountSetupApp.tsx:247-254`, `src/ui/AccountSetupApp.tsx:298-309`,
  `src/styles/account-setup.css:29-45`, `src/styles/account-setup.css:161-166`,
  `src/ui/ProtectionFlow.tsx:21-32`, `docs/product-backlog.md:675-677`
- Second round: confirmed (G6). Confirmed. The strip shows on 7 of 12 screens; the five without it are
  the sync choice screen, the three unlock-code screens and 'Protection is enabled'. Finished and
  upcoming steps are styled identically; only the current step differs. Fix check: Mostly safe. Keep the
  strip off the unlock and name screens: test/first-device-setup/setup.spec.ts:548, 553, 634 and 709
  assert it is absent there. Renaming the recovery check breaks exact-heading assertions at
  test/packaged-account/recovery-progress-isolation.spec.ts:128 and multi-tab-protection.spec.ts:78;
  rename only ProtectionFlow.tsx:30. A fixed 'Step 2 of 5' is wrong when the list is already protected
  and those screens are skipped. Approval '1 of 2' needs a new field in src/account/setupProgress.ts:75
  and the worker protocol. Progress is the owner's open backlog item UX-02.

### gates-6 · Code display has no copy control, falls back to Courier and splits on phones; re-entry is typed blind

major · gap · M · plan 6.4 · "Save your unlock code", "Save your recovery code", both "Check your saved copy" fields, invitation "Copy link"

- Measured: Code element: font-family computes to `monospace` (inputs use ui-monospace), 20.8px, no
  border or background; one click selected all 29 characters. It occupies 2 lines at 412px and 360px
  ("…RCJEB-" / "MFY8A"). Check fields: type=password, autocomplete=off (recovery flow's unlock field
  uses current-password). Clicking "Copy link" changed no visible text.
- Effect: The text says to use a password manager, but nothing offers to copy the code. On a phone the
  code breaks across two lines, and a 25-character code must be retyped as dots.
- Change: Render five groups in a bordered --color-surface block using var(--font-mono), each group
  nowrap in a wrapping flex row (3+2 on phones). Add "Copy code" with a "Copied" status, and the same
  status on "Copy link". Add Show/Hide to code inputs and the hint "Capitals and hyphens don't matter".
  PRD §7.6 leaves confirmation UX to the protocol review; align AccountRecoveryApp's current-password
  with the others' off.
- Code: `src/styles/local-startup.css:59-65`, `src/ui/ProtectionFlow.tsx:69-71`,
  `src/ui/AccountSetupApp.tsx:127-138`, `src/ui/AccountSetupApp.tsx:470-472`,
  `src/ui/AccountEnrollmentApp.tsx:589-595`, `src/ui/AccountRecoveryApp.tsx:319-327`, `docs/PRD.md:2249`
- Second round: confirmed (G8). Confirmed. Both generated codes render in the generic monospace face
  (Courier on this Mac), have no copy control (one click selects the whole code), and take two lines on
  phones, breaking after a hyphen: 4+1 groups at 412 and 390, 3+2 at 360. No group is split in Chromium.
  Fix check: Font: one line, font-family: var(--font-mono) at src/styles/local-startup.css:59. Nowrap
  groups in a wrapping flex row gave 4+1 at 412 and 390 when I tried it, not 3+2; use fixed grid
  columns. Keep the hyphens as text: 17 test files read the code by aria-label. A Copy button puts the
  secret on the system clipboard; test/first-device-setup/setup.spec.ts:914-922 asserts the code is kept
  nowhere else in the page, and PRD 7.6 leaves confirmation UX to the protocol review. Copy and
  Show/Hide need the owner.

### gates-7 · The same things change name between screens, and copy uses internal vocabulary

major · polish · M · plan 6.6 · All gates: headings, field labels, errors, exit buttons, Devices, removal

- Measured: One secret has three names: "Unlock code" (field labels), "this device’s lock code" (Connect
  and Recover headings), "device-lock code" (Devices, and the error shown under an "Unlock code" field).
  The thing opened is called workspace, list, account and writing. Six exit labels: Back, Back to Today,
  Back to workspace, Back to local workspace, Back to writing, Close and return to accounts.
- Effect: A person wonders whether the "device-lock code" in an error differs from the "Unlock code"
  field above it, and what a workspace, a copied browser profile, local keys or a ceremony is.
- Change: Fix a glossary: unlock code, recovery code, passkey, your list, account; exits "Back to your
  list" and "Accounts". Protection intro: "Ask for a code each time done opens in this browser. Someone
  who copies this browser's files cannot read your list without it. Copies made before today are not
  covered." Devices: "Can read and sync", "Still connecting". Remove ceremony, local keys, revocation,
  certified, enrollment from visible strings.
- Code: `src/account/firstDeviceSetup.ts:353`, `src/ui/AccountDevices.tsx:77-86`,
  `src/ui/AccountEnrollmentApp.tsx:476`, `src/ui/AccountRecoveryApp.tsx:276`,
  `src/ui/ProtectionFlow.tsx:35-39`, `src/ui/DeviceDataRemoval.tsx:144-151`,
  `src/ui/ceremonyNavigation.tsx:52`, `src/ui/LocalApp.tsx:23`, `docs/PRD.md:328-330`

### gates-8 · Primary, secondary and text buttons are used inconsistently

minor · defect · S · plan 6.2 · All gates; most visible on Choose an account, protection steps, Connect devices

- Measured: The forward action computes transparent with a 1px rgb(28,27,25) border on sync choice,
  protection, lock and removal, and filled rgb(28,27,25) on setup steps and Devices. Chooser: three
  filled buttons at once. Connect: outlined "Connect this device" above filled "Create invitation";
  "Copy link" and "Check again" identical, 6px apart. Text buttons are centred inside .local-form and
  left-aligned elsewhere.
- Effect: Midway through one journey the main button changes from outline to solid. On the chooser three
  solid buttons compete, so nothing signals the usual choice.
- Change: Define three button classes in local-startup.css: filled primary (one per panel), outlined
  secondary, text. Apply the filled style to the single forward action in LocalApp, ProtectionFlow,
  DeviceDataRemoval and enrollment forms. On the chooser make the three section buttons outlined so
  account rows lead. Left-align text buttons inside .local-form with `justify-self: start`.
- Code: `src/styles/local-startup.css:27-48`, `src/styles/account-setup.css:63-66`,
  `src/ui/AccountSignIn.tsx:193`, `src/ui/AccountSignIn.tsx:199`, `src/ui/AccountSignIn.tsx:214`,
  `src/ui/ProtectionFlow.tsx:50-60`, `src/ui/AccountEnrollmentApp.tsx:427`,
  `src/ui/AccountEnrollmentApp.tsx:441`

### gates-9 · Screen chrome differs: three brand marks, two heading scales, backdrop on and off, unstyled link and subheadings

minor · defect · M · plan 6.1 · Devices, Connect devices, protection steps and removal compared with the standard panel

- Measured: Brand: span rgb(180,85,42) 20px/650 on panels; p rgb(87,84,78) 17px/650 at x=416 on Devices;
  p.setup-eyebrow rgb(28,27,25) 17px/400 with no CSS rule on Connect. h1 38.4px with -1.536px tracking
  versus 28.8px on Devices. h2 17.6px/400, 0 top margin, beside 17px body. "Close and return to
  accounts" computes rgb(0,0,238) underlined. The backdrop is absent on the three protection steps
  between two screens that have it, and on removal and Devices.
- Effect: The screens look built at different times: the background appears and disappears between
  steps, Devices looks unfinished, and Connect devices has a browser-default blue link and headings that
  read as body text.
- Change: Extract one GatePanel component (backdrop, panel, brand, exit, h1) and use it in
  ProtectionFlow, DeviceDataRemoval, AccountDevices, AccountEnrollmentApp and AccountRecoveryApp. Delete
  .setup-eyebrow. Style `.local-startup h2` at 1.125rem/600 with 1.75rem top margin and `.local-startup
  a` like .local-secondary. Ask the owner whether legible sample writing behind a lock screen should
  stay.
- Code: `src/ui/AccountDevices.tsx:39-44`, `src/ui/AccountEnrollmentApp.tsx:332`,
  `src/ui/AccountEnrollmentApp.tsx:690-699`, `src/styles/local-startup.css:11-23`,
  `src/styles/local-startup.css:198-208`, `src/ui/ProtectionFlow.tsx:21-23`,
  `src/ui/DeviceDataRemoval.tsx:124-126`, `src/ui/WorkspaceBackdrop.tsx:3`

### gates-10 · Connect devices puts three jobs and about 1,000px of text on one screen

minor · gap · M · plan 6.8 · Connect devices (/connect/choose and its later states), reached from "Use another account" and from Devices

- Measured: Panel height 978px at 1440x900 (scrolls 1018/900), 1000px on Pixel 7, 1272px at 360x640. The
  h1 and intro sentence are identical on the choose, unlock and invitation states. From code only (not
  offered by this development service): "Recover with a saved recovery code" is the first and only
  filled button, and the disconnection of previous devices is stated three steps later.
- Effect: Someone adding a phone must read about invitations in both directions on one long page. Where
  recovery is offered, the option that disconnects their other devices comes first and looks most
  important.
- Change: Turn /connect/choose into three rows: "I have an invitation link", "Invite another device from
  here", and last, as a text button, "I've lost all my devices" with "Recovery disconnects your other
  devices". Give each job its own step and heading. Rename the chooser entry "Connect or recover a
  device". This also answers backlog "Reconnect versus account recovery".
- Code: `src/ui/AccountEnrollmentApp.tsx:336-340`, `src/ui/AccountEnrollmentApp.tsx:370-385`,
  `src/ui/AccountEnrollmentApp.tsx:429-433`, `src/ui/AccountEnrollmentApp.tsx:453-458`,
  `src/ui/AccountEnrollmentApp.tsx:555-573`, `src/ui/AccountSignIn.tsx:199-210`,
  `src/ui/AccountRecoveryApp.tsx:335-340`, `docs/product-backlog.md:899-902`

### gates-11 · Account chooser shows raw 43-character IDs, puts removal beside each account, and hides the local list

minor · decision · S · plan 6.11 · Choose an account (/accounts); the same ID block on account unlock, Devices and Connect

- Measured: Account ID: 43 characters in 12px monospace, wrapping to two lines at 412px; the row's
  action "Unlock →" is 0.8rem. "Remove from this device" is a full-size text button directly under each
  row in body colour. With only a protected local list on the device, the chooser reads "No saved
  accounts are available." above "Open local-only workspace".
- Effect: The chooser shows a string nobody can read or compare, gives removal the same weight as
  navigation, and tells someone with a protected list that nothing is saved.
- Change: Owner's call: show the name plus an 8-character short code, with the full ID under "Details"?
  The trade-off is that short codes may collide; the full ID stays one tap away. Independently: list the
  local list as a row ("Your list on this device"), and move "Remove from this device" into the row's
  details.
- Code: `src/ui/AccountSignIn.tsx:84-106`, `src/ui/AccountSignIn.tsx:163`,
  `src/ui/AccountSignIn.tsx:191-211`, `src/ui/AccountIdentity.tsx:1-9`,
  `src/styles/account-setup.css:88-102`
- Recorded decision: src/ui/AccountIdentity.tsx:1 (code comment: "Keep the full account ID visible;
  truncated prefixes need not be unique."). No matching entry found in docs/PRD.md or
  docs/product-backlog.md.

### gates-12 · Boot and transition states are a bare paragraph in the top-left corner; failure screens are unstyled

minor · defect · S · plan 6.1 · "Opening…", "Opening your saved list…", "Locking and finishing storage operations…", and the main.tsx failure screens

- Measured: Live, with one lazy module delayed 4 s: the "Opening…" paragraph box is at x=0, y=0,
  1440x27, 17px, no margin or padding. main.tsx's failure markup rendered with the app's stylesheet (not
  reachable on this development server): h1 28.8px at x=20, no panel or brand; "Try again" (x 20-123)
  and "Open local-only workspace" (x 123-364) touch with 0px between them.
- Effect: Between screens the app flashes a line of text in the top-left corner. If the service cannot
  be reached, the person sees what looks like an unstyled error page.
- Change: Add one GateStatus component (centred panel, brand, message, role=status, shown after 300 ms)
  for every Suspense fallback, defaultPendingComponent and navigation.leaving. Put the main.tsx and
  SavedSetupReadError failure screens in the standard panel with one filled and one outlined button and
  a gap. Style the not-found link.
- Code: `src/main.tsx:26`, `src/main.tsx:66-72`, `src/main.tsx:100`, `src/main.tsx:109-124`,
  `src/ui/AccountPreview.tsx:39-46`, `src/ui/AccountPreview.tsx:163-164`,
  `src/ui/AccountPreview.tsx:236`, `src/ui/AccountPreview.tsx:280`, `src/ui/LocalApp.tsx:211`,
  `src/ui/AccountSetupApp.tsx:215`

### gates-13 · On small phones several panels exceed the screen and the main button is below the fold

minor · defect · S · plan 6.12 · 360x640: "Protect on this device", "Set up sync for this list", "Save your recovery code", "Choose an account"; the name step at 1440x900

- Measured: At 360x640 (back.mjs): "Protect on this device" (for sync) panel 742px, main button bottom
  at y=677; "Set up sync for this list" 939px, button at y=874; "Save your recovery code" 788px, button
  at y=723; "Choose an account" 845px. At 1440x900 the name step is 864px and scrolls 904/900. Panel
  padding 24px plus 20px gutter leaves 272px for text.
- Effect: On a small phone the person must scroll to find the button on three setup steps, and the
  warning that a lost recovery code cannot be replaced is cut off at first view.
- Change: Below 30rem width remove the panel border, shadow and outer gutter, use 1.25rem padding, set
  `.workspace-gate h1` to 1.5rem with 1rem top margin, and move the exit to the panel foot (about 120px
  saved). Shorten the ProtectionFlow intro to two short paragraphs. Put the recovery warning above the
  code.
- Code: `src/styles/local-startup.css:2-6`, `src/styles/local-startup.css:82-88`,
  `src/styles/local-startup.css:182-194`, `src/styles/local-startup.css:203-208`,
  `src/ui/ProtectionFlow.tsx:35-49`
- Second round: confirmed (M7). At 360x640, five of 13 gate screens scroll, and on three the main button
  is cut by or below the fold: Protect on this device (627-677), Set up sync for this list (824-874) and
  Save your recovery code (673-723). Fix check: With the CSS part injected in the page (no border,
  shadow or gutter; 1.25rem padding; 1.5rem h1), Continue moves to 561-611 and 'I saved my recovery
  code' to 581-631, 9 px above the fold. 'Continue to passkey setup' stays at 739-789, 149 px below:
  that screen needs shorter content or a primary action pinned with `position: sticky; bottom: 0` inside
  .local-startup. The rules belong in local-startup.css's `@layer app` block.

### gates-14 · Removal has no danger styling and its entry sits directly under Unlock

minor · gap · S · plan 6.13 · "Remove from this device": entry buttons on lock, unlock and chooser screens, and the confirmation step

- Measured: Armed "Remove local data": transparent background, 1px rgb(28,27,25) border, identical to
  "Unlock" and "Continue"; --color-danger (#b42318) exists and is not used. On the lock screen "Remove
  from this device" starts 12px under the Unlock button (y=589 against 577). Typing lowercase "remove"
  leaves the button disabled with no hint; focus is not placed in the field (BODY).
- Effect: The one irreversible action on these screens looks like every other button, and its entry
  point is the first thing under Unlock, where a mistaken tap is easy.
- Change: Fill the final button with --color-danger and label it "Remove from this browser". Accept
  "remove" in any case, or say "in capitals" in the label. Focus the field on the confirm step. On lock
  and unlock screens place the entry after "Use another account" in --color-text-dim, or inside "Trouble
  unlocking?".
- Code: `src/ui/DeviceDataRemoval.tsx:14-28`, `src/ui/DeviceDataRemoval.tsx:152`,
  `src/ui/DeviceDataRemoval.tsx:170-182`, `src/ui/LocalApp.tsx:422`, `src/styles/theme.css:25`

## Visual system and craft · 6.5

The everyday shell has a coherent base: tokenised colour, a well-set editor, cards that do not shift
when edited. That is 7-level work. It is held to 6.5 by an artefact on every screen (edge shadows from
off-screen panels), 11-12px labels at 3.5:1 on every card, browser-default focus rings on card actions,
and gate and security screens that look default in places (Courier codes, a native disclosure triangle,
two primary button styles, an unstyled wordmark). Not 6, because the daily surfaces are consistent and
the faults are narrow and cheap to fix. Not 7, because "some areas look unstyled or default" is
literally true of the gates.

Keep:

- Colour is tokenised and complete: 126 of 141 colour uses go through tokens and all 21 colour tokens
  have a dark value (src/styles/theme.css:12-58). Keep the single source.
- Static card render and mounted editor share one geometry element (src/styles/cards.css:186-193,
  cardTheme in src/editor/theme.ts:121-180). Comparing wide-light 09-today-populated with
  14-next-card-editing, only the border colour changes; no text moves.
- Goals editor typography: 17px at 1.6 line height on a 40rem measure, headings at 1.5/1.3/1.15em weight
  650, syntax marks dimmed, checkbox sized inside the line box (src/styles/markdown.css:63-147,
  src/editor/theme.ts:51-62). It reads like a writing tool.
- Light palette: warm paper neutrals (hue 40) with one burnt-orange accent and no decoration
  (src/styles/theme.css:12-33).
- The stacked day sheets with the neighbouring days peeking above and below
  (src/styles/shell.css:339-364) are structural and distinctive; this is the nearest thing to a visual
  signature.
- Where a focus rule exists in the shell it is the same one, 2px solid accent, across 11 rules; panel
  motion uses one duration and easing token with a global reduced-motion reset
  (src/styles/tokens.css:51-52, src/styles/reset.css:51-58).

### visual-1 · Off-screen panels cast a 40px shadow onto the screen edges

major · defect · S · plan 1.15 · Shell, all breakpoints, light and dark

- Measured: Playwright, elements with a box-shadow whose box lies wholly off-screen: wide 1
  (.unfiled-panel, right edge at x=0, z-index 5), medium 2 (plus .menu), narrow 3 (plus .goals starting
  at x=412). Shadow is 0 0 40px at 0.18 alpha in light and 0.5 in dark. Removing the three shadows in
  the page changed the 60px edge strips (left at all widths, right at narrow).
- Effect: A grey gradient about 40px wide runs down the left edge of every screen, and both edges on
  phones; it is darker in dark mode. It looks like a rendering fault and it sits over the menu and the
  writing all day.
- Change: In shell.css take `box-shadow: var(--shadow-panel)` off the resting rules. Apply it to
  `.unfiled-panel` only under `.shell[data-unfiled='open']`, and to the `.menu` and `.goals` overlays
  only while `data-menu` or `data-goals` is `open` or `dragging` (or scale the shadow alpha by
  `--menu-progress` / `--goals-progress`). Add a geometry test asserting that no element with a
  box-shadow lies wholly outside the viewport.
- Code: `src/styles/shell.css:113-128`, `src/styles/shell.css:194-212`, `src/styles/theme.css:32`,
  `src/styles/theme.css:57`
- Second round: confirmed (M3). Closed panels keep a 40 px shadow whose visible part is a gradient about
  30 px wide: on the left edge at every width (.unfiled-panel, plus .menu below wide) and on the right
  edge at narrow only (.goals). At wide the right edge is clean. Fix check: The `[data-...='closed'] {
  box-shadow: none }` rule clears the rest state, but sampled on close the shadow is gone at t=3 ms
  while 272 px of menu is still on screen. Adding `transition: box-shadow var(--duration-snap)
  var(--ease-snap)` to the three panels fades it with the slide (m3-fix.mjs). Place the rule after
  shell.css:194-212, which has equal specificity. No test or PRD line covers shadows. Scaling alpha by
  progress needs the token split in theme.css:32 and 57.

### visual-2 · Card actions and section labels are 11-12px in a 3.5:1 grey

major · defect · S · plan 2.2 · Today cards, collection headings, card breadcrumb, menu notes; every profile

- Measured: Computed styles: .card-action 11px weight 400, letter-spacing 0.22px, #8b877f on #fdfcfa =
  3.49:1 (dark #6f6c67 on #16161a = 3.45:1). Collection heading 12px/600 uppercase 3.49:1. Card
  breadcrumb 12px 3.49:1. .menu-note 13px on surface 3.20:1. The same pixel sizes compute on the Pixel 7
  profile (17 text nodes at 11px). WCAG AA asks 4.5:1.
- Effect: The controls used on every card (Done, Later, Remove) and the Next, Done and Scheduled labels
  are the smallest and faintest text on screen. They are hard to read, more so on a phone, and make the
  page look timid and technical.
- Change: Set `--color-text-faint` to about #6e6a63 in light (5.25:1 on bg, 4.81:1 on surface) and
  #8f8c86 in dark (5.38:1 and 4.95:1). Raise `.card-action` and `.collection-action` from 0.6875rem to
  0.8125rem and drop their letter-spacing; raise `.card-goals-context` to 0.8125rem. None of this
  touches `.card-surface`, so the static render and the editor stay identical.
- Code: `src/styles/cards.css:60-70`, `src/styles/cards.css:201-208`, `src/styles/cards.css:250-258`,
  `src/styles/shell.css:887-893`, `src/styles/theme.css:16`, `src/styles/theme.css:41`

### visual-3 · Gate and security screens use a second, partly default visual language

major · defect · M · plan 6.1 · Protect, unlock, remove from device, sync setup, connect devices, devices, account chooser

- Measured: Computed on 9 local gate states at 1440px: h1 38.4px, weight 400, letter-spacing -1.54px (no
  other heading in the app is weight 400). Primary button is a 1px #1c1b19 outline on transparent,
  448x50, the same box as the text input above it; screens using `.setup-primary` have a filled button
  instead. Secondary button text starts at x=481 against a heading at x=465 (16px indent) and is centred
  when inside a form. Generated codes compute to `monospace` (Courier); inputs to ui-monospace. Blurred
  backdrop on 3 of 9 states. Wordmark: 20px/650 accent, or 17px/400 body colour (`.setup-eyebrow` has no
  rule), or dim. On Connect devices the gap under the button is 0px and h2 is 17.6px/400.
- Effect: The screens where people save an unlock code, recover, or delete their data look like a
  different, unfinished product: black outlined boxes, a typewriter-face code, a browser-default
  disclosure triangle, an error line in body colour below Cancel, and a permanent 'Remove local data'
  button identical to 'Continue'.
- Change: Define gate button rules once in local-startup.css and use them everywhere: `.gate-primary`
  (filled `--color-text`), `.gate-secondary` (outlined `--color-border`), `.gate-link` (no side padding,
  left-aligned with the text), `.gate-danger` (`--color-danger`). Give `.local-generated-code` and
  `.account-identity code` `font-family: var(--font-mono)`. Set gate h1 to weight 600, -0.02em. Style
  `.local-recovery` and error text (`--color-danger`, next to the field). One wordmark class; backdrop
  on all gates or none.
- Code: `src/styles/local-startup.css:27-48`, `src/styles/local-startup.css:59-65`,
  `src/styles/local-startup.css:203-208`, `src/styles/account-setup.css:63-66`,
  `src/styles/account-setup.css:98-102`, `src/ui/ProtectionFlow.tsx:49-60`,
  `src/ui/AccountEnrollmentApp.tsx:332`, `src/ui/AccountDevices.tsx:39-41`,
  `src/ui/LocalRecovery.tsx:13-14`

### visual-4 · What reads as severe: outlines on same-colour ground, tight radii, tracked small caps

major · decision · M · plan 8.1 · Shell at rest, all breakpoints (backlog UX-03, open)

- Measured: Wide shell at rest with five cards: 20 fully outlined boxes (30 counted, less 10 inside
  closed menu sections) and up to 12 hairline rules; 0 resting shadows. Page, day panel and card all
  compute to #fdfcfa, separated only by a border at 1.32:1. Every control radius is 3px or 6px. Section
  labels are 12px uppercase with 0.08em tracking. Every card title is 17px weight 550. The Goals column
  alternates four bands: header bg, editor surface, transfer row surface, destination row bg.
- Effect: The page is a grid of thin grey rectangles with small capital labels and bold first lines;
  nothing is filled or rounded enough to feel soft. It reads like a form or a ledger rather than a
  notebook, and the main writing area sits on the greyer of the two tones.
- Change: One direction for UX-03, tokens then rules. Tokens: `--radius-1` 3 to 6px, `--radius-2` 6 to
  10px, `--radius-3` 12 to 16px; add `--color-ground` one step below `--color-bg` per theme (light
  #f4f2ee, dark about #111114). Rules: day body on ground, cards stay `--color-bg` with a border only on
  hover, focus and editing; drop the `.day-panel` border; Goals editor on `--color-bg`; section labels
  sentence case 13px `--color-text-dim`. Colour and radius only, so `.card-surface` geometry is
  untouched.
- Code: `docs/product-backlog.md:678-680`, `src/styles/tokens.css:35-37`,
  `src/styles/shell.css:339-359`, `src/styles/cards.css:143-152`, `src/styles/cards.css:60-70`,
  `src/styles/cards.css:186-193`, `src/styles/cards.css:215-219`, `src/styles/shell.css:1121-1136`

### visual-5 · Card actions and eight other control classes show the browser's blue focus ring

minor · defect · S · plan 2.4 · Today cards, compose Add, day header actions, menu trigger, onboarding note, Goals outline; gates use a third style

- Measured: Tabbing at 1440px: `.card-action` and `.card-reorder-handle` compute `outline: 1px auto
  rgb(0,95,204)` (dark: rgb(153,200,255)), the user-agent default. Controls with a rule compute `2px
  solid #b4552a`. Gate buttons use `2px solid currentColor`, offset 3px. By reading the CSS, no
  `:focus-visible` rule exists for .card-action, .compose-submit, .panel-action, .menu-trigger,
  .collection-action, .onboarding-note button, .unfiled-trigger, .goals-outline-item or .day-peek (first
  two verified live). Compose focus is a 1px border change to #d9a68b, 2.09:1 against the page.
- Effect: Keyboard users see three focus styles: an orange ring on some controls, a blue browser ring on
  every card action, a black ring on gate screens. The compose field barely changes when focused. Blue
  appears nowhere else in the palette.
- Change: Add one rule in `@layer app`: `:where(button, summary, [tabindex], input, select,
  textarea):focus-visible { outline: 2px solid var(--color-accent); outline-offset: 2px; }`, and delete
  the eleven per-component copies, keeping only the `-2px` offset overrides. Give
  `.compose-field:focus-visible` the same ring instead of `outline: none`. Use the accent ring on gate
  screens as well.
- Code: `src/styles/cards.css:250-264`, `src/styles/cards.css:331-334`, `src/styles/cards.css:340-346`,
  `src/styles/shell.css:531-552`, `src/styles/shell.css:690-703`, `src/styles/shell.css:983-989`,
  `src/styles/local-startup.css:39-43`

### visual-6 · About 19 button treatments in the shell; menu buttons are drawn exactly like inputs

minor · defect · M · plan 2.5 · Menu, day header, cards, compose, Goals header and footer, gates

- Measured: Computed signatures at 1440px with all menu sections open: 16 distinct over 68 controls, 13
  once the scrim, the day peeks and the current-day variant are set aside; by CSS rule about 19 in the
  shell plus 6 on gates. Heights 24, 28, 30.8, 32, 40, 44, 45.2px; sizes 11, 12, 13, 15, 17px; radii 3
  and 6px. Menu: .menu-day, .menu-button, date control, summary rows. Day header: .panel-action,
  .menu-trigger, .unfiled-trigger. Cards: .card-action, grip. Compose: .compose-submit. Goals header:
  root crumb, crumb label, crumb menu. Goals footer: segmented (28px, r3, 600), more (28px, r3),
  destinations (32px, r6, 400), menu items. Gates: default outline, .local-secondary, .setup-primary,
  .welcome-primary, picker row. `.menu-button` and `.menu-input` both compute 239x40, padding 8px 12px,
  1px #e0ddd6, #fdfcfa, 13px, left-aligned. Add is 30.8px beside a 45.2px field, centre 7.2px lower.
- Effect: In the menu, 'Save preferences' and 'Export markdown' look like text fields. In the Goals
  footer three kinds of button sit within 60px of each other. The small Add button hangs off the bottom
  corner of its field.
- Change: Reduce to four treatments on three height tokens (`--control-sm: 1.75rem`, `--control-md:
  2.25rem`, `--control-touch: 2.75rem`): quiet text action (cards, headers), outlined (Add, more,
  destinations), filled-quiet (menu buttons: `--color-surface` fill, no input look), segmented. One
  radius, `--radius-2`, for all. Make `.compose-submit` the height of a single-line field and align it
  to the first line.
- Code: `src/styles/shell.css:531-543`, `src/styles/shell.css:965-977`,
  `src/styles/shell.css:1003-1031`, `src/styles/shell.css:1176-1192`, `src/styles/shell.css:1232-1267`,
  `src/styles/cards.css:250-258`, `src/styles/cards.css:310-351`
- Second round: narrowed (M5). 67 font-size declarations use 21 distinct written values (15 fixed sizes,
  the rest relative or inherited) and one size token. The shell has about 18 button classes that render
  as 13 distinct treatments at 1440, 10 ignoring disabled states; the gate screens walked show 4, about
  7 by rule with Welcome. Fix check: Size tokens are safe for cards: both renders read var(--font-size)
  and one shared title rule (cards.css:215-219), checked by test/geometry/cards.spec.ts and
  card-context.spec.ts:170-186. Changing the 0.875rem and 0.8125rem menu text must pass
  sidebar-polish.spec.ts (labels fit at 280 px and a 32 px root). 550 to 600 rewraps titles the same in
  both renders. Editor sizes must stay in theme.ts as var(--token), per codebase.md:53-63.

### visual-7 · Goals header and footer do not share the document's left edge

minor · defect · S · plan 4.4 · Goals panel at wide widths; day header; menu date control

- Measured: Left edge of the first text glyph measured from the panel edge (Range client rects). Goals:
  header 13px, footer buttons 13px, document text 47px at 1440 wide and 191px at 1920 wide, because the
  40rem measure is centred. Today: header title 13px, section labels 17px, card text 30px. Menu: date
  text at x=25, section headings and day buttons at x=16. The comment at shell.css:411 says the
  breadcrumb shares the document's left edge.
- Effect: On a wide screen the Goals title and the Copy and Move buttons sit hard left while the writing
  floats in the middle of the panel, up to 178px away. In Today and the menu, titles start a few pixels
  off the content below them.
- Change: Wrap the Goals header content, `.goals-meta` and `.goals-destinations` in an inner element
  with `max-width: var(--measure); margin-inline: auto; padding-inline: var(--space-4)` so the three
  bands share the editor's column (or left-align the editor with `margin: 0`). Set `.panel-header`
  inline padding to `--space-4` to match `.day-body`. Give `.menu-date-control` `margin-inline: calc(-1
  * var(--space-2) - 1px)`.
- Code: `src/styles/shell.css:411-420`, `src/editor/theme.ts:51-62`, `src/styles/shell.css:390-399`,
  `src/styles/shell.css:559-575`, `src/styles/shell.css:738-750`, `src/styles/shell.css:1224-1230`

### visual-8 · No transitions on hover, focus, disclosure or the Done fade

minor · polish · S · plan 2.6 · All interactive controls; Done cards

- Measured: CSS inventory: 6 transition declarations in total, each a panel or day-track snap (220ms) or
  the breadcrumb chevron rotation. Computed `transition-duration` is 0s on .card, .card-action,
  .menu-day, .menu-button, .compose-field, the disclosure summary, breadcrumb labels and Goals
  destination buttons. Done card opacity goes from 0.33 to 1 in one frame on hover.
- Effect: Every colour, border and opacity change is instantaneous. Moving the pointer down the Done
  list makes cards flash from ghost to full strength. The abruptness adds to the hard feel.
- Change: Add `--duration-quick: 120ms` to tokens.css and one rule: `:where(button, summary, input,
  textarea, .card) { transition: color, background-color, border-color, opacity var(--duration-quick)
  ease-out; }`. Use about 180ms for the Done card opacity and the summary chevron. The existing
  reduced-motion reset already shortens these to 1ms. No geometry animates, so typing and layout are
  unaffected.
- Code: `src/styles/tokens.css:51-52`, `src/styles/cards.css:154-162`, `src/styles/cards.css:260-264`,
  `src/styles/shell.css:842-844`, `src/styles/reset.css:51-58`

### visual-9 · No product mark inside the app; wordmark drawn three ways; icon is a generic tick

minor · decision · M · plan 8.2 · Shell, gate screens, favicon and install icons

- Measured: The word 'done' appears in no shell element. On gates it computes to 20px/650 accent, to
  17px/400 body colour (`.setup-eyebrow`, no rule), or to dim 650 (Devices). The blurred backdrop mock
  shows a 'done' wordmark in the menu that the real menu does not have. Icon: orange tick on #16161a.
  Manifest background and theme colour are #16161a for light-mode users as well.
- Effect: Once inside, only the orange accent says which app this is. The home-screen icon is the tick
  most to-do apps use, on a dark tile that does not match the light paper interface. What is
  distinctive, the stacked day sheets and warm paper, is not used as identity.
- Change: Owner's call; the mascot is still listed as a separate creative pass. Cheapest consistent
  step: one `.wordmark` rule (lowercase, 650, -0.04em, accent) used on every gate, and optionally once
  at the top of the menu. Redraw the icon on the paper colour using the peeking day sheets, or the snail
  if that pass happens. Set manifest `background_color` to #fdfcfa. Question: does a quiet wordmark in
  the menu still count as getting out of the way?
- Code: `public/favicon.svg:1-5`, `public/manifest.webmanifest:14-15`,
  `src/styles/local-startup.css:11-14`, `src/styles/local-startup.css:198-202`,
  `src/ui/WorkspaceBackdrop.tsx:9`, `src/ui/Menu.tsx:126-130`, `docs/product-backlog.md:874-875`

### visual-10 · Type scale: 21 font sizes, 6 weights and 7 letter-spacings, one size token

minor · gap · M · plan 2.2 · All stylesheets; most visible in the menu and gates

- Measured: PostCSS inventory of src/styles plus theme.ts: font-size 21 distinct values in 67
  declarations, 3 through a token. Shell chrome uses 11, 12, 13, 14, 15 and 17px, five steps 1px apart;
  gates add 0.7, 0.8, 0.85, 1.1 and 1.3rem. font-weight 400, 500, 550, 600, 650, 700 with no tokens.
  line-height 10 values; letter-spacing 7 values. Live at 1440px: 12 size and weight pairs visible in
  the shell.
- Effect: Text in the menu changes size or weight almost row by row (15/500 headings, 14/600
  subheadings, 14 toggles, 13 rows and notes), so hierarchy registers as noise. Weights 550 and 650 may
  render heavier on fonts that lack those instances (not tested here).
- Change: Add `--text-xs: 0.75rem; --text-sm: 0.8125rem; --text-md: 0.9375rem; --text-lg:
  var(--font-size)` and `--weight-medium: 500; --weight-strong: 600`. Map every chrome size to one of
  the four (retire 0.6875, 0.7, 0.8, 0.85, 0.875 and 1.1rem) and replace 550 and 650 with 600. The card
  title weight lives in one shared rule (cards.css:215-219), so both renders move together; rerun
  test/geometry/cards.spec.ts.
- Code: `src/styles/tokens.css:17`, `src/styles/cards.css:215-219`, `src/styles/markdown.css:64-67`,
  `src/styles/shell.css:401-404`, `src/styles/shell.css:834-838`, `src/styles/shell.css:880-885`,
  `src/styles/account-setup.css:86`, `src/styles/account-setup.css:141`,
  `src/styles/account-setup.css:164`, `src/styles/local-startup.css:15-22`
- Second round: narrowed (M5). 67 font-size declarations use 21 distinct written values (15 fixed sizes,
  the rest relative or inherited) and one size token. The shell has about 18 button classes that render
  as 13 distinct treatments at 1440, 10 ignoring disabled states; the gate screens walked show 4, about
  7 by rule with Welcome. Fix check: Size tokens are safe for cards: both renders read var(--font-size)
  and one shared title rule (cards.css:215-219), checked by test/geometry/cards.spec.ts and
  card-context.spec.ts:170-186. Changing the 0.875rem and 0.8125rem menu text must pass
  sidebar-polish.spec.ts (labels fit at 280 px and a 32 px root). 550 to 600 rewraps titles the same in
  both renders. Editor sizes must stay in theme.ts as var(--token), per codebase.md:53-63.

### visual-11 · The accent carries about a dozen meanings and warning is the same hue

minor · defect · S · plan 2.1 · Colour roles across shell and editor

- Measured: `--color-accent` is used 13 times and `--color-accent-dim` 3: focus ring, current day,
  Next-is-full count, connected sync dot, drop indicator, link, checked task, caret and selection, list
  markers, setup step, wordmark, and hover on `.card-action-danger`. HSL: accent h19 s62 l44, warning
  h15 s67 l37 (4 degrees apart), danger h4. Accent on surface is 4.40:1 (links in Goals).
- Effect: Orange means 'you are here', 'full', 'connected', 'link', 'checked' and, on hover, 'this
  deletes'. The unfiled warning pill is nearly the same orange, so a warning does not look different
  from an ordinary highlight.
- Change: Restrict `--color-accent` to interaction and selection: focus, caret, selection, current day,
  links, checked boxes. Show a full Next count in `--color-text` at weight 600; make the connected dot
  `--color-text-dim` (offline stays `--color-mark`); use `--color-danger` at cards.css:304. Move
  `--color-warning` to an amber near hue 40 (light about #8a5a00, dark about #e0b050) so it separates
  from the accent.
- Code: `src/styles/theme.css:20-25`, `src/styles/cards.css:77-79`, `src/styles/cards.css:304-306`,
  `src/styles/shell.css:1015-1018`, `src/styles/shell.css:1069-1071`, `src/styles/shell.css:705-718`,
  `src/styles/markdown.css:52-61`, `src/styles/markdown.css:132-135`

### visual-12 · Dark theme swaps the warm paper neutrals for blue-grey ones

minor · decision · S · plan 8.1 · Dark colour scheme, all surfaces

- Measured: All 21 colour tokens have a dark value, so parity is complete and dark was hand-picked, not
  derived. HSL: light bg, surface and border are hue 40-42. Dark bg #16161a, surface #1e1e23, border
  #2e2e34 and code-bg #202027 are all hue 240, while dark text, dim, faint and mark stay hue 37-43. Text
  contrast matches light (dim 6.92:1, faint 3.45:1). Four shadows are fixed literals that do not change
  with the theme.
- Effect: Dark mode is complete and legible, but it is a cool slate interface with warm text where light
  mode is warm paper. The product's one consistent colour idea changes with the system setting.
- Change: Decide whether dark should be the same paper at night. If yes, move the dark neutrals to hue
  40 at the same lightness: bg about #171614, surface #1f1e1b, border #302e2a, code-bg #222120,
  quote-bar #3c3a35, and update theme-color and the icon tile to match. Replace the four literal shadows
  with `--shadow-panel` or a new per-theme `--shadow-raised` token.
- Code: `src/styles/theme.css:12-33`, `src/styles/theme.css:35-58`, `src/styles/shell.css:631`,
  `src/styles/shell.css:1409`, `src/styles/local-startup.css:259`, `src/styles/cards.css:176`

### visual-13 · Six icons, six stroke weights; arrows are text glyphs

minor · polish · S · plan 8.2 · Menu, day header, cards, Goals header and footer

- Measured: Inline SVGs, rendered size and stroke (attribute scaled by size over viewBox): menu 18px,
  1.5px; calendar 18px from a 24 box, 1.13px; warning 15px from an 18 box, 1.25px with one path at
  0.83px; breadcrumb chevron 12px, 1.25px; grip 14px, 2px round dots; more 16px, filled 3px dots. The
  disclosure chevron is a 6.4px CSS box with 1px borders. 'Goals' and 'Unlock' buttons use the arrow
  character; breadcrumbs use the single-angle quote.
- Effect: Icons a few centimetres apart have visibly different line weights and dot sizes: the calendar
  is thinner than the menu icon, and the three-dot button's dots are larger than the grip's. Small, but
  it reads as unfinished.
- Change: Create src/ui/icons.tsx with one convention: 16px box, viewBox 0 0 16 16, stroke 1.5, round
  caps and joins, `currentColor`, `aria-hidden` and `focusable=false`. Redraw the six icons to it, add
  chevron-right and arrow-right SVGs to replace the CSS chevron and the arrow character, and use 2px
  dots for both grip and more.
- Code: `src/ui/Card.tsx:495-504`, `src/ui/GoalsActionsMenu.tsx:105-109`, `src/ui/Menu.tsx:131-142`,
  `src/ui/GoalsNavigation.tsx:187-196`, `src/ui/DayPanel.tsx:232-254`, `src/styles/shell.css:822-832`,
  `src/ui/Card.tsx:431`

### visual-14 · Unlayered account-setup.css defeats a layered menu rule; duplicates and literals in gate styles

minor · defect · S · plan 1.18 · Stylesheets; visible in the menu Account section and on gates

- Measured: Probe: a `.account-identity` placed inside `.menu` computes 12px with margin 12px 0 24px;
  the layered override at shell.css:991 (13px, margin 0) loses to the unlayered file. `.menu-note` is
  declared twice (line-height 1.6, then 1.5; 19.5px computes). The fallback in `var(--color-danger,
  #b64234)` differs from the token #b42318. Disabled opacity is 0.4, 0.5 or 0.55. Token use by property:
  colour 126 of 141, radius 31 of 37, shadow 5 of 11, spacing 172 of 268, font-size 3 of 67, control
  heights 0 of 40. Token use by file: shell.css 233 of 718 declarations, cards.css 78 of 162,
  local-startup.css 37 of 161, account-setup.css 20 of 104.
- Effect: Mostly invisible, but it is why the Account ID block in the menu differs in size and spacing
  from the rows around it, and why gate screens drift from the shell: their values are typed by hand,
  not taken from the shared scale.
- Change: Wrap account-setup.css, `.sync-notice` and `.workspace-status` in `@layer app` and import
  account-setup.css from index.css. Delete the first `.menu-note` block and the `#b64234` fallbacks. Add
  `--opacity-disabled: 0.45`. Replace gate literals with `--space-*` tokens. Add a lint rule or a test
  built on the inventory script that forbids raw font-size, colour and shadow values outside tokens.css
  and theme.css.
- Code: `src/styles/account-setup.css:1`, `src/styles/account-setup.css:88-93`,
  `src/styles/shell.css:991-995`, `src/styles/shell.css:887-893`, `src/styles/shell.css:1113-1117`,
  `src/styles/account-setup.css:68`, `src/styles/shell.css:1395-1410`,
  `src/styles/local-startup.css:249-263`, `src/styles/index.css:14-22`
- Second round: confirmed (M4). account-setup.css is unlayered, so its `.account-identity` rule (12px,
  margin 12px 0 24px) beats the layered `.menu .account-identity` (13px, margin 0) in a connected
  account's menu. That is the only selector in shell.css it collides with. Fix check: Wrapping the file
  in `@layer app` works if it stays last in that layer: `.account-choice-section h2`, its `> p`, and
  `.setup-explanation p` tie at (0,1,1) with `.local-startup h2` and `p` (local-startup.css:20-26) and
  win only by order. `.setup-panel .setup-primary` and `.account-picker-row` win on specificity. No test
  references these classes. Smallest alternative: move the three declarations from shell.css:991 into
  account-setup.css.

## Accessibility · 5.5

Not 6: there are measured Level A and AA failures on everyday paths. At phone width, tablet width and
200% zoom the keyboard path breaks (invisible focus for 11 Tab stops, the shell scrolls 242px sideways
and stays there). Tab is trapped in Goals, focus drops to body after every card action, every card
action label is 3.5:1, and pinch-zoom is blocked. Not 5: the semantic skeleton is deliberate and correct
(landmarks, headings, named controls, inert neighbour days, status and alert roles), reflow holds at
320px, reduced motion is handled, and card controls are 44px on touch.

Keep:

- Semantic skeleton is sound. Landmarks are complementary Menu, main Days, complementary Goals and nav
  Day; one exposed h1 with h2 collections; lang=en. Neighbour days are both inert and aria-hidden
  (src/ui/DayPanel.tsx:149-151) and the gate backdrop is inert (src/ui/WorkspaceBackdrop.tsx:7). My
  audit found no unnamed button or input and no SVG exposed to assistive technology.
- Card controls are real buttons whose names carry the card title, e.g. 'Move to Done: Call the
  insurance company...' (src/ui/Card.tsx:481). The reorder grip takes ArrowUp/ArrowDown and keeps focus
  on the moved card (Card.tsx:446-451, verified live). Escape in a card editor returns focus to the card
  surface (Card.tsx:108-124, verified).
- Status and error text uses role=status and role=alert consistently (src/ui/Menu.tsx:276 and 402,
  src/ui/ProtectionFlow.tsx:137-139, src/ui/Compose.tsx:86). Gate inputs have real labels
  (src/ui/LocalApp.tsx:95). Account setup moves focus to the h1 on each step
  (src/ui/AccountSetupApp.tsx:212), which is the pattern the other flows should copy.
- Reflow and motion. Breakpoints are in rem, so 200% zoom at 1280 falls to the narrow layout with no
  horizontal scroll. At 320x568 and 320x256 the document scrollWidth equals the viewport, and WCAG
  text-spacing overrides clipped nothing. Reduced motion is handled once, globally
  (src/styles/reset.css:51-58); the Goals panel landed in 86 ms against 219 ms.
- Touch sizing on cards. The pointer: coarse rule (src/styles/cards.css:298-302) makes every card action
  44px tall and the grip 44x44 on Pixel 7 emulation; menu disclosure rows are 44px. No control fails the
  24px minimum of WCAG 2.5.8.
- Contrast of the main text and of gentle context. Body text is 16.8:1 and dim text 7.4:1 (dark 14.5 and
  6.9). Gentle context dims by colour, not opacity, and passes at 4.72:1 light and 5.37:1 dark
  (src/styles/markdown.css:21-23). Gate screens are 16.8:1. The Goals '...' menu and crumb menu move
  focus in, take arrow keys and return focus on Escape (src/ui/GoalsActionsMenu.tsx:24-39).

### a11y-1 · Closed Menu and Goals stay in the Tab order; tabbing into closed Goals scrolls the shell sideways and it stays broken

critical · defect · S · plan 1.1 · Shell at narrow and medium widths (narrow is also the layout at 200% zoom on a 1280 screen)

- Measured: Fresh load, Tab walk at 1000 and 412 wide: stops 1-11 are menu controls at x = -256 to -17
  (off-screen, nothing visibly focused); stop 12 is the invisible full-viewport scrim button named
  'Close' (opacity 0). At 412: Tab from the last compose field into closed Goals set .shell scrollLeft =
  242 (scrollWidth 748, clientWidth 412) with data-goals='closed'; scrollLeft was still 242 after focus
  returned to Today. #menu and #goals have no inert or aria-hidden; they hold 21 and 13 focusable
  controls. Fails WCAG 2.4.3 (A), 2.4.7 (AA), 2.4.11 (AA).
- Effect: A keyboard user on a narrow window, tablet width or 200% zoom presses Tab eleven times with
  nothing highlighted. Further on, the whole app slides sideways, cutting off the left of Today, and
  does not come back.
- Change: Set inert and aria-hidden on #menu while it is a closed overlay and on #goals while closed at
  narrow, as UnfiledPanel.tsx:81-82 already does. Give .scrim tabIndex -1, or render it only while open.
  As a guard, reset shell.scrollLeft to 0 in a scroll listener. Add a Playwright test: 60 Tab presses at
  412px, asserting scrollLeft is 0 and every focused rect is on screen.
- Code: `src/ui/Menu.tsx:126`, `src/ui/Goals.tsx:238`, `src/styles/shell.css:27`,
  `src/styles/shell.css:194-212`, `src/styles/shell.css:214-226`, `src/ui/App.tsx:478`,
  `src/ui/UnfiledPanel.tsx:81-82`
- Second round: narrowed (K1). At 1000 and 412 wide the closed menu's 11 stops and the invisible scrim
  button are in the Tab order. Only below 768 does tabbing into closed Goals scroll .shell. The shift
  lasts until focus moves to a control outside the scrolled view: Shift+Tab into Today resets it; Enter
  on Close Goals or a click does not. Fix check: Simulated in the page: inert on the closed overlays
  gives 14 on-screen stops and scrollLeft 0; overflow: clip alone still leaves 18 invisible stops, so
  use both and skip aria-hidden. No test pins this; the helpers in test/geometry/openApp.ts and
  workflow.spec.ts:10 open the menu first. Lift inert while dragging (workflow.spec.ts:104). Alone it
  removes keyboard access to the narrow Goals footer and sends Tab after Escape to the top of the page,
  so land it with K2 and K7's focus return (App.tsx:320).

### a11y-2 · Open overlays do not take, contain or return focus; the menu date field closes the menu on each keystroke

major · defect · M · plan 1.2 · Menu overlay (narrow, medium), Goals overlay (narrow), Unfiled panel (code only)

- Measured: Menu opened with Enter at 1000 and 412: focus stays on the trigger at (9,29), fully covered
  by the menu. Tab 1-4 land on cards under the scrim; reaching the menu takes Shift+Tab three times
  through the peeks and the scrim. Escape with the caret in Goals: activeElement = body. Escape from a
  Goals header button: focus left on it at x = 473 (off-screen). The Close button does return focus to
  the trigger. One ArrowUp in the date field moved to 29 Dec, closed the menu and left focus at x =
  -255. Fails 2.4.3 (A), 2.4.11 (AA), arguably 3.2.2 (A).
- Effect: After opening the menu from the keyboard nothing looks focused, and Tab walks through cards
  hidden behind the dimmed layer. Closing Goals with Escape loses the user's place. Typing a date in the
  menu closes the menu after the first keystroke.
- Change: On open, focus the panel's first control (Goals already focuses its editor) and set inert on
  .plane and the other panel while an overlay is open. Route Escape through the same path as the Close
  button so focus returns to the invoking trigger; do the same for Unfiled. For the date input, navigate
  on change but call onClose only on blur or Enter.
- Code: `src/ui/App.tsx:185-195`, `src/ui/App.tsx:315-323`, `src/ui/App.tsx:496`,
  `src/ui/App.tsx:500-503`, `src/ui/Menu.tsx:161-166`
- Second round: confirmed (K7). Confirmed. Focus stays on the covered trigger after a keyboard open.
  Escape leaves focus wherever it was: on the trigger if it never moved, otherwise on a control of the
  now off-screen menu. The first change in the date field closes the menu; later keystrokes keep
  navigating, including to years 0002, 0020 and 0202. Fix check: Deferring navigation to Enter or blur
  breaks date-picker.spec.ts:19-24 (Enter must open the picker) and :66-70 (fill navigates without
  blur); workflow.spec.ts:347-351 needs fill() to close the menu at 420. Safer: keep closing when no
  keydown preceded the change, close typed edits on blur, ignore years under 1000. If .plane is made
  inert, closeGoals (App.tsx:192-195) calls focus() on the trigger before React commits, which would
  silently fail; move focus after the commit.

### a11y-3 · Tab is captured by the Goals editor with no stated way out; in the narrow overlay the Goals footer cannot be reached by keyboard

major · defect · S · plan 1.17 · Goals editor (all widths), Goals overlay footer (narrow)

- Measured: Wide: 23 consecutive Tab presses stayed in .cm-content and indented the document (content
  height 1329 to 1377px; the '# Work' heading became a code block, visible in the first screenshot).
  Escape then Tab, inside CodeMirror's 2-second window, did move on to the Copy/Move radio, but no
  on-screen text mentions this (grep of src/ui for 'Escape' finds only key handlers). Narrow overlay: 12
  Tab presses stayed in the editor, Shift+Tab outdents, and Escape closed the panel. Fails WCAG 2.1.2
  (A) for want of advice; 2.1.1 (A) at narrow.
- Effect: Someone tabbing through the page lands in Goals, gets stuck, and silently indents their own
  text with each press. On a narrow window the Copy/Move switch, the three destination buttons and the
  '...' menu cannot be reached without a pointer.
- Change: Keep Tab as indent, which suits a list editor, but state the exit: a visible hint in the Goals
  footer ('Esc, then Tab, leaves the editor') and the same text as aria-description on the editor. At
  narrow, make the first Escape in the editor move focus to the Goals header and only the second close
  the panel. Add a direct key that focuses .goals-transfer-mode.
- Code: `src/editor/admittedEditor.ts:105-106`, `src/editor/keymap.ts:54-63`, `src/ui/App.tsx:320-323`
- Second round: narrowed (K2). Tab indents and never leaves the Goals editor. The exits, none stated on
  screen, are Escape then Tab or Shift+Tab within two seconds, and Ctrl+M off macOS. In the open narrow
  overlay the footer cannot take focus; it is reachable only after Escape, inside the closed scrolled
  panel (K1). Cmd/Ctrl+Shift+C copies to Next without it. Fix check: Tab indent is recorded (PRD line
  669; TRD 5.4), so keep it. The hint and aria-description are safe. Two-stage Escape works if
  App.tsx:320 ignores the first Escape whose target is inside .goals .cm-editor, letting CodeMirror open
  its own two-second Tab window; an Escape binding in the editor keymap runs first and would suppress
  that window. No test pins Escape closing an overlay (workflow.spec.ts:101,147 swipe;
  breadcrumbs.spec.ts:125 still holds). Must land with K1's inert, which otherwise removes the only
  path.

### a11y-4 · --color-text-faint is 3.2 to 3.5:1 wherever it is used, including every card action label

major · defect · S · plan 2.1 · Today, cards, Goals, Menu; both themes

- Measured: Computed foreground on effective background. Light #8b877f: 3.49:1 on #fdfcfa, 3.20:1 on
  #f4f2ee. Dark #6f6c67: 3.45:1 on #16161a, 3.17:1 on #1e1e23. All need 4.5:1 (WCAG 1.4.3), being
  11-17px. Affected: collection headings (12px/600), card action labels Done, Later, Unlock (11px), card
  breadcrumbs (12px), empty-state lines (13px), compose and Goals placeholders (17px), menu notes
  (13px), Frozen badge, crumb-menu locations (11px). Also links on the Goals surface at 4.40:1 and
  gentle-dim inline code at 4.48:1.
- Effect: The smallest text in the app is also the lightest. Button labels on every card, the Next, Done
  and Scheduled headings and the menu's explanations of protection and sync are hard to read with
  reduced contrast sensitivity or outdoors on a phone.
- Change: Change --color-text-faint to #6e6a63 in light (5.25:1 on bg, 4.81:1 on surface) and #8f8b85 in
  dark (5.33:1 and 4.90:1). It then sits beside --color-context-dim, so merge the two tokens. Carry
  hierarchy with size and weight. Raise card action labels from 0.6875rem to 0.75rem. Darken the link
  accent on surface to about #a94f26 (4.90:1). Add a unit test asserting token-pair ratios.
- Code: `src/styles/theme.css:16`, `src/styles/theme.css:41`, `src/styles/cards.css:60-70`,
  `src/styles/cards.css:250-258`, `src/styles/cards.css:201-208`, `src/styles/cards.css:336-338`,
  `src/styles/shell.css:887-893`, `src/editor/theme.ts:95`

### a11y-5 · Focus drops to the page body after card actions, day changes and protection steps, and nothing is announced

major · defect · M · plan 3.2 · Cards on Today, day navigation, ProtectionFlow and LocalApp gate screens

- Measured: document.activeElement after each action, driven by keyboard. Activating 'Later' on a Next
  card: body. Alt+ArrowDown, or plain 't', with focus on a header button: body. Protection flow: body on
  entry, after Continue, and after 'I saved my unlock code'. The only live regions in the shell were an
  empty CodeMirror .cm-announced and an unrendered .admission-status; no text is announced when a card
  moves. Fails WCAG 2.4.3 (A); a gap against 4.1.3 (AA).
- Effect: Each time a keyboard or screen-reader user completes, defers or removes a card, their position
  is lost and nothing confirms what happened. The protection screens change under them without a word.
- Change: After a card action, focus the next card surface in the same collection, or its compose field
  when the collection is empty. Announce the result ('Moved to Done') in one polite aria-live region
  owned by App. After day navigation, focus the new day's h1 with tabIndex -1. In ProtectionFlow and
  LocalApp, focus the h1 on each step, as AccountSetupApp.tsx:212 does.
- Code: `src/ui/Collection.tsx:114-187`, `src/ui/DayPlane.tsx:152-154`, `src/ui/App.tsx:325-333`,
  `src/ui/ProtectionFlow.tsx:50-57`, `src/ui/ProtectionFlow.tsx:72`, `src/ui/AccountSetupApp.tsx:212`
- Second round: confirmed (K3). Confirmed. After keyboard Done, Later, Next, Tomorrow or Remove, focus
  is on body; in Chromium the next Tab still continues at the following card. Card actions, the grip and
  the day peeks show the browser ring, not the 2px accent ring. Done is Tab 15 with one Next card and 16
  with two or more. Fix check: Ring: add :where(button):focus-visible to the reset layer so existing
  app-layer rings still win; .day-peek needs a negative offset because the viewport edge clips it. Do
  not render the grip after the actions: card-focus.spec.ts:99-100 expects Shift+Tab from the compose
  field to reach Remove. Refocus the next static surface only for keyboard clicks (event.detail 0) and
  never through autoFocusAt, which opens the editor (PRD lines 680-682). Letter keys are the owner's
  call.

### a11y-6 · Pinch-zoom is disabled on touch devices by touch-action

major · defect · M · plan 1.5 · Whole shell on phones and tablets

- Measured: Pixel 7 emulation, CDP Input.synthesizePinchGesture with scaleFactor 2 at (200,450).
  visualViewport.scale went 1 to 1 on the app and 1 to 2 on a control page in the same browser context.
  Computed touch-action: .shell pan-y, .panel-header none, .day-body none. The viewport meta itself
  allows zoom. Chromium only; not confirmed on iOS Safari. Fails the intent of WCAG 1.4.4 (AA) on touch
  devices.
- Effect: A low-vision phone user cannot pinch to enlarge a card or a line in Goals. Installed as a PWA
  there is no browser zoom control to fall back on.
- Change: Add pinch-zoom to every touch-action value that is not none for a navigation reason: .shell
  and text controls become 'pan-y pinch-zoom'; .cm-scroller likewise; .day-body states become 'pan-down
  pinch-zoom', 'pan-y pinch-zoom', 'pan-up pinch-zoom'. Confirm the gesture recognizer ignores
  two-pointer sequences. Test on iOS Safari and Android Chrome before release.
- Code: `src/styles/shell.css:37`, `src/styles/shell.css:57-70`, `src/styles/shell.css:398`,
  `src/styles/shell.css:570-587`, `src/editor/theme.ts:48`
- Second round: confirmed (T2). In Chromium touch emulation, pinch-zoom does nothing anywhere tested
  inside .shell (Today, cards, Goals, menu) because .shell is touch-action: pan-y and its scrollers are
  none or pan-*. The viewport meta allows zoom, and gate screens outside .shell do zoom. Not confirmed
  on iOS. Fix check: Adding pinch-zoom works (injected: body and card 1->2) but breaks exact-value
  assertions in test/geometry/workflow.spec.ts:131,169,193,203,209. Incomplete as written: at 2x,
  one-finger drags still opened Goals and the menu and never moved the visual viewport (offset stayed
  100,300). Better: while visualViewport.scale > 1, pass enabled:false to useGestures and set
  touch-action auto on the shell; restore at scale 1. pan-down pinch-zoom is invalid in WebKit and
  Firefox, so the T1 fallback must be pan-y pinch-zoom.

### a11y-7 · The card surface has no role, the editors have no name, and 'Later' fails label-in-name

major · defect · M · plan 3.13 · Cards, Goals editor, card editor, task checkboxes

- Measured: Chromium accessibility snapshot at 1440: each card is 'article > text'; the focusable
  surface is not exposed as a control (8 focusable divs with aria-label and no role). .cm-content is
  role=textbox with aria-label null in Goals and in card editors. The 'Later' button's accessible name
  is 'Move to Scheduled: ...', which lacks the visible word. Every Done card's button is named only
  'Unlock'. Task checkboxes are role=checkbox with no name and no tabindex. Labels carry raw markdown
  ('Draft the **Q1 plan** outline'). Four aria-controls point at ids absent while collapsed. Fails 4.1.2
  (A) and 2.5.3 (A).
- Effect: A screen-reader user hears a card's text but is never told it can be opened for editing. Goals
  is announced as an unnamed text field. A voice-control user who says 'click Later' gets no match.
- Change: Give the static surface role='button' with aria-label 'Edit: {title}', or add a visually
  hidden Edit button per card. Set aria-label on editors through EditorView.contentAttributes ('Goals';
  'Card: {title}'). Build action names as '{label}: {title}', keeping the hint in title. Name the toggle
  'Unlock {title}'. Strip markdown markers from titleOf() for labels. Give .cm-md-task an aria-label
  from its line text.
- Code: `src/ui/Card.tsx:407-418`, `src/ui/Card.tsx:463-471`, `src/ui/Card.tsx:481`,
  `src/ui/Collection.tsx:133-136`, `src/editor/livePreview.ts:80-81`,
  `src/ui/GoalsNavigation.tsx:209-210`
- Second round: narrowed (K6). The static card surface is a focusable div with aria-label and no role
  (AX role generic). The card editor has an empty accessible name. The Goals editor has no aria-label;
  Chromium names it from aria-placeholder with the long hint sentence, not 'Goals'. Fix check:
  contentAttributes aria-label is safe and outside the admission path. role=button is not: its children
  become presentational, so lines after the title and the task checkbox vanish for screen readers;
  Card.tsx:407-410 records why it is not a button. Safer: role=group with the label plus
  aria-describedby 'Press Enter to edit'. If labels lose markdown, check tests that match names by
  prefix (card-focus.spec.ts:90).

### a11y-8 · Reordering cards with a finger or mouse requires a drag

major · gap · S · plan 3.14 · Card reorder grip and long-press reorder

- Measured: The grip is 44x44 on Pixel 7 emulation. ArrowDown on the focused grip reordered Next and
  kept focus on the moved card's grip (verified). A click on the grip is cancelled (Card.tsx:445), so no
  single tap moves a card; the pointer routes are press-and-drag on the grip or long-press-and-drag on
  the card. Tab order also visits the grip at the right edge before the action buttons at the left.
  Fails WCAG 2.5.7 Dragging Movements (AA, new in 2.2).
- Effect: Someone on a phone with a tremor, a switch, voice control or a head pointer cannot change the
  order of Next, because the only pointer route is press, hold and drag.
- Change: Let a tap on the grip open a two-item menu, 'Move up' and 'Move down', reusing the
  GoalsActionsMenu pattern and calling the existing reorder.moveBy(-1) and moveBy(1); disable the
  direction that is unavailable. Keep drag and arrow keys. Announce the new position ('2 of 3') in the
  live region. Move the grip after the action buttons in the DOM.
- Code: `src/ui/Card.tsx:437-461`, `src/ui/Card.tsx:230-271`, `src/ui/Card.tsx:445`
- Second round: confirmed (T7). A tap, click or stationary press on a card's grip does nothing.
  Reordering by pointer needs a drag on the grip, or hold-then-drag on touch; arrow keys on the focused
  grip are the only route without dragging. docs/PRD.md:425 lists exactly these routes. Fix check:
  Feasible: moveBy exists (src/ui/useCardReorder.ts:231). Hook the menu in onReorderPointerUp when the
  pointer did not move, because pointerdown already starts and captures a drag and onClick is cancelled
  (Card.tsx:273-298, 445). Keep the menu out of flow so test/geometry/card-controls.spec.ts insets hold;
  reorder.spec.ts has no stationary-grip case to break. Moving the grip in the DOM is CSS-safe (explicit
  grid columns, cards.css:225-248). It adds to docs/PRD.md:425 and does not contradict it.

### a11y-9 · Done cards at rest measure 2.1:1 (light) and 2.7:1 (dark); the Unlock label is 1.4:1

major · decision · S · plan 3.12 · Done collection, both themes

- Measured: Title, 17px/550, composited at opacity 0.33: #b3b2b0 on #fdfcfa = 2.07:1 in light; #5b5b5c
  on #16161a = 2.65:1 in dark. Needs 4.5:1 (WCAG 1.4.3). The 'Unlock' label and grip at rest: 1.42:1 in
  both themes. Full contrast returns on hover, focus-within and active (opacity 1 measured on keyboard
  focus). Touch has no hover. Opacity stays 0.33 under forced colours.
- Effect: The day's record of what got done is the hardest text on the screen to read, and on a phone it
  cannot be read at a glance at all. The Unlock control is close to invisible until touched.
- Change: Question for the owner: is the aim that Done recedes, or that Done is hard to read? Options:
  (a) keep 33% but exempt the Unlock label and grip; (b) recede by colour instead: title in
  --color-text-dim (7.4:1), description in the corrected faint (about 4.8:1), no opacity, which keeps
  the hierarchy and passes AA; (c) keep it and accept the 1.4.3 failure.
- Code: `src/styles/cards.css:154-162`, `docs/PRD.md:455`
- Recorded decision: docs/PRD.md:455 ("Done cards rest at 33% opacity. Interacting with an individual
  card ... ")

### a11y-10 · The compose field and editors show focus by a caret and a 2.1:1 border; other controls mix two ring styles

minor · defect · S · plan 2.4 · Compose fields, card editor, Goals editor, card actions, header buttons

- Measured: Focused compose border #d9a68b: 2.09:1 on the background and 1.58:1 against the unfocused
  border #e0ddd6 (dark 2.90 and 2.16); outline is none. A focus indicator needs 3:1 (WCAG 1.4.11), so
  2.4.7 (AA) rests on the caret alone. Custom 2px accent ring (4.79:1 light, 5.95:1 dark) on card
  surfaces, menu buttons and Goals controls; the browser's default ring on card actions, grip, Unlock,
  menu trigger, peeks, Today and Close Goals. No control lacked both ring and caret.
- Effect: Tabbing down Today, the ring is clear on each card and then seems to vanish on 'What got
  done?', the field used most. The ring changes colour and shape from one control to the next.
- Change: Add one rule: ':where(button, summary, input, select, textarea, [tabindex]):focus-visible {
  outline: 2px solid var(--color-accent); outline-offset: 2px }' and delete the per-component copies.
  Remove 'outline: none' from .compose-field. For editors, ring the host: .card[data-editing='true'] and
  .goals:has(.cm-focused) .goals-body get a 2px accent outline or inset box-shadow.
- Code: `src/styles/cards.css:331-334`, `src/styles/cards.css:164-166`, `src/editor/theme.ts:36-38`,
  `src/styles/cards.css:250-264`, `src/styles/shell.css:690-703`, `src/styles/shell.css:512-517`

### a11y-11 · Field borders, the task checkbox and markdown markers are under 3:1

minor · defect · S · plan 2.1 · Compose fields, menu inputs and buttons, task checkboxes, list markers and syntax marks

- Measured: Token pairs, light then dark. Field and button border on background: 1.32:1, 1.34:1. Menu
  input border on panel: 1.21, 1.23; its fill against the panel: 1.09, 1.09. Unchecked task box #b3aea3:
  2.16:1 on background, 1.98:1 on the Goals surface (dark 2.32, 2.13). Components need 3:1 (WCAG
  1.4.11). List markers '-' and '1.' in accent-dim: 1.92 to 2.09:1 (dark 2.66 to 2.90). Revealed syntax
  marks '#', '**', '[ ]': 1.98:1 (dark 2.38). Text needs 4.5:1 (1.4.3).
- Effect: Text fields in the menu are near-white boxes on a near-white panel. An unticked task box and
  the list dashes are faint enough to miss, and the markdown characters on the line being edited are the
  hardest glyphs to see.
- Change: Add --color-border-control (#8a857d light: 3.57:1 on bg, 3.28:1 on surface; #75726d dark: 3.77
  and 3.47) for .compose-field, .menu-input, .sync-input, .menu-button and .cm-md-task. Keep
  --color-border for cards and dividers. Raise --color-mark and .cm-md-list-mark to at least 4.5:1 on
  the surface; the corrected faint value works for both.
- Code: `src/styles/theme.css:18-21`, `src/styles/theme.css:29`, `src/styles/cards.css:325`,
  `src/styles/shell.css:965-977`, `src/styles/markdown.css:25-29`, `src/styles/markdown.css:59-61`,
  `src/styles/markdown.css:121-130`

### a11y-12 · Current day and Copy/Move selection rely on colour; both vanish in forced colours, and prefers-contrast is ignored

minor · defect · S · plan 7.5 · Menu day buttons, Goals transfer mode, Done cards under user contrast preferences

- Measured: Current-day button: border accent against normal border 3.62:1, text against dim 2.28:1;
  aria-current and aria-pressed are both null. Forced colours, light and dark emulation: current and
  other day buttons compute identical border and text colours; 'Copy to' and 'Move to' compute identical
  borders, because the transparent border becomes visible, so the selected mode cannot be told apart.
  Done stays at opacity 0.33. With prefers-contrast: more matching, --color-text-faint is still #8b877f.
  No forced-colors or prefers-contrast rule exists in src. Fails 1.4.1 (A) under forced colours; 4.1.2
  (A) for the day state.
- Effect: In Windows High Contrast a user cannot see whether lines will be copied or moved out of Goals,
  nor which day is showing. Asking the system for more contrast changes nothing. Screen readers are not
  told which day button is current.
- Change: Add aria-current='date' to the matching .menu-day and a non-colour mark (font-weight 600). In
  '@media (forced-colors: active)': the checked transfer span and current day get 'background:
  Highlight; color: HighlightText; forced-color-adjust: none', and Done cards 'opacity: 1'. In '@media
  (prefers-contrast: more)': map faint to dim, dim to text, border to text-dim, and Done opacity to 1.
- Code: `src/styles/shell.css:1015-1018`, `src/ui/Menu.tsx:173-183`, `src/styles/shell.css:1176-1192`,
  `src/styles/cards.css:154-156`

### a11y-13 · Bare 't' is a single-key shortcut with no off switch; Alt shortcuts are undisclosed and do nothing for Goals at wide

minor · decision · S · plan 7.6 · Global keyboard shortcuts on desktop

- Measured: With focus on body, and again with focus on a header button, plain 't' moved the view from
  30 Nov back to 29 Nov. At 1440 wide, Alt+ArrowRight calls setOpenPanel(null), so it does nothing;
  reaching the Goals editor from the top of the page took 53 Tab presses with seven cards on Today. One
  shortcut is disclosed anywhere, in the title of the narrow Goals trigger. WCAG 2.1.4 Character Key
  Shortcuts (A) needs a modifier, an off switch, or a remap.
- Effect: A voice-control user who says a word containing 't' outside a text field is thrown back to
  today. A desktop keyboard user has no quick way to move between Today and Goals in a product the PRD
  calls keyboard-first.
- Change: Question for the owner: keep bare 't'? Alt+T would match the other axis keys and satisfy
  2.1.4; the alternative is an off or remap setting. Separately, at wide and medium make Alt+ArrowRight
  focus the Goals editor and Alt+ArrowLeft focus Today's first card, and list the shortcuts in the Menu.
- Code: `src/ui/App.tsx:325-333`, `src/ui/App.tsx:335-344`, `docs/PRD.md:621-622`, `docs/TRD.md:1656`
- Recorded decision: docs/PRD.md:621-622 ("Desktop is keyboard-first ... `t` returns to today")

### a11y-14 · Several primary phone controls are 24 to 32 px tall, although none fails the 24 px minimum

minor · polish · S · plan 2.3 · Goals header and footer, day header, compose, onboarding note at phone width

- Measured: Bounding boxes on Pixel 7 (412px) and at 360px. Under 24: the two day peeks, 20px tall but
  full width (pass 2.5.8 by spacing), and the 16x16 inline task box (inline exception). Under 44: Close
  Goals 48x24; breadcrumb buttons 24 tall and chevrons 24x24 with 3px gaps; outline rows 28.7; Copy to
  and Move to 28; '...' 34x28; onboarding buttons 28.8; Add 48.5x30.8; menu trigger 32x32; Goals
  destinations 32; menu and day buttons 40. Card actions are 44 tall and the grip 44x44. At 320x256 the
  Goals editor keeps 115px of height under 141px of fixed header and footer.
- Effect: On a phone the card buttons are comfortable but the Goals header and footer are not: Close,
  the breadcrumb chevrons and the Copy/Move switch are small and sit right beside each other.
- Change: Extend the existing '@media (pointer: coarse)' block so .goals-navigation buttons,
  .goals-crumb-menu, .panel-action, .menu-trigger, .goals-more-trigger, .goals-transfer-mode span,
  .goals-action-buttons .card-action, .compose-submit, .goals-outline-item and .onboarding-note button
  get min-block-size 2.75rem, with min-inline-size 2.75rem on icon buttons. Keep the drawn size and add
  padding.
- Code: `src/styles/shell.css:449-456`, `src/styles/shell.css:468-499`, `src/styles/shell.css:531-538`,
  `src/styles/shell.css:690-698`, `src/styles/shell.css:1176-1186`, `src/styles/shell.css:1232-1243`,
  `src/styles/cards.css:298-302`, `src/styles/cards.css:340-346`

## Layout, touch and the installed app · 6.5

On the two sizes it was built around, a 1440px desktop and an Android phone, the layout holds: nothing
overflows down to 320px, card controls are 44px, and every gesture has a visible route. It is not a 7
because the faults elsewhere sit on everyday paths: Today is about 300px wide on any iPad and at 1024px,
WebKit cannot scroll Today from its top, the overlays ignore safe areas, and keyboard focus can slide
the whole shell sideways. It is not a 6 because the structure is principled (one breakpoint source, grid
areas, dvh, rem) and most repairs are small.

Keep:

- One source of truth for breakpoints, in rem, published as data-breakpoint
  (src/ui/useBreakpoint.ts:19-20, src/styles/shell.css:1353-1361); overlays close themselves when a
  resize turns them into panels (src/ui/App.tsx:372-376).
- Nothing is cut off on phones: at 412, 360 and 320 wide the document scroll width equals the viewport
  and no element extends past the edge in Today, the menu or Goals; long URLs wrap in cards and in Goals
  (src/styles/cards.css:26-28); the header fits date, Today, Frozen and Goals at 360.
- Card controls are sized for fingers from one token: every card action and the grip measured 44px tall
  under pointer: coarse and 28px with a mouse (src/styles/cards.css:298-302); menu rows are 44px and the
  date control 45px.
- Each gesture has a visible non-gesture route and worked in touch emulation: swipe right and left open
  and close the menu and Goals, including over text and from 3px inside the left edge; a drag on the
  header or at a scroll end moves a day; a stationary hold unlocks a Done card. Routes: menu button,
  Goals button, peeks, Yesterday/Today/Tomorrow, Unlock, grip.
- The Android keyboard path is sound: with interactive-widget=resizes-content and 100dvh
  (index.html:10-13, src/styles/shell.css:24), shrinking the viewport to 55% kept the header pinned and
  the Goals footer above the keyboard, document scrollY stayed 0 and no scroll position changed.
- Installed-app basics are right: theme-color per scheme matches --color-bg exactly in both (#fdfcfa,
  #16161a; index.html:15-16), the maskable icon is opaque with the tick inside the safe zone, and the
  shell's safe-area padding keeps the top peek below a 59px inset (measured y=59).

### responsive-1 · Today cannot be scrolled by touch from its top in WebKit (iOS Safari)

critical · defect · S · plan 1.3 · Today body on iPhone and iPad

- Measured: Playwright WebKit 26.5, iPhone 14 profile: CSS.supports('touch-action','pan-down') is false.
  .day-body computed touch-action is 'none' at scrollTop 0 and at the bottom (scrollHeight 1933,
  clientHeight 574) and 'pan-y' only mid-scroll. Chromium computes pan-down and pan-up. The recognizer
  hands an upward drag at the top back to the browser.
- Effect: On an iPhone or iPad, once a day holds more than a screenful, dragging up does nothing: the
  list will not scroll, so the 'What got done?' field and Scheduled cannot be reached by touch. Derived
  from WebKit's computed styles; not run on a physical device.
- Change: After shell.css:587 add `@supports not (touch-action: pan-down) {
  .day-body[data-touch-scroll='top'], .day-body[data-touch-scroll='bottom'] { touch-action: pan-y; } }`.
  On those engines a body drag at a scroll end then scrolls instead of changing day; the header, peeks
  and menu still change day. Add a WebKit project to playwright.config.ts for this case and confirm on
  an iPhone.
- Code: `src/styles/shell.css:559-587`, `src/gestures/useGestures.ts:41-48`,
  `src/gestures/recognizer.ts:138-144`, `test/geometry/workflow.spec.ts:193`,
  `playwright.config.ts:34-40`, `docs/TRD.md:2112-2114`
- Second round: narrowed (T1). WebKit 26.5 rejects pan-down and pan-up, so .day-body computes
  touch-action none at its top and bottom. With those values a real touch drag on cards or blank space
  scrolls neither down from the top nor back up from the bottom; a drag starting on a compose textarea
  still scrolled. Reproduced in Chromium's touch pipeline, not on an iPhone. Fix check: Works: with the
  @supports block WebKit and Firefox compute pan-y at top and bottom; Chromium keeps pan-down, so
  test/geometry/workflow.spec.ts:193-209 still passes. Cost, measured: body drags at an edge no longer
  change day (header and peeks still do), which is what docs/codebase.md:74-86 describes. Also make
  verticalRoom (src/gestures/useGestures.ts:41) report no room for the day body on those engines, or the
  recognizer starts a day drag that pointercancel aborts. playwright.config.ts has no WebKit project.

### responsive-2 · Today is about 300px wide at 768 and at 1024; Goals always gets the larger share

major · defect · M · plan 7.1 · Shell grid at medium and wide

- Measured: Today column / card text width / characters per line at 17px, mouse: 767 wide 767/671/93;
  768 wide 307/219/30; 1023 wide 409/321/44; 1024 wide 301/213/29; 1440 wide 467/371/51. Touch (44px
  grip): 768 wide 203px, 28 characters; 1024 wide 197px, 27. Goals at 768, 1024, 1440: 461, 451, 701px.
  The 2fr:3fr ratio dates from commit d3284da55 with no recorded reason.
- Effect: On an iPad in either orientation, or a laptop window near 1024px, the surface used most is
  narrower than a small phone and card text wraps at about 29 characters, beside a 272px menu holding
  four closed rows. Widening the window by one pixel can make Today narrower.
- Change: In shell.css use `minmax(22rem, 1fr) minmax(20rem, 1fr)` at medium and `var(--menu-width)
  minmax(24rem, 1fr) minmax(24rem, 1fr)` at wide. In useBreakpoint.ts move MEDIUM to 56rem and WIDE to
  72rem so neither step takes Today below 24rem. Check the proportion with the owner: PRD §4.5 draws
  Today wider than Goals, the code gives Goals 60%.
- Code: `src/styles/shell.css:1353-1361`, `src/ui/useBreakpoint.ts:19-20`, `src/styles/tokens.css:39`,
  `docs/PRD.md:550-564`
- Second round: confirmed (T6). Today is 307px at 768 and 301px at 1024 (card text about 27 to 28
  characters), narrower than at 767 or 1023, and Goals is wider at every width where both show. That
  proportion is pinned by test/geometry/layout.spec.ts:120, although the PRD diagrams draw Today wider.
  Fix check: The 1fr:1fr columns fail test/geometry/layout.spec.ts:120-132 'Goals is wider than Today
  whenever the two are panels' (450=450 at 900, 504=504 at 1280) and, without the breakpoint move,
  overflow at 1024 (Goals right edge 1040). Safer: keep 2fr:3fr and floor Today: minmax(22rem,2fr)
  minmax(14rem,3fr) at medium, var(--menu-width) minmax(22rem,2fr) minmax(24rem,3fr) at wide. Measured:
  Today 352 at 768 and 1024, Goals still wider, no overflow. Which panel is wider is the owner's call.

### responsive-3 · Keyboard focus enters the closed Goals and menu panels and scrolls the shell sideways

major · defect · S · plan 1.1 · Shell at narrow and medium widths, keyboard use

- Measured: 700x800, Goals closed: one Tab past the last Today control focuses the Goals breadcrumb;
  .shell scrollLeft goes from 0 to 336, Today's left edge moves to x=-336 and data-goals stays 'closed'.
  Shift+Tab from the menu button reaches the invisible scrim button, then the off-screen menu's Install
  row.
- Effect: With a keyboard at phone or split-view width, one Tab slides Today 336px off the left of the
  window and shows Goals with no scrim and no menu button, while the app still treats Goals as closed.
  Focus can also rest on controls that are off screen.
- Change: Set `inert` on the Goals aside when `goalsOverlay && !goalsOpen` and on the menu aside when
  `menuOverlay && !menuOpen` (App.tsx has both flags; UnfiledPanel.tsx:81-82 is the pattern). Give the
  scrim `tabIndex={-1}` while nothing is open. Change `.shell` to `overflow: clip` so focus can never
  scroll it.
- Code: `src/ui/Goals.tsx:238`, `src/ui/Menu.tsx:126`, `src/ui/UnfiledPanel.tsx:81-82`,
  `src/ui/App.tsx:478`, `src/styles/shell.css:20-27`, `src/styles/shell.css:204-212`
- Second round: narrowed (K1). At 1000 and 412 wide the closed menu's 11 stops and the invisible scrim
  button are in the Tab order. Only below 768 does tabbing into closed Goals scroll .shell. The shift
  lasts until focus moves to a control outside the scrolled view: Shift+Tab into Today resets it; Enter
  on Close Goals or a click does not. Fix check: Simulated in the page: inert on the closed overlays
  gives 14 on-screen stops and scrollLeft 0; overflow: clip alone still leaves 18 invisible stops, so
  use both and skip aria-hidden. No test pins this; the helpers in test/geometry/openApp.ts and
  workflow.spec.ts:10 open the menu first. Lift inert while dragging (workflow.spec.ts:104). Alone it
  removes keyboard access to the narrow Goals footer and sends Tab after Escape to the top of the page,
  so land it with K2 and K7's focus return (App.tsx:320).

### responsive-4 · The menu and Goals overlays ignore the safe-area insets

major · defect · S · plan 1.6 · Phone overlays in the installed app on notched phones

- Measured: Chromium with safe-area insets overridden to top 59, bottom 34 at 412x915: the plane sits at
  y 59-881 (correct). The Goals overlay spans y 0-915: its header is at y 0-48, wholly inside the top
  inset, and Next/Scheduled/Done are at y 871-903, inside the bottom inset that starts at 881. The
  menu's date row is at y 16-61.
- Effect: In the installed app on an iPhone, the Goals breadcrumb and Close button sit under the clock
  and camera cut-out, and Next, Scheduled and Done sit on the home indicator. In the light theme,
  `black-translucent` puts white status text on a near-white page (expected behaviour; not seen on a
  device).
- Change: In shell.css add `padding-block-start: env(safe-area-inset-top)` and `padding-block-end:
  env(safe-area-inset-bottom)` to `.goals` in its overlay rule and to `.unfiled-panel`, and fold both
  insets into `.menu`'s padding with `calc()`; add the left or right inset on each panel's outer edge.
  Set `apple-mobile-web-app-status-bar-style` to `default` so iOS draws legible status text in both
  schemes.
- Code: `src/styles/shell.css:28-29`, `src/styles/shell.css:113-116`, `src/styles/shell.css:194-212`,
  `index.html:12`, `index.html:21`
- Second round: confirmed (T3). The Goals overlay, the menu overlay and the Unfiled panel span the full
  viewport. With insets of top 59 and bottom 34, the Goals header and destination buttons, the menu's
  first rows and the Unfiled header lie inside the insets. In landscape the side insets are ignored too.
  The menu's last control stayed above the bottom inset. Fix check: Padding fixes header and footer
  (injected: header y 59-107, footer ends 881) but breaks the outline: .goals-outline
  (src/styles/shell.css:619-623) is absolute at var(--header-height) and then opens at y 48-159 over the
  header; add the inset to its inset-block-start. Put the menu calc in the overlay rule
  (shell.css:194-202) only, or wide double-pads. Add inline insets for landscape. Geometry tests run
  with zero insets, so none break. The status-bar style change is separate and device-only; nothing is
  recorded in PRD or backlog.

### responsive-5 · Header and Goals controls are under 44px on touch; the menu button sits 9px below the day peek

minor · defect · S · plan 2.3 · Phone and tablet: day header, Goals header and footer, compose, stale banner

- Measured: Touch emulation (pointer: coarse), CSS px: menu button 32x32 at y 29-61 with the top peek at
  y 0-20; Goals Close 48x24; breadcrumb root 50x24 and chevrons 24x24, 3px apart; Copy to / Move to
  72x28, touching; '...' 34x28; Next, Scheduled, Done 32 tall; Add 48.5x31; header Today 50x24;
  stale-banner buttons 24 tall; peeks 20 tall. A tap at (25,24), 5px above the menu button, changed the
  day to yesterday.
- Effect: Thumb taps on the menu button, Close, the breadcrumb chevrons and the transfer buttons need
  aim. A tap slightly above the menu button moves the view to yesterday instead of opening the menu, and
  the only sign is the date in the header.
- Change: Under the existing `@media (pointer: coarse)` set `min-block-size: 2.75rem` (and
  `min-inline-size` for icon buttons) on `.menu-trigger`, `.panel-action`, `.goals-breadcrumbs`,
  `.goals-crumb-menu`, `.goals-crumb-label`, `.goals-transfer-mode span`, `.goals-more-trigger`,
  `.goals-action-buttons .card-action`, `.compose-submit` and `.stale .card-action`. Grow padding, not
  glyphs. Keep 8px of dead space between the top peek and the header.
- Code: `src/styles/shell.css:690-698`, `src/styles/shell.css:531-538`, `src/styles/shell.css:468-478`,
  `src/styles/shell.css:1176-1186`, `src/styles/shell.css:1232-1243`, `src/styles/shell.css:1259-1267`,
  `src/styles/cards.css:340-346`, `src/styles/tokens.css:48-49`

### responsive-6 · Opening Goals on a phone focuses the editor straight away

minor · decision · S · plan 4.10 · Goals overlay at the narrow layout

- Measured: After a swipe-open at 412x915, document.activeElement is the Goals `.cm-content`, focused
  220ms after the snap. With the viewport at 55% height, as with a keyboard up, the Goals text area is
  362px against 774px without: 11 lines instead of 23 at 33px per line. I verified the focus, not the
  keyboard itself.
- Effect: Each time Goals is opened to look something up on Android, the keyboard is expected to rise
  and cover more than half the list, so the person must dismiss it before scanning. iOS does not raise a
  keyboard from a timer, so the two platforms would behave differently.
- Change: Question for the owner: should Goals open on a phone in reading position, with the first tap
  in the text raising the keyboard? It costs one tap when the intent is to type and doubles the visible
  list when the intent is to scan (backlog UX-11). If yes, skip the focus call at App.tsx:397-400 for
  touch pointers and keep the blur on close.
- Code: `src/ui/App.tsx:382-403`, `docs/product-backlog.md:734`, `docs/PRD.md:705`

### responsive-7 · No maximum widths: 113-character card lines and a misaligned Goals column on large screens

minor · polish · M · plan 7.2 · Wide layout at 1920 and 2560

- Measured: 2560 wide: Today 915px, card text 819px, 113 characters per line, grip 836px right of the
  first action. Goals column 1373px with text capped at 640px and centred, 367px empty on each side; the
  breadcrumb and footer buttons start 370px left of the text (178px at 1920, 34px at 1440). At 767 wide
  (narrow) cards run to 93 characters.
- Effect: On an external monitor, card text runs in lines too long to read comfortably and each card's
  grip sits far from its text. Goals' text floats in the middle of its column while its breadcrumb and
  buttons hug the left edge.
- Change: Cap cards with `.day-body > * { max-inline-size: calc(var(--measure) + 5rem); }` and cap the
  Today track near 46rem, giving spare width to Goals and then to outer margins. Align `.goals
  .panel-header`, `.goals-meta` and `.goals-destinations` with the text using `padding-inline-start:
  max(var(--space-3), calc((100% - var(--measure)) / 2 + var(--space-4)))`.
- Code: `src/styles/shell.css:1358-1361`, `src/editor/theme.ts:59-61`, `src/editor/theme.ts:141`,
  `src/styles/shell.css:411`, `src/styles/cards.css:186-193`
- Second round: confirmed (M6). At 2560 wide, card lines run to about 100 to 107 characters (819 px) and
  the Goals header and footer start 370 to 375 px left of the centred 640 px text column. Card lines
  pass 90 characters only above about 2240 px, and again near 767 px in the narrow layout. Fix check:
  The padding formula matches the measured text edge ((1373-640)/2+16 = 382.5) and restores the intent
  written at shell.css:411; a classic scrollbar in .cm-scroller would shift the text by half its width.
  Capping `.day-body > *` leaves card geometry tests alone, since both renders share .card-surface. A
  46rem cap cannot go inside `minmax(0, 2fr)`; use `min(46rem, calc((100% - var(--menu-width)) * 0.4))`
  at shell.css:1358-1361. No test runs above 1280 wide.

### responsive-8 · Short viewports: Goals keeps 141px of header and footer, and landscape phones get the two-column layout

minor · gap · M · plan 7.3 · Phone with the keyboard up; phone in landscape (844x390)

- Measured: Viewport shrunk to 55% with a field focused: 412x503 leaves Goals text 362px and Today body
  413px; 360x352 leaves Goals 211px (6 lines) and body 262px; 844x215 leaves Goals 74px (2 lines) and
  body 125px, or 34px with the stale banner. Header 48px and Goals footer 93px are fixed. Document
  scrollY stayed 0 and nothing jumped.
- Effect: Typing in portrait works. In landscape the phone is treated as a tablet: two columns 390px
  tall, and with the keyboard up only two lines of Goals show. Where a browser does not resize the page
  for the keyboard, the shell has no fallback and the Goals footer may be covered (untested).
- Change: In useBreakpoint.ts treat `(max-height: 30rem) and (pointer: coarse)` as narrow. Under `@media
  (max-height: 30rem)` put `.goals-meta` and `.goals-destinations` on one row and hide the peeks. As a
  fallback for browsers that ignore `interactive-widget`, set `--app-height` from
  `visualViewport.height` and use it for `.shell { block-size }`.
- Code: `src/ui/useBreakpoint.ts:19-20`, `src/styles/shell.css:1121-1136`,
  `src/styles/shell.css:1224-1230`, `index.html:10-13`, `src/editor/gentleContext.ts:248`

### responsive-9 · On phones every card carries a 52px action row, and Scheduled's row wraps to two below about 395px

minor · decision · M · plan 3.4 · Today on phones (390, 360, 320 wide)

- Measured: Coarse pointer: a one-line card is 97px tall (43 text, 52 actions). At 360 wide the five
  Scheduled actions wrap with Remove alone on row two: actions 100px, one-line card 145px; the same wrap
  shows at 390 wide, and at 320 Duplicate and Remove both wrap. Day body is 550px at 360x640. The stale
  banner is 91px in three ragged rows (14% of 640).
- Effect: On the most common phone widths, more than half of each Scheduled card is controls, with one
  orphaned 'Remove' on its own row. Fewer than four one-line Scheduled cards fit on a 360x640 screen, so
  a full day takes several screens to read.
- Change: Question for the owner: PRD §4.3 fixes the larger touch space, not that every action always
  shows. Would you accept, under `@container card (max-width: 22rem)`, showing Done, Next, Tomorrow and
  the grip, with Duplicate and Remove behind a 44px '...' button? It removes the second row (48px per
  card) at the cost of one extra tap for two rarer actions.
- Code: `src/styles/cards.css:225-241`, `src/styles/cards.css:298-302`, `src/ui/StaleBanner.tsx:38-72`,
  `docs/PRD.md:464-471`
- Recorded decision: docs/PRD.md §4.3, lines 464-471 (card action set; coarse-pointer controls keep the
  larger touch space)

### responsive-10 · Day peeks are unlabelled 12px slivers; the top one shows a cut-off line of yesterday's text

minor · polish · S · plan 3.10 · Day plane at every size

- Measured: The peek's hit strip is 20px tall (12px of visible edge plus an 8px gap) at every size, full
  column width; neighbour panels are drawn at 45% opacity. At 1440 the top strip shows the lower half of
  yesterday's last line of text. The first-run note names no gesture.
- Effect: Nothing on screen says that days run up and down or which day is next door. The hint is a
  blank rounded edge below and a sliver of sliced lettering above, which reads as a rendering fault.
  People will find day movement in the menu first.
- Change: Question for the owner, since PRD §4.5 describes peeks as faded panel edges: keep the edges,
  but fade the neighbour's body with a mask so no half-line shows, print the neighbour's date centred in
  the strip in 0.6875rem faint text as the PRD's drawings do, and make the strip 28px on coarse
  pointers. Cost: 16px of height on phones.
- Code: `src/styles/tokens.css:43-49`, `src/styles/shell.css:339-382`, `src/ui/DayPlane.tsx:125-138`,
  `src/ui/DayPanel.tsx:206-213`, `docs/PRD.md:566-568`
- Recorded decision: docs/PRD.md §4.5, lines 566-568 (peeks are faded, dimmed panel edges and click
  targets)

### responsive-11 · Goals checkboxes are 16px touch targets, and a near miss opens the editor

minor · defect · S · plan 1.12 · Goals editor on touch

- Measured: Checkbox box is 16.1x16.1 CSS px at 412 wide. A tap on its centre toggles it, but the line
  then shows raw `- [x]` and its wrap point moves. A tap 6px left of the next box does not toggle: the
  editor takes focus, `- [ ] ... **full suite**` is shown, and the line grows from one row to two,
  moving the text below by 33px.
- Effect: Ticking an item on a phone means hitting a small box between lines of text. Missing by a few
  pixels focuses the editor, which brings up the keyboard, and shifts the text below by a line. Even a
  hit leaves that line showing its Markdown.
- Change: Under `(pointer: coarse)` add `.cm-md-task::before { content: ''; position: absolute; inset:
  -0.75rem; }` so the hit area is about 40px without changing the line box. In livePreview.ts:314-322,
  toggle without leaving the selection on that line, so a tick does not reveal the syntax.
- Code: `src/styles/markdown.css:121-130`, `src/editor/livePreview.ts:314-322`
- Second round: confirmed (G1). Confirmed at 1440 and 412 wide. Clicking a Goals task box toggles it and
  puts the caret inside that line's brackets: the line shows raw `- [x]`, its text moves 12 to 16 px,
  and the next keystroke lands in the marker. In a Next or Scheduled card the click only opens the
  editor; in a Done card it does nothing. Fix check: Partly. The task command toggles the lines of the
  submitted selection and that selection becomes the accepted one (src/crdt/admittedWorkspace.ts:543),
  so it cannot be submitted 'without moving the caret'. Restoring the selection in project() for every
  change breaks test/admittedEditorProjection.test.ts:162; use a one-shot flag set at
  admittedEditor.ts:262, also stored in `selection` so the next key is not sent to the accepted caret.
  Cards: add a workspaceUi action like removeMasterLines; keep the Done guard. One box width cannot
  equal both `- [ ]` and `- [x]`; drop it.

### responsive-12 · The Install button does not install when the browser offers no prompt

minor · defect · S · plan 5.3 · Menu, Install section

- Measured: In the 'unavailable' state (no beforeinstallprompt), pressing Install produced only: 'The
  browser did not grant persistent storage. Local storage is best-effort.' Text before pressing: 'Check
  permission to keep local writing in this browser.' and 'You can also install done from your browser's
  menu.' The panel returns null once installed.
- Effect: On Safari, Firefox, or Chrome after a dismissed prompt, a person presses Install and gets a
  sentence about storage; nothing is installed and nothing says so. Once the app is installed the whole
  section disappears, so storage permission can no longer be checked from the menu.
- Change: Show the Install button only when `installState === 'available'`; otherwise show the
  per-browser steps from `installHelp()` as the body. Move the persistence request to its own button,
  'Keep writing on this device', in Data beside 'Local data: Best-effort', and keep it after
  installation. Reword the intro to say what installing gives: its own window, and it opens offline.
- Code: `src/ui/InstallPanel.tsx:17-57`, `src/pwa.ts:83-112`
- Second round: confirmed (G7). Confirmed, and the first half is a recorded decision:
  docs/PRD.md:2422-2425 says Install checks storage and offers 'the storage check alone' where no
  installation exists. At rest 'Local data: Best-effort' in the closed Data section is the only sign;
  pressing Install adds one sentence. Fix check: Both proposals break tests and a recorded decision:
  test/geometry/install.spec.ts:27-29 and sidebar-polish.spec.ts:118 require a region and button named
  Install in the no-prompt state, and docs/PRD.md:2422-2425 and 3253 record the behaviour. A warning
  cleared only by a grant would be permanent in Chromium, which decides silently; PRD 7.10 calls that
  noise and lets export or sync clear it. Smaller fix: give Data the existing MenuSection `notice` when
  storage is Best-effort (src/ui/Menu.tsx:387-390) and name export and sync in the denial sentence.

### responsive-13 · The manifest locks the installed app to portrait and declares dark colours only

minor · gap · S · plan 7.4 · Installed app: Android, desktop, iOS home screen

- Measured: `orientation` is portrait-primary. `theme_color` and `background_color` are both #16161a;
  the light page is #fdfcfa. Icons: 192 any, 512 any, 512 maskable; no `screenshots`, no `shortcuts`.
  The apple-touch-icon is icon-192.png, which is RGBA with transparent corners and an 11px transparent
  margin (decoded from the PNG).
- Effect: Installed on an Android tablet, the app cannot rotate to the landscape layouts it has. A
  light-theme user sees a near-black splash and title bar before the pale page appears. On an iPhone
  home screen the icon gets a black fill behind its own rounded square.
- Change: Remove `orientation` (or set `any`) and handle phone landscape in layout. Add a 180x180 opaque
  apple-touch-icon made from the maskable art. Add two `screenshots` (narrow and wide) so Chrome shows
  its fuller install sheet. Ask the owner whether the splash should be light or stay dark; the manifest
  cannot follow the scheme in every browser.
- Code: `public/manifest.webmanifest:13-15`, `public/manifest.webmanifest:18-27`, `index.html:15-16`,
  `index.html:23`

### responsive-14 · Closed panels cast a permanent shadow onto the screen edges

minor · defect · S · plan 1.15 · Left edge at every breakpoint; both edges on phones

- Measured: `--shadow-panel` is `0 0 40px` and stays on `.unfiled-panel` (rect -379 to 0 at 412 wide),
  `.menu` (-272 to 0) and `.goals` (412 to 748) while they are closed. Crops taken with and without
  those shadows differ: a grey gradient roughly 30px wide on the left edge at 1440, over the menu, and
  on both edges at 412.
- Effect: Today on a phone always has a faint grey smudge down both sides, and the desktop menu has one
  down its left edge. It reads as a vignette or a display fault, not a design choice.
- Change: Cast the shadow only while a panel is on screen: `.shell[data-menu='closed'] .menu,
  .shell[data-goals='closed'] .goals, .shell[data-unfiled='closed'] .unfiled-panel { box-shadow: none;
  }`, keeping it for 'dragging' and 'open'. Or scale the shadow's alpha by `--menu-progress` and
  `--goals-progress` so it fades in with the drag.
- Code: `src/styles/shell.css:113-128`, `src/styles/shell.css:194-212`, `src/styles/theme.css:32`
- Second round: confirmed (M3). Closed panels keep a 40 px shadow whose visible part is a gradient about
  30 px wide: on the left edge at every width (.unfiled-panel, plus .menu below wide) and on the right
  edge at narrow only (.goals). At wide the right edge is clean. Fix check: The `[data-...='closed'] {
  box-shadow: none }` rule clears the rest state, but sampled on close the shadow is gone at t=3 ms
  while 272 px of menu is still on screen. Adding `transition: box-shadow var(--duration-snap)
  var(--ease-snap)` to the three panels fades it with the slide (m3-fix.mjs). Place the rule after
  shell.css:194-212, which has equal specificity. No test or PRD line covers shadows. Scaling alpha by
  progress needs the token split in theme.css:32 and 57.

## States, feedback and motion · 5.5

The overlay and day-drag motion is built with care, the Next cap is shown before it refuses, and reorder
has a designed lift. But the layer that tells a person what just happened is mostly missing or unstyled:
no pressed state on any of 20 controls with the tap highlight removed, no acknowledgement or reachable
undo after Done or Remove, four status surfaces in default type of which three sit in the layout flow
(the owner's open UX-07), a refusal box half a phone's width with a generic sentence, and a
reduced-motion rule that misplaces the day. Half a point higher needs those status surfaces designed;
lower would ignore motion that already works.

Keep:

- Menu and Goals overlays: one typed custom property drives both the panel and the scrim, so they stay
  in step whether dragged or triggered. Measured on a Pixel 7 profile: 220 ms, eased out, scrim opacity
  tracking panel position frame by frame (src/styles/index.css:29-39, src/styles/shell.css:72-76 and
  214-220).
- The Next cap is shown before it is hit: the 3/3 counter turns accent and Next buttons disable ahead of
  any refusal (src/ui/Collection.tsx:197-207, src/styles/cards.css:77-79). Keep constraint-as-surface;
  only the missing reason needs adding.
- Reorder has a real pressed state: the card lifts on grip press with an accent border, shadow and 1.01
  scale, nothing is written until release (one undo step), and arrow keys on the grip keep focus on the
  moved card (src/styles/cards.css:172-180, src/ui/useCardReorder.ts:218-229).
- The Goals transfer error is the right pattern for every notice: absolutely positioned above the footer
  so nothing moves, styled, and cleared after 4 s (src/styles/shell.css:1203-1217,
  src/ui/Goals.tsx:100-104).
- Offline is treated as normal: a dot in the menu, no banner; the sync notice waits 30 s, is
  fixed-position and never displaces writing; long operations rename their own button ('Saving…',
  'Setting up…', 'Saving and updating…') instead of adding spinners (src/styles/shell.css:1055-1075 and
  1395-1410, src/ui/SyncNotice.tsx:11-20).
- Empty states are written, short and specific for each collection, and the compose fields stay present
  when a collection is empty (src/ui/Collection.tsx:210-218; shots/wide-light/01-first-run-empty.png).
  The Goals editor takes focus only after the panel has landed, so the keyboard does not resize a moving
  panel (src/ui/App.tsx:388-403).

### feedback-1 · Saving and storage notices are unstyled and sit in the layout flow (backlog UX-07)

major · defect · M · plan 1.10 · Today compose row, card editor, Goals editor

- Measured: Live: the 'Waiting to save…' span was inserted on 8 of 8 compose submissions; layout read at
  the moment of insertion: field 376.7 to 239.9 px (137 px narrower), Add button 137 px left, row 49 to
  76 px when the entry wraps. At this machine's save speed it never reached a painted frame (0 of 10
  submissions, per-frame sampling, desktop and 4x-throttled phone). Message text injected into the app's
  own .admission-status element: editing card 109.6 to 136.8 px (+27), 163.9 px with Retry and Discard
  shown; first Goals line 64 to 91 px. No CSS rule exists for either element. The two screenshots show
  that injected state, rendered by the app's own styles.
- Effect: When a save outlasts a frame, the compose field loses a third of its width, Add jumps left,
  and the line being typed in a card or in Goals drops by one line. The notice appears in full-size body
  text with two unstyled text buttons run together.
- Change: Take both notices out of the flow. cards.css: `.compose{position:relative}`; `.compose
  [role=status]{position:absolute;inset-block-start:100%;font-size:.75rem;color:var(--color-text-faint)}`,
  shown only after about 400 ms pending. Position `.admission-status` absolutely at its host's lower
  edge with a surface background, same type size, buttons styled as `.card-action`. Add a geometry test
  that card height and first-line top stay fixed when the message is set.
- Code: `src/ui/Compose.tsx:86`, `src/styles/cards.css:310`, `src/editor/admittedEditor.ts:29`,
  `src/editor/admittedEditor.ts:352`, `docs/product-backlog.md:709`
- Second round: confirmed (S2). Compose's 'Waiting to save…' and the editors' .admission-status sit in
  the flow with no CSS rule. While shown, the compose field loses 137 px and Add moves left; Goals text
  drops 27 to 54 px; an open card grows 54 px. It reaches frames in Firefox at normal speed and in
  Chromium on slower keystrokes, and stays whenever storage stalls. Fix check: I injected the reviewer's
  CSS into my page only: compose field, Add and row did not move and the status fits the 24 px gap above
  the next heading; the Goals line stayed at 64; the card stayed 82.4 px with static and editing lines
  identical. Keep it CSS-only: test/admittedEditorProjection.test.ts:205-212 and
  test/geometry/cut.spec.ts:200 read the status text, and test/workspaceUiStatus.test.tsx:104 pins
  immediate wording. Add position:relative to .editor-host (shell.css:609) and .card-surface.

### feedback-2 · No control has a pressed state, and the touch tap highlight is switched off

major · gap · S · plan 2.5 · All buttons at every breakpoint; worst on phones

- Measured: Computed styles at rest, hover, mouse-down and keyboard focus: mouse-down equals hover on
  all 20 enabled buttons, toggles and summaries probed (the grip alone changes cursor). Pixel 7 profile,
  finger held on a card's Done: style identical to rest; tap highlight computes to rgba(0,0,0,0). No
  hover at all on compose Add, disclosure summaries, the Copy/Move selector, day peeks and gate buttons;
  menu buttons change text colour only. Hover rules inside an @media (hover) guard: 0.
- Effect: On a phone nothing visibly responds to a tap until the list itself changes; with a mouse a
  click looks the same as a hover. People cannot tell a missed tap from a slow one, so they tap again.
- Change: Add one instant `:active:not(:disabled)` rule (background `var(--color-border)`, no
  transition) for `.card-action, .compose-submit, .menu-button, .menu-day, .panel-action, .menu-trigger,
  .goals-more-trigger, .goals-transfer-mode span, .local-startup button`. Add a hover background for
  compose Add, `summary` and the gate buttons. Wrap hover rules in `@media (hover: hover)` so they
  cannot stick after a tap.
- Code: `src/styles/shell.css:38`, `src/styles/cards.css:260`, `src/styles/cards.css:288`,
  `src/styles/cards.css:340`, `src/styles/shell.css:1020`, `src/styles/local-startup.css:27`

### feedback-3 · Done, Later and Remove give no acknowledgement, the list closes up under the pointer, and Undo is on another surface

major · gap · M · plan 3.2 · Card actions in Today

- Measured: Done by keyboard: focus fell to <body>; Ctrl/Cmd+Z from there changed nothing. Remove is one
  click with no second step; 80 ms later the next card's Remove was under the pointer in its hover
  state. On a Pixel 7 profile the next card's Done was under the finger after Done. Undo controls in the
  Today plane: 0. Undo exists in the Goals '…' menu and under Menu, Data (closed by default); it did
  restore the removed card. Remove has the same colour as its neighbours: `.card-action-danger` is
  defined and never applied.
- Effect: A card disappears and another slides under the finger, so a repeated tap completes or deletes
  the wrong card. A removed Scheduled card can only be brought back from a menu inside Goals, which on a
  phone is a different screen.
- Change: Question for the owner, keeping the '…' menu as it is. Would you accept: (1) after Remove, the
  card's slot holds one line, 'Removed · Undo', for about 4 s, so nothing slides under the pointer; (2)
  Ctrl/Cmd+Z outside an editor runs workspace undo; (3) after a keyboard action, focus moves to the next
  card's same action? Cost: one transient line on a deliberately quiet surface.
- Code: `src/ui/Collection.tsx:114`, `src/ui/Collection.tsx:119`, `src/ui/GoalsActionsMenu.tsx:120`,
  `src/ui/Menu.tsx:408`, `src/styles/cards.css:304`, `src/ui/App.tsx:307`
- Recorded decision: docs/PRD.md:441-447 (§4.2 product trial, 2026-09-16: workspace Undo, Redo and
  Remove live in the Goals '…' menu)
- Second round: narrowed (S5). After Remove there is no acknowledgement and no undo control on the day
  view, and Cmd/Ctrl+Z outside an editor does not undo it. Workspace undo is in Menu, Data and the Goals
  '…' menu, and also on Cmd/Ctrl+Z whenever the caret is in Goals or an open card. Fix check: A
  Cmd/Ctrl+Z branch in src/ui/App.tsx before line 325 matches admittedEditor.ts:73, breaks no test, and
  must preventDefault and skip inputs and textareas. A 'Removed · Undo' line calling
  execute({kind:'undo'}) undoes the latest action, not this removal: show it only while snapshot.undo is
  unchanged. docs/PRD.md:441-447 records where Undo lives, so that line is the owner's decision.
  .card-action-danger (cards.css:304) has only a hover rule, so applying it changes nothing at rest.

### feedback-4 · The refusal notice is generic, half the phone's width, covers controls, and its Dismiss is bare text; the shortcut refusal is silent

major · defect · S · plan 1.11 · Workspace notice shown for any refused or failed action

- Measured: Produced live by two Next presses in one tick with one slot free. Pixel 7 profile: box
  206x193 px on a 412 px screen (left:50% with translateX(-50%) halves the available width), 17 px text
  on five lines, radius 0, Dismiss 59x27 px with no border or padding. It overlapped eight card actions
  and the Scheduled compose field and was still there after 6.5 s; it clears on dismissal or the next
  action. Desktop: 720x84 px over the Copy/Move selector and all three Goals destinations.
  Ctrl/Cmd+Shift+C in Goals with Next at 3/3: 0 DOM mutations, no message.
- Effect: The app's one sentence for a refusal says to check the destination and whether the day is
  frozen when the reason was a full Next, in a narrow square box that hides the controls under it. The
  keyboard shortcut is refused with no sign at all.
- Change: local-startup.css `.workspace-status`: replace left/transform with
  `inset-inline:12px;margin-inline:auto;inline-size:fit-content;max-inline-size:28rem`; add
  `border-radius:var(--radius-2);font-size:.8125rem`; sit it above the bottom peek; style Dismiss as
  `.card-action` with a 44 px target. In `execute`, choose the sentence from the command ('Next already
  holds three', 'That day is frozen'). At Goals.tsx:114 call `setTransferError` instead of returning
  silently.
- Code: `src/ui/workspaceUi.tsx:161`, `src/ui/workspaceUi.tsx:341`, `src/styles/local-startup.css:249`,
  `src/ui/Goals.tsx:114`
- Second round: confirmed (S3). The .workspace-status box is exactly half the viewport wide in Chromium,
  WebKit and Firefox. On a phone it covers card actions and the Scheduled field, stays until dismissed
  or the next action, and uses one sentence about destinations and frozen days for every refused action,
  including an empty name. Fix check: Injected the reviewer's rule: 388x92 px and centred in all three
  engines. The rule at src/styles/local-startup.css:249 is outside @layer app, so edit it in place; a
  new layered rule loses to it. No test measures the box. test/local-app/editor.spec.ts:51-78 and
  test/geometry/cut.spec.ts:174-204 find 'Retry storage' and 'Discard pending input' inside it by name,
  so keep those. No test pins the refusal sentence, so per-command wording at workspaceUi.tsx:161 is
  free.

### feedback-5 · On a phone, copying from Goals changes nothing in view, and a second tap makes a second copy

major · gap · S · plan 4.1 · Goals overlay footer at narrow width

- Measured: Pixel 7 profile: the text of the whole Goals panel was identical before and after Copy to
  Scheduled. The overlay covers 82% of the 412 px width; the new card sits behind the scrim with 63 px
  of it showing. A second tap on Scheduled produced a second card (1 to 2). On desktop the footer text
  is also unchanged, but the new card is visible beside it.
- Effect: On a phone, tapping Scheduled or Done in Goals changes nothing the person can see. They cannot
  tell whether the copy happened, tap again, and find duplicates in Today when they close Goals.
- Change: Keep the footer where it is. After a successful transfer, show the count on the pressed button
  for about 1.5 s ('Copied 1', 'Moved 2') at a fixed width, announce it through the existing role=status
  slot (Goals.tsx:313), and ignore presses on that button during the window. No new element and no
  movement.
- Code: `src/ui/Goals.tsx:140`, `src/ui/Goals.tsx:313`, `src/styles/shell.css:204`
- Second round: confirmed (T5). On a phone, a successful Copy from Goals shows no message, count or
  announcement. The Goals panel's text is unchanged; the only pixel changes are the pressed button's
  hover border and a dimmed 63px sliver of the new card beside the overlay. A second tap adds a second
  identical card. Fix check: Workable with changes. 'Next' is 52px wide and cannot show 'Copied 1' at a
  fixed width. Tests find these buttons by exact name (test/geometry/cards.spec.ts:155-171,
  card-context.spec.ts:38-43). The status paragraph (Goals.tsx:313) mounts only when it has text, so
  announcements are unreliable. Simpler: keep it mounted and show 'Copied 1 to Scheduled' there; it is
  absolutely positioned above the footer (shell.css:1203), so nothing moves. Ignore repeats only while
  the selection is unchanged. Footer placement (UX-08, UX-20) is untouched.

### feedback-6 · With reduced motion on, a phone opens with the day 20 px low and each day change shows a dimmed, inert day for 220 ms

major · defect · S · plan 1.7 · Day plane and overlays under prefers-reduced-motion

- Measured: Chromium emulation, Pixel 7 and 412x915 touch profiles, first load and reload: active day
  top 40 px and bottom gap 0 with reduced motion; 20 and 20 without. scrollTop 787 against a step of
  807. Under reduce, 274 of 274 elements compute a non-zero transition-duration (4 of 274 normally), so
  the size that recentring reads is still mid-transition. It corrects after the first day change.
  Alt+ArrowDown: the neighbour day stays at opacity 0.45 and inert from 18 to 218 ms. Goals editor focus
  arrives 230 ms after the trigger. Desktop rest position unaffected. Not checked on a device.
- Effect: Someone who has asked their phone for less motion opens the app with today sitting 20 px low:
  its bottom corners and tomorrow's edge are cut off. Each day change then shows a greyed, unresponsive
  day for a fifth of a second.
- Change: reset.css: stop giving every element a 1 ms transition; under the media query set
  `transition-duration:0s !important;animation-duration:0s !important`, or list only the five
  transitioning selectors. App.tsx: read `matchMedia('(prefers-reduced-motion: reduce)')` and use 0 in
  `afterSettlement` and the Goals focus timer. Add a reduced-motion project to the geometry spec
  asserting the panel's top and bottom gap.
- Code: `src/styles/reset.css:51`, `src/ui/DayPlane.tsx:64`, `src/ui/App.tsx:46`, `src/ui/App.tsx:105`,
  `src/ui/App.tsx:397`
- Second round: narrowed (M1). With reduced motion on a device with no fine pointer, at any width,
  Chromium and Firefox open Today 20 px low until the first tap or day change; WebKit shows it only
  after going back a day. Every day change shows the incoming day dimmed and inert for about 200 ms. Fix
  check: 0s works: with reset.css patched in the page only, Chromium, Firefox and WebKit rest at 20/20
  through load, back, forward and `t`. No transitionend listener exists in src; sidebar-polish.spec.ts
  is the only spec using reduce and does not depend on 1 ms. The 220 ms dim needs SNAP_MS (App.tsx:46)
  read from matchMedia inside afterSettlement and the Goals focus timer (233 ms measured), as
  App.tsx:164 already does in a callback. Safer still: DayPlane.tsx:68 should not derive the step from
  offsetTop.

### feedback-7 · Stale banner bulk actions cannot be undone, ask nothing first, and Undo afterwards reverts an unrelated earlier action

major · decision · S · plan 3.8 · Stale Next banner above Today

- Measured: Live: 'To master' moved 2 items into Goals in one click with no second step. The Goals-menu
  Undo was then enabled; using it removed the Done entry written just before (Done count 1 to 0) and
  left the bulk move in place. The banner's disappearance moved the whole day plane up 59 px. The
  buttons are 11 px `.card-action` text.
- Effect: One small tap moves every stale item into Goals for good. Pressing Undo next silently removes
  a different, earlier piece of work. The button says 'master', a word the interface does not otherwise
  use for Goals.
- Change: Question for the owner: the undo rule stands, which makes these the only one-tap actions in
  Today that cannot be taken back. Should the banner ask once in place ('Move 2 items to Goals? Move ·
  Cancel', replacing its own text) and be labelled 'To Goals'? Trade-off: one more tap on a rare action,
  against an irreversible move followed by an Undo that undoes something else.
- Code: `src/ui/StaleBanner.tsx:12`, `src/ui/StaleBanner.tsx:45`, `src/ui/StaleBanner.tsx:60`,
  `src/styles/shell.css:1326`, `docs/TRD.md:2340`
- Recorded decision: docs/PRD.md:948-950 (§5.4: system operations, including bulk stale-item resolution,
  are never in the user's undo stack); docs/TRD.md:435
- Second round: confirmed (S6). Both stale-banner bulk actions run on one press with no confirmation and
  are outside undo by recorded decision; the next Undo removes the person's last earlier action instead.
  Further Undo presses can do nothing visible. The buttons are 24 px tall on a phone. Fix check: Keep
  bulk out of undo: docs/PRD.md:948-950, docs/TRD.md:2339 and test/workspaceAdmission.test.ts:908
  require it. A confirm step inside src/ui/StaleBanner.tsx and the label 'To Goals' break no test; no
  spec names 'To master' or 'Scheduled today'. The confirm does not cure the later Undo presses that do
  nothing. Give the buttons the 2.75rem touch height, which cards.css:298-301 scopes to .card only.

### feedback-8 · Startup shows three unrelated screens before the list, the first an unstyled paragraph in the corner

minor · defect · S · plan 6.1 · Startup, every open

- Measured: Development build, returning visit with an existing list, two reloads: empty root until
  57-84 ms; a bare paragraph 'Opening…' at x=0, y=0 in 17 px body text until 359-385 ms; then a dialog
  'Opening your workspace… / Checking encrypted storage.' with Back and Cancel over blurred sample cards
  until 776-842 ms; then the list. Phone profile at 4x CPU: paragraph 571-930 ms, dialog 930-1,710 ms.
  Production timings not measured. `.boot` is styled but used only at LocalApp.tsx:385.
- Effect: Every open flashes text in the top-left corner, then a dialog offering Cancel and Back over
  blurred cards that are not the person's own, then the real list. It reads as three different screens
  in under a second.
- Change: Render the existing `.boot` container (blank, page background) for the main.tsx fallbacks and
  for LocalApp `checking` and `working` when opening is automatic. Show the gate panel only when a code
  is needed or opening has taken longer than about 600 ms, and without WorkspaceBackdrop. If text is
  wanted in `.boot`, centre it at `.menu-note` size.
- Code: `src/main.tsx:26`, `src/main.tsx:100`, `src/ui/LocalApp.tsx:300`, `src/ui/LocalApp.tsx:385`,
  `src/ui/LocalApp.tsx:432`, `src/styles/shell.css:1373`

### feedback-9 · A day swiped into view arrives at 45% opacity and then pops; peeks and the Today button cut with no movement

minor · defect · S · plan 8.3 · Day axis

- Measured: Swipe and Alt+Arrow: the track slides for 220 ms on cubic-bezier(0.2,0.8,0.2,1); the
  incoming day reads opacity 0.45 for the whole slide and 1 on the first frame after the date swap (238
  ms after the key on desktop). Top peek and the header Today button: the active day was replaced within
  33 ms with 0 animations running. The peek is a 467x20 px button with no hover change.
- Effect: Swiping to another day brings it in washed out, and it snaps to full strength only after it
  has landed. Tapping a peek or Today cuts instantly with no sense of direction, so the same move looks
  different depending on how it was asked for.
- Change: Mark the panel being travelled to (`data-incoming`, from the sign of `shift` in DayPlane) and
  give it `opacity:1;transition:opacity var(--duration-snap)` so it brightens during the slide, not
  after. Send peek clicks and the menu's adjacent-day buttons through `step(±1)`; keep `goTo` for
  date-picker jumps. Give `.day-peek:hover` a visible tint on the neighbour's edge.
- Code: `src/ui/App.tsx:125`, `src/ui/App.tsx:140`, `src/styles/shell.css:361`,
  `src/styles/shell.css:329`, `src/ui/DayPlane.tsx:130`, `docs/PRD.md:536`
- Second round: confirmed (M2). A day reached by swipe or Alt+Arrow is drawn at opacity 0.45 and inert
  during the drag and the whole 220 ms slide; it becomes 1 on the first frame after the date swap, about
  228 ms after the release or key. Fix check: A `data-incoming` attribute from the sign of `shift`
  (DayPlane.tsx:152) with opacity 1 would work; it derives from props only and leaves the recognizer
  alone. Keep the resting 0.45: PRD.md:567 specifies faded, dimmed peeks. No test pins 0.45 or the
  timing (layout.spec.ts:227-250 polls the title). Routing peeks through step(±1) needs a new prop;
  wheel navigation (DayPlane.tsx:90) must stay on goTo because the scroll has already moved.

### feedback-10 · Disabled controls give no reason, and disabled Undo and Redo in the menu look enabled

minor · gap · S · plan 2.5 · Scheduled card Next, Goals destinations, Menu Data section

- Measured: Disabled Redo (`.menu-day:disabled`): opacity 1, cursor pointer, hover still darkens the
  label; no :disabled rule exists for `.menu-day` or `.menu-button`. (The blue text selection in the
  menu screenshot is from my probe's drag, not the app.) Scheduled card Next when full: title still
  'Move to Next'; with the last Scheduled card in view the 3/3 counter is 80 px above the visible area.
  Frozen day in view: all three Goals destinations disabled, titles unchanged, the word 'frozen' absent
  from the overlay. Disabled card-action text: 1.55:1 against the card.
- Effect: Undo and Redo look pressable when they are not. A greyed Next, or a fully greyed Goals footer,
  gives no reason, and on touch there is no tooltip to ask. People have to work out for themselves that
  Next is full or that the day in view is frozen.
- Change: shell.css: `.menu-day:disabled,.menu-button:disabled{opacity:.4;cursor:default}` and add
  `:not(:disabled)` to their hover rule. Collection.tsx: when `nextIsFull`, set the hint to 'Next
  already holds three'. Goals.tsx: when every destination is disabled, show one `.menu-note`-sized line
  in `.goals-meta` with the reason: 'Select a line', 'This day is frozen' or 'Next is full'.
- Code: `src/ui/Menu.tsx:408`, `src/styles/shell.css:1003`, `src/ui/Collection.tsx:153`,
  `src/ui/Goals.tsx:90`, `src/ui/Goals.tsx:288`

### feedback-11 · Two focus-ring systems, and the compose field marks focus with a 1.58:1 border change

minor · defect · S · plan 2.4 · Card actions, grip, compose, header triggers

- Measured: Keyboard focus: card actions, the grip, Unlock, compose Add, the menu trigger and the menu
  checkboxes show the browser default ring (rgb(0,95,204), 1 px auto). Goals and menu controls show the
  designed 2 px accent outline. The compose field removes its outline and changes only a 1 px border to
  #d9a68b: 2.09:1 against the page and 1.58:1 against its resting border (computed from the tokens).
- Effect: Tabbing through Today shows a blue browser ring on some controls and an orange one on others,
  and the most used field in the app marks focus with a border change that is hard to see.
- Change: reset.css: one rule,
  `:where(button,summary,input,select,textarea,[tabindex]):focus-visible{outline:2px solid
  var(--color-accent);outline-offset:2px}`, then delete the per-component copies in shell.css. For
  `.compose-field:focus-visible` use `border-color:var(--color-accent)` with a 1 px inset box-shadow of
  the same colour.
- Code: `src/styles/cards.css:331`, `src/styles/cards.css:195`, `src/styles/shell.css:512`,
  `src/styles/shell.css:983`, `src/styles/reset.css:34`

### feedback-12 · A card that moves is already dim in its new place on the next frame; nothing marks where it went

minor · gap · S · plan 3.11 · Next to Done, Later, Duplicate, Goals transfer

- Measured: After Done: 0 animations or transitions ran in the following 400 ms; 60 ms later the card
  was at index 0 of Done at opacity 0.33, indistinguishable from the other Done cards. Duplicate pressed
  on the last Scheduled card: the copy appeared at index 0 and the card under the pointer moved down out
  of view. No transition is declared anywhere in cards.css.
- Effect: A finished card vanishes from Next and is already one more dim entry in Done. Nothing shows
  which entry it became or that anything was recorded, which matters most for the action the product is
  named after.
- Change: Question for the owner, keeping the 33% rest state: may a card that has just arrived start at
  full opacity and settle over about 600 ms? Set `data-arrived` on the card for one second after a move,
  duplicate or Goals transfer; cards.css: `.card[data-arrived]{opacity:1}` and `.card{transition:opacity
  600ms}`; scroll it into view if it landed off screen. No movement animation.
- Code: `src/styles/cards.css:154`, `src/ui/Collection.tsx:114`, `src/ui/Collection.tsx:124`
- Recorded decision: docs/PRD.md:455-456 (§4.3: Done cards rest at 33% opacity and return to 100% on
  interaction)

### feedback-13 · While dragging a card with the mouse, the drop line is mostly hidden under the card and neighbours do not make room

minor · polish · M · plan 8.3 · Card reorder

- Measured: Mouse drag from the grip, seven sampled positions: the drop line's midpoint was inside the
  dragged card's own box in 5 of 7. Other cards transformed: 0; their transition-duration: 0s.
  Animations in the 300 ms after drop: 0. Touch hold: no change at 200 ms, card lifted at 400 ms.
- Effect: While dragging with a mouse, the line that shows where the card will land is mostly covered by
  the card being dragged, and the other cards stay still, so the landing position is a guess until
  release.
- Change: Either raise `.card-drop-indicator` above the lifted card (`z-index:4`) and draw the lifted
  card at `opacity:.92`, or drop the line and shift the cards between origin and target by the dragged
  card's height with `transition:transform 120ms var(--ease-snap)`, set from `drag.from` and `drag.to`
  in Collection.tsx.
- Code: `src/styles/cards.css:129`, `src/styles/cards.css:172`, `src/ui/useCardReorder.ts:98`

### feedback-14 · 'Preferences saved.' appears when nothing changed and stays after further edits; Export gives no acknowledgement

nit · defect · S · plan 1.14 · Menu Account preferences and Menu Data export

- Measured: Save with nothing changed: 'Preferences saved.' appears and the content below moves 32 px.
  After typing a new Name without saving, the line still reads 'Preferences saved.' while the User row
  above shows the old name. Export markdown: the download fired (done-2026-11-29.zip) and the panel text
  did not change.
- Effect: The menu says preferences are saved while an unsaved name sits in the field above it, and says
  so after a save that changed nothing. After an export the menu gives no sign that a file was produced.
- Change: Menu.tsx: clear `saved` in each field's onChange; disable Save until a field differs from the
  snapshot; render the status in a line with reserved height so nothing moves. After `download()`
  succeeds, set a status line naming the file, in the same reserved-line pattern.
- Code: `src/ui/Menu.tsx:88`, `src/ui/Menu.tsx:105`, `src/ui/Menu.tsx:110`, `src/ui/Menu.tsx:273`
- Second round: confirmed (S4). 'Save preferences' reports 'Preferences saved.' when nothing changed and
  keeps showing it over later unsaved edits. Saving an empty Name or Device shows the frozen-day
  sentence in the page-level bar, away from the field, with nothing marked on the field. Fix check:
  Clearing saved on each edit and a local 'Enter a name' through feedback:'local' are safe. Do not
  rename the button: test/geometry/workflow.spec.ts:303,322,394, sidebar-polish.spec.ts:32,83,
  test/first-device-setup/setup.spec.ts:498,675,720,1103, packaged-account/welcome.spec.ts:86 and
  device-list.spec.ts:113 find 'Save preferences' by name. sidebar-polish.spec.ts:84 expects the
  section's one status to read exactly 'Preferences saved.', so reuse that element. Each of those tests
  edits a field first, so disabling Save until something differs passes.

## First-run and everyday tasks · 6.5

Daily user (two thirds): about 6.5 to 7. Single actions are short and always visible, but the Done field
leaves the screen on a busy day, undo is out of sight while Remove is one press, keyboard focus is
dropped after each action, and a protected list opens on an unfocused code field. First ten minutes (one
third): about 6. Every task could be completed, but the note's button is dead on desktop, the note
vanishes at the first keystroke, several labels need guessing, and nothing lists keys or gestures. Not
7: the faults sit on the two most-used flows. Not 6: no task dead-ended, and the wording that exists is
good.

Keep:

- T3, finishing: Done is a visible button on every Next card at rest on both profiles (no hover needed;
  46x44 px on Pixel 7), one press. 'What got done?' keeps focus and clears after Enter, so entries chain
  (src/ui/Card.tsx action row, src/ui/Compose.tsx).
- T1, words: each empty state carries the model in one sentence (Next 'The three most important things
  to focus on next.', Done 'Anything you finished counts, planned or unplanned.', the Goals
  placeholder), and the first-run note is three short sentences. Keep these words
  (src/ui/Collection.tsx:210-217, src/ui/Goals.tsx:214, src/ui/DayPanel.tsx:208).
- T4, navigation: every gesture has a visible route beside it. 'Goals →' and the menu trigger in the
  pinned header, 'Close' in Goals, a 'Today' button on any other day, Yesterday/Today/Tomorrow in the
  menu: one press each. On Pixel 7 swipes opened Goals from a title, an action row, a button, a heading
  and a compose field.
- T6, the cap: the Next heading shows n/3 before the limit is reached and turns accent at 3/3; the app
  refuses and never rearranges (src/ui/Collection.tsx:203-207, src/styles/cards.css:77).
- T2, Goals transfer needs no selection step: a caret on a line enables the three destinations, and
  Cmd-Shift-C sends to Next while focus stays in the editor, so several lines can be sent in a row
  (src/ui/Goals.tsx:203-212). On Pixel 7 the dimmed strip of Today shows the new card arriving.
- T5, T8, T9: the Done guard works as intended (a press does nothing; a hold on the phone opened the
  editor with the caret where pressed; Enter relocks). Protection and sync copy is plain: it says what
  is kept, what is needed, that offline keeps working and what losing the code means; a lower-case code
  without dashes is accepted.

### journeys-1 · 'What got done?' slides out of view as Done grows; the focused field is not kept visible

major · defect · S · plan 3.5 · T3: Today > Done compose field, desktop and phone

- Measured: getBoundingClientRect after each Enter, with 3 cards in Next. 1440x900: field at 882..928
  after the 5th entry (panel bottom 879), 937..982 after the 6th; opening the day with 10 Done cards
  puts it at y=1334, 455 px below the fold. Pixel 7: clipped after the 3rd (791..836, bottom 818); with
  10 Done at y=1527, 709 px below. Newest card to field: 908 px and 1056 px.
- Effect: On a busy day the one flow the PRD calls non-negotiable needs a scroll before every entry.
  During a run of entries the field being typed into drops below the panel edge, and the new card
  appears a screen away from it.
- Change: Compose.tsx: after an accepted submit, scroll the field into view (scrollIntoView block
  'nearest' once the new card has rendered) and give .compose-field a scroll-margin-block of 1rem. Then
  a question for the owner: should the Done field sit directly under the DONE heading, where new cards
  land, so it never moves? That departs from 'foot of Done'; it keeps typing and result adjacent and on
  screen when the day opens.
- Code: `src/ui/Compose.tsx:28`, `src/ui/Collection.tsx:219`, `src/ui/Collection.tsx:262`
- Recorded decision: docs/PRD.md §4.2 (movement table: compose field at the foot of Done) with §4.1
  (arrivals at the top). Applies to the placement question only, not to keeping the focused field in
  view.

### journeys-2 · Undo for card actions is out of sight: Cmd/Ctrl-Z does nothing outside an editor, and Remove is one press with no way back shown

major · gap · M · plan 3.2 · T5: Today cards; Menu > Data; Goals '…' menu

- Measured: Card lists compared before and after: Cmd/Ctrl-Z with focus on the page, and with a card
  focused, changed nothing. Undo reached in 2 presses at 1440 (Data, Undo), 3 on Pixel 7 (menu, Data,
  Undo), 2 through Goals '…' on desktop. Remove: card gone, 0 dialogs, no message.
- Effect: A mis-press on Done, Later, Tomorrow or Remove looks permanent. The remedy exists, but in a
  closed section called Data, next to Export, or behind the three dots in Goals; neither is where
  someone mending a card would look.
- Change: App.tsx keydown handler: when not typing, Mod-Z runs execute({kind:'undo'}) and Mod-Shift-Z
  redo. After a card move or removal, show one quiet line at the collection it left, e.g. 'Moved to
  Done. Undo', role=status, gone after about six seconds or the next action; one line of text and one
  button, styled like the stale banner. Keep the Data and Goals entries as they are.
- Code: `src/ui/App.tsx:325`, `src/editor/admittedEditor.ts:74`, `src/ui/Menu.tsx:406`,
  `src/ui/Collection.tsx:119`, `src/ui/GoalsActionsMenu.tsx:120`

### journeys-3 · Keyboard focus falls to the page after every card action and Goals transfer; no key moves between Today and Goals on desktop

major · defect · M · plan 3.2 · T2, T3: Today and Goals at 1440x900, keyboard only

- Measured: 16 Tab presses from page start to the first Next card's Done button (4 inside the date
  input); after Enter document.activeElement is body, so the second card costs 16 again. After a click
  on the Goals footer Next button focus is body and a typed X went nowhere; after Cmd-Shift-C focus
  stayed in the editor. Alt+ArrowRight at 1440: no change. Keys d, x, Delete on a focused card: nothing.
  By mouse, lines sit at y 77..186 and the footer at y 871 (footer placement is parked, UX-20; not
  reopened).
- Effect: A keyboard user finishes one card and must walk the whole page again for the next. The widest
  layout, the one sure to have a keyboard, has no key that reaches Goals or the Done field.
- Change: Collection.tsx: after a card action, focus the card that takes its place or, when the section
  is empty, the nearest compose field. Goals.tsx transferTo .finally: return focus to the editor when a
  footer button started it. App.tsx:340-343: where Goals and the menu are panels, make Alt+Right focus
  the Goals editor and Alt+Left the first card, instead of doing nothing. Menu.tsx: put the date input
  after the three day buttons in tab order.
- Code: `src/ui/App.tsx:340`, `src/ui/Goals.tsx:113`, `src/ui/Card.tsx:364`, `src/ui/Menu.tsx:145`

### journeys-4 · First-run note: 'Open Goals' does nothing on desktop, and the note removes itself at the first keystroke

major · defect · S · plan 1.16 · T1: Today, empty workspace

- Measured: 1440x900: after clicking Open Goals the screenshot is unchanged, focus is still on the
  button, only shell data-goals flips to 'open'. The same code path applies at 1000 px, where Goals is
  also a panel (not run). Pixel 7: the button opens Goals and focuses the editor. After one typed
  character the note count is 0 and localStorage done.onboarding.intro-dismissed is '1'. Next has 0
  compose fields.
- Effect: The newcomer's first click on desktop looks broken. One keystroke later the only sentence that
  explains the three steps is gone for good, before anything has been chosen for Next. Next itself has
  no field and its empty text does not say how things arrive.
- Change: App.tsx onOpenGoals: when Goals is already a panel, focus goalsEditor instead of setting
  openPanel. DayPanel.tsx:74-76: stop dismissing on first content; keep the note until Dismiss, or until
  Next and Done each hold a card. Collection.tsx:213: make Next's empty text carry the route, for
  example 'Nothing chosen. Send up to three here from Goals or Scheduled.'
- Code: `src/ui/DayPanel.tsx:74`, `src/ui/DayPanel.tsx:209`, `src/ui/App.tsx:388`, `src/ui/App.tsx:492`,
  `src/ui/Collection.tsx:213`, `src/ui/Collection.tsx:262`

### journeys-5 · Returning to a protected list: the code field is not focused and opts out of password managers; Lock sits below the fold

major · defect · S · plan 6.4 · T8: unlock screen; Menu > Account > Protection

- Measured: After reload of a protected list: document.activeElement is body; five typed characters left
  the field empty. Input: type=password, autocomplete=off, no name, no autofocus. 'Lock workspace' sits
  at y=999..1039 in a 900 px viewport (839 on Pixel 7): 2 presses plus a scroll, 3 on the phone. A
  lower-case code without dashes was accepted. Sync setup states local protection is required.
- Effect: Every return to a protected list, which includes every synced one, starts with a click into
  the field and a hand paste of a 25-character code that setup said to keep in a password manager.
  Locking means opening Account and scrolling past preferences.
- Change: LocalApp.tsx:96-105: add autoFocus, autoComplete='current-password' and a name; precede it
  with a hidden username input so managers offer to save and fill. Use 'new-password' on the confirm
  step in ProtectionFlow. Menu.tsx:319-336: move the Protection group to the top of Account, or show a
  'Lock' button beside the day buttons while protection is on.
- Code: `src/ui/LocalApp.tsx:96`, `src/ui/Menu.tsx:319`, `src/ui/Menu.tsx:332`

### journeys-6 · Keys and gestures are listed nowhere; the one key that is named sits on the phone-only button

major · gap · M · plan 5.8 · T10: whole app

- Measured: Whole-document scan in a populated workspace: 0 kbd elements, no visible text matching
  shortcut, keyboard, gesture, swipe or hold. Pressing ?, Cmd-K, Cmd-/ and F1 changed nothing. Every
  title attribute at 1440: five card hints and three Goals titles, no key. On Pixel 7 the list adds
  'Open Goals (Alt + →)'. editorBindings is referenced only inside keymap.ts (grep).
- Effect: Alt+arrows, T, Cmd-Shift-C, three Shift-Enters to split a card, hold to unlock, swiping
  between days and panels: each is found by accident or never. The daily user stays on the slow pointer
  path the keys were built to shorten.
- Change: Menu.tsx: add a fifth native disclosure, 'Keys and gestures', closed by default, that renders
  editorBindings (keymap.ts already carries a description per binding) plus a second table for the shell
  and cards: Alt+arrows, T, Cmd-Shift-C, Enter, three Shift-Enters, hold to unlock, swipes. Put keys in
  existing titles: 'Copy to Next (Cmd-Shift-C)', 'Today (T)'. This is reference, not a tutorial.
- Code: `src/editor/keymap.ts:42`, `src/ui/App.tsx:327`, `src/ui/Goals.tsx:205`,
  `src/ui/DayPanel.tsx:197`, `src/editor/cardCommands.ts:84`, `docs/TRD.md:1656`

### journeys-7 · Nothing on Today says the writing is saved; the storage state is one word, 'Best-effort', in a closed section

major · gap · S · plan 5.3 · T7: Menu > Data, Sync, Install

- Measured: Text scan of Today for sav, back, sync, stor, local: no match. Export: 2 presses at 1440, 3
  on Pixel 7; file done-2026-11-29.zip holding master.md and days/2026-11-29.md; Data section text
  identical before and after. Install press printed 'The browser did not grant persistent storage. Local
  storage is best-effort.' PRD §7.10 asks for a prominent, persistent treatment and its own note calls
  the closed menu the gap.
- Effect: Someone checking that an afternoon's writing is safe finds 'Local data: Best-effort' and no
  next step. The remedy sits under Install, the export gives no sign it worked, and the exported Goals
  file is called master.md.
- Change: Menu.tsx:391-397: replace the row with a sentence per state: 'Saved on this device. The
  browser may clear it when space runs low.' with a 'Keep it' button calling requestStoragePersistence,
  or 'Saved on this device and kept.' While best-effort, pass MenuSection's existing notice prop ('Not
  kept yet') so the closed Data row shows it. After export, print 'Exported done-2026-11-29.zip' as
  role=status.
- Code: `src/ui/Menu.tsx:391`, `src/ui/Menu.tsx:110`, `src/ui/workspaceUi.tsx:130`,
  `src/ui/InstallPanel.tsx:31`, `src/ui/MenuSection.tsx:17`, `docs/PRD.md:2383`, `docs/PRD.md:2447`

### journeys-8 · The refused fourth Next item gets a greyed button and no reason

minor · gap · S · plan 3.3 · T6: Scheduled and Done card actions, Goals footer

- Measured: With 3 in Next: the card's Next button is disabled at opacity 0.40 and its title still reads
  'Move to Next'; a forced press changed nothing and produced no status text. Goals button title 'Copy
  to Next — at most 3', reachable by hover only. Count '3/3', colour rgb(180,85,42), aria-label '3 of
  3'. All 5 Goals lines selected: Next off, Scheduled and Done on.
- Effect: The app's one rule shows up as a dimmed word. On a phone nothing says why Next will not take
  the card or what to do; in Goals, four selected lines with room for three grey the button the same
  way.
- Change: Collection.tsx:153-156 and :175-178: when nextIsFull, set the hint to 'Next is full. Finish or
  move one first.' Show the count as '3/3 full'. Goals.tsx: while Next is disabled for lack of room,
  print one line in .goals-actions, 'Next has room for 1' or 'Next is full', which touch can read. Keep
  refusing; only say why.
- Code: `src/ui/Collection.tsx:153`, `src/ui/Goals.tsx:288`, `src/ui/Goals.tsx:96`,
  `src/styles/cards.css:266`, `src/styles/cards.css:77`

### journeys-9 · 'Done for now', 'Later' and 'Frozen' have to be guessed; the tooltip for Done for now repeats its label

minor · polish · S · plan 3.9 · T1, T3, T4: Next card actions, day header, past-day empty states

- Measured: DOM read: the Done for now button's title is 'Done for now'. Pressing it on 'Pay the rent'
  left Next at 2, put 'Pay the rent' in Done open for editing, and put 'Pay the rent' at the top of
  Scheduled. Later moved a card to Scheduled on the same date. Frozen is a span whose only explanation
  is a hover title, 'Three days past. Collections are read-only.' Yesterday and the frozen day both show
  'The three most important things to focus on next.'
- Effect: A newcomer cannot predict Done for now and learns by seeing the card appear twice. Later
  sounds like another day and is not. A frozen day on a phone is missing fields under one unexplained
  word.
- Change: Collection.tsx:139-140: hint 'Record progress in Done; keep the task in Scheduled'. :134-135:
  'Move to Scheduled, same day'. DayPanel.tsx:185-189: keep the badge and add one visible line at the
  top of a frozen day, 'More than three days old. It can be read but not changed.' On days before today,
  word the empty states in the past tense: 'Nothing was chosen.', 'Nothing recorded.'
- Code: `src/ui/Collection.tsx:139`, `src/ui/Collection.tsx:134`, `src/ui/Collection.tsx:212`,
  `src/ui/DayPanel.tsx:186`, `src/ui/Card.tsx:480`

### journeys-10 · Another day looks like today, and Goals does not say which day it sends to

minor · gap · S · plan 3.7 · T4: day header, Goals footer, wheel and swipe navigation

- Measured: Yesterday's header text is 'Sat 28 Nov' and 'Today' (plus 'Goals →' on the phone). Wheel
  over a non-scrolling Today at 1440: 430 px stays, 450 px lands on tomorrow. With yesterday in view,
  Goals' Next put the line on 2026-11-28 on both profiles; the Goals panel contains no day word, and on
  Pixel 7 the visible strip of the header reads 'Sat'. The day peeks are 467x20 and 412x20 px buttons
  with an aria-label only.
- Effect: A trackpad flick or stray swipe changes the day and the screen looks the same apart from a
  small Today button. Entries and lines sent from Goals then land on yesterday or tomorrow, noticed only
  when the card is missing from today.
- Change: DayPanel.tsx:166: when the date is not today, show the relative word with the date, 'Yesterday
  · Sat 28 Nov' (relativeDay is already computed for the aria-label at :149). Goals.tsx:283: when the
  day in view is not today, lead the destination row with 'To Sat 28 Nov' and put the date in the three
  titles. Give the 20 px day peeks a visible 'Yesterday' or 'Tomorrow' label on hover and focus.
- Code: `src/ui/DayPanel.tsx:166`, `src/ui/DayPanel.tsx:149`, `src/ui/Goals.tsx:297`,
  `src/ui/DayPlane.tsx:84`, `src/ui/DayPlane.tsx:128`

### journeys-11 · Stale-Next banner says 'To master' and 'Scheduled today'

minor · defect · S · plan 3.8 · T1: banner above Today when an earlier day still has Next items

- Measured: Read in the two captures and in StaleBanner.tsx; the banner was not driven live. A grep of
  src/ui for a user-visible 'master' finds this button only; the panel, its trigger and the Unfiled
  destination all say Goals. The export archive also names the Goals file master.md (unzip -l of my own
  export).
- Effect: The banner's two actions read as an unknown place and a status. 'Master' is used nowhere else
  on screen; the panel is called Goals. 'Freezing in 2 days' is the first mention of freezing and
  nothing says what it means.
- Change: StaleBanner.tsx:58 and :67: label the buttons 'Move to today' and 'Move to Goals'
  (UnfiledPanel already says Goals for the same destination). :40-42: '1 unfinished Next item from
  yesterday. It can be changed for 2 more days.' Add titles that name the destination section, for
  example 'Move to Scheduled on today'.
- Code: `src/ui/StaleBanner.tsx:40`, `src/ui/StaleBanner.tsx:58`, `src/ui/StaleBanner.tsx:67`,
  `src/ui/UnfiledPanel.tsx:62`

### journeys-12 · Protection, lock and sync screens use seven names for the person's data and four for the way back

minor · decision · S · plan 6.6 · T8, T9: protection flow, lock screen, sync setup, menu

- Measured: From the text captured on each screen of one walk: 'your list', 'list and notes', 'local
  list', 'your writing', 'local copy', 'workspace', 'local workspace'. Exits: 'Back', 'Back to Today',
  'Back to workspace', 'Back to local workspace'. The sync intro says 'You can change it in settings';
  no control in the app is labelled settings.
- Effect: Each screen reads clearly alone. Read in sequence, a careful person wonders whether a list, a
  workspace and a local copy are different things, at the moment they are deciding whether to trust the
  app with a code.
- Change: Owner's call on the noun: PRD §1 makes 'workspace' the product word while §3 principle 8 says
  nobody should need to know what one is. If 'list': change 'Lock workspace', 'Unlock your workspace',
  'Back to workspace', 'Back to local workspace' and the busy and error titles in LocalApp.tsx. Use one
  exit label, 'Back to Today', and drop the second 'Back'. Replace 'in settings' with 'under Account in
  the menu'.
- Code: `src/ui/LocalApp.tsx:62`, `src/ui/Menu.tsx:333`, `src/ui/Menu.tsx:122`,
  `src/ui/ProtectionFlow.tsx:108`
- Recorded decision: docs/PRD.md §1 ('The product word is workspace'), set against §3 principle 8

### journeys-13 · Sync setup from an unprotected list: four protection screens come before the step bar, which then starts at step one

minor · gap · M · plan 6.3 · T9: Set up sync > Sync this list

- Measured: The capture index and the tools/account.mjs walk show protect-on-this-device,
  save-your-unlock-code, check-your-saved-copy and protection-is-enabled (05 to 08) before 'Set up sync
  for this list' (09). Screen 05 has no step bar; my screen from a protected list shows 'Your list,
  Passkey, Recovery code, Connect' with Your list current. The code is 29 characters with user-select:
  all; grep finds no clipboard call in ProtectionFlow.tsx or LocalApp.tsx.
- Effect: After pressing Sync this list the person gets a protection ceremony with no sign of its
  length, then a bar that says they are on the first of four steps. On a phone the 29-character code
  moves to a password manager by text selection only.
- Change: Show the step bar from the first protection screen when protection was entered from sync
  (LocalApp.tsx syncAfterProtection), with a leading 'Protect' step, so the count is true from the
  start. Beside .local-generated-code add 'Copy code' with a 'Copied' status. If the owner prefers codes
  never touch the clipboard, say on the screen that tapping the code selects all of it.
- Code: `src/ui/LocalApp.tsx:132`, `src/ui/ProtectionFlow.tsx:69`, `src/styles/local-startup.css:64`

### journeys-14 · 'Unlock' means two unrelated things: editing a Done card and opening the list with a code

nit · decision · S · plan 3.9 · T5, T8: Done cards; Account > Protection; lock screen

- Measured: With protection on, a search of the Today plane for controls matching /lock/ returns only
  the Done card's 'Unlock'. The same screen shows 'Unlock code enabled' and 'Lock workspace' in the
  menu. The card button's title attribute is null on both profiles.
- Effect: Someone who has just added an unlock code sees Unlock on every Done card and can read the
  cards as code-protected. Someone looking for the app lock finds the card control first.
- Change: Question for the owner: keep Unlock/Lock on Done cards, which states the guard, or use 'Edit'
  and 'Finish' there and keep lock words for the code? 'Edit' explains itself and removes the collision;
  'Unlock' says more plainly that Done is a record. A smaller step that keeps the decision: title
  'Unlock to edit this entry' (the button has no title today).
- Code: `src/ui/Card.tsx:470`, `src/ui/Menu.tsx:325`, `src/ui/Menu.tsx:333`
- Recorded decision: docs/PRD.md §4.3: 'A locked Done card shows Unlock as its only action ... Unlock
  becomes Lock in the same fixed-width position.'

## Second round: other browsers (Firefox, WebKit) · 5.5

One-line verdict: Firefox desktop is slightly worse than Chromium; WebKit on a phone is clearly worse.
Firefox desktop (about 7.5): it looks the same as Chromium to within a pixel in light and dark, and
every function I drove works (add, move, drag reorder, overlays, keyboard day navigation, protection
flow, lock and unlock, real cut and paste). The one divergence on the everyday path is the mouse wheel,
which changes the day on every notch. The rest are nits. WebKit desktop (about 5.5): looks the same, but
an unlocked Done card's actions are dead, wheel navigation is erratic, Tab reaches no buttons, and
Escape does not close the Goals outline. WebKit as iPhone 14 (about 4): the same dead Done-card actions
with taps, on top of the first round's finding that Today cannot be scrolled by touch from its top. Two
further risks are derived from measurements but were not seen on a device: 13px fields that make iOS
zoom while pinch is disabled, and no layout response to the keyboard. Method: Playwright 1.62 with
Firefox 153 and WebKit 26.5. The same 50-state script ran in Chromium, Firefox (light, dark, and a 390px
touch profile), WebKit (light, dark) and WebKit as iPhone 14 (light, dark), with no step failures and no
app console errors in any engine.

Keep:

- Layout is the same in all three engines to within 1px. First run, Today, Goals, menu and gate screens
  measure identically (compose field 45.2px, menu summary 44px, day title at y=32.5, peeks 20px at
  y=58.6 and 879.6, Goals lines 27.19 to 27.2px), in light and dark. A card's static render and its
  mounted editor have the same rectangle in Chromium, Firefox and WebKit.
- The registered-property overlay transitions run everywhere. --goals-progress and --menu-progress
  animate over about 240ms in Firefox 153 (23 distinct positions) and WebKit 26.5 (13 to 14), ending at
  exactly 54px and 0px, with scrim opacity tracking them. inert on the off-day panels, the :has()
  placeholder rule, the container-query padding, color-mix, dvh, text-wrap: balance and field-sizing:
  content all resolve the same.
- The editor behaves the same in all three: typing, Enter continuing a task list, checkbox toggle, the
  tinted selection, gentle-context colours (identical computed values), a synthetic paste in WebKit, and
  a real Cmd+X / Cmd+V in headless Firefox. The app logged no console error in any engine; the only
  messages were the dev server's socket and WebKit's note about the viewport key.
- Keyboard day navigation (Alt+arrows, Alt+k, t), peek clicks, the date field, card move buttons, mouse
  drag reorder, every menu section, the protection flow and lock/unlock all work in Firefox and WebKit,
  on desktop and on the phone profile.
- Theming of native parts holds. color-scheme plus accent-color give coherent checkboxes, selects and
  the colour input in dark mode in all three; the details marker is suppressed everywhere; the day
  plane's own scrollbar is hidden in all three; Firefox 153 honours -webkit-font-smoothing (computed
  -moz-osx-font-smoothing: grayscale), so body text weight matches.
- Weights 400, 500, 600, 650 and 700 of the system font render with the same ink in all three engines
  (within 1%); only 550 differs.

### browsers-1 · In Safari an unlocked Done card's actions do nothing: Remove, Next, Later and Duplicate lock the card again instead

critical · defect · S · plan 1.4 · Done cards on Today; WebKit desktop and WebKit as iPhone 14

- Measured: Playwright WebKit 26.5, ordinary pointer presses (no forced clicks). Desktop 1440x900:
  Unlock then Next leaves the counts at next 1 / done 3 (Chromium and Firefox: next 2 / done 2). Unlock
  then Remove leaves done at 3 (Chromium and Firefox: 2 to 1). iPhone 14 profile with tap(): the same
  two results. focusout on the card editor reports relatedTarget=null in WebKit and BUTTON in Chromium
  and Firefox. With mousedown default-prevented on the action row (a page-side stand-in for the fix),
  Remove works in both WebKit profiles (done 2 to 1). Scheduled and Next cards are unaffected, because
  their buttons survive the blur.
- Effect: On an iPhone, iPad or Mac in Safari, a Done entry can be unlocked and its text edited, but
  pressing Remove, Next, Later or Duplicate only closes the editor and locks the card again. Nothing
  explains it. An entry logged by mistake cannot be removed or sent back to Next.
- Change: Both blur handlers in Card.tsx decide that focus left the card from event.relatedTarget.
  Safari leaves that null because it does not focus a button on click or tap, so the card re-locks and
  removes the buttons before the click lands. Either (a) add onMouseDown={(e) => e.preventDefault()} to
  the .card-action-buttons wrapper (Card.tsx:462) while editing, so the editor keeps focus until the
  click runs (this is the variant I verified in WebKit); or (b) record a pointerdown inside the same
  card in a ref, have Card.tsx:160-171 and 380-390 skip setEditing(false) when relatedTarget is null and
  the ref is set, and clear it on click or pointerup. Add this case to a WebKit project in the layout
  suite and confirm on an iPhone, including the long-press unlock.
- Code: `src/ui/Card.tsx:160-171`, `src/ui/Card.tsx:380-390`, `src/ui/Card.tsx:463-476`,
  `src/editor/cardCommands.ts:92-98`

### browsers-2 · Wheel day navigation differs in every engine: Firefox moves a day per wheel notch, Chromium ignores slow notches, WebKit is erratic

major · defect · M · plan 1.22 · Day plane on desktop, when Today has no scroll room or is at a scroll end

- Measured: Synthetic wheel events at 1440x900, panel step 868px (wheel.mjs). Firefox 153: one 100px
  notch, one 48px notch and one 10px nudge each move one day (plane displacement 868px every time); 3
  notches 120ms apart move 3 days, 10 move 10; thirty 4px events (120px in total) move 30 days. On a
  long day, continued notches flip to the next day at notch 18 (the content needed 8), and after a 2s
  pause at the bottom a 30px nudge flips it. Chromium: none of those inputs changes the day (largest
  displacement 137px, then it snaps back); only 8 notches of 120px at 30ms apart moved one day. WebKit:
  one notch down moves a day, one notch up does not, and 3, 5 or 10 notches down end on the starting
  day. Horizontal wheel input does nothing in all three. The synthetic events carry no gesture phases,
  so they stand for a notched mouse wheel; a real trackpad was not measured.
- Effect: In Firefox with a mouse, a single accidental notch over a short day changes the day, a few
  notches run several days ahead, and scrolling past the end of a long Today lands on tomorrow. Another
  day looks like today (first-round journeys finding), so an entry can be written on the wrong day. In
  Chrome the same wheel almost never changes the day. The code's own rule (navigate only past half a
  panel, DayPlane.tsx:86) is not what any engine other than Chromium does.
- Change: Stop letting native scroll-snap decide. Keep .day-plane at overflow: hidden for every pointer
  and drop the three snap stops. In a non-passive wheel listener on .plane, when the day body has no
  room in that direction: preventDefault, accumulate deltaY (normalising deltaMode), move the track by
  that amount through the existing --day-shift, call step(+1 or -1) once when the total passes a fixed
  threshold (about 160px or a third of the panel), then ignore wheel input until 150ms of silence. If
  the gesture ends under the threshold, settle back with the existing transition. Use the same numbers
  in every engine. Add the notch cases to Firefox and WebKit projects, and check a real trackpad in
  each.
- Code: `src/ui/DayPlane.tsx:80-91`, `src/ui/DayPlane.tsx:110`, `src/styles/shell.css:274-279`,
  `src/styles/shell.css:300-318`, `src/ui/App.tsx:161-183`, `docs/TRD.md:1652`

### browsers-3 · Firefox has no pan-up or pan-down either: the Today body computes touch-action: none at its top and bottom

major · defect · S · plan 1.3 · Today body under touch in Firefox (Firefox for Android, Firefox on touch laptops)

- Measured: Firefox 153: CSS.supports('touch-action','pan-down') is false. On a 390x664 touch profile,
  .day-body (scrollHeight 1614, clientHeight 574) computes touch-action 'none' with
  data-touch-scroll='top' and 'bottom', and 'pan-y' only mid-scroll. Chromium computes pan-down and
  pan-up at the same points. This is the result the first round reported for WebKit; it is derived from
  computed styles, because Playwright cannot drag by touch in Firefox.
- Effect: The first round's critical WebKit finding also applies to Gecko: in Firefox for Android, a day
  longer than the screen cannot be scrolled by finger from its top, so the Done field and Scheduled are
  out of reach. pan-up and pan-down are outside the TRD's own support floor (Baseline newly available).
- Change: The first round's fallback, @supports not (touch-action: pan-down) {
  .day-body[data-touch-scroll='top'], .day-body[data-touch-scroll='bottom'] { touch-action: pan-y; } },
  covers Firefox as well. Land it and test it in a Firefox touch project, not only WebKit. Record in the
  TRD that pan-up/pan-down is a Chromium-only enhancement.
- Code: `src/styles/shell.css:570-587`, `docs/TRD.md:2112-2114`, `playwright.config.ts:34-40`

### browsers-4 · Menu text fields and the hour select are 13px, which makes iOS Safari zoom on focus while pinch-zoom is switched off

major · defect · S · plan 1.20 · Menu > Account on iPhone: Device, Name, Day rollover, and the hidden date input

- Measured: WebKit as iPhone 14: computed font-size is 13px for 'Device name', 'User name' and the 'Day
  rollover hour' select, and 11px for input[type=date]. Compose fields, both editors and the unlock-code
  fields are 17px. The viewport meta sets no maximum scale, and .shell computes touch-action: pan-y. The
  zoom itself was not observed: Playwright's WebKit does not perform it.
- Effect: On an iPhone, tapping Name or Device zooms the page in, as iOS does for any field under 16px.
  The shell blocks pinch, double-tap and sideways panning, so the person may be left looking at a zoomed
  corner of the app with no gesture to get back.
- Change: In shell.css after line 976 add: @media (pointer: coarse) { .menu-input, .menu-native-date {
  font-size: 1rem; } } (17px here; anything from 16px stops the zoom). Leave the labels at 13px. Check
  on an iPhone together with the first round's pinch-zoom finding.
- Code: `src/styles/shell.css:950-956`, `src/styles/shell.css:965-976`, `src/styles/shell.css:772-779`,
  `src/styles/shell.css:37`, `index.html:12`

### browsers-5 · iOS Safari ignores interactive-widget=resizes-content, and nothing else sizes the shell to the visible area

major · gap · M · plan 1.20 · Whole shell on iPhone with the keyboard up: Goals overlay, compose fields, card editors

- Measured: WebKit 26.5 logs 'Viewport argument key "interactive-widget" not recognized and ignored.' on
  every load, desktop and iPhone profile. visualViewport is read only in gentleContext.ts. On the iPhone
  14 profile (390x664) the Goals overlay is laid out over the full height: header 0-48, editor 48-571,
  transfer footer 571-664. Playwright cannot raise an on-screen keyboard, so the effect below is
  expected, not observed.
- Effect: On Android Chrome the shell shrinks to sit above the keyboard. On an iPhone it stays full
  height behind the keyboard: the lower part of the editor and the whole transfer footer are under the
  keys, and Safari moves the page itself to keep the caret in view. The comment in index.html says the
  design exists to prevent exactly that.
- Change: Check on an iPhone first: type at the bottom of a long Goals document and in the Done field of
  a full day. If it fails, add a fallback hook beside useBreakpoint: on visualViewport resize and
  scroll, when visualViewport.height is less than window.innerHeight, set --visible-height on :root and
  call window.scrollTo(0, 0). Use block-size: min(100dvh, var(--visible-height, 100dvh)) on html, body,
  #root and .shell (reset.css:18, shell.css:24). Browsers that honour interactive-widget never enter
  that branch.
- Code: `index.html:5-13`, `src/styles/shell.css:24`, `src/styles/reset.css:18`,
  `src/editor/theme.ts:54`, `src/editor/gentleContext.ts:248-281`

### browsers-6 · The layout suite runs only Chromium, although Firefox and WebKit are installed and the app runs in both

major · gap · M · plan 1.21 · test/geometry and playwright.config.ts

- Measured: playwright.config.ts has two projects, Desktop Chrome and Pixel 7. The repository's
  Playwright 1.62.0 launches firefox-1538 (Firefox 153) and webkit-2336 (WebKit 26.5) from the local
  cache. My 50-state script ran in each with no step failures in about 70s per profile. The functional
  defects in this review (Done-card actions, wheel notches, selection onto a task line, Escape with the
  outline open) each reproduce in under 15 lines of Playwright. Only one of the 24 Playwright configs
  has a Firefox project; none has WebKit.
- Effect: The TRD's support floor names Firefox and Safari, desktop and mobile, but nothing checks the
  interface in them, so a blocked action in Safari and a different wheel behaviour in the owner's own
  browser reached a release unseen. Two earlier Firefox-only sidebar problems already needed one-off
  reproduction configs.
- Change: Add three projects to playwright.config.ts: firefox (devices['Desktop Firefox']), webkit
  (devices['Desktop Safari']) and ios (devices['iPhone 14']). Do not run the whole suite in them at
  first. Write one short cross-engine spec: add a card; move it; Unlock a Done card and Remove it; one
  wheel notch over an empty day; open and close both overlays; Shift+Down onto a task line; line height
  with inline code. Fill Goals with keyboard.insertText, because Firefox takes no clipboard permission
  and ignores script-made clipboardData. Run it in the parallel product-test job, not the blocking one.
- Code: `playwright.config.ts:34-40`, `docs/TRD.md:2112-2114`,
  `playwright.account-worker-cohort.config.ts:10`,
  `docs/development-evidence/2026-10-23-sidebar-overflow/reproduction/playwright.firefox.config.ts:11`

### browsers-7 · Card titles (font-weight: 550) draw heavier than bold in Chromium on macOS and close to regular in Firefox and Safari

minor · defect · S · plan 2.2 · Card first line on Today, static and editing, all widths

- Measured: Same sentence at 17px in the app's sans stack; ink relative to weight 400. Chromium: 500 =
  1.19, 550 = 1.79, 600 = 1.37, 650 = 1.47, 700 = 1.55. Firefox: 550 = 1.28. WebKit: 550 = 1.28. Every
  other weight agrees across the three within 0.01. Advance widths are the same (364.7px), so only the
  drawing differs. On a real card the title's ink is 421 in Chromium against 292 in Firefox and WebKit.
- Effect: Every screenshot the first round judged shows card titles in a smeared bold, where a **bold**
  word inside a title cannot be told apart. In the owner's Firefox and in Safari the same title is only
  a little heavier than body text. The hierarchy findings (title against description, Next against
  Scheduled) were therefore assessed on a rendering most browsers do not produce. What Android Chrome
  does with Roboto was not seen.
- Change: Change cards.css:218 to font-weight: 600, which renders identically in all three engines (ink
  1.37), or to 500 if the lighter Firefox look is the intended one. Do not use 550 anywhere. Re-read the
  first round's hierarchy findings against the chosen weight, and look at one Android phone.
- Code: `src/styles/cards.css:215-219`

### browsers-8 · Keyboard line selection that ends on a task line takes one more line in Chromium than in Firefox and Safari

minor · defect · S · plan 4.1 · Goals editor and transfer footer, desktop keyboard

- Measured: From the start of a line, Shift+ArrowDown until the selection head reaches a task line.
  Chromium's selection ends with '\n- ', two characters into the task line; Firefox and WebKit end at
  the line start. With the capture script's own steps (Home, Shift+Down twice, Next), Chromium made 3
  Next cards and Firefox and WebKit made 2. When the head lands on a plain bullet line, all three agree.
- Effect: The same keystrokes copy a different number of lines depending on the browser. In Chrome a
  third line goes to Next that the person did not select; the only sign beforehand is a sliver of
  highlight on that line's dash.
- Change: On a task line that is not active, the hidden '- ' (livePreview.ts:251) and the checkbox
  widget (livePreview.ts:271) are two adjacent replaced ranges, so the position between them is a caret
  stop with no width, and Chromium picks it. Cover the list mark, its space and the task marker with one
  Decoration.replace carrying the widget (or add EditorView.atomicRanges for the hidden prefix). In
  selectedLines (Goals.tsx:52), treat a range that ends inside a line's hidden prefix as ending at that
  line's start. Add the case to the cross-engine spec.
- Code: `src/editor/livePreview.ts:247-272`, `src/ui/Goals.tsx:45-61`

### browsers-9 · Safari: the Day rollover select is 21px tall beside 40px fields, and the generated unlock code does not select on click

minor · defect · S · plan 5.6 · Menu > Account preferences; Save your unlock code; the account ID and recovery code blocks

- Measured: WebKit desktop and iPhone 14 profile: select.menu-input is 151x21px (40px in Chromium and
  Firefox); the native menulist ignores min-block-size and padding. CSS.supports('user-select','all') is
  false in WebKit 26.5. .local-generated-code computes -webkit-user-select: text, and a click selects 0
  of 29 characters (29 of 29 in Chromium and Firefox). The phone result comes from a macOS build of
  WebKit; real iOS draws selects differently.
- Effect: In Safari the hour control is a small button at the top of its row, half the height of the
  colour swatch beside it and under the 24px target minimum. On the code screen, the click that selects
  the whole code in Chrome and Firefox selects nothing in Safari, on a screen with no copy button
  (first-round gates finding).
- Change: shell.css: add select.menu-input { appearance: none; -webkit-appearance: none;
  padding-inline-end: 2rem; background-image: <chevron in currentColor>; background-repeat: no-repeat;
  background-position: right 0.75rem center; }, so it takes the 40px box in every engine.
  local-startup.css:64 and account-setup.css:101: add -webkit-user-select: all before the unprefixed
  line. local-startup.css:97: add -webkit-user-select: none.
- Code: `src/styles/shell.css:965-976`, `src/styles/local-startup.css:59-65`,
  `src/styles/local-startup.css:97`, `src/styles/account-setup.css:101`

### browsers-10 · Safari keyboard use: Tab skips every button, Escape does not close the Goals outline, and the default focus ring is 2.1:1

minor · defect · M · plan 4.5 · Today cards, day buttons, Goals header and footer in Safari with a hardware keyboard

- Measured: Tab stops in WebKit desktop: the date input (3), four summaries, the compose fields, card
  surfaces and the Goals editor, and no button at all. Chromium and Firefox also reach
  Yesterday/Today/Tomorrow, both peeks, five actions per card and the Goals crumbs. After a mouse click
  on the root crumb the active element is BODY in WebKit (BUTTON in the others). Escape then leaves the
  outline open at 1440 wide; at 600 wide and on the iPhone profile it closes the whole Goals overlay
  with the outline still marked open. The browser default ring on a card action measures 2.13:1 light
  and 2.66:1 dark in WebKit, 3.92 and 4.49 in Firefox, 5.84 and 10.36 in Chromium.
- Effect: With Safari's default settings a keyboard user can open and edit a card but cannot reach Done,
  Later, Remove, the day buttons or the Goals transfer buttons with Tab (Option+Tab is needed), and a
  focused card has no key for those actions. Escape behaves differently from the other two browsers.
  Where a control keeps the browser's ring, Safari's is the faintest of the three and under 3:1.
- Change: (1) Give the focused card surface direct keys for its actions in Card.tsx onKeyDown and list
  them wherever shortcuts are disclosed; this also shortens the first round's '16 Tabs to the first
  Done'. (2) GoalsNavigation.tsx: when the outline opens, move focus to the trigger or the panel in code
  (the else branch at lines 62-65), or listen for Escape on document while it is open; do not rely on
  the click having focused the button. (3) Use the one custom :focus-visible ring the first round asked
  for on every control, which removes Safari's pale halo.
- Code: `src/ui/GoalsNavigation.tsx:46-66`, `src/ui/GoalsNavigation.tsx:149-155`,
  `src/ui/App.tsx:319-322`, `src/ui/Card.tsx:364-368`

### browsers-11 · With always-visible scrollbars the menu, Today and Goals each jump 15px when their content first overflows

minor · gap · S · plan 5.9 · Desktop on Windows and Linux, and macOS with a mouse or 'Show scroll bars: Always', in any browser

- Measured: Emulated in Chromium with a 15px ::-webkit-scrollbar, because the headless builds on this
  Mac draw no scrollbar in any engine (0px with every launch setting tried). Opening Account narrows the
  menu's content from 239 to 224px. The ninth card on Today narrows every card from 433 to 418px and the
  compose field from 377 to 362px. At 21 lines the Goals text column moves from x=786.1 to 778.6. No
  stylesheet sets scrollbar-gutter or scrollbar-color. The day plane's own bar stays hidden in all three
  engines.
- Effect: On those systems three grey tracks stand beside the three panels, and each panel's content
  shifts sideways at the moment it first needs to scroll: opening a menu section, adding one more card,
  or writing one more line in Goals. The real look on Windows was not seen.
- Change: Add to .menu, .day-body, .goals-outline and .unfiled-body in shell.css, and to .cm-scroller in
  src/editor/theme.ts: scrollbar-gutter: stable; scrollbar-width: thin; scrollbar-color:
  var(--color-border) transparent. Check on one Windows machine, or on macOS with scroll bars set to
  Always.
- Code: `src/styles/shell.css:89-101`, `src/styles/shell.css:559-562`, `src/styles/shell.css:266-272`,
  `src/editor/theme.ts:41-50`

### browsers-12 · Firefox only: an invisible Tab stop on the Days region, and lines with inline code are 1px taller

nit · defect · S · plan 4.11 · Day plane keyboard order; Goals and card text containing inline code

- Measured: In Firefox, Tab after the Install summary lands on MAIN.day-plane (a scroll container on
  fine pointers); no ring is visible in the capture, and arrow keys there scroll the plane and it snaps
  back. Chromium goes straight to the top peek. Lines containing inline code are 28.2px against 27.2px
  for other lines in Firefox, in Goals, the static card and the card editor; Chromium and WebKit give
  27.19 for both. With .cm-md-code { line-height: 1 } injected, Firefox gives 27.2 for every line and
  the other two do not change.
- Effect: A keyboard user in Firefox hits one stop where nothing appears focused. Typing a pair of
  backticks in Firefox moves all the text below by a pixel, which the line-height rule in markdown.css
  exists to prevent.
- Change: DayPlane.tsx:123: add tabIndex={-1} to the main element. markdown.css: add line-height: 1 to
  .cm-md-code (verified in all three engines). Run the suite's line-height checks in the Firefox
  project.
- Code: `src/ui/DayPlane.tsx:123`, `src/styles/shell.css:274-279`, `src/styles/markdown.css:44-50`,
  `docs/TRD.md:1602`

## Second round: second device, Devices, recovery · 4.5

Not 5.5 (the first-round gates score): these screens have every weakness reported there plus defects of
their own that I reproduced live. A connected second device opens every time as an unfinished "Device
connection" with a 32-character workspace ID and an "Unlock enrollment" button. The commonest mistakes
print internal strings ("local-factor-wrong-or-claim-damaged", "Worker operation could not finish.", "A
ceremony code has five Crockford Base32 symbols"). One dropped request stops both devices' waiting
screens from ever updating until someone presses "Check again". A banner appears across the list when
offline, against PRD principle 3 and docs/decisions.md. One typo in the five-character code leaves a
dead entry on both devices with no stated way forward. Not 4 or lower: the connection itself worked end
to end in four runs (about 20 seconds scripted, writing present at first open, edits crossing in 3 to 4
seconds), offline writing and offline unlock behave correctly, and the consequence copy for removal and
recovery is honest. Recovery, sign out, device removal and both History panels cannot run on this
development service (network sessions are off); I judged them from code and from the real components
rendered with stubbed state, and those findings are marked as such.

Keep:

- The connection works and is short. Four live runs (desktop to Pixel 7 and the reverse): invitation
  ready in 0.3 to 0.5 s, comparison code on screen 3.7 to 5.4 s after the new device's passkey step,
  approval settled in 1.4 to 3.1 s, list open 0.9 s after 'Open your writing', with the first device's
  writing already there. Edits then crossed in 2.8 s and 4.1 s.
- The list itself treats offline correctly. With the context offline: writing was accepted, no spinner,
  no read-only state, no sync notice after 35 s; the offline card reached the other device 1.2 s after
  the network returned with no notice shown. The first device unlocked offline in 430 ms and its unlock
  screen says 'You can unlock on this device offline.' (src/ui/SyncNotice.tsx:11-20 keeps the failure
  notice quiet while offline).
- Consequence copy is honest where it matters: removal says 'Existing copies on that device cannot be
  erased and can still be read, edited and exported locally' (AccountDevices.tsx:103-106); the recovery
  review says 'This device will become the only approved device... recovery cannot erase them'
  (AccountRecoveryApp.tsx:336-340); a device that has not finished is listed as pending, not approved
  (PRD 6.4); the new device is told to keep a separate code per device ('done — phone').
- Comparison-code entry is forgiving and a malformed entry is free: case, O/0, I/L/1, spaces and hyphens
  are normalised (account-protocol/ceremony.ts:149-153), and typing two characters produced an error
  without spending the single attempt (verified live).
- The History reduction status (LocalHistoryMaintenance.tsx:104-181) is the one waiting state in this
  set that gives step N of 3, percent, time left for the step and for the whole, and a real progress
  bar. It is the model the Connect and Recover waits should follow.
- Basics hold on a phone: no horizontal overflow on any captured screen, buttons 48 to 50 px tall,
  Devices and the account chooser move focus to their heading (activeElement H1 measured), and the
  network error on these steps is a plain sentence ('This step needs a connection to the account
  service. Your saved progress has been kept.').

### flows-1 · A connected second device opens every time as an unfinished 'Device connection' with a workspace ID and 'Unlock enrollment'

major · defect · M · plan 6.7 · Every cold open and every Lock on any device that joined by invitation: Choose an account, then the Connect this device unlock step

- Measured: Live on the joined device (Pixel 7) after a completed connection: opening / landed on
  /accounts after 947 ms showing one row, visible text 'Device connection / Workspace ID /
  9f39911a8dfb6afa5ba825f758d54d9c / Continue →', accessible name 'Resume device connection, workspace
  9f39...'. The next screen has h1 'Connect this device', the intro 'Connect devices, approve content
  access, and open your writing...', and the button 'Unlock enrollment'; the list opened 555 ms after
  the code. Lock workspace returns to the same chooser. The first device at / gets one screen: h1
  'Unlock Alex's account' and 'You can unlock on this device offline.' The packaged tests use the same
  path for a joined device, so this is not particular to the development service.
- Effect: On the phone or second laptop a person sees, at every open, a screen that says the device is
  still being connected, shows no account name, and shows a 32-character workspace ID. It takes two
  screens to reach the list where the first device takes one, and it reads as though setup never
  finished.
- Change: When a joined slot is certified, save a chooser hint with the account name and ID (the editor
  already has accountId) and list it in AccountSignIn as an ordinary account row ('Alex', 'Unlock →');
  never render 'Workspace ID'. In AccountPreview's Splash go straight to the unlock step when that row
  is the only saved entry. In AccountEnrollmentApp, when the slot has joined (state would be editing
  after unlock), use h1 'Unlock Alex's account', drop the connect intro, label the button 'Unlock', and
  add the offline sentence the first device has. Keep 'Device connection ... Continue' only for a
  connection that really is unfinished.
- Code: `src/ui/AccountSignIn.tsx:108-133`, `src/ui/AccountEnrollmentApp.tsx:336-340`,
  `src/ui/AccountEnrollmentApp.tsx:546-548`, `src/ui/AccountPreview.tsx:256-261`,
  `src/account/deviceConnectionRoutes.ts:22-33`, `src/account/setupProgress.ts:157-197`,
  `test/packaged-account/devices.ts:116`, `test/packaged-account/offline.spec.ts:75`,
  `docs/PRD.md:327-330`

### flows-2 · Mistyped codes and bad links print internal error strings; on a phone the invitation error is off screen; recovery errors are unstyled

major · defect · M · plan 6.5 · Connect devices (invitation unlock, new-device code check, comparison code, pasted invitation) and Recover your account

- Measured: Live. Wrong unlock code on 'Unlock and get invitation': the whole message is
  'local-factor-wrong-or-claim-damaged', 136 px below the field, field emptied, focus on BODY. Wrong
  code on the new device's check step: 'Worker operation could not finish.'; the only buttons are Back,
  Unlock enrollment and Remove from this device, with no way to see the generated code again. Two
  characters in the comparison field: 'A ceremony code has five Crockford Base32 symbols'. Bad link
  pasted on a Pixel 7: the alert is at y=1107 in an 839 px viewport, 526 px below the field in a 1241 px
  panel, scrollTop 0, so nothing visible changes. No field carries aria-invalid or aria-describedby.
  Stubbed recovery: the alert computes rgb(28,27,25), body colour, directly under the button, because
  the red rule is scoped to .enrollment-panel; its template is 'Recovery could not finish. Retry the
  saved step (reason).' The /recover route on this service renders the router's default 'Something went
  wrong! Worker setup requires public account sessions'.
- Effect: Someone who mistypes a 25-character code is told 'claim-damaged' or 'Worker operation', which
  reads as data damage or a crash and not as a typo. On a phone a rejected invitation looks like a
  button that does nothing.
- Change: Add one message map for these flows, keyed by cause, in the style of syncRefusalMessages.ts,
  and never pass cause.message through: 'That code did not unlock this device. Check each character and
  try again.', 'Enter the five characters shown on the new device.', 'A recovery code has 25
  characters.' Unknown causes get one general sentence. Render the message directly under the field in
  --color-danger with aria-describedby and aria-invalid, keep the typed value, refocus the field. Give
  AccountRecoveryApp's alert the same class. On the new device's check step add 'Show my code again'
  while the code is still held (genesis.current.displayCode). Set a styled defaultErrorComponent on the
  router.
- Code: `src/ui/AccountEnrollmentApp.tsx:199-207`, `src/crdt/localGenesisRecord.ts:155`,
  `src/crdt/workerChannel.ts:7`, `account-protocol/ceremony.ts:154-155`,
  `src/ui/AccountEnrollmentApp.tsx:412-414`, `src/ui/AccountEnrollmentApp.tsx:689`,
  `src/styles/account-setup.css:179-181`, `src/ui/AccountRecoveryApp.tsx:84-90`,
  `src/ui/AccountRecoveryApp.tsx:104`, `src/account/lostDeviceRecovery.ts:92-94`,
  `src/account/recovery.ts:23`, `src/ui/AccountPreview.tsx:143-165`

### flows-3 · One failed background check stops both devices' waiting screens from updating until someone presses 'Check again'

major · defect · S · plan 6.8 · Connect devices: invitation, waiting, comparison and approved states on either device

- Measured: Live: with the invitation link showing, the first device's network was dropped for about 2
  s. An alert appeared ('This step needs a connection to the account service...'). 9 s after the network
  returned the screen was unchanged with the alert still up. The second device then opened the link and
  asked to join; 12 s later the first device still showed 'Invite your other device' and the second sat
  on 'Waiting for the other device. Keep both pages open.' Pressing 'Check again' moved the first device
  on at once. Cause: the catch sets error for background checks too, and the polling effect returns
  early while error is set. The same happened after the short-code error: the other device's
  cancellation never appeared.
- Effect: A brief loss of signal, or any error message, silently freezes the wait. Both people (or one
  person with two devices) watch screens that say to wait and keep both pages open, and nothing will
  ever happen.
- Change: In AccountEnrollmentApp.run, do not call setError for a failed background refresh; keep a
  separate quiet status ('Can't reach the account service. Trying again...') and keep the timer. Remove
  `error ||` from the effect's early return, and clear the error after the next successful refresh. Add
  a browser test that drops one poll at the invite state and expects the compare state to arrive without
  a click.
- Code: `src/ui/AccountEnrollmentApp.tsx:199-207`, `src/ui/AccountEnrollmentApp.tsx:234-240`,
  `src/ui/AccountEnrollmentApp.tsx:246-255`, `src/account/privateAccess.ts:11`

### flows-4 · Going offline puts a banner across the top of the list and moves the whole app down

major · defect · S · plan 1.8 · Today and Goals for a connected account, and every account gate screen, while the browser is offline

- Measured: With the context offline the shell gains an aside reading 'Offline. Saved workspaces remain
  available; sync resumes when connected.' Desktop: 34.6 px tall, shell top moves from y=0 to y=34.6 and
  its height from 900 to 865 px. Pixel 7: two lines, 53.8 px, 6.4% of the 839 px viewport. It has
  role=status, so it is announced at each change, and it stayed for the full 35 s offline. It is
  rendered by the same frame production uses (main.tsx renders createAccountPreview). docs/decisions.md
  records 'Sync appears in the menu and nowhere else ... nothing that interrupts writing to report on a
  network', and PRD principle 3 says no reconnecting banner. Everything else measured was right: no sync
  notice, writing accepted, banner gone and the card delivered 1.2 s after reconnecting.
- Effect: Each time the train enters a tunnel the page jumps down and a status line appears about
  'workspaces', a word the product otherwise keeps from people. It tells them of a condition the product
  has decided is normal and needs no action.
- Change: Stop rendering .account-offline-note when the route is the list (/ready, /editing and the
  shell inside Connect and Recover). Show offline as a muted word on the menu's Sync row instead ('Sync
  · offline'), which also answers the first-round menu finding about the blank Sync row. On gate screens
  keep a note only where the next step needs the service, placed inside the panel, and say 'your list'
  in place of 'workspaces'. Add a browser test that sets the context offline and asserts the shell's top
  stays at 0.
- Code: `src/ui/AccountPreview.tsx:228-232`, `src/styles/account-setup.css:15-25`, `src/main.tsx:95-98`,
  `docs/PRD.md:300-304`, `docs/decisions.md:120-124`

### flows-5 · One wrong character in the comparison code ends the attempt and leaves a dead entry on both devices with no next step

major · gap · M · plan 6.8 · Connect devices: Compare the devices, Codes did not match, and what each device shows afterwards

- Measured: Live: submitting the code with its characters reversed gave, on both devices, h2 'Codes did
  not match' and 'The codes did not match. This device attempt is spent.' The only controls left are
  Back and the blue 'Close and return to accounts' link. The new device keeps a 'Device connection /
  Workspace ID / Continue →' row; continuing and unlocking shows the same sentence again. The first
  device's Devices page keeps 'Device · 16aded9d / Enrollment pending · Not yet certified for sync' with
  no control on it. The entry field is a full-width 17 px text input, maxLength 64, no autocapitalize,
  not focused; 'You have one comparison.' is the last sentence of the body text and the submit button
  reads 'Compare and approve'.
- Effect: A person who transposes two characters has to work out alone that both devices must be cleaned
  up and the invitation started again, and their device list now holds a stranger-looking pending device
  that they cannot explain.
- Change: Keep the single attempt; change how it is presented. Entry: five-character field (maxLength 5
  after normalising, autocapitalize characters, autofocus), with 'You get one try. Check all five
  characters.' directly above the button. Mismatch on the first device: 'The codes were different, so
  nothing was shared. Start again with a new invitation.' with a filled 'Create a new invitation'
  button. On the new device: 'This attempt is over. Open a new invitation link from your other device.'
  with 'Remove this unfinished connection'. In the chooser, label a spent row 'Did not finish' instead
  of 'Continue →', and in Devices show a spent pending device as 'Did not finish connecting' with its
  removal control.
- Code: `src/account/deviceEnrollment.ts:174-181`, `src/ui/AccountEnrollmentApp.tsx:623-645`,
  `src/ui/AccountEnrollmentApp.tsx:646-670`, `src/ui/AccountDevices.tsx:76-82`,
  `src/ui/AccountSignIn.tsx:108-133`

### flows-6 · Pressing 'Remove device' shows nothing: the confirmation renders below the fold, names the device by an 8-character code, and a failure replaces the whole list

major · gap · M · plan 6.9 · Devices with more than one device: removal confirmation, in-progress and failed states; the notice on Choose an account afterwards. Rendered with the real component and a stubbed roster, because removal is off on this development service

- Measured: Forced state, real component and stylesheet, four devices. After pressing 'Remove device' on
  the first row the confirmation's top is at y=1111 in a 900 px viewport (desktop) and y=1217 in 839 px
  (Pixel 7), 582 and 637 px below the pressed row; scrollTop stays 0 and focus stays on the pressed
  button. Its heading is 'Remove device 1b142a31?' at 17.6 px weight 400, with no device name. 'Confirm
  removal' is the standard filled rgb(28,27,25) button. While it runs every control is disabled, 'Back
  to writing' included, and the label is 'Saving device removal…'. On failure the list is replaced by
  one sentence ending 'Unlock this account to retry' while the account is unlocked. Afterwards the
  chooser shows the 43-character account ID above 'The device was removed. Unlock this account again to
  finish updating its local keys...' The live two-device page on this service shows only 'Device removal
  is unavailable for this connection.'
- Effect: Someone removing a lost phone presses the button and sees no response; if they find the
  question it asks about '1b142a31', not 'Chrome - Android'. If it fails they lose sight of the device
  list at the moment they most need it.
- Change: Render the confirmation inside the pressed row in place of its button and move focus to its
  heading. Name the device: 'Remove Chrome - Android (1b142a31)?'. Give the confirm button
  --color-danger and the label 'Remove this device'. State the sequence plainly: 'done will lock here
  while it changes the key. Unlock again to finish.' Keep the roster visible on error and put the error
  in the row; change the retry sentence to 'Try again' with a button. Use the PRD 6.5 wording for states
  ('Pending — not yet active', 'Removed'). On the chooser lead with the account name, not the ID, and
  say 'Unlock Alex's account to finish removing the device.'
- Code: `src/ui/AccountDevices.tsx:88-96`, `src/ui/AccountDevices.tsx:100-135`,
  `src/ui/AccountDevices.tsx:50-51`, `src/ui/AccountDevices.tsx:117-121`,
  `src/ui/AccountDevices.tsx:157-159`, `src/account/accountTransitionNotice.ts:8-19`,
  `src/ui/AccountSignIn.tsx:181-189`, `docs/PRD.md:1309-1321`

### flows-7 · The two devices are never told who does what next; waits repeat their heading and offer only 'Check again', with no step count or time

minor · gap · M · plan 6.8 · Connect devices on both devices: waiting, comparison, approved and hand-off states; the busy lines in Recover

- Measured: Live. The waiting state is h2 'Waiting for the other device' over the sentence 'Waiting for
  the other device. Keep both pages open.' and one outlined 'Check again'. The comparison step appeared
  3.7 to 5.4 s after the new device's passkey step (2.5 s poll). After approval both screens read
  'Device approved / Content access is installed and certified.' On this service's path the first device
  must then press 'Make writing available', which is not explained; the new device's 'Open your writing'
  is offered first and answers 'On your first device, choose "Make writing available"...'; after it
  succeeds the same button is still on the first device above the success text. With sessions on, that
  step is replaced by 'The device is connected. It can open your writing there.' (read in code). The
  progress block never rendered here (each wait under 1 s); its markup in the app's stylesheet is a 17
  px native bar under a count such as 'Checking synced changes: 1240 of 5200 checked…', with no step
  number and no time. Recovery's waits are single sentences with every exit disabled.
- Effect: With a phone in one hand and a laptop in front, the person has to guess which screen to look
  at next, and during a long first transfer cannot tell a slow step from a stuck one.
- Change: Give every state one instruction that names the device: 'On your phone: use your passkey', 'On
  this device: type the code shown on the other one', 'Done. You can close this screen.' Replace
  'Content access is installed and certified' with 'This device can now open your list.' Remove 'Check
  again' from the default layout; show it as a text button only after 10 s without change. Hide 'Make
  writing available' once it has succeeded and do not offer 'Open your writing' before it can work.
  Reuse the reduction pattern for long waits: 'Step 2 of 3, checking what arrived. About 40 seconds
  left.' in Connect and in Recover, and keep 'Close and return to accounts' enabled during recovery
  waits that can be resumed.
- Code: `src/account/deviceEnrollment.ts:168-186`, `src/account/deviceEnrollment.ts:668-677`,
  `src/account/membershipEnrollment.ts:343-368`, `src/ui/AccountEnrollmentApp.tsx:555-584`,
  `src/ui/AccountEnrollmentApp.tsx:646-659`, `src/ui/AccountEnrollmentApp.tsx:673-688`,
  `src/ui/AccountEnrollmentApp.tsx:253`, `src/lib/enrollmentProgress.ts:23-47`,
  `src/ui/LocalHistoryMaintenance.tsx:155-171`

### flows-8 · The invitation is a 541-character link in a one-line field, with nothing to carry it to the other device

minor · decision · M · plan 6.8 · Connect devices: Invite your other device, and the paste field on the new device

- Measured: The link measured 541 characters in both runs. The read-only field shows about 54 of them at
  1440x900 and about 34 on a Pixel 7, in the sans-serif body face. The only transport is 'Copy link'
  (clipboard matched; no visible confirmation, already reported). There is no QR code, no share sheet,
  and no other way to move it between a laptop and a phone; the receiving screen's instruction is 'Paste
  its invitation link here, or open the link directly.' The link's path is
  /private/account-enrollment.html.
- Effect: Getting from a laptop to a phone means sending yourself a 541-character link through some
  other app. It is the slowest and least explained part of connecting, and it is the first thing asked.
- Change: Owner's call, because PRD 6.3 says discovery is implied by signing in and nobody handles a
  token: (a) keep the link and add carriers, a QR code of the link on wide screens and a 'Share…' button
  where navigator.share exists, with the raw link behind 'Show link'; or (b) let the new device start
  with 'Sign in with your passkey' and find the pending invitation itself, so no link is moved. (a) is
  about a day and changes no protocol; (b) matches the PRD and needs protocol review. Either way, say on
  the invitation screen what the other device will ask for (its own new unlock code, then the passkey).
- Code: `src/ui/AccountEnrollmentApp.tsx:585-597`, `src/ui/AccountEnrollmentApp.tsx:381-385`,
  `src/ui/AccountEnrollmentApp.tsx:386-428`, `src/styles/account-setup.css:174-178`,
  `docs/PRD.md:1209-1211`, `docs/PRD.md:1255-1258`
- Recorded decision: docs/PRD.md §6.3 (lines 1209-1211: nobody types an endpoint, workspace identifier
  or token; lines 1255-1258: QR only as an accelerator of the one selected ceremony)

### flows-9 · Recovery: the code step has no explanation, waits lock every exit, the irreversible step repeats one sentence as heading and button, and removal sits above the resume field

minor · gap · M · plan 6.10 · Recover your account, every step. Reviewed from code and from the real component with a stubbed owner; on this development service the route stops at /recover/…/start with a router error and the entry button is not offered

- Measured: Stubbed owner, real component. 'recovery-code' shows only the label 'Recovery code', a
  password field (not focused) and a button; the two paragraphs of the start step are gone. On submit
  the typed code is cleared and one line, 'Verifying and recovering accepted writing…', sits against the
  button with no gap; Back and 'Close and return to accounts' are disabled for as long as it takes. The
  review step's h2 and its button are the same 57-character sentence, 'Recover on this device and
  disconnect the previous devices'; the h2 is 17.6 px weight 400, the button the standard filled style,
  488 px wide and two lines on a Pixel 7; the body includes 'If a previous attempt already completed,
  continuing resolves that same recovery.' The saved-recovery unlock places 'Remove from this device'
  above the 'Resume on this device' heading and field. There is no step indicator across about seven
  steps (already reported).
- Effect: This is the screen someone meets after losing every device. They type a 25-character code
  blind with no reminder of what it does, then watch one line of text with no way out, and the step that
  disconnects their other devices looks like any other.
- Change: Carry a one-line purpose on every step ('Step 2 of 5. Enter the recovery code you saved when
  you set up sync.'). Keep the typed code until it is accepted, with Show/Hide. Use the progress block
  and time wording from LocalHistoryMaintenance for the two long waits, and keep a 'Stop and continue
  later' exit where progress is saved. Review step: h2 'Make this the only device', button 'Recover here
  and disconnect my other devices', and replace the 'resolves that same recovery' sentence with 'If you
  already started this, continuing finishes it.' Move RemoveFromDeviceButton below the unlock form.
- Code: `src/ui/AccountRecoveryApp.tsx:247-272`, `src/ui/AccountRecoveryApp.tsx:218-220`,
  `src/ui/AccountRecoveryApp.tsx:273`, `src/ui/AccountRecoveryApp.tsx:333-357`,
  `src/ui/AccountRecoveryApp.tsx:358-365`, `src/ui/AccountRecoveryApp.tsx:366-380`,
  `src/ui/AccountRecoveryApp.tsx:209-211`

### flows-10 · Devices with two devices: this device is not first or marked, rows are identical, each other device carries a filler line, and dead controls are shown

minor · polish · S · plan 6.9 · Devices page with two or more devices, live on both devices

- Measured: Live with two devices. On the desktop the phone is listed first and 'This device' second; on
  the phone it is the other way round (rows follow the device ID). 'This device' is plain text inside a
  17.6 px weight-400 heading between the name and the code; both rows are 152 px with the same weight
  and colour. Every other device carries 'Key-storage details are not recorded for this device.' The
  page opens with the 43-character account ID and 'Devices in this account's last verified state, saved
  on this device.' On this service a disabled filled button ('Connect another device', or 'Resume
  connection' after a failed attempt) sits above two grey sentences: 'This account service does not
  support additional device connections.' and 'Device removal is unavailable for this connection.' The
  detached state keeps the disabled 'Resume connection'. No row says when a device was added or last
  seen.
- Effect: The one screen meant for spotting a device you do not recognise gives each device the same
  face, hides which one you are holding, and spends a line per device saying that something is not
  recorded.
- Change: List this device first with a 'This device' label on its own line or as a small tag; make the
  name weight 600 and the code secondary. Show 'Added 29 Nov' where the signed state has it. Hide the
  connect button when it cannot work and give one sentence why. Owner's question on the filler line: PRD
  6.4 asks for a key-storage tier on each device, so should an unknown tier read 'Protection: not known'
  in the dim colour, or be left out until tiers are recorded? Omitting it is quieter; the PRD says a
  silent tier is not acceptable.
- Code: `src/ui/AccountDevices.tsx:45-49`, `src/ui/AccountDevices.tsx:62-87`,
  `src/ui/AccountDevices.tsx:136-154`, `src/styles/account-setup.css:183-198`, `docs/PRD.md:1268-1270`
- Recorded decision: docs/PRD.md §6.4 (lines 1268-1270: each device shows which key-storage tier it is
  on)

### flows-11 · Sign out and 'Use another account' end on the same screen with nothing saying which happened; 'Use another account' names three different actions

minor · decision · S · plan 6.6 · Menu, Account, On this device (rendered with a stubbed login; this service has no network login) and Choose an account afterwards

- Measured: Live: the menu's 'Use another account' closes the account and shows 'Choose an account' with
  the account listed as 'Unlock →'; that screen has its own filled 'Use another account' button, which
  opens Connect devices; the unlock screen has a third. From code: Sign out calls the same close, so it
  lands on the same chooser, and the chooser's sign-out line is empty unless the server part is still
  pending ('Signed out here. Server sign-out is pending...') or was pending earlier. Stubbed render: the
  group is four identical outlined boxes (Devices, Use another account, Sign out, Remove from this
  device) with the only explanation, in the 12 px note colour, between the second and third: 'Use
  another account keeps this account's login remembered. Sign out ends that login. Both keep your
  writing on this device.' followed by 'Account login remembered on this device.' Pressing Sign out
  disables that one button and says nothing while it works.
- Effect: After signing out a person sees their account still listed with 'Unlock', exactly as after
  switching, and cannot tell whether sign-out did anything. A label that means 'switch', 'connect a
  device' and 'go back to the list of accounts' cannot be learned.
- Change: Question for the owner, since the sidebar clarification fixes these two names and effects:
  keep both effects, but may the labels change? Proposal: menu 'Switch account' (note under it: 'Closes
  this list. Sync stays signed in.') and 'Sign out of sync' (note: 'Closes this list and ends the sync
  sign-in on this device. Your writing stays here.'); chooser button 'Connect or recover a device'.
  After sign-out, mark the row on the chooser 'Signed out of sync' until the next unlock, and show
  'Signing out…' on the button while it runs. The trade-off is that 'Use another account' is the wording
  PRD 6.6 and the tests use.
- Code: `src/ui/Menu.tsx:338-360`, `src/ui/NetworkLoginNotice.tsx:5-19`,
  `src/ui/NetworkLoginNotice.tsx:71-87`, `src/ui/NetworkLoginNotice.tsx:93-126`,
  `src/ui/AccountSignIn.tsx:180`, `src/ui/AccountSignIn.tsx:198-211`, `docs/PRD.md:3255-3258`,
  `docs/PRD.md:1395-1401`
- Recorded decision: docs/PRD.md 'Sidebar organization' (lines 3255-3258: Use another account and Sign
  out retain their distinct §6.6 effects) and §6.6

### flows-12 · History area: a warning with a permanent consequence looks like helper text, removal actions act on one press, and a failed check is labelled 'paused'

minor · polish · M · plan 5.2 · Menu, Data: History on this device and History maintenance. Rendered with the real components and stubbed status; neither appears on this development service

- Measured: Stubbed status in the 239 px menu column. History maintenance open with two verified
  snapshots is 512 px of 12 px note text (537 px with an error) above three identical outlined buttons:
  Check history, Create history snapshot, Prune covered history. The sentence 'A snapshot can cover at
  most 2,048, so make one soon: past that, no snapshot can be made and older service history can never
  be removed' is in the same grey note style as the two standing paragraphs above it, and so is the
  past-the-limit state. 'Prune covered history' and 'Discard unfinished snapshot' act on one press.
  History on this device: the running state reads well (step 1 of 3, 46%, about 7 minutes, a 0.3rem bar;
  216 px), the paused state is four paragraphs (298 px). For the halted state ('Automatic maintenance
  stopped because a storage or verification check failed. Lock and reopen...') the collapsed Data header
  says 'Maintenance paused' and the panel offers no button. Wording was reported in the first round;
  these are hierarchy and state points.
- Effect: The only message here with a deadline and a permanent result is the easiest to miss, a removal
  that cannot be undone asks nothing first, and a real failure is announced with the same word as a
  routine pause.
- Change: Give the two limit states a warning treatment (a bordered block in --color-text with a short
  lead: 'Make a snapshot soon') and show the standing explanation only until the first check. Put a
  confirm step on Prune and Discard that restates what goes and what stays. For the halted state change
  the header notice to 'Maintenance stopped' and offer 'Lock now' beside the sentence. Owner's question:
  PRD 2026-10-26 names the indicator 'Maintenance paused' for capacity and history problems; should a
  halt share it? Separately, once automatic service snapshots are on by default, should this panel be
  reduced to a status line with the manual buttons behind 'Advanced'?
- Code: `src/ui/AccountHistory.tsx:38-46`, `src/ui/AccountHistory.tsx:134-198`,
  `src/ui/AccountHistory.tsx:174-178`, `src/ui/AccountHistory.tsx:193-197`,
  `src/ui/LocalHistoryMaintenance.tsx:22-31`, `src/ui/LocalHistoryMaintenance.tsx:236-253`,
  `src/ui/Menu.tsx:389`, `src/styles/shell.css:895-901`, `docs/PRD.md:3260-3270`
- Recorded decision: docs/PRD.md 'Automatic local history maintenance — 2026-10-26' (lines 3260-3270:
  collapsed-section 'Maintenance paused' indicator; a halt requires lock and reopen; local maintenance
  and explicit service snapshot controls remain distinct)

## Second round: heavy and unusual content · 7

The writing surfaces hold up well: no card overflowed at any width with long URLs, long words, code,
right-to-left, CJK and emoji; the static card and its editor stayed the same height; typing stayed near
one frame in a 600-line and a 3,005-line Goals document. The chrome around the writing was only tuned
for short labels and default sizes. A frozen day's header pushes the whole day wider than a 320 px
screen (a reflow failure), the Goals breadcrumb shows the middle of ordinary 39-character headings, the
heading path under a card can be taller than the card, and larger text on a phone leaves the menu with
no way to close it by tapping. Those are rough edges on the everyday path plus one accessibility
failure, which is the anchor for 7. All measurements are Chromium (headless, on a Mac at load average 5
to 8); nothing was run on a phone.

Keep:

- Cards never overflow. On a day with 48 cards (200-character URL, 60-character word, 300-character
  inline code, a 300-character line in a code fence, Hebrew, Arabic, CJK, emoji sequences, combining
  marks) no text left its card and the day body had no sideways scroll at 1440 or on Pixel 7
  (scrollWidth equals clientWidth). The wrapping rules in src/styles/cards.css:19-32 are doing this;
  keep them.
- Static card and editor are the same size under stress. Seven stress cards measured before opening,
  after opening and with the caret on the last line: height difference 0.0 px at 1440 and on Pixel 7.
  The shared .card-surface geometry (cards.css:186-193, src/editor/theme.ts cardTheme) must not be
  broken by any fix below.
- Typing stays fast as content grows. Key to paint, 50 keystrokes each, desktop Chromium headless (not a
  phone): middle of a 600-line, 39.8k-character Goals document median 15.2 ms, worst 29.1 ms; a
  3,005-line, 199k-character document median 18.3 ms, worst 32.4 ms; a card on the 48-card day median
  21.5 ms, worst 31.5 ms. Compose Enter to the new card painted: 16 to 18 ms. Fifty keys with no delay
  lost no characters. No long tasks recorded.
- Layout follows text size. Widths are in rem and the breakpoints are rem media queries, so with the
  browser's default font at 24 px a 1440 window drops from the three-panel to the two-panel layout by
  itself. At root 20 px and 24 px on desktop nothing in Today, Goals or the menu overflowed. The menu
  with all four sections open at 320 wide had no sideways overflow (1,968 px tall, 3.1 screens).
- Long names hold on the gate screens. A 60-character unbroken device name wraps to three lines inside
  the Devices panel and a 60-character user name wraps in the account chooser, with no page overflow at
  412 px (account-device-list li has overflow-wrap: anywhere).
- Long lists work mechanically. Dragging the first of 25 Done cards to the end with edge auto-scroll
  took 3.0 s and landed at index 24; keyboard reorder kept focus on the grip and took 6 of 6 quick
  presses; wheeling through 8,017 px produced no frame over 33 ms; date-control jumps took 11 to 53 ms;
  the outline opened in 39 ms with 200 headings and keeps the current heading highlighted and in view.

### stress-1 · A frozen day's header makes the whole day wider than a 320 px screen; at larger text the Goals button leaves the screen

major · defect · S · plan 1.19 · Day header and day body on phones: 320 px at default text, 412 px at 125% and 150% text

- Measured: 320x640, default 16 px text, frozen day (2026-09-23): panel 320 px wide, but its header and
  body are 335 px (computed grid-template-columns 335.4px) and the panel clips them. Date box 73 px for
  87 px of text, shown as 'Wed 23 ...'; Goals button spans 266 to 328; the Next count '0/3' spans 305 to
  324 and is cut. Yesterday (not frozen) fits (header right edge 319). Pixel 7 (412 px) at root 20 px:
  date 89 of 107 px, header right edge 414. At root 24 px, set in CSS and separately as the browser
  default font size through CDP with the same result: date 105 of 126 px, Goals button spans 389 to 479,
  so 23 of its 90 px are on screen.
- Effect: On a small phone, or at 400% zoom on a laptop, opening any day older than three days cuts the
  date to 'Wed 23 ...' and shaves 15 px off the right of everything in the day. With text set larger on
  an ordinary phone, the Goals button, the only tap route to Goals, is off the edge. This fails WCAG
  1.4.10 Reflow at 320 px.
- Change: In shell.css give .day-panel `grid-template-columns: minmax(0, 1fr)` so the header can never
  widen the day. Make the date the last thing to give way: `.panel-title { flex: 1 0 auto }`. Below a
  22rem container (there is already a `@container plane` block at shell.css:1384) show Frozen as a 16 px
  lock glyph that keeps the current title text as its accessible name, or move it under the date as a
  small caption. As the fallback for large text let the header wrap: `.panel-header { flex-wrap: wrap;
  block-size: auto; min-block-size: var(--header-height) }` and `.goals-trigger { margin-inline-start:
  auto }`. I tried the column rule, the non-shrinking title and the wrap in the page: at 320 and at 412
  with 24 px text the date is whole, '0/3' is visible and the body's right edge is 319 and 411. Add a
  geometry test for a frozen day at 320.
- Code: `src/styles/shell.css:339-359 (.day-panel is a grid with no column definition)`,
  `src/styles/shell.css:390-409 (.panel-header, .panel-title truncates)`, `src/styles/shell.css:531-538
  (.panel-action, .panel-badge are flex: none)`, `src/ui/DayPanel.tsx:166-202 (date, Today, Frozen,
  Goals in one row)`
- Recorded decision: None found. PRD line 372 and the header format in src/lib/date.ts do not cover
  header overflow.

### stress-2 · Goals breadcrumb shows the middle of any heading over about 27 characters, cut at both ends with no ellipsis

major · defect · S · plan 4.4 · Goals header breadcrumb, all widths

- Measured: 1440x900, Goals header 700 px wide. 'Milestone 1.1 with its acceptance notes' (39
  characters) reads 'tone 1.1 with its acceptance n' with about 190 px of header empty to its right.
  'Reading, learning and long-running curiosities' as the only crumb: 260 px of text in a 160 px box, 50
  px hidden on each side, reads 'learning and long-running c'. A 120-character heading: 678 px of text,
  259 px hidden each side, reads 'describes the whole quarter'. Computed style on the label: display
  flex, justify-content center, text-overflow ellipsis. Same on Pixel 7. The first-round note about
  crumbs 'clipped mid-word on phones' blamed the scrolled trail; the cause is the label itself, at every
  width.
- Effect: The line that says where you are in Goals shows a fragment from the middle of the heading,
  sliced through letters at both ends, so it reads as a different phrase. It happens with ordinary
  headings and when there is plenty of room.
- Change: In shell.css take .goals-crumb-label out of the inline-flex group: `.goals-crumb-label {
  display: inline-block; line-height: 1.5rem; text-align: start }`. The existing overflow, nowrap and
  ellipsis rules then work and the heading starts at its first letter. Give the nearest heading the
  spare room: `.goals-breadcrumb-piece:last-child .goals-crumb-label { max-inline-size: 22rem }`. Tried
  in the page: the 39-character crumb becomes 'Milestone 1.1 with its acc...' and the deepest long crumb
  reads 'Fourth-level heading: every unresolved question about the...'.
- Code: `src/styles/shell.css:468-478 (.goals-crumb-label is put in an inline-flex, justify-content:
  center group)`, `src/styles/shell.css:486-491 (max-inline-size: 10rem; text-overflow: ellipsis, which
  cannot apply to a flex container's child)`, `src/ui/GoalsNavigation.tsx:218-241`
- Recorded decision: None found. PRD 4.10 and backlog UX-19 cover breadcrumbs on cards, not the Goals
  header.

### stress-3 · With larger text on a phone the menu covers the whole screen and has no close control; touch rows grow to 66 px

minor · gap · S · plan 1.2 · Menu overlay and Today cards at phone width with root font 20 to 24 px

- Measured: Pixel 7 (412 px) at root 24 px, set in CSS and as the browser default via CDP: menu 408 px
  wide, 4 px of scrim left to tap. The menu button is underneath the menu. Ways out are a swipe, Escape,
  or pressing Yesterday, Today or Tomorrow, which also changes the day. 17rem reaches the screen width
  at root 24.2 px on a 412 px phone and at 18.8 px (118% text) on a 320 px phone. At 24 px each card
  control is 66 px tall, the three Next actions wrap to two rows, and a card whose title wraps to three
  lines is 298 px tall: 2.3 cards in a 705 px day body. At 1440 with 24 px text the menu (408 px) is as
  wide as Today (413 px).
- Effect: Someone who needs big text on a phone-width window opens the menu and finds no button to close
  it. On the day view most of each card is empty button rows.
- Change: Menu.tsx: when the menu is an overlay, render a Close button in its first row (className
  panel-action, onClick onClose), as Goals does. shell.css: cap the overlay as Goals is capped,
  `inline-size: min(var(--menu-width), 88vw)` for narrow and medium, and use the same expression in the
  translate at line 200 so the closed position still matches. cards.css: `--card-control-size:
  clamp(44px, 2.75rem, 52px)` on coarse pointers so the target never drops below 44 px and stops growing
  with the text. Consider `--menu-width: clamp(15rem, 17rem, 30vw)` at wide so the menu does not outgrow
  Today.
- Code: `src/ui/Menu.tsx:125-187 (no close control; the Goals overlay has one at
  src/ui/GoalsNavigation.tsx:245-249)`, `src/styles/tokens.css:39 (--menu-width: 17rem)`,
  `src/styles/shell.css:89-101 and 194-202 (menu width, max-inline-size 100%, translate by
  --menu-width)`, `src/styles/cards.css:298-302 (--card-control-size: 2.75rem on coarse pointers)`
- Recorded decision: None found for a close control. The menu overlaying rather than pushing is recorded
  (docs/PRD.md:616) and is not in question.

### stress-4 · The heading path under a card has no length limit: two lines for an ordinary path, six to eight for long headings

minor · polish · S · plan 3.15 · Cards copied or moved from Goals, Today, all widths

- Measured: Five cards copied from under four heading levels. At 1440 (card 433 px): a 101-character
  path ('Work › Project 1: release planning › Milestone 1.1 with its acceptance notes › Open questions
  for 1.1') takes 2 lines; 146 to 168 characters, including Hebrew and CJK headings, take 3 lines (60
  px); a 360-character path takes 6 lines (112 px) under a one-line 43 px title, making the card 195 px
  against 125 px. Pixel 7: 2, 3 to 4 and 8 lines (147 px); card 244 px. Mixed-direction paths render in
  a readable order.
- Effect: A one-line task from deep in Goals arrives with more breadcrumb than task. On a phone a single
  such card with long headings takes a third of the screen, and a list of them is mostly grey path text.
- Change: Keep the placement. Clamp the path to one line and keep the nearest heading readable: render
  ancestors and the last heading as two spans in a flex row, ancestors with `min-inline-size: 0;
  overflow: hidden; text-overflow: ellipsis; white-space: nowrap`, the last heading `flex: 0 1 auto`
  with its own ellipsis. Put the full path in `title` and show it unclamped while the card is being
  edited or has focus. That is Card.tsx:429-433 and cards.css:201-208 only.
- Code: `src/styles/cards.css:201-208 (.card-goals-context wraps anywhere, no clamp)`,
  `src/ui/Card.tsx:429-433 (whole path joined with ' › ', no title attribute)`, `src/crdt/days.ts:84-105
  (up to 6 headings of up to 1,024 characters each are kept)`
- Recorded decision: Placement beneath the card writing, no icon and no card restyling are recorded:
  docs/PRD.md section 4.10 (lines 748-753) and backlog UX-19. Length is not addressed there.

### stress-5 · A heavy day is 11 to 14 screens long, most of it with no section heading in view, and Scheduled starts under the whole Done log

minor · decision · M · plan 3.5 · Today with 3 Next, 25 Done, 15 to 20 Scheduled cards, desktop and phone

- Measured: 1440x900: day body 8,827 px in an 810 px view (10.9 screens). The Scheduled heading sits at
  5,145 px; 'What got done?' needs 4,327 px of scroll and 'What's scheduled?' 8,017 px (69 wheel
  notches, or 90 and 181 Tab stops). Pixel 7: 10,144 px in 749 px (13.5 screens); Scheduled heading at
  5,859 px. Headings do not stick: no section heading is in view for 86% of scroll positions on desktop
  and 89% on the phone. A twelve-line Done card is 629 px on desktop and 725 px on the phone, a whole
  phone screen of 33%-opacity text. A card added from 'What's scheduled?' lands 5,132 px above the
  field. Scrolling itself is smooth (no frame over 33 ms). The first round measured the compose distance
  with 10 Done cards; these are the figures at real volume.
- Effect: By late in a productive day the plan for the day is six or seven screens below what is already
  finished, and in the middle of the list nothing says which section you are in except that the cards
  are faded.
- Change: Question for the owner. The order Next, Done, Scheduled and full-body Done cards are recorded
  choices, and PRD principle 'the past is written, not read' already describes Done as a log. Would you
  accept either or both of: (a) section headings that stick to the top of the day body (`position:
  sticky; top: 0` on .collection-heading with the panel background) and jump to their section when
  pressed, costing a 20 px band while scrolling; (b) resting Done cards showing their title and one more
  line, opening fully on hover, focus or Unlock, which on this day turns three 629 px cards into about
  110 px each (about 1,550 px less) at the cost of hiding description text until asked for. Neither
  changes the order or the file format.
- Code: `src/crdt/days.ts:58 (DISPLAY_SECTIONS: next, done, scheduled)`, `src/styles/cards.css:60-70
  (.collection-heading is static)`, `src/styles/cards.css:154-162 (Done at 33% opacity, full body
  shown)`, `src/ui/Collection.tsx:261-269 (compose at the foot)`
- Recorded decision: docs/PRD.md:372 (a day shows Next, Done, Scheduled; arrivals at the top);
  src/crdt/days.ts:48-58; Done at 33% opacity, PRD section 4.3.

### stress-6 · The outline and section menus scroll sideways; long headings are cut with no ellipsis and cannot be reached by touch

minor · defect · S · plan 4.5 · Goals outline and per-crumb section menu, desktop and phone

- Measured: With one 120-character heading in the document: outline scrollWidth 762 px against
  clientWidth 700 px at 1440, and 762 against 335 px on Pixel 7; overflow-x computes to auto; the widest
  item is 754 px. No item reports as truncated because the list column grows to the longest heading, so
  the ellipsis rule never fires. On the phone `touch-action: pan-y` blocks the sideways pan, so the
  hidden part cannot be reached. The 'Inside ...' menu's location lines run off the right edge the same
  way. Rows are 29 px tall on the phone.
- Effect: On a phone a long heading simply stops at the edge of the panel. On a desktop trackpad the
  whole heading list slides sideways.
- Change: shell.css: `.goals-outline-list { grid-template-columns: minmax(0, 1fr) }` and `.goals-outline
  { overflow-x: hidden }`. Then the existing ellipsis works; tried in the page, scrollWidth equals
  clientWidth and the long heading ends in '...'. Better for a list whose job is finding a heading: let
  items wrap to two lines (`white-space: normal; display: -webkit-box; -webkit-line-clamp: 2;
  -webkit-box-orient: vertical`) and add `title` with the full heading.
- Code: `src/styles/shell.css:619-632 (.goals-outline: overflow-y auto, so overflow-x computes to auto;
  touch-action: pan-y)`, `src/styles/shell.css:634-640 (.goals-outline-list is a grid with an
  unconstrained column)`, `src/styles/shell.css:642-654 (item has nowrap and ellipsis that never
  triggers)`, `src/styles/shell.css:523-529 (.goals-heading-location)`
- Recorded decision: None found.

### stress-7 · Alt+arrow presses made within 220 ms are thrown away, holding the key does nothing, and the day header never shows the year

minor · defect · S · plan 7.7 · Day navigation by keyboard on desktop; day header on any day outside this year

- Measured: 14 days with content, 1440x900. One press takes 227 to 241 ms to change the day, with no
  long task; labels, the menu date and the Yesterday/Today/Tomorrow marker were right on all 13 steps.
  Six presses 60, 120 or 180 ms apart moved 1 day; at 240 ms apart they moved 6. Holding Alt+Down for 2
  seconds (60 repeats) moved 0 days while held and 1 after release. Date control: 2025-11-29 shows 'Sat
  29 Nov' with Today and Frozen; 2027-11-29 shows 'Mon 29 Nov'; 1999-01-01 shows 'Fri 1 Jan'. On phones,
  where the menu is closed, no year is on screen (checked at 412 and 320).
- Effect: Stepping back a fortnight by keyboard only works if you press slowly; quick taps look as if
  the app ignored you, and the day slides and snaps back. A day from another year looks like a day from
  this one.
- Change: App.tsx step(): keep a ref of days pending. If a press arrives while settling, add to it,
  extend the shift, and apply the sum in the settle callback (`setDate(current => addDays(current,
  pending))`), or commit the pending day at once and start the next slide from there. Treat key repeat
  the same way. DayPanel.tsx:166: when the day's year differs from today's, use formatDayLong so the
  header reads 'Sat 29 Nov 2025'.
- Code: `src/ui/App.tsx:140-153 (step clears the pending settle and restarts it for one day)`,
  `src/ui/App.tsx:335-339 (key bindings)`, `src/ui/DayPanel.tsx:166 (formatDay, no year)`,
  `src/lib/date.ts:111-117`
- Recorded decision: None found for dropped presses. The header format 'Wed 5 Aug' is from PRD section
  7.4 (src/lib/date.ts:105-110); adding the year only when it differs keeps that format for the current
  year.

### stress-8 · Unfiled panel tells you to choose a home or remove a card, then disables Remove and Goals for cards from frozen days without saying why

minor · defect · S · plan 3.16 · Unfiled panel and its header button (rendered from the app's own component with made-up cards; the state cannot be reached from the UI)

- Measured: I mounted src/ui/UnfiledPanel.tsx inside the live shell under the live workspace context
  with 14 made-up cards, at 1440, 412 and 320; actions were stubbed and nothing was written. A card last
  seen on 20 Nov (frozen on 29 Nov) shows Scheduled and Done enabled, Next disabled (Next was full), and
  Goals and Remove disabled at 40% opacity; their tooltips still say 'File into Goals' and 'Remove this
  unfiled card'. The note above reads 'Choose a new home or remove them explicitly.' The code comment
  says cards from compacted days are the main source, and compacted days are always frozen. On phones
  the five actions wrap to two rows because a 44 px grip column is reserved though these cards have no
  grip; a one-line card is 145 px (172 px at 320) and the text column loses 64 px on the right. The card
  shows a text cursor but cannot be edited. Origin lines are 11 px at 3.2:1 with lower-case section
  names. Panel width is 400 px on desktop and 92% of the screen on phones; no overflow with a
  twelve-line card, a 200-character URL or right-to-left text. The header button is a filled red-brown
  '14' with a warning triangle (51x32 px, 6.4:1).
- Effect: This panel appears when something has already gone wrong with a day. It tells the person to
  remove cards and then offers a greyed-out Remove with no explanation, in words like 'retained' and
  'collection' that appear nowhere else.
- Change: UnfiledPanel.tsx: when deletionDisabled is true, say so under the card ('From a frozen day, so
  it can be filed into today but not removed or sent to Goals') and set the same sentence as the
  disabled buttons' title. Reword the note in the app's own vocabulary, for example 'These cards lost
  their place in a day. File each one into today, or remove it.' Print the section name as the heading
  does ('Last seen in Scheduled, Fri 20 Nov 2026'). In cards.css drop the reserved grip column when a
  card has no grip (`.card:not(:has(.card-reorder-handle))` sets --card-end-inset to --card-inset and
  the actions grid to one column) and give non-editable card surfaces `cursor: default`. Give the header
  button a word, 'Unfiled 14'. Then build a real fixture for this state so it can be reviewed and tested
  through the UI.
- Code: `src/ui/UnfiledPanel.tsx:43 and 61-72 (Goals and Remove disabled when the last-known day is
  frozen; hint text gives no reason)`, `src/ui/UnfiledPanel.tsx:93-96 (note) and 102-104 ('Last seen in
  scheduled, ...')`, `src/crdt/moves.ts:297-301 (the rule)`, `src/crdt/days.ts:287-293 (cards from
  compacted days are the expected case)`, `src/styles/cards.css:143-148 and 186-193 (grip column
  reserved; cursor: text)`, `src/ui/DayPanel.tsx:167-179 (header button shows only a triangle and a
  count)`
- Recorded decision: Unfiled being an overlay with a card surface is recorded in the component header
  (src/ui/UnfiledPanel.tsx:1-8) and shell.css:111-112; the frozen-provenance rule is in
  src/crdt/moves.ts:297. The wording and the missing reason are not covered.

### stress-9 · A long name breaks the menu's 'User' label into one letter per line; name fields and quick entry accept any length

minor · defect · S · plan 5.6 · Menu > Account > Identity and preferences; compose fields

- Measured: 239 px menu row. The label 'User' is whole up to a 26-character name and breaks from 28
  characters (label height 21 to 42 px). With a 60-character name it is 14 px wide and 62 px tall,
  reading 'U / se / r'; the same in the local and the account workspace. A 313-character name mixing
  Arabic, an emoji family and CJK was accepted with 'Preferences saved.' and makes the row 208 px tall.
  Device name: no limit either. The Devices screen and the account chooser wrap these names correctly.
  Separately, a 30-line draft pasted into 'What got done?' makes the field 834 px tall in an 810 px day
  body, with the Add button out of view.
- Effect: Anyone with a long name sees a broken label on the first thing in Account. A slip of the paste
  key can save a name of any length, and it is then shown in full on every device.
- Change: shell.css: `.menu-row > span:first-child { flex: none }` so labels never wrap; the value
  already wraps. Menu.tsx: add maxLength={80} to both inputs to match setup, trim on save, and clamp the
  displayed name to two lines with the full name in title. cards.css: `.compose-field { max-block-size:
  40dvh; overflow-y: auto }`.
- Code: `src/styles/shell.css:929-948 (.menu-row label has min-inline-size: 0 and overflow-wrap:
  anywhere)`, `src/ui/Menu.tsx:193-202 (User row) and 215-242 (Device and Name inputs, no maxLength)`,
  `src/ui/AccountSetupApp.tsx:95 (setup caps the same name at 80)`, `src/styles/cards.css:317-329
  (.compose-field grows with field-sizing: content, no maximum)`
- Recorded decision: None found.

### stress-10 · Right-to-left writing is always laid out left-to-right and left-aligned

minor · gap · M · plan 4.12 · Goals editor, cards, card breadcrumbs, outline, name fields

- Measured: Hebrew and Arabic headings, bullets, tasks, quotes and paragraphs in Goals and in cards.
  Every .cm-line computes direction ltr with unicode-bidi isolate and has no dir attribute. A Hebrew
  bullet's ink runs from 786 to 1232 px in a line box of 786 to 1394 px: flush left. A two-line Hebrew
  card title wraps with both lines flush left. The outline item for the Hebrew heading is direction ltr,
  text-align start. Characters are in the right order, mixed lines read correctly, and static and editor
  heights match (0 px difference). Emoji sequences, CJK and combining marks render and wrap correctly
  everywhere I looked.
- Effect: Someone writing in Hebrew or Arabic can read their text, but every line hugs the wrong margin,
  wrapped lines are ragged on the reading side, and markers and end punctuation sit on the wrong end.
- Change: Add `EditorView.perLineTextDirection.of(true)` to the extension list in admittedEditor.ts and
  set `unicode-bidi: plaintext` on .cm-line in both themes in src/editor/theme.ts; set `element.dir =
  'auto'` on each .md-line in staticRender.ts; add dir="auto" to .card-goals-context,
  .goals-outline-item, .goals-crumb-label and the two name inputs. The quote and code-block rules
  already use logical properties. Extend test/geometry/cards.spec.ts with a right-to-left card so static
  and editor stay identical.
- Code: `src/editor/admittedEditor.ts:117-124 (extensions; no per-line text direction)`,
  `src/editor/staticRender.ts:117-122 (.md-line created without dir)`, `src/ui/Card.tsx:429-433`,
  `src/ui/Menu.tsx:217-241`
- Recorded decision: None found for content direction. The interface text and the date format are fixed
  English by decision (src/lib/date.ts:105-110); this is about the person's own writing.

### stress-11 · Moving a card with the arrow keys carries it out of view; the list does not follow

minor · defect · S · plan 3.14 · Card reorder by keyboard in a long collection

- Measured: 25 Done cards at 1440x900, first card centred, focus on its grip, ArrowDown eight times.
  Focus stayed on the grip every time and the order changed every time. The card's bottom edge was 2 px
  past the fold after 3 presses, 120 px after 4, 237 px after 5 and 1,109 px after 8 (it had passed a
  629 px card). The day body did not scroll. For comparison the mouse drag does scroll: first to last of
  25 took 3.0 s. Its speed is per frame, so it is about 600 px/s on a 60 Hz screen and about 1,200 px/s
  at 120 Hz.
- Effect: After a few presses the person is moving a card they can no longer see and has to scroll to
  find out where it went.
- Change: useCardReorder.ts moveBy: after the reorder is accepted and rendered, call `scrollIntoView({
  block: 'nearest' })` on the moved card (or its grip) with a 16 px scroll-margin, and announce the new
  position ('3 of 25') in a polite live region. For the drag, scale auto-scroll by elapsed time (for
  example 600 px/s) instead of 10 px per frame.
- Code: `src/ui/useCardReorder.ts:231-240 (moveBy writes the new order and does nothing else)`,
  `src/ui/Card.tsx:446-451`, `src/ui/useCardReorder.ts:133-152 (drag auto-scroll, 10 px per frame)`
- Recorded decision: Arrow keys on the grip are specified at docs/PRD.md:376-377; scrolling to follow is
  not addressed.

### stress-12 · Printing gives one page: a picture of the screen with the first few cards and the first screen of Goals

minor · gap · M · plan none (not planned) · Print and Save as PDF, Today and Goals

- Measured: Print media emulated at 1440x900 and saved as A4 PDF (file in my scratch folder:
  print-today-goals-a4.pdf). The PDF has 1 page. It shows three Next cards, three Done cards at 33%
  opacity, a slice of tomorrow's panel and about 25 lines of Goals, with the menu button, card action
  buttons and the Goals footer. The workspace held 48 cards on the day (9,615 px of content) and 601
  lines of Goals (23,195 px). Checked boxes lose their fill because backgrounds are not printed.
- Effect: Someone who prints their day or their Goals for a meeting gets a screenshot of the top of the
  app. Export markdown is the only way to get the writing onto paper, and nothing says so.
- Change: Low priority. Smallest useful step: an `@media print` block that hides the menu, peeks, scrim,
  card actions, compose fields and the Goals footer, releases the fixed heights (`html, body, #root,
  .shell, .plane, .day-plane, .day-track, .day-panel, .day-body { block-size: auto; overflow: visible;
  position: static }`), shows only the active day, and sets `.card[data-section='done'] { opacity: 1 }`.
  Goals is virtualised by CodeMirror, so printing all of it needs a static render of the document
  (renderStatic already exists) inserted for print only; until then hide Goals in print and let Today
  print whole.
- Code: `src/styles/reset.css:8-21 (html, body and #root fixed at 100dvh with overflow hidden)`,
  `src/styles/shell.css:20-27 (.shell 100dvh, overflow hidden)`, `src/styles (no @media print rule in
  any app stylesheet)`
- Recorded decision: None found; print is not mentioned in the PRD or the backlog.

