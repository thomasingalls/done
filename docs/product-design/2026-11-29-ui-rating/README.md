# UI rating and the plan to reach 9

2026-11-29 · design review · no application code changed · nothing here is selected until the
operator selects it.

Rated build: `main` at `60413e4c8` (the 2026-11-27 release plus the post-release repairs in PR 66),
run from source with the development account service. The unreleased branch
`claude/history-size-and-sending` (phase 566 onward, 39 commits ahead of `main` today) was not rated; it
changes the History area of the sidebar and is called out where it matters.

- [Every finding, with its measurement, code references and proposed change](findings.md)
- [What the second round confirmed, narrowed and added](second-round.md)
- [The 346 screenshots the review started from](screenshots/), by profile, in Git LFS
- [How to take the screenshots again](review-kit/README.md)

## 1. The rating: 6 out of 10

The app is well built underneath and unfinished on top. The structure, the editor, the card
geometry, the palette and the restraint are good. What holds the rating down is that the layer
which tells a person what they can do and what just happened is thin, and several things break
outside the two setups the app was built on: a 1440 px desktop with a mouse in Chrome, and an
Android phone used by touch.

| Dimension | Weight | Now | What holds it down |
| --- | ---: | ---: | --- |
| The day view and the core loop | 20% | 6.5 | Done, the main control, is the smallest and faintest text on a card; a full Next refuses without a word; Remove has no undo in sight; on a phone more than half of each card is buttons |
| Goals and the editor | 15% | 6.5 | Ticking a box shows raw `- [x]` and leaves the caret inside the marker; a transfer confirms nothing; on phones a line rewraps under the caret; list markers and boxes are too faint |
| First-run and everyday tasks | 10% | 6.5 | The Done field scrolls off screen as the day fills; keyboard focus is dropped after every action; no list of keys or gestures; the first-run button does nothing on desktop |
| States, feedback and motion | 10% | 5.5 | No pressed state on any control; saving notices move the text (backlog UX-07); nothing acknowledges Done, Later or Remove |
| Accessibility | 12% | 5.5 | Closed panels stay in the Tab order and on a phone can slide the page sideways; every small label is 3.2 to 3.5:1; pinch-zoom is blocked; focus falls to the page after each action |
| Visual system and craft | 10% | 6.5 | A grey smear on the screen edges from hidden panels; 21 written font sizes and about 13 button looks; the account screens use a second, partly default, style |
| Layout, touch and the installed app | 8% | 6.5 | Today is about 300 px wide on tablets; overlays ignore the safe areas; outside Chrome, Today's touch rules predict no scroll from its top or bottom (not yet seen on a device) |
| Sidebar, settings and status | 8% | 5.5 | A sync failure covers a third of a phone screen and cannot be closed; Sync prints engine states and counters; the one warning the PRD wants prominent sits in a closed section |
| Welcome, protection and account screens | 7% | 5.5 | Code fields are not focused; the focus ring is invisible on filled buttons; four to seven button styles and three brand marks; the progress strip covers 7 of 12 steps |
| **Weighted** | | **6.1** | |

Three more lenses from the second round, not weighted above:

| Lens | Score | In one line |
| --- | ---: | --- |
| Heavy and unusual content | 7.0 | Cards and the editor hold with long URLs, code, right-to-left text, CJK, emoji and a 3,000-line Goals; the chrome around them was tuned for short labels |
| Other browsers | 5.5 | Firefox on a desktop is close to Chrome (about 7.5). In Safari an unlocked Done card's buttons do nothing, and on an iPhone profile Today computes `touch-action: none` at its top and bottom (about 4) |
| Second device, Devices, recovery | 4.5 | A connected second device opens every time as an unfinished "Device connection"; wrong codes print internal strings; a dropped request freezes both waiting screens |

Giving each lens 10% and scaling the nine dimensions to 70% gives 6.0. Either way: **6**. In Chrome on
the two setups it was built for it is nearer 6.5; in Safari nearer 5. The critic's view of the scores:
Goals may be half a point harsh, layout half a point generous if the Safari findings hold on a device,
and the same defect is counted in three to five dimensions, so the per-dimension numbers show order
better than amount.

The weights are mine. They follow the PRD: text entry and the daily loop are the product, so they
carry the most. Equal weights give the same result.

Scores use these anchors, the same for every reviewer:

- **10** best in class for a quiet writing tool; nothing above a nit.
- **9** excellent; a demanding designer finds only small nits; every state is designed; no WCAG 2.2
  AA failure on the paths in that dimension.
- **8** very good; a few rough edges, none on the everyday path.
- **7** good and clearly competent; several rough edges, some on the everyday path, or real
  accessibility gaps.
- **6** decent but uneven; some areas look unstyled or default.
- **5** functional and plain.

The comparison class is iA Writer, Bear, Things 3, Obsidian's live preview and Linear's finish,
judged against what `done` is trying to be (PRD §3), not against a feature-rich task manager.

## 2. How it was rated

1. **Photographed.** 346 screenshots of the running app: the day view, Goals, the sidebar,
   protection, the lock screen and removal at 1440x900 and Pixel 7 in light and dark, and at
   1000x800 and 360x640 in light; sync setup with a virtual passkey, the connected-account menus,
   Devices, Connect devices and the account chooser at 1440x900 and Pixel 7, light and dark. The
   reviewers took about 1,500 more while measuring.
2. **Reviewed.** Nine reviewers, one dimension each. Every finding had to cite a screenshot they
   viewed, a line of code they read, or a number they measured on the running app. They were told
   which of the operator's decisions are recorded, so that anything touching one comes back as a
   question. 126 findings: 3 critical, 55 major, 65 minor, 3 nits.
3. **Attacked.** Five skeptics reproduced the 37 most consequential claims from scratch and
   checked each proposed fix against the tests and the PRD. **28 confirmed, 9 narrowed, none
   refuted.** They also found which fixes would break a test or a recorded decision; those
   corrections are in the plan below. Three more reviewers covered Firefox and WebKit, the
   two-device and recovery screens, and heavy content (36 more findings). A critic went through all
   nine reviews for duplicates, conflicting fixes and proposals that add more interface than the
   product wants; the plan was cut back accordingly.
4. **Checked by me.** I recomputed the contrast figures independently and they match to two
   decimals, and I ran the Safari Done-card case myself in all three engines.
5. **The plan itself was checked** by three readers: against `docs/decisions.md` and the tests for
   anything it contradicts, against the code for every number and reference, and as its owner for
   whether each decision can be made from what is written. Their corrections are applied.

What this method cannot see: real phones (the on-screen keyboard, Gboard, finger gestures, an
actual iPhone), real screen readers, a production build with its service worker, and how fast
typing feels on the operator's devices with the operator's data. Section 8 turns each of those
into a check a person does.

## 3. What is already good, and must not be broken

- **The editor.** Row height never changes when syntax reveals (0 px on 31 unwrapped lines at
  1440); a line moves only when the revealed characters push it past its wrap point (decision 8). A
  card and its editor share one geometry element and match to the pixel. Typing in a 3,005-line
  Goals document measured a median of 18.3 ms and a worst of 32.4 ms per key, in headless desktop
  Chromium on a local list.
- **Card typography and the warm paper palette.** One accent, no decoration, a complete dark theme
  chosen by hand.
- **The cap is shown before it is hit**, and the app refuses instead of rearranging.
- **Recording by keyboard.** Type, Enter, the field clears and keeps focus.
- **Every gesture has a visible route beside it.** Nothing depends on knowing a swipe.
- **Gentle context** dims by colour, not opacity: 4.72:1 light and 5.37:1 dark.
- **Touch sizes on cards** (44 px) and **reflow** down to 320 px on days that are not frozen (1.19).
- **The semantic skeleton**: landmarks, headings, named buttons, inert neighbouring days, status
  and alert roles.
- **Honest sentences** at the moments that matter: what is kept, what cannot be recovered, what
  "Use another account" does and does not do.
- **The stacked day sheets.** They are the nearest thing the app has to a signature.
- **The resting sidebar**: one date line, three day buttons, four closed rows.

## 4. What a 9 looks like here

Opening the app on a phone, the eye goes to three Next items, each with one obvious Done. Pressing
it keeps your place. A mistake is taken back with Ctrl/Cmd+Z at a keyboard, and on a phone from the
Goals "…" menu or the sidebar, as now. A refusal says why. Every label is at least 12 px and
4.5:1; touch controls are 44 px tall. Ticking a box shows a tick. The Done field stays on screen
under the caret. Nothing that reports status moves the text or covers a control. A closed panel is
gone to the keyboard; an open one takes focus and gives it back. Every account screen is the same
panel with the same buttons, an honest step count, and a code field that is ready to type in; a
second device opens like the first. The same tasks work in Firefox, Safari and Chrome, on a tablet
and on a 27 inch screen. And it still looks like a sheet of paper.

Three proposed additions do ask for attention and are yours to refuse: a "Removed · Undo" line
(decision 3), a dot on the phone's menu button (decision 11) and a line about browser storage in
the resting sidebar (decision 19). Typing speed on phones is outside this picture; it has its own
work.

## 5. The plan

Eight stages, in an order that repairs before it restyles and builds shared parts before the
surfaces that use them. Each item names the findings it closes (ids are in
[findings.md](findings.md)), its size (S under half a day, M up to two days), and where it matters
a check that fails on today's build. Items marked **decision** wait for the operator; section 6
gives the context. Everything else proceeds without one.

Rough rating after each stage, from the reviewers' own estimates of what each fix returns:

| After stage | Weighted | Moves most |
| --- | ---: | --- |
| Today | 6.1 | |
| 1 Repair what is broken | 6.9 | accessibility, layout, sidebar |
| 2 Shared parts | 7.4 | visual, accessibility, feedback |
| 3 The day | 8.4 | the day (to about 9.3), tasks, accessibility |
| 4 Goals and the editor | 8.7 | Goals (to about 9.4) |
| 5 Sidebar and status | 9.0 | sidebar (to about 9.2), tasks |
| 6 Account screens | 9.3 | account screens (to about 9.4) |
| 7 Every size and setting | 9.4 | layout, accessibility |
| 8 Character and finish | 9.5 | visual, feedback |

These are planning figures. They over-count, because one defect is deducted in several dimensions,
and several items were cut back after the critic's pass; read them for order, not amount. The test
is the re-review in section 8.

Size: 90 items, 55 small and 35 medium. At those limits that is at most about 100 working days for
one builder; most small items are an hour or two, and items in different files run side by side. I
have not estimated more finely than that.

With every decision declined, five dimensions stay under 9: accessibility (decisions 1 and 10 each
leave a WCAG failure, which the anchor for 9 does not allow), the day (decisions 1 to 7), feedback
(3 and 5), everyday tasks (2, 3 and 10) and Goals (8 and 9).

### Stage 1. Repair what is broken

Things that trap, mislead or misrender. None changes how the app looks at rest.

**1.1 Closed panels leave the keyboard order** · S · `a11y-1` `responsive-3`
At tablet and phone widths the closed menu's eleven controls and an invisible full-screen scrim
button are in the Tab order. Under 768 px, tabbing into closed Goals scrolls the shell 336 px
sideways and a click does not bring it back. Set `inert` on `#menu` and `#goals` while they are
closed overlays (the pattern is in `UnfiledPanel.tsx:81-82`), lifted while a panel is being
dragged; give the scrim `tabIndex={-1}` when nothing is open; make `.shell` `overflow: clip`. Land
with 1.2 and 1.17, or the phone loses its only keyboard route to the Goals footer.
Check: 60 Tab presses at 412, 1000 and 1440 wide; `scrollLeft` stays 0 and every focused box is on
screen.

**1.2 Open panels take focus and give it back** · M · `menu-2` `a11y-2` `menu-12` `stress-3`
Opening the menu leaves focus on the trigger underneath it; Escape does not return it; typing a
year in the date field sends the day view through years 0002, 0020 and 0202 on the way. On open,
focus the current-day button and make the page behind inert; on Escape, scrim or Close, return
focus to the trigger after the render commits. Ignore years under 1000 and close the menu for typed
edits only on blur (a programmatic change still closes at once: `date-picker.spec.ts` and
`workflow.spec.ts:347` depend on it). Show the native date field when it has keyboard focus, so
its four Tab stops are visible. Add a Close button to the menu overlay and cap its width at
`min(17rem, 88vw)`: with larger text on a phone the menu covers the whole screen and has no way
out by tapping.

**1.3 Today scrolls by touch outside Chrome** · S · `responsive-1` `browsers-3`
WebKit and Firefox do not support `touch-action: pan-down` or `pan-up`, so `.day-body` computes
`none` at its top and bottom. With those values a finger on a card cannot start a scroll down from
the top or back up from the bottom of a long day (reproduced with the values forced in Chromium's
touch pipeline; a drag that starts on a compose field still scrolls; not yet run on an iPhone).
Add `@supports not (touch-action: pan-down)` giving those states `pan-y`, and make `verticalRoom`
(`useGestures.ts:41`) report no room there so the recognizer does not start a day drag that is
then cancelled. On those browsers a drag at a scroll end then scrolls instead of changing day; the
header and peeks still change day. That amends TRD §8.4 on those engines, and the patch records
the amendment.
Check: the computed value at the top is not `none` in WebKit and Firefox projects (1.21). Then an
iPhone (section 8). `docs/codebase.md:74-86` should be corrected at the same time; it describes
plain native scrolling, which is no longer what the CSS does.

**1.4 An unlocked Done card's buttons work in Safari** · S · `browsers-1`
In WebKit, desktop and iPhone profile, pressing Next, Later, Duplicate or Remove on an unlocked
Done card locks the card again and does nothing else. Safari does not focus a button on click, so
`relatedTarget` is null and the card decides focus has left. Keep the editor focused through the
press (`preventDefault` on mousedown over the action buttons while editing), or track the pointer
press.
Check: unlock then Remove changes the Done count in the WebKit project. I ran this one myself in all
three engines: Chromium and Firefox go from 3 to 2, WebKit stays at 3.

**1.5 Pinch-zoom works** · M · `a11y-6`
Nothing inside the shell can be pinch-zoomed. Add `pinch-zoom` to the `touch-action` values
(`pan-y pinch-zoom` is the form WebKit and Firefox accept). While `visualViewport.scale` is above 1,
switch the navigation gestures off and set `touch-action: auto` on the shell, or a one-finger drag
on a zoomed page still opens the menu and the page cannot be panned. While zoomed this suspends
PRD §4.5's swipe-anywhere rule; the patch records that. Five exact-value assertions in
`test/geometry/workflow.spec.ts` change with it. Needs a phone to confirm.

**1.6 Overlays respect the safe areas** · S · `responsive-4`
On a notched phone the Goals header sits under the status bar and the transfer buttons under the
home indicator; in landscape the side insets are ignored too. Add the insets to the overlay rules
only (the wide layout already has them), and offset the outline panel by the same amount.

**1.7 Reduced motion does not misplace the day** · S · `feedback-6`
The reset gives every element a 1 ms transition on every property. With reduced motion on, a
touch-only device opens with the day 20 px low in Chromium and Firefox until the first tap or day
change, and going back one day and then forward leaves the previous day on screen, dimmed and
inert, with the real one off screen. Use 0 s; read the preference in
`afterSettlement` and the Goals focus timer; stop deriving the day step from `offsetTop`.
Check: a reduced-motion project asserts the active day's position after open, back and forward.

**1.8 Going offline shows no banner** · S · `flows-4`
Offline, a two-line note appears above the list and pushes the whole app down 54 px on a phone.
Principle 3 says no reconnecting banner. Remove it from the list; show offline as a muted word on
the Sync row (5.1). On account screens keep a note only where the next step needs the service.

**1.9 A sync failure never covers the page** · M · `menu-1`
After 30 s of failed sync a fixed notice covers the Goals transfer footer, the Scheduled field and
card buttons on a phone, has no close control, prints reason codes, and its own Retry button is cut
off when both directions fail. Tests pin that the notice is fixed and contains its text, the code
and Retry, so keep the element and the button names ("Retry receiving", "Retry sending",
"Reconnect sync"), with a retry or reconnect button first: one sentence and that button showing,
times and the code inside a closed "Details", then "Hide until this changes", and a position
clear of the bottom edge.
Check: with account requests blocked for 40 s on a Pixel 7 profile, every footer and compose
control is still hittable.

**1.10 Saving notices stop moving the text** · M · `feedback-1` · backlog UX-07
"Waiting to save…" is inserted in the compose row and narrows the field by 137 px (in Firefox on
every submission); the editor's notice pushes Goals text down 27 to 54 px and cuts off the last
lines; when storage refuses a write the same sentence shows twice. CSS only, because tests read
the text: position both notices absolutely against `.editor-host`, `.card-surface` and `.compose`,
and show the message once.
Check: the field, the Add button and the next card do not move when the notice is shown.

**1.11 A refusal is readable and specific** · S · `feedback-4`
The refusal bar is exactly half the viewport wide in all three engines, covers card buttons on a
phone, and uses one sentence about destinations and frozen days for everything, including an empty
name. Size it to its content within margins (edit the rule in place at
`local-startup.css:249`; it is outside the layer), and choose the sentence from the command.

**1.12 Ticking a box shows a tick** · M · `goals-1` `responsive-11`
Clicking a task box in Goals toggles it and leaves the caret between `[` and `x`: the line turns
into raw syntax, its text shifts, and the next key corrupts the marker. In a Next or Scheduled
card a click on the box only opens the editor. Toggle with a one-shot restore of the previous
selection; add a workspace action so a box in a static Next or Scheduled card toggles in place
(locked Done cards and frozen days stay as they are); on touch give the box a hit area as tall
as its line, reaching into the left padding, without changing the line box.
Check: after a click the line still renders a box and no line moved. Time it in Goals (section 7).

**1.13 Code screens are ready to type in, and the focus ring shows** · S · `gates-2` `gates-3`
On the lock screen and the code-check steps the field is not focused, so typed characters go
nowhere; on three account steps the heading takes the focus the field asked for. The focus ring on
filled buttons is the same colour as the panel (1:1). Focus the field and refocus it after a wrong
code, naming the step's title on the field with `aria-describedby` so it is still announced. Do
not add heading-focus effects on screens that poll: enrollment tests need the field to keep
focus. Use the accent for the ring. What the in-panel Back button does is **decision 18**
(`gates-1`): its destinations are ones you approved.

**1.14 The preferences form tells the truth** · S · `menu-6` `feedback-14`
"Preferences saved." appears when nothing changed and stays after further edits; an empty name
shows the frozen-day sentence in the page bar. Disable Save until something differs, clear the
message on any edit, put "Enter a name" under the field. Keep the button's name and the status
element; a dozen test lines find them by name.

**1.15 No shadows from hidden panels** · S · `visual-1` `menu-14` `responsive-14`
Closed panels keep a 40 px shadow that paints a grey gradient about 30 px wide on the left edge at
every width and on the right edge on phones. Cast it only while a panel is open or dragged, with a
transition so it fades with the slide.
Check: no element whose box is wholly off screen has a box-shadow.

**1.16 The first-run note works** · S · `journeys-4` `day-10`
"Open Goals" does nothing where Goals is already a panel, and the note removes itself at the first
keystroke. Make the button focus the Goals editor; keep the note until it is dismissed.

**1.17 Tab in Goals has a stated way out** · S · `a11y-3`
Tab indents, which is recorded and right for a list editor. The exits (Escape then Tab within two
seconds) are stated nowhere, and in the phone overlay Escape closes the panel, so the footer cannot
be reached by keyboard. Add the exit as the editor's description and as a hint shown when focus
arrives by keyboard; let the first Escape inside the Goals editor pass to the editor and only the
second close the panel. The critic listed the Escape change as more than the problem needs; it
stays because 1.1 otherwise leaves a phone no keyboard route to the footer.

**1.18 The account line in the menu matches its neighbours** · S · `visual-14`
`account-setup.css` is outside `@layer app`, so its `.account-identity` rule beats the layered
menu rule. Wrap it, keeping it last in the layer.

**1.19 A narrow header never widens the day** · S · `stress-1`
On a frozen day at 320 px the header is 335 px wide: the date reads "Wed 23 …" and the Next count
is cut. Give the panel `minmax(0, 1fr)` and let the date give way last.

**1.20 Two iPhone basics** · S, then M if needed · `browsers-4` `browsers-5`
Sidebar fields are 13 px, which makes iOS zoom the page on focus. Use 16 px or more on touch.
Safari ignores `interactive-widget=resizes-content`, and nothing else sizes the shell to the
visible area, so the keyboard may cover the Goals footer and the Done field. Check on an iPhone
first; if it fails, size the shell from `visualViewport`.

**1.21 Tests run in three engines** · M · `browsers-6`
The layout suite runs Chromium only, although Firefox and WebKit are installed and the app runs in
both. Add `firefox`, `webkit` and an iPhone project with one short spec: add a card, move it,
unlock a Done card and remove it, open and close both overlays, the touch-action values, line
height with inline code. Not the whole suite.

**1.22 A wheel moves one day at a time in every browser** · M · `browsers-2`
Synthetic wheel events moved a day per notch in Firefox, were ignored when slow in Chromium, and
were erratic in WebKit, because native scroll-snap decides. This is the operator's desktop path in
Firefox, so confirm with a real wheel and trackpad first (section 8). If it reproduces, accumulate
wheel delta in one listener and step once past a threshold. `test/geometry/wheel.spec.ts` has six
cases, including "a fresh gesture can immediately move one more day"; they must still pass.

### Stage 2. Shared parts

Built once, then used by stages 3 to 7. Each is the carrier for fixes that are needed anyway, not
a refactor for its own sake. Nothing here changes text inside the card's geometry element
(`.card-surface`); 2.4 moves the focus ring from that element to the card around it.

**2.1 Colour roles that pass** · S · `a11y-4` `menu-5` `goals-3` `a11y-11` `visual-11`
`--color-text-faint` is 3.2 to 3.5:1 everywhere it is used, which is every small label in the app.
Change the token once, to about `#6e6a63` light and `#8f8c86` dark (4.8 to 5.4:1), and merge
`--color-context-dim` into it. Add one `--color-border-control` at 3:1 for text fields and the
task box only. Syntax marks and list markers take the corrected grey. Give dark-theme code a
visible background. Take the accent off things that are not interaction or selection (the full
count) and move warning to its own hue.
Check: a unit test over the token pairs in both themes. It fails today.

**2.2 Text sizes** · M · `visual-10` `visual-2`
21 written font-size values (15 of them fixed sizes), 6 weights and one size token. Four chrome
sizes (12, 13, 15 and the 17 px body), nothing under 12 px, applied where stages 3 to 6 touch. Card
action labels go from 11 to 12 px. Chrome weights of 650 become 600. Card titles keep their weight
of 550: it is one of the things to keep, and whether it should change is in the 8.1 study, with
the evidence that 550 draws heavier than bold in Chrome on macOS and close to regular in Firefox
and Safari (`browsers-7`). `sidebar-polish.spec.ts` must still pass at a 32 px root.

**2.3 44 px on touch, everywhere** · S · `a11y-14` `responsive-5` `goals-6`
Cards already switch to 44 px under `pointer: coarse`. The day header, Goals breadcrumbs, the
transfer footer, the stale banner, compose Add and the first-run note do not (24 to 32 px). Extend
the rule with three height tokens, and take the sidebar's 40 px buttons to 44. Grow padding, not
glyphs.
Check: on a Pixel 7 profile every control except inline checkboxes and the day peeks (decision 6)
is at least 44 px tall.

**2.4 One focus ring** · S · `visual-5` `a11y-10` `feedback-11`
Card actions, the grip, the day peeks, compose Add, the menu trigger and the menu switches show the
browser's ring; the compose field shows a 1.6:1 border change. One `:where(...)` rule in the reset
layer so component rules still win, the gate rule changed in place, the compose field ringed, the
card ring drawn round the whole card. No ring round the editors: there the caret is the indicator.

**2.5 Fewer buttons, with every state** · M · `visual-6` `feedback-2` `feedback-10` `menu-8` `gates-8`
About 13 distinct button looks in the shell and 4 to 7 on the account screens; menu buttons are
drawn exactly like inputs; no control has a pressed state and the tap highlight is switched off;
disabled Undo and Redo look enabled; hover styles stick after a tap. Four treatments (quiet text,
outlined, filled-quiet, segmented), a primary and a danger variant, an instant `:active` tint,
hover only under `(hover: hover)`, one disabled look.

**2.6 Quick transitions on buttons** · S · `visual-8`
Hover, focus and the Done fade all cut. 120 ms on colour and border for buttons, 180 ms on the Done
card's opacity. Nothing on fields, cards or editors (UX-06 and principle 1).

**2.7 One status slot and one live region** · S
Anything that reports uses a line that is out of the flow, mounted all the time so screen readers
hear it, with one polite live region owned by the shell. Used by 1.10, 3.2, 3.3 and 4.1.

### Stage 3. The day

The surface used every day, and the largest single gain.

**3.1 Done is the obvious control** · S · `day-1`
On a Next card, Done is 11 px text at 3.5:1, identical to Later and Done for now. Keep it first,
in the full text colour at weight 600. The others stay quiet, at 12 px in the corrected grey. No
border, no fill.

**3.2 An action keeps your place and can be taken back** · M · `day-2` `day-5` `a11y-5`
`feedback-3` `journeys-2` `journeys-3`
After Done, Later, Next, Tomorrow or Remove, focus falls to the page; nothing is announced; and
Ctrl/Cmd+Z does nothing unless the caret is in an editor. Without any new interface: Ctrl/Cmd+Z and
Shift+Z run workspace undo and redo when no field has focus; after a keyboard action focus moves
to the surface of the card that takes the slot (never opening its editor), or that section's
compose field; the result is announced in the live region; Remove gets a resting danger style and
stands apart from Duplicate; at wide and medium, Alt+Right and Alt+Left move between Today and
Goals. No new single-letter keys. Whether Remove also leaves a line in its slot is **decision 3**.

**3.3 A full Next says so** · S · `day-3` `journeys-8`
With three in Next the Next buttons are pale and silent, titled "Move to Next". Keep refusing.
One sentence everywhere: "Next is full. Finish one or move one to Later." Show "Full" beside the
count (as a sibling: a test reads the count as exactly "3/3"), make the button `aria-disabled` so a
press shows and announces the sentence, and keep its accessible name.

**3.4 Small-phone Scheduled cards lose their second row of buttons** · M · **decision 4** ·
`day-4` `responsive-9`

**3.5 The Done field stays in view** · S, then **decision 2** · `journeys-1` `day-8` `day-9`
`stress-5`
After the fifth entry at 1440x900 the field is below the fold; on a Pixel 7 it is clipped after the
third; opening a day with ten Done cards puts it 455 px below the fold. Without a decision: scroll
the field into view after each accepted entry, stretch Add to the field's height, refocus the
field after an Add tap.

**3.6 Section labels are readable, and Next leads** · S · `day-7`
Headings, counts, helper lines and card breadcrumbs take the corrected grey; the Next heading
takes the full text colour. No coloured edge on Next cards.

**3.7 The header names the day in words** · S · `day-13` `journeys-10` `day-10` `stress-7`
Another day looks like today. Show "Yesterday · Sat 28 Nov", and the year when it is not this
year; make the title the size of a card title; draw Frozen as text with a visible line, "More than
three days old. It can be read but not changed."; word empty states in the past tense on past days
and hide the 0/3 count on frozen ones.

**3.8 The stale banner speaks the app's language** · S, then **decision 5** · `day-6`
`journeys-11` `feedback-7`
"To master" is the only place that word appears; the buttons are 11 px at 3.2:1 and 24 px tall on
touch; the banner is three rows on a phone. Reword ("1 unfinished Next item from yesterday. It can
be changed for 2 more days." with "Move all to today's Scheduled" and "Move all to Goals", the
PRD §4.4 names with Goals for master), give it its own button class, 44 px on touch, one text row
and one button row when narrow.

**3.9 Labels say what will happen** · S, part **decision 7** · `day-11` `journeys-9` `journeys-14`
"Tomorrow" means the day after the one on screen, so on yesterday's page it means today: label it
"Next day" there. "Done for now" has itself as its hint: say "Record progress in Done; keep the
task in Scheduled". Unlock gets the hint "Unlock to edit this entry".

**3.10 The peeks name their day** · S · **decision 6** · `day-12` `responsive-10`

**3.11 A card arrives before it recedes** · S · **decision 3** · `feedback-12`

**3.12 Finished entries stay readable** · S · **decision 1** · `day-14` `a11y-9`

**3.13 Cards have names a screen reader can use** · M · `a11y-7`
The card surface is a focusable `div` with no role; the card editor has no name and the Goals
editor is named by its long placeholder; names carry raw markdown ("Move to Done: Draft the **Q1
plan** outline"). Use `role="group"` with the title and a description "Press Enter to edit" (a
button role would hide the card's lines and its checkbox), name the editors through
`contentAttributes`, and strip markdown marks from names. The description applies to writable
cards; locked Done cards keep "press Enter to unlock", and frozen cards, which take no focus, get
none. The Done guard and the freeze are unchanged.

**3.14 Reordering without a drag, and in view** · S · `a11y-8` `stress-11`
A tap or click on the grip does nothing; a pointer must drag. A press that does not move opens
"Move up" and "Move down", calling the existing `moveBy`. Drag and arrow keys stay. This adds a
route to PRD §4.2's list; it removes none. Moving a card with the arrow keys carries it off screen
in a long list: scroll it into view after each move and announce its position.

**3.15 The heading path under a card is one line** · S · `stress-4`
An ordinary four-level path takes two lines and a long one six to eight, taller than the card.
Clamp to one line, keep the nearest heading readable, show the whole path while the card has focus.

**3.16 The Unfiled panel explains itself** · S · `stress-8`
It tells you to choose a home or remove a card, then disables Remove and Goals for cards from
frozen days without saying why. Say why under the card, in the app's own words.

### Stage 4. Goals and the editor

**4.1 A transfer says what it did** · M · `goals-2` `feedback-5` `goals-10` `journeys-10`
`browsers-8`
Nothing confirms a copy; on a phone a second tap makes a second identical card; the destination
day is never named, so with yesterday in view a line goes to yesterday unannounced; in Chrome a
keyboard selection ending on a task line takes one line more than in Firefox and Safari, so the
same keys make three cards in one and two in the others. Keep the footer and its two rows. Keep
the existing status line mounted and say there "Copied 1 to Scheduled", with the date when the
day in view is not today; show the reason there when a destination is disabled; ignore a repeat
press while the selection is unchanged; keep focus on the pressed button; put the date and the
key (Cmd-Shift-C for Next) in the button titles; make the hidden list prefix one atomic range so
selection ends the same in every browser. No new control and no second Undo.

**4.2 Lists hang under their first word** · M · `goals-5`
Wrapped list items return to the left margin and each nesting level indents 8.7 px. Add a line
decoration carrying the marker width and level, mirrored in the static render. The geometry tests
must show the two renders still match and no line box changed. Time it in Goals (section 7).

**4.3 A link's address no longer makes a phone line jump** · M · **decision 8** · `goals-4`

**4.4 Header, text and footer share one edge, and a heading starts at its first letter** · S ·
`goals-12` `visual-7` `stress-2`
At 1440 the Goals header and footer start 34 px left of the text; at 2560 it is 370 px. The
breadcrumb shows the middle of any heading over about 27 characters, cut at both ends with no
ellipsis. Put the three bands in one column and let the existing ellipsis rule work.

**4.5 The outline works from the keyboard and does not scroll sideways** · S, part
**decision 9** · `goals-10` `goals-9` `stress-6` `browsers-10`
The full outline has no arrow keys and the browser's ring; one long heading makes it scroll
sideways; in Safari Escape does not close it. Reuse the per-crumb menus' keyboard model, constrain
the list column, move focus into the panel on open.

**4.6 Links open** · M · **decision 9** · `goals-11`

**4.7 Lines that are only markup do not become cards** · S, part **decision 9** · `goals-13`
A `---` line transfers as a card showing only a rule; a code-fence line becomes a card. Disable
the destinations on rules, code-fence lines and the `===` or `---` line under a Setext heading.
Headings themselves stay transferable (PRD §4.10). Whether a heading line loses its `#` when sent
is in decision 9.

**4.8 A card looks the same before and after it opens** · S · `goals-7`
Body lines turn from grey to full contrast on opening. Make the card editor inherit the surface
colour and add a colour assertion to the identity test.

**4.9 With the keyboard up, most of the screen is writing** · M · `goals-8` `responsive-8`
Header and footer keep 141 px, leaving 6 to 12 lines. Collapse the footer to one row when the
panel is short. The strip of Today beside the phone overlay stays.

**4.10 Goals opens for reading on a phone** · S · **decision 9** · `responsive-6`

**4.11 Small rendering fixes** · S · `goals-14` `browsers-12`
In Firefox a line with inline code is 1 px taller than its neighbours, which the PRD's line-height
rule does not allow: give inline code `line-height: 1`. Also the placeholder's line height, H4 to
H6 colour, strike and underline applied to the words and not the marks, and an invisible Tab
stop on the Days region in Firefox.

**4.12 Right-to-left writing reads right to left** · M · `stress-10`
Hebrew and Arabic lines in Goals and in cards are laid out left to right and flush left. Turn on
per-line direction in the editor and `dir="auto"` on static lines, card paths, outline rows and
the name fields. This is about the person's own writing; the interface stays English. The two
card renders must still match, and it is timed in Goals (section 7).

### Stage 5. The sidebar and status

Build this stage on top of `claude/history-size-and-sending` once it has landed: that branch
changes `AccountHistory.tsx` (193 lines changed), `LocalHistoryMaintenance.tsx`, `Menu.tsx` and
`historyFailureMessages.ts`. The four closed sections, their names, "Gentle context", "Goals
breadcrumbs on cards" and the "Maintenance paused" header are recorded and stay.

**5.1 The Sync row says when it needs you** · M · `menu-3`
The four rows read the same when sync is healthy, failing or offline. Give the Sync row the notice
Data already has, for the states that need attention ("Not syncing") and for offline as a muted
word. A local list keeps the plain row (a test reads the four summaries exactly). Inside the
section, say what is known and no more: "Sent to the service 9:06 PM", not that it has reached
your other devices (principle 9). A dot on the phone's menu button is **decision 11**.

**5.2 Plain words in Sync and History** · M · `menu-4` `menu-11` `flows-12`
"Sending: idle", "Accepted position: 2", "Reason: …", "technical history", "(1,200 batches; up to
1,024)". Start from the sentences phases 551 and 552 already give each refusal, which you asked
for on 2026-11-11, and reword only what they left. Put a plain sentence above each state line.
Tests read "Sending: idle", "Sending: offline" and "Accepted position: N" as visible text in the
Sync section, and one history line by its exact wording: either those lines stay visible under the
new sentences, or the fixtures change in the same patch and the patch says so. Reassure only where
it is true: a storage or verification halt must not open with "Your writing is safe". Keep units
exact. The limit warning with a permanent consequence ("a snapshot can cover at most 2,048 …")
looks like helper text; give it a warning treatment. Render every state from the existing test
fixtures and photograph it before rewording: the first round read these strings in code only.

**5.3 Say when the browser may clear the list** · M · **decision 19** · `menu-7` `journeys-7`
`responsive-12`
PRD §7.10 asks for a prominent, persistent line when persistence is not granted, naming the reason
and the action, and notes that the current placement is "honest and invisible at the same time".
Today the only sign is "Local data: Best-effort" inside a closed section. Where the line goes is
the decision. Either way it names export first, then sync, then asking the browser, and clears on
a grant, an export or a connected account, so it is never permanent. The Install button keeps its
recorded behaviour. Without a decision: confirm an export by naming the file.

**5.4 One primary, one danger** · S · `menu-8`
With 2.5: "Remove from this device" no longer looks like "Export markdown". A filled button in the
text colour inside the opened Sync section is enough for "Set up sync"; nothing in the resting
menu gets louder.

**5.5 Account opens on what people come for** · M · `menu-10`
The section is 1,097 px tall with Lock 999 px down. Inside it: Protection, Devices and sign-in,
Name and colour, This browser, then Version and the IDs last. Undo and Redo stay where they are
recorded; Ctrl/Cmd+Z (3.2) is the everyday route.

**5.6 Preferences that feel finished** · S · `menu-13` `browsers-9` `stress-9`
Even spacing, a switch and its note as one block, the mono face for IDs. In Safari the hour select
is 21 px tall beside 40 px fields: reset its appearance. A name over 27 characters breaks the
"User" label into one letter per line: stop labels wrapping and limit the two name fields to 80
characters, as setup already does.

**5.7 An update is visible** · S · `menu-9`
The update notice has no styles and is hidden on phones until the menu opens. Style it. A dot on
the menu button is part of decision 11.

**5.8 Keys and gestures, listed once** · M · **decision 10** · `journeys-6`

**5.9 Scrollbars do not shift the layout** · S · `browsers-11`
With always-visible scrollbars the menu, Today and Goals each jump 15 px when content first
overflows. `scrollbar-gutter: stable` and a thin bar in the border colour.

### Stage 6. Welcome, protection and account screens

This is backlog UX-02. The security steps, their order and who may approve what do not change.
Retry behaviour changes in one place, 6.8: the waiting screens keep checking after a failed check.

**6.1 One panel for every full-screen step** · M · `gates-9` `gates-12` `visual-3` `feedback-8`
Three brand marks, two heading scales, a backdrop that comes and goes twice in one setup walk, a
bare page for Devices, a bare paragraph in the corner while opening. One panel component used by
protection, removal, Devices, Connect and Recover, and one quiet waiting state shown after 300 ms.
Startup shows the page colour, then the list.

**6.2 Three buttons** · S · `gates-8`
One filled primary per panel, outlined secondary, text. Today the forward action is outlined on
some screens and filled on others, and the chooser has three filled buttons at once.

**6.3 An honest progress strip** · M · `gates-5` `journeys-13`
The strip appears on 7 of 12 screens and finished steps look like upcoming ones. Mark finished
steps; name which code is being checked (two screens in one walk are both titled "Check your saved
copy") by renaming only the unlock-code check in `ProtectionFlow.tsx:30`, since two tests assert
the recovery check's heading exactly; show the count from the steps actually ahead, since a
protected list skips some. Tests
assert the strip is absent on the unlock and name screens, so extending it there is part of
decision 14.

**6.4 Codes that can be read and re-entered** · S, part **decision 13** · `gates-6`
`journeys-5` `browsers-9`
The codes render in Courier and break 4+1 on phones; in Safari a click selects none of the code.
Use the mono face, fixed grid columns so groups break evenly, `-webkit-user-select: all`, and the
hint "Capitals and hyphens don't matter". Keep the hyphens as text in the element: 17 test files
read the code from it. Copy buttons, Show/Hide and password-manager fill are
custody choices: decision 13.

**6.5 One way to say something went wrong** · M · `gates-4` `flows-2`
Wrong codes have three presentations up to 201 px from the field; on the lock screen the failure
is not announced; and the two-device and recovery screens print "local-factor-wrong-or-claim-
damaged", "Worker operation could not finish." and "A ceremony code has five Crockford Base32
symbols". One message map for these flows in the style of `syncRefusalMessages.ts`, never the raw
cause; the message under the field, announced, the field refocused; repair and removal behind
"Trouble unlocking?".

**6.6 One name for each thing** · M · part **decision 7** · `gates-7` `journeys-12` `flows-11`
One secret has three names (unlock code, lock code, device-lock code); the person's data has
seven; the way back has four; "Use another account" names three different actions. Fix a glossary
and apply it.

**6.7 A connected second device opens like any account** · M · `flows-1`
After a completed connection, the second device opens every time on "Device connection / Workspace
ID / 9f39…" and then "Connect this device" with "Unlock enrollment". List it as an ordinary account
row by name and go straight to unlock.

**6.8 Connecting two devices: who does what, and waits that keep working** · M, part
**decision 14** · `flows-3` `flows-5` `flows-7` `flows-8` `gates-10`
One failed background check stops both waiting screens until someone presses "Check again"; keep
polling and show a quiet "Can't reach the account service. Trying again…". The waits repeat their
heading and never say which device acts next: give each state one instruction that names the
device. One wrong character in the five-character comparison code ends the attempt and leaves a
dead entry on both devices: keep the single try, say so before it is used, and afterwards offer
"Create a new invitation". Splitting the Connect screen into its three jobs is decision 14.

**6.9 Devices: this one first, and removal where you pressed** · M · `flows-6` `flows-10`
"Remove device" renders its confirmation 582 px below the pressed row (637 px on a Pixel 7), off
screen, names the device only by an 8-character code, and a failure replaces the whole list. Show
the confirmation in the row, with the device's name beside its code, in the danger style, and keep
the list on error. A test needs the region "Confirm device removal", its sentence that existing
copies on that device cannot be erased (PRD §6.5) and the button "Confirm removal"; all three
stay. List this device first and mark it.

**6.10 Recovery says what each step is for** · M · `flows-9`
The code step has no explanation, the long waits offer no exit and no progress, and the typed code
is cleared on submit. One line of purpose per step. For the two long waits, the counts the step
already reports, an indeterminate bar where the total is not known, and a time only where one is
measured: the 2026-10-16 decision rules out invented times and overall percentages. The last
step's heading and button, "Recover on this device and disconnect the previous devices", are the
confirmation you selected on 2026-10-09 and five test assertions find them by that wording; they
stay. Recovery was reviewed from a stubbed owner and code, because the development service runs
with network sessions off. Walk it on a service with sessions on before building.

**6.11 The account chooser** · S · **decision 12** · `gates-11`

**6.12 Panels fit a small phone** · S · `gates-13`
At 360x640 the main button of three steps is at or below the fold. Under 30rem drop the panel
border and gutter and shrink the heading; pin the main action on the one screen that is still too
long.

**6.13 Removal looks like removal** · S · `gates-14`
The final button is identical to Continue, and the entry sits 12 px under Unlock. Use the danger
style and move the entry.

### Stage 7. Every size and setting

**7.1 Today never drops under 22rem** · S · `responsive-2`
Today is 307 px wide at 768 and 301 px at 1024, about 28 characters a line. Keep the 2:3 split a
layout test pins and give Today a floor: measured, 352 px at both widths with nothing overflowing.
The split itself is **decision 15**.

**7.2 Maximum widths** · M · `responsive-7`
At 2560 a card line runs past 100 characters. Cap cards near the reading measure.

**7.3 Short and sideways** · M · `responsive-8`
A phone in landscape gets the two-column layout, with two lines of Goals once the keyboard is up.
Treat short coarse-pointer viewports as narrow. The peeks stay; hiding them on short screens is
part of decision 16.

**7.4 The installed app** · S, part **decision 16** · `responsive-13`
The Apple icon has transparency and the manifest has no install screenshots. Add an opaque 180 px
icon and two screenshots.

**7.5 Forced colours and more contrast** · S · `a11y-12`
The current day and the Copy/Move choice vanish in forced colours. Add `aria-current`, a
non-colour mark, and `forced-colors` and `prefers-contrast` blocks.

**7.6 The bare `t` key** · S · **decision 10** · `a11y-13`

**7.7 Fast day keys are not thrown away** · S · `stress-7`
Alt+arrow presses within 220 ms of each other are dropped and holding the key does nothing. Queue
them. `workflow.spec.ts:212-220` presses Alt+ArrowDown and then `t` and expects to be back on the
starting day, so `t` must still cancel queued presses.

**7.8 A failure shows a screen** · S
The critic found no error boundary, router error component or global handler in `src`, so a render
error may show a blank page. Confirm by throwing in a scratch harness; if so, one panel that says
what was already saved on this device is still here, does not claim that input still waiting was
saved, and offers a reload.

### Stage 8. Character and finish

**8.1 A friendlier look, chosen by comparison** · M for the study · **decision 17** ·
`visual-4` `visual-12` · backlog UX-03
The review names what reads as severe: twenty outlined boxes on a ground of the same colour, 3 and
6 px radii, tracked small capitals, and a dark theme that swaps warm paper for blue-grey. UX-03
says to compare directions before choosing, and the UX-19 review asked to keep card styles. So
this item is a study in the form of the 2026-10-23 one: two or three directions built from the
real stylesheets as token changes plus a short list of rules, shown side by side in light and dark
on the day view, Goals, the sidebar and one account screen, with today's look after stages 1 to 7
as the control. Building follows the choice. It also carries the comparison for decision 1.

**8.2 One wordmark and one icon set** · S · part **decision 17** · `visual-9` `visual-13`
The word "done" is drawn three ways on the account screens: one rule for it. Six icons have six
stroke weights and the arrows are text glyphs: one file, one 16 px box, one stroke. The app icon
and the snail stay a separate creative pass.

**8.3 Movement that explains** · M · `feedback-9` `feedback-13`
A day brightens while it slides in instead of popping afterwards; a peek click slides like a
swipe; while a card is dragged the drop line is visible and neighbours make room.

## 6. Decisions for the operator

Each of these touches something you decided or wrote down. None blocks the rest of the plan. For
each: what a person would notice today, what was decided and why, whether that reason still holds,
what each choice costs, and what I recommend. The numbers are labels used in section 5, not an
order. Decisions 1 to 7 decide whether the day and feedback reach 9; 8 and 9 decide Goals; 1 and 10
also decide accessibility.

### The day

**1. How finished entries recede.**
What you see: a Done card rests at 33% opacity. Its title measures 2.1:1 in light and 2.7:1 in
dark, and Unlock, its only control, 1.4:1. On a phone there is no hover, so it stays that faint
until tapped. What was decided: on 2026-10-26 you chose 33% at rest and 100% while interacting
(`docs/decisions.md`, phase 89; PRD §4.3). No reason is written down; I take it to be that Done
should sit behind Next, and that still holds. The means is what fails. Choices: keep 33% and accept
that Done is the one place the app fails contrast; keep 33% for the text and draw Unlock and the
grip at readable strength; or recede by colour instead of opacity, with title and body in the
secondary grey at the same weight and the controls readable. The cost of the third is that Done
stands out more than it does now. I recommend the third, shown beside today's look in the 8.1
study so you choose by eye. If 33% stays as it is, accessibility cannot reach 9.

**2. Where "What got done?" sits, and long days.**
What you see: you type at the bottom of Done and the entry appears at the top; as the day fills,
the field moves down and off the screen. What was decided: the PRD puts the field at the foot of
Done (§4.2) and new entries at the top (§4.1); the two were written at different times and nothing
records a reason for keeping them apart. Keeping the field in view after each entry needs no
decision (3.5). The question is whether the field should sit directly under the Done heading, and
the same for Scheduled, so typing and arrival are adjacent and the field is on the first phone
screen all day. The cost: the field leaves the foot of the list, where §4.2 put it, and the tests
that reach it by position change. I recommend moving it. Related: a day with 25 Done and 15
Scheduled entries is 11 to 14 screens long with no heading in view. Headings that stick to the top
of the day and jump to their section when pressed would cost a 20 px band. I recommend them only
if you meet such days.

**3. Whether Remove leaves a line behind, and whether a card arrives before it recedes.**
What you see: Remove is one press, the card is gone, and on a phone the way back is the Goals "…"
menu or the sidebar. What was decided: your 2026-09-16 trial put workspace Undo in the "…" menu
(PRD §4.2); it is also under Data. Ctrl/Cmd+Z everywhere (3.2) needs no decision. The question is
touch, where there is no such key: after Remove, should the card's slot hold one line, "Removed ·
Undo", for about five seconds? It would show only while that removal is still the latest undoable
action, and it stops the next card sliding under the finger. Nothing after Done or Later. Second:
whichever way Done cards recede, may a newly arrived card stay at full strength for about a second
so you can see where it went? The cost of both is a little movement on a surface you have kept
still. Without the first, a mis-tap on Remove has no recovery in sight on a phone. I recommend
both.

**4. How many buttons a small-phone card shows.**
What you see: on a Pixel 7 the button row is 52 of a one-line card's 97 px; under about 395 px
wide, Scheduled's five actions wrap to a second row and the card is two-thirds buttons. What was
decided: PRD §4.3 lists the actions and keeps the larger touch size; it does not say all of them
must show at once. Choice: where the row would wrap, keep the moves and the grip, and put
Duplicate and Remove behind one 44 px "More" button. The cost is one extra tap for the two rarest
actions. I recommend it for the wrap case only; wider phones keep every button.

**5. Whether the stale-Next banner asks first.**
What you see: its two bulk buttons act on one press. What was decided: system operations never
enter the undo stack (PRD §5.4), so the move cannot be taken back, and pressing Undo afterwards
removes whatever you did before it. That rule stays. Should the banner replace its own text with
"Move 2 items to Goals? Move · Cancel" before acting? The cost is one more tap on a rare action,
against a move Undo cannot take back; the next Undo would still remove something else. I recommend
asking.

**6. Whether the day peeks carry a label.**
What you see: 12 px slivers above and below the day that show a cut-off line of the neighbour's
text, with a 20 px target. What was decided: PRD §4.5 specifies faded panel edges as click
targets, and its drawings label them with the day. Proposed: 24 px, the neighbour's short date
centred in small grey text, the neighbour's body masked so no half-line shows. The cost is 16 to
24 px of day height. I recommend it.

### Words

**7. Four pairs of words.**
*Later* or *Scheduled*: one destination is "Later" on cards (the PRD §4.2 name), "Scheduled" in
Goals and "Scheduled today" in the banner. "Scheduled" on the card names the section it fills, and
lengthens a phone row that already wraps (decision 4). If "Later" stays, its spoken name must begin
with "Later"; today it is "Move to Scheduled", which fails WCAG 2.5.3. I recommend "Scheduled".
*Unlock* on Done cards also means entering your code once protection is on. It states the guard,
which is your point in §4.3. I recommend keeping it and adding the hint "Unlock to edit this
entry".
*List* or *workspace*: PRD §1 uses workspace as the architecture word, against the transport word
"room"; its own sentences to people say "your list", and principle 8 says nobody should need to
know what a workspace is. The account screens use seven nouns. I recommend "list" wherever a
person reads it.
*Use another account* and *Sign out*: your 2026-10-23 sidebar decision keeps both, because their
remembered-login effects differ, and asks that the difference be explained; a note between them
does that today. The first label is also used for two other actions on the chooser and the unlock
screen, and both end on the same screen with nothing saying which happened. Renaming the sidebar
labels changes that record and 34 test lines. I recommend keeping the sidebar labels, renaming the
chooser's button to what it does ("Connect or recover a device"), and marking the row after a
sign-out.

### Goals

**8. What shows when the caret enters a line.**
What you see: on a phone, tapping into a line with a link or bold text makes the line rewrap and
everything below it move by one to two rows; on a desktop it happens only on long lines with links.
What was decided: PRD §4.8 reveals syntax on the whole caret line and also says text must never
jump under the cursor; TRD §5.2 and a unit test state the first. On a narrow line the two cannot
both hold. Choices, smallest first: reveal a link's address only when the caret is inside that
link, which removes the largest jumps, at the cost that an address cannot be seen or edited until
the caret is inside its link, and lines with bold still move one row on a phone; or reveal all
inline marks only for the span the caret touches, as Obsidian does, which removes most jumps and
hides the other marks on the line until the caret reaches them; or leave it. I recommend the link
step now and the span step only if phone use still shows jumps, each timed in Goals first
(section 7).

**9. Four Goals behaviours.**
*A leaf heading keeps its menu open.* On 2026-10-26 you chose that picking a row drills into that
heading and keeps the menu open, replacing close-on-select. For a heading with no children that
leaves "Inside … / No subsections here." on top of the heading you just went to. Closing on a leaf
reverses that choice for leaves only. I recommend it.
*Opening Goals on a phone focuses the editor*, so the keyboard takes half the screen. It was built
as an editing surface (the code says so, and a test pins it); you have since said you mostly scan
Goals (backlog UX-11). Opening in reading position costs one tap when you meant to type. I
recommend it.
*Links are styled but cannot be opened.* Openable links were raised in conversation on 2026-11-06
and nothing is recorded. Proposed: Ctrl/Cmd-click in the editor and a tap in a static card, for
http, https and mailto only, because card text arrives from other devices and nothing else may
become a link. The cost is a tap target inside a card that does not open the editor. I recommend
it.
*A heading sent to a day keeps its `#`* and renders as a 25 px title against 17 px on other cards.
Dropping the `#` changes a rule a test states and loses the level that UX-21 (return a card to
Goals) would use. I recommend keeping the text as written and drawing it at card-title size.

### The sidebar

**10. A list of keys and gestures, and the bare `t`.**
What you see: nothing in the app lists a shortcut or a gesture; Cmd-Shift-C, which sends a line to
Next, appears nowhere. What was decided: on 2026-10-23 you fixed the sidebar at four closed
sections. Proposed: a fifth closed section, "Keys and gestures", rendered from the bindings table
the code already has. It is reference, not a tutorial, and it adds one row to the resting sidebar.
I recommend it. Separately, plain `t` returns to today (PRD §4.5) from anywhere outside a field,
with no way to turn it off, which WCAG 2.1.4 does not allow. Choices: leave it and record the
failure; add one switch for single-key shortcuts inside that section, which is a setting, and you
have kept settings few; or replace it with Alt+T, which changes §4.5 and a test. I recommend the
switch if the section exists, and leaving `t` alone if it does not.

**11. A dot on the phone's menu button.**
What you see: an available update shows nowhere on a phone until the sidebar is opened. A failed
sync already puts a notice on the page after 30 seconds (1.9), so a dot would add to that only
after you hide the notice. What was decided: the decision journal says "Sync appears in the menu
and nowhere else", because offline is normal and "someone who wants to know goes and looks"; the
failure notice is a later exception. A dot would be a standing mark on the day view until the
update is applied or sync recovers, and it would never show for offline. I recommend it for an
available update only.

**19. Where the browser-storage line goes.**
What you see: a browser that has not granted persistent storage may clear the list, and the only
sign is "Local data: Best-effort" inside the closed Data section. What was decided: PRD §7.10 asks
for a prominent, persistent line naming the reason and the action, and says a warning that can
never clear is noise; your 2026-10-23 sidebar decision keeps only dates and an update notice
outside the four sections. The two meet here. Choices: one line under the day buttons, which is
what §7.10 describes and adds something to the resting sidebar until it clears; or a notice on the
closed Data row, as "Maintenance paused" does, which stays inside the sidebar decision and is less
prominent. Either clears on a grant, an export or a connected account. I recommend the Data-row
notice first, and the line only if you find you miss it. You confirm the wording either way.

### Account screens

**12. Account IDs in the chooser.**
What you see: each saved account shows a 43-character ID in 12 px type, two lines on a phone. What
was decided: a code comment keeps the full ID visible because shortened ones need not be unique;
nothing in the PRD or backlog records it. Proposed: the name and an 8-character short code, with
the full ID under Details. The cost: two accounts with the same name and the same eight characters
would look alike until Details is opened. I recommend it.

**13. Codes, the clipboard and password managers.**
What you see: setup says to save the unlock code "in your password manager or another safe place
outside this browser"; the field that asks for it at every open refuses password managers and
hides what you type, so each open is a paste by hand. The codes have no Copy button. What was
decided: for the unlock code, PRD §7.2 requires the factor to be held outside the copied-profile
exposure domain; for the recovery code, §7.6 leaves confirmation UX to the protocol review; a test
asserts a generated code is kept nowhere else in the page. Letting a manager fill the field makes
each open one tap, but a browser's built-in store sits inside the profile the lock protects, and
the page cannot tell which manager answers. Copy puts a secret on the system clipboard. These are
custody choices, not styling. I recommend a Show control on entry only, and leaving fill and Copy
to the protocol review.

**14. The shape of Connect devices, and how an invitation travels.**
What you see: one screen holds three jobs and about 1,000 px of text, and the backlog already
notes that reconnecting a browser and recovering after loss are not told apart. The invitation is
a 541-character link in a one-line field with only "Copy link" to carry it. What was decided:
principle 8 limits the security surface to three screens and asks each addition to name its
requirement; PRD §6.3 says nobody types an endpoint, a workspace identifier or a token, and
discovery follows from signing in; the entry "Recover with a saved recovery code" is in the
sequence you approved on 2026-10-09. Two questions. First, re-cutting the screen into three rows,
each with its own step, and extending the progress strip to them: it adds no authority, and
renaming the recovery row changes an approved entry and its tests. Second, the link: keep it and
add a QR code and the system share sheet, about a day and no protocol change; or let the new
device sign in with its passkey and find the pending invitation itself, which is what §6.3
describes and needs a protocol review. I recommend the three rows with the recovery row's wording
kept, the two carriers now, and the sign-in route noted in the backlog. Decide the rows after
recovery has been walked on a service with sessions on (6.10).

**18. What the Back button inside an account panel does.**
What you see: on the lock screen and on "Create your passkey", the Back button in the panel goes
to "Choose an account", not to the previous step; on two screens it sits beside another button
that goes to the same place. What was decided: on 2026-09-18 you approved 22 Back destinations
(`docs/account-preview-navigation.md`); these are rows 5 and 6, and finished steps are
deliberately not rerun. Those destinations and the browser's own Back stay. The in-panel button
reads as "previous step". Choices: hide it on screens where it leaves the flow, since each has a
named exit; relabel it "Accounts" there; or leave it. I recommend hiding it there.

### Layout and look

**15. How wide Today is beside Goals.**
What you see: on a tablet Today is about 300 px wide, 28 characters a line, beside a wider Goals.
What was decided: the PRD's drawings show Today wider; the code gives Goals 60%, and a layout test
from Phase 2 pins "Goals is wider than Today". No reason is recorded. Stage 7.1 gives Today a
floor of 22rem without changing the split. If you want Today equal or wider, the test changes
with it. I recommend leaving the split and taking the floor.

**16. The installed app's orientation and splash.**
Nothing is recorded on either. The manifest locks the installed app to portrait and uses the dark
colour for the splash in both schemes. A light splash flashes white for a dark-theme user, as the
dark one flashes black for a light-theme user now. On short screens, hiding the day peeks would
free 40 px and remove two of the four bands TRD §8.2 lists. I recommend removing the orientation
lock once 7.3 handles landscape, leaving the splash, and keeping the peeks.

**17. Whether to run the look comparison (backlog UX-03).**
Asked now: whether to spend up to two days on the 8.1 study. Nothing in the app changes until you
choose from it. It would show, side by side: today's look after stages 1 to 7; a softer direction
(a second paper tone under the cards, fewer outlines, radii one step rounder); Done receding by
colour (decision 1); card titles at weight 600 against 550; dark as warm paper against today's
blue-grey; and one wordmark on the account screens. I recommend running it after stage 3, when
the day view has its repairs.

## 7. How the work fits the project

- **Patches.** One verified patch per item or small group, cut into `patches/`, committed by the
  operator. Nothing in this plan is committed by an agent, and this document is itself
  uncommitted.
- **Size the process to the change.** Most stage 1 and 2 items are under half a day and touch one
  or two files; they do not need a builder each.
- **What can run side by side**, by file: overlays and focus (`App.tsx`, the overlay rules in
  `shell.css`); cards (`Card.tsx`, `Collection.tsx`, `cards.css`); the editor (`livePreview.ts`,
  `admittedEditor.ts`, `theme.ts`, `markdown.css`); account screens (`local-startup.css`,
  `account-setup.css`, `LocalApp.tsx`, `ProtectionFlow.tsx`, the `Account*` files); the sidebar
  (`Menu.tsx`, `SyncNotice.tsx`, the history files, after the unreleased branch lands). Stage 2
  touches `tokens.css` and `theme.css`, which everything reads, so it goes in before stages 3 to 7.
- **Check the decision journal first.** Many behaviours here were approved by date in
  `docs/decisions.md` and `docs/account-preview-navigation.md`, not only in the PRD and the
  backlog. The first draft of this plan missed several; the plan check found them. A builder reads
  the journal before changing a label, a destination or a message.
- **Constraints every item respects.** The static card and the editor stay identical
  (`test/geometry/cards.spec.ts`); nothing adds work to the keystroke path without a before and
  after run of `pnpm test:latency`. That suite types in the compose field and a card on a local
  list, not in Goals, so the four items that change the Goals editor (1.12, 4.2, 4.3, 4.12) also
  need a timing of 50 keys in the middle of a long Goals document, on an account of the operator's
  size with sync on: take the before run twice, and if the after run is slower by more than those
  two differ, the item stops. No other item waits on this; the bundle stays inside `scripts/check-budget.mjs`; components
  do not read the document during render (docs/codebase.md); CodeMirror's own surface is changed
  through `EditorView.theme`. Many tests find controls by exact name; [second-round.md](second-round.md)
  lists the names and assertions each fix must keep.
- **Tests that trip.** Every check named in section 5 is written to fail on today's build first.
  Narrow tests per patch; the full suite once before merge.
- **Not in this plan.** Typing and deletion speed on phones (UX-06, F-17), the Gboard quick-entry
  report (UX-13), the mobile formatting keys (UX-05), search and the command palette (Phase 4),
  subtree transfer (UX-10), import, printing. The first two cap how good the app feels whatever
  this plan does; they have their own work.

## 8. How we know it reached 9

**What ends the work.** One full re-review after stage 8: the screenshots retaken with
`review-kit/`, the nine dimensions and three lenses given to reviewers who have not seen the
earlier scores, the same anchors. Each dimension that scores under 9 gets one follow-up list from
its reviewer's findings. When that list is done the dimension is scored once more; whatever the
result, open findings are recorded and the work ends. If a decision in section 6 is declined and
its dimension stays under 9, that is recorded as the reason. After stage 3 there is one smaller
check, of the day view only, because it is the largest gain and the easiest to get wrong.

**What you do yourself, and when.** Emulation cannot show these.

Before stage 1, about ten minutes, because two items wait on the answer:

- In Firefox on your Mac, turn a real wheel and use the trackpad over Today. Pass: one notch or
  flick moves at most one day, and a short day does not change by accident (1.22).
- On an iPhone, if one is at hand: focus a sidebar field (does the page zoom?), and type at the
  foot of a long Goals with the keyboard up (is the line you type on visible?) (1.20).

After stage 8, once, about half an hour:

- Your Android phone with Gboard, in Chrome and installed: scroll Today from its top and bottom;
  pinch to zoom and back; swipe to the menu and to Goals; type in Goals with the keyboard up;
  record five things in a row. Pass: nothing sticks, jumps or hides the line being typed.
- An iPhone, in Safari and installed: scroll a long Today from its top (1.3); unlock a Done card
  and press Remove (1.4); open Goals and check the header and footer clear the notch and the home
  indicator (1.6). With no iPhone, these are recorded as checked in emulation only.
- A screen reader: I will write a numbered script of about 20 minutes for VoiceOver on the Mac,
  run after an automated accessibility scan has cleared what a tool can find.

Held backspace and typing speed are noted in that pass and do not hold the end open; they belong
to UX-06.

**What a builder scripts, not you.** A production build with its service worker: open cold while
offline, type, reload. The app left open across the day rollover, with Playwright's clock.

**Not yet looked at by anyone**, to be photographed with the kit before the stage that touches
them: History maintenance in every state (5.2); recovery on a service with network sessions on
(6.10); the Unfiled panel with real unfiled cards (3.16); dark theme at tablet and small-phone
widths.
