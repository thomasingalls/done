# Second round

2026-11-29. The first round made claims; this round tried to break them. Five skeptics each took a group
of the most consequential claims and reproduced them from scratch against the running app, without the
first reviewer's scripts, then checked each proposed change against the tests, the PRD and the code
constraints. A critic read all nine first-round reviews for duplicates, conflicting fixes, overreach and
gaps. Three further reviewers (other browsers, the two-device and recovery screens, heavy content) are in
[findings.md](findings.md).

**Result: 37 claims, 28 confirmed, 9 narrowed, none refuted.**

"Fix check" is the part a builder needs: what the proposed change must keep, and which test or recorded
decision it would otherwise break.

## Keyboard and focus

### K1 · Narrowed · `a11y-1` `responsive-3` `menu-2`

- As corrected: At 1000 and 412 wide the closed menu's 11 stops and the invisible scrim button are in
  the Tab order. Only below 768 does tabbing into closed Goals scroll .shell. The shift lasts until
  focus moves to a control outside the scrolled view: Shift+Tab into Today resets it; Enter on Close
  Goals or a click does not.
- Evidence: Scripts k1.mjs, k1b.mjs, k1c.mjs in
  scratch/agents/verify-K/.
  Chromium, fresh context, cards added, reload, Tab walk. At 1000x800 and 412x915 Tabs 1-11 land in
  #menu at x -256..-17 (four inside the opacity-0 date input); Tab 12 is button.scrim 'Close', full
  viewport, opacity 0, tabIndex 0. 1000: scrollLeft stayed 0 for 70 Tabs (Goals is a panel). 412: Tab 31
  entered closed Goals, scrollLeft 0 to 242, then 336; Today at x -336..76, data-goals closed. Shift+Tab
  back into Today reset it to 0. Enter on 'Close Goals' left 336; a click on Today left 242.
- Fix check: Simulated in the page: inert on the closed overlays gives 14 on-screen stops and scrollLeft
  0; overflow: clip alone still leaves 18 invisible stops, so use both and skip aria-hidden. No test
  pins this; the helpers in test/geometry/openApp.ts and workflow.spec.ts:10 open the menu first. Lift
  inert while dragging (workflow.spec.ts:104). Alone it removes keyboard access to the narrow Goals
  footer and sends Tab after Escape to the top of the page, so land it with K2 and K7's focus return
  (App.tsx:320).
- Still needs a device: TalkBack and VoiceOver swipe order into the closed panels; Android Chrome with a
  hardware keyboard; whether Safari and Firefox scroll the overflow:hidden shell on focus the same way.

### K2 · Narrowed · `a11y-3`

- As corrected: Tab indents and never leaves the Goals editor. The exits, none stated on screen, are
  Escape then Tab or Shift+Tab within two seconds, and Ctrl+M off macOS. In the open narrow overlay the
  footer cannot take focus; it is reachable only after Escape, inside the closed scrolled panel (K1).
  Cmd/Ctrl+Shift+C copies to Next without it.
- Evidence: k2.mjs, k8.mjs. 1440: 25 Tabs stayed in .cm-content and '# Work' gained 50 spaces. Escape
  then Tab reached the Copy/Move radio; Escape then Shift+Tab reached the crumb menu; Escape, 2.6 s, Tab
  indented again. With platform Win32, Ctrl+M then Tab left the editor; with MacIntel, Alt+Shift+M did
  not. No text or title in .goals mentions Esc. 412 overlay: 12 Tabs indented; Escape set data-goals
  closed with focus on body; the next Tab focused the radio inside the closed panel, scrollLeft 255.
  Meta+Shift+C in the open overlay added a Next card (0 to 1).
- Fix check: Tab indent is recorded (PRD line 669; TRD 5.4), so keep it. The hint and aria-description
  are safe. Two-stage Escape works if App.tsx:320 ignores the first Escape whose target is inside .goals
  .cm-editor, letting CodeMirror open its own two-second Tab window; an Escape binding in the editor
  keymap runs first and would suppress that window. No test pins Escape closing an overlay
  (workflow.spec.ts:101,147 swipe; breadcrumbs.spec.ts:125 still holds). Must land with K1's inert,
  which otherwise removes the only path.
- Still needs a device: A real Mac keyboard for Option+Shift+M (the code reading says it cannot match);
  Android with a hardware keyboard, where the Ctrl+M path applies; how a screen reader speaks the hint.

### K3 · Confirmed · `day-5` `a11y-5`

- As corrected: Confirmed. After keyboard Done, Later, Next, Tomorrow or Remove, focus is on body; in
  Chromium the next Tab still continues at the following card. Card actions, the grip and the day peeks
  show the browser ring, not the 2px accent ring. Done is Tab 15 with one Next card and 16 with two or
  more.
- Evidence: k3.mjs, 1440x900, fresh context, reload. First 'Move to Done' in Next: Tab 15 with one Next
  card, Tab 16 with two (the grip is 15); 11 earlier stops are menu controls, 2 are day peeks. Enter on
  Done, Later, Remove and Tomorrow, and Space on Next: activeElement BODY at 150 ms and at 1050 ms;
  Duplicate kept focus. The following Tab landed on the next card's surface. Focused action and grip:
  outline auto 1px rgb(0,95,204), dark rgb(153,200,255). Card surface and menu buttons: solid 2px
  rgb(180,85,42).
- Fix check: Ring: add :where(button):focus-visible to the reset layer so existing app-layer rings still
  win; .day-peek needs a negative offset because the viewport edge clips it. Do not render the grip
  after the actions: card-focus.spec.ts:99-100 expects Shift+Tab from the compose field to reach Remove.
  Refocus the next static surface only for keyboard clicks (event.detail 0) and never through
  autoFocusAt, which opens the editor (PRD lines 680-682). Letter keys are the owner's call.
- Still needs a device: Safari and Firefox: where Tab resumes after the focused button is removed.
  VoiceOver and TalkBack: what is spoken when the card moves.

### K4 · Confirmed · `gates-2`

- As corrected: Confirmed on five screens. On the two local screens focus is on body, and the lock field
  is two Tabs away, after Back. On the three account screens the field's autoFocus is overridden by the
  heading focus effect (AccountSetupApp.tsx:211-213), so focus sits on the h1 and one Tab reaches the
  field.
- Evidence: k4.mjs, k45.mjs, k4b.mjs; steps advanced with Enter; virtual passkey for the account.
  activeElement when each step appeared and 1.5 s later. Local 'Check your saved copy' (#protect-code):
  BODY. Lock screen 'Unlock your workspace' (#local-code): BODY after Lock workspace and after a cold
  reload; typing 'abc' entered nothing; Tab order is Back, then the field; after a wrong code, BODY.
  Account 'Check your saved unlock code', recovery 'Check your saved copy' and 'Unlock Alex's account'
  (#setup-code): h1#setup-title; typing entered nothing; one Tab reaches the field.
- Fix check: Works: skip heading.focus() on the three CodeEntry states; add autoFocus to CodeForm and
  #protect-code. No test pins heading focus or form markup. Keep the title announced with
  aria-describedby on the input. Do not add heading-focus effects to AccountEnrollmentApp keyed on
  polled state: device-enrollment/flow.spec.ts:730,771 and packaged-account/sessions.spec.ts:40 require
  the input to keep focus through polling.
- Still needs a device: iOS will not raise the keyboard for programmatic focus; Android will, and may
  cover the panel at 360x640; password-manager prompts on focus.

### K5 · Confirmed · `gates-3`

- As corrected: Confirmed for every .setup-primary button measured, in both themes: focused and
  unfocused look the same. Unfilled buttons and inputs on the same screens show a clear ring.
  .welcome-primary has the same rule by code only; the Welcome screen could not be reached in this
  build.
- Evidence: k45.mjs, k5b.mjs, ringdiff.py. Tabbed to .setup-primary on nine screens (sync intro, create
  passkey, try passkey, save and check recovery, two approvals, account unlock, chooser) in light and
  dark. Computed outline: solid 2px rgb(253,252,250), offset 3px (dark rgb(22,22,26)), the same value as
  color and as the panel. Screenshots focused against blurred: largest channel difference outside the
  button 1-2 of 255, a 1.01-1.02:1 contrast; zero inside. On the same screens the unfilled Back, 'Choose
  an account' and the name input show a ring at 14.5-16.8:1.
- Fix check: Works: var(--color-accent) gives 4.79:1 light and 5.95:1 dark against the panel.
  local-startup.css:39 is in @layer app and no unlayered outline rule in account-setup.css competes. It
  also recolours the unfilled buttons' rings; to leave those alone, set outline-color only on
  .setup-primary and .welcome-primary. No test reads outline.
- Still needs a device: Windows forced-colors mode only.

### K6 · Narrowed · `a11y-7`

- As corrected: The static card surface is a focusable div with aria-label and no role (AX role
  generic). The card editor has an empty accessible name. The Goals editor has no aria-label; Chromium
  names it from aria-placeholder with the long hint sentence, not 'Goals'.
- Evidence: k6.mjs: CDP Accessibility.getPartialAXTree and ariaSnapshot at 1440. Card surfaces: div,
  tabindex 0, aria-label, no role; AX role generic, name from aria-label ('Draft the **Q1 plan**
  outline' keeps the markdown); the snapshot shows 'article > text', no control. Card editor
  .cm-content: role textbox, name ''. Goals .cm-content: role textbox, no aria-label or aria-labelledby,
  but Chromium computes the name 'Your running list of tasks, projects...' from the aria-placeholder
  CodeMirror sets, even with text in the document.
- Fix check: contentAttributes aria-label is safe and outside the admission path. role=button is not:
  its children become presentational, so lines after the title and the task checkbox vanish for screen
  readers; Card.tsx:407-410 records why it is not a button. Safer: role=group with the label plus
  aria-describedby 'Press Enter to edit'. If labels lose markdown, check tests that match names by
  prefix (card-focus.spec.ts:90).
- Still needs a device: What VoiceOver, TalkBack and NVDA speak for the focusable generic div, and
  whether Safari and Firefox take a name from aria-placeholder.

### K7 · Confirmed · `a11y-2` `menu-12`

- As corrected: Confirmed. Focus stays on the covered trigger after a keyboard open. Escape leaves focus
  wherever it was: on the trigger if it never moved, otherwise on a control of the now off-screen menu.
  The first change in the date field closes the menu; later keystrokes keep navigating, including to
  years 0002, 0020 and 0202.
- Evidence: k7.mjs at 1000x800 and 412x915, identical results. Enter on the trigger (Tab 15): data-menu
  open, activeElement still the trigger, and elementFromPoint at its centre is the menu's date input.
  The next five Tabs went to Today controls under the scrim; reaching the menu took nine Shift+Tabs.
  Escape with focus on 'Install': menu closed, focus still on it at x -256..-17. ArrowUp in the date
  field: 29 Nov became 29 Dec and the menu closed. Typing 12252026: closed at the first digit; the day
  view passed through 0002-12-25, 0020-12-25 and 0202-12-25.
- Fix check: Deferring navigation to Enter or blur breaks date-picker.spec.ts:19-24 (Enter must open the
  picker) and :66-70 (fill navigates without blur); workflow.spec.ts:347-351 needs fill() to close the
  menu at 420. Safer: keep closing when no keydown preceded the change, close typed edits on blur,
  ignore years under 1000. If .plane is made inert, closeGoals (App.tsx:192-195) calls focus() on the
  trigger before React commits, which would silently fail; move focus after the commit.
- Still needs a device: iOS Safari fires change while the date wheels spin, so the menu may close under
  an open picker; Android's picker dialog. Both need the phones.

Found on the way:

- Typing a year into the menu date field sends the day view to 0002-12-25, 0020-12-25 and 0202-12-25 on
  the way, because every valid value navigates (src/ui/Menu.tsx:161-166).
- After a wrong code on the local lock screen the only signal is the h1 changing to 'Could not unlock':
  no role=alert is rendered and focus is on body (src/ui/LocalApp.tsx:389-409, message at :30-34).
- Alt+ArrowRight did nothing while focus was on the Goals Copy/Move radio, because any input counts as
  typing; after blur the same key opened Goals (src/ui/App.tsx:311-313).
- The menu date control takes four Tab stops whose screenshots are pixel-identical, and the field is
  opacity 0, so the segment being edited is never visible (src/styles/shell.css:772-778,
  src/ui/Menu.tsx:145-150).
- The compose field's only focus indicator is a 1px border change from #e0ddd6 to #d9a68b, 1.58:1
  against the resting border (src/styles/cards.css:331-334).
- The day peek buttons take the browser's default ring and its top edge is cut off by the viewport at
  y=0 (src/ui/DayPlane.tsx:127,134; no focus rule in shell.css).
- Card and action accessible names carry raw markdown, for example 'Move to Done: Draft the **Q1 plan**
  outline' (src/ui/Card.tsx:370,417,481).
- The Goals editor's Cmd/Ctrl+Shift+C shortcut, which copies the selected lines to Next, is not shown in
  any label, title or hint (src/ui/Goals.tsx:203-211, button title at :289).
- At 412 wide, Escape in the open Goals overlay drops focus to body and the next Tab lands on the
  Copy/Move radio inside the closed panel with .shell scrollLeft 255 (src/ui/App.tsx:320-323).

## Touch, WebKit and phones

### T1 · Narrowed · `responsive-1`

- As corrected: WebKit 26.5 rejects pan-down and pan-up, so .day-body computes touch-action none at its
  top and bottom. With those values a real touch drag on cards or blank space scrolls neither down from
  the top nor back up from the bottom; a drag starting on a compose textarea still scrolled. Reproduced
  in Chromium's touch pipeline, not on an iPhone.
- Evidence: Playwright WebKit 26.5, iPhone 14: CSS.supports pan-down and pan-up false; .day-body
  computed touch-action none at top and bottom (scrollHeight 2019, clientHeight 574), pan-y mid.
  Synthetic touch-type pointer drags at top: finger-up 240px gave no navigation, no preventDefault,
  scrollTop 0; finger-down changed day. WebKit cannot touch-pan (touchscreen has only tap; new Touch()
  throws). Chromium Pixel 7, real CDP touches, top/bottom forced to none: finger-up 420px at top
  scrollTop 0->0 (0->766 as shipped); finger-down at bottom 1270->1270. A drag starting on the compose
  textarea still scrolled (0->352).
- Fix check: Works: with the @supports block WebKit and Firefox compute pan-y at top and bottom;
  Chromium keeps pan-down, so test/geometry/workflow.spec.ts:193-209 still passes. Cost, measured: body
  drags at an edge no longer change day (header and peeks still do), which is what
  docs/codebase.md:74-86 describes. Also make verticalRoom (src/gestures/useGestures.ts:41) report no
  room for the day body on those engines, or the recognizer starts a day drag that pointercancel aborts.
  playwright.config.ts has no WebKit project.
- Still needs a device: An iPhone or iPad, in a Safari tab and installed, must confirm that a drag from
  the top of a long day does not scroll, whether a drag starting on a compose field does, and that the
  fallback scrolls with momentum. Firefox for Android needs the same check. Playwright WebKit on macOS
  cannot perform a touch pan.

### T2 · Confirmed · `a11y-6`

- As corrected: In Chromium touch emulation, pinch-zoom does nothing anywhere tested inside .shell
  (Today, cards, Goals, menu) because .shell is touch-action: pan-y and its scrollers are none or pan-*.
  The viewport meta allows zoom, and gate screens outside .shell do zoom. Not confirmed on iOS.
- Evidence: Chromium 151, Pixel 7, CDP Input.synthesizePinchGesture scaleFactor 2. Control page with the
  app's viewport meta: visualViewport.scale 1->2; same page with body touch-action pan-y 1->1; with
  pan-y pinch-zoom 1->2. App: 1->1 on the empty day body, a card (body at top and mid-scroll), Goals
  editor, Goals footer and menu; computed chain .shell=pan-y plus .day-body none/pan-down/pan-y,
  .cm-scroller pan-y, .menu pan-y. Gate screen /local/protect (outside .shell, all auto): 1->2 at three
  points. The day header could not be tested: the synthetic gesture no-ops near the top edge on the
  control page too.
- Fix check: Adding pinch-zoom works (injected: body and card 1->2) but breaks exact-value assertions in
  test/geometry/workflow.spec.ts:131,169,193,203,209. Incomplete as written: at 2x, one-finger drags
  still opened Goals and the menu and never moved the visual viewport (offset stayed 100,300). Better:
  while visualViewport.scale > 1, pass enabled:false to useGestures and set touch-action auto on the
  shell; restore at scale 1. pan-down pinch-zoom is invalid in WebKit and Firefox, so the T1 fallback
  must be pan-y pinch-zoom.
- Still needs a device: iOS Safari and Android Chrome on hardware: that pinch is blocked today, that the
  fix zooms, how two fingers landing one after the other interact with the recognizer (the synthetic
  pinch lands both at once), and whether an installed app has any other zoom route.

### T3 · Confirmed · `responsive-4`

- As corrected: The Goals overlay, the menu overlay and the Unfiled panel span the full viewport. With
  insets of top 59 and bottom 34, the Goals header and destination buttons, the menu's first rows and
  the Unfiled header lie inside the insets. In landscape the side insets are ignored too. The menu's
  last control stayed above the bottom inset.
- Evidence: Chromium, 412x915, Emulation.setSafeAreaInsetsOverride top 59, bottom 34: .plane y 59-881;
  Goals overlay y 0-915 with header y 0-48 and Next/Scheduled/Done y 871-903; menu y 0-915 with first
  row from y 16; Unfiled panel y 0-915 with header y 0-48. The menu's lowest control with all sections
  open ended at y 875, above the bottom inset. Landscape 667x375, side insets 47: Goals Close x 607-655
  and the '...' button x 621-655, inside the right inset (from x 620). At 915x412 (medium) the menu
  overlay starts at x 0 with content from x 16, inside the 59px left inset.
- Fix check: Padding fixes header and footer (injected: header y 59-107, footer ends 881) but breaks the
  outline: .goals-outline (src/styles/shell.css:619-623) is absolute at var(--header-height) and then
  opens at y 48-159 over the header; add the inset to its inset-block-start. Put the menu calc in the
  overlay rule (shell.css:194-202) only, or wide double-pads. Add inline insets for landscape. Geometry
  tests run with zero insets, so none break. The status-bar style change is separate and device-only;
  nothing is recorded in PRD or backlog.
- Still needs a device: Real inset values and appearance in an installed iOS app with black-translucent,
  Safari landscape on a notched iPhone, and Android Chrome edge-to-edge. The measurement used Chromium's
  inset override, not a device.

### T4 · Narrowed · `goals-4`

- As corrected: Revealing syntax on the caret line rewraps any line that the extra characters push past
  a wrap point, at every width. It is common at phone width (27 to 54 or 82 px) and at 1440 happens only
  on long lines, mainly with links (54 to 82 px). Row height does not change.
- Evidence: Chromium; caret placed on each of 13 lines through the editor view, heights compared with
  the caret parked on an empty last line. Pixel 7 (303px column): task with bold 27.19->54.38, link line
  27.19->81.56, bold paragraph 81.56->108.75, link paragraph 81.56->135.94; the following line moves
  27.19 or 54.38. At 360 wide a short link line goes 27.19->54.38. At 1440 (608px column) short lines
  change 0, but a two-row paragraph containing a link goes 54.38->81.56 and the next line moves 27.19.
  Height per row never changes.
- Fix check: Span-scoped reveal would remove most cases but contradicts docs/PRD.md:661, TRD §5.2 step 3
  and test/livePreview.test.ts:15 ('reveals every syntax character on the cursor line').
  test/geometry/lineHeight.spec.ts:10-12 already records wrapping changes as legitimate and outside the
  test. livePreview.ts is shared with cards, so re-run test/geometry/cards.spec.ts pixel identity.
  Smaller step: keep line-scoped marks and reveal a link's URL only when the selection is inside that
  link; that removes the 54 px jumps.
- Still needs a device: Real phone fonts and widths change which lines sit near a wrap point. The caret
  was placed programmatically, so tap-to-place with the soft keyboard open was not exercised.

### T5 · Confirmed · `feedback-5`

- As corrected: On a phone, a successful Copy from Goals shows no message, count or announcement. The
  Goals panel's text is unchanged; the only pixel changes are the pressed button's hover border and a
  dimmed 63px sliver of the new card beside the overlay. A second tap adds a second identical card.
- Evidence: Chromium Pixel 7, taps. Caret on a Goals line, Copy mode, tap Scheduled: Scheduled cards
  0->1; .goals innerText identical; no role=status or aria-live text change; mode and buttons unchanged.
  Pixel diff before/after: only the pressed button's hover border and, in the 76px strip of Today left
  of the overlay, a dimmed 63px sliver of the new card. Second tap: cards 1->2, both 'Fix the bathroom
  fan'. src/ui/Goals.tsx:140-146 sets a message only on failure. At 1440 by keyboard, after Enter on
  Scheduled document.activeElement is BODY.
- Fix check: Workable with changes. 'Next' is 52px wide and cannot show 'Copied 1' at a fixed width.
  Tests find these buttons by exact name (test/geometry/cards.spec.ts:155-171,
  card-context.spec.ts:38-43). The status paragraph (Goals.tsx:313) mounts only when it has text, so
  announcements are unreliable. Simpler: keep it mounted and show 'Copied 1 to Scheduled' there; it is
  absolutely positioned above the footer (shell.css:1203), so nothing moves. Ignore repeats only while
  the selection is unchanged. Footer placement (UX-08, UX-20) is untouched.
- Still needs a device: On a real phone the soft keyboard is open while the caret is in Goals. Whether
  tapping a destination closes it (focus drops to body) and moves the footer could not be observed in
  emulation.

### T6 · Confirmed · `responsive-2`

- As corrected: Today is 307px at 768 and 301px at 1024 (card text about 27 to 28 characters), narrower
  than at 767 or 1023, and Goals is wider at every width where both show. That proportion is pinned by
  test/geometry/layout.spec.ts:120, although the PRD diagrams draw Today wider.
- Evidence: Chromium, mouse, 900 high, one long Scheduled card. Today column: 767 wide 767px; 768 307px;
  1023 409px; 1024 301px; 1280 403px; 1440 467px; 2560 915px. Card text width 219px (about 28
  characters) at 768 and 213px (about 27) at 1024; with touch 203 and 197px. Goals at 768, 1024, 1280,
  1440, 2560: 461, 451, 605, 701, 1373px, wider than Today at all 12 widths measured from 768 to 2560.
  Computed columns follow 2fr:3fr (src/styles/shell.css:1353-1361).
- Fix check: The 1fr:1fr columns fail test/geometry/layout.spec.ts:120-132 'Goals is wider than Today
  whenever the two are panels' (450=450 at 900, 504=504 at 1280) and, without the breakpoint move,
  overflow at 1024 (Goals right edge 1040). Safer: keep 2fr:3fr and floor Today: minmax(22rem,2fr)
  minmax(14rem,3fr) at medium, var(--menu-width) minmax(22rem,2fr) minmax(24rem,3fr) at wide. Measured:
  Today 352 at 768 and 1024, Goals still wider, no overflow. Which panel is wider is the owner's call.
- Still needs a device: iPad Safari's actual viewport widths in portrait, landscape and split view
  decide which of these steps a person meets.

### T7 · Confirmed · `a11y-8`

- As corrected: A tap, click or stationary press on a card's grip does nothing. Reordering by pointer
  needs a drag on the grip, or hold-then-drag on touch; arrow keys on the focused grip are the only
  route without dragging. docs/PRD.md:425 lists exactly these routes.
- Evidence: Chromium, three Scheduled cards. Pixel 7: a CDP touch tap on the 44x44 grip, then a
  Playwright tap: order unchanged, no menu or dialog added, nothing expanded, activeElement BODY; a 700
  ms stationary press: unchanged. 1440 mouse: two clicks on the 28x28 grip: unchanged. Controls:
  dragging the grip past the next card reordered (charlie,bravo,alpha -> bravo,charlie,alpha) with touch
  and with mouse; ArrowDown on the focused grip reordered and kept focus on it. The card's actions list
  has no move-up or move-down. src/ui/Card.tsx:445 cancels the click.
- Fix check: Feasible: moveBy exists (src/ui/useCardReorder.ts:231). Hook the menu in onReorderPointerUp
  when the pointer did not move, because pointerdown already starts and captures a drag and onClick is
  cancelled (Card.tsx:273-298, 445). Keep the menu out of flow so test/geometry/card-controls.spec.ts
  insets hold; reorder.spec.ts has no stationary-grip case to break. Moving the grip in the DOM is
  CSS-safe (explicit grid columns, cards.css:225-248). It adds to docs/PRD.md:425 and does not
  contradict it.
- Still needs a device: Once a tap menu exists, a real finger should confirm that a quick tap with
  slight jitter is not read as a drag.

Found on the way:

- Firefox 153 also rejects touch-action pan-down and pan-up, so .day-body computes none at its top and
  bottom there too and the T1 dead scroll is not WebKit-only (src/styles/shell.css:577-587).
- With the values WebKit and Firefox compute, a long day also cannot be scrolled back up by touch from
  its bottom: Chromium real-touch run scrollTop 1270 -> 1270 (src/styles/shell.css:585-587).
- After activating a Goals destination button by keyboard, focus falls to body, because the pressed
  button is disabled while the transfer is pending (src/ui/Goals.tsx:88 and src/ui/Goals.tsx:296).
- docs/codebase.md:74-86 says the day body keeps plain native scrolling and vertical navigation runs
  only from the header and peeks, which no longer matches the directional touch-action rules at
  src/styles/shell.css:570-587.
- In landscape with side insets (667x375, right inset 47) the Goals overlay's Close and '...' buttons
  sit inside the right inset, and the menu overlay's content starts inside the left inset
  (src/styles/shell.css:194-212).
- Goals destination buttons keep their :hover border after a touch tap because the hover rule is
  unconditional (src/styles/shell.css:1245).

## Status and feedback

### S1 · Confirmed · `menu-1`

- As corrected: After 30 s of failed sync while the browser still reports online, a fixed notice
  appears. On a 412 px phone it covers the Goals transfer footer, the Scheduled field and card actions,
  has no close control and prints reason codes. It leaves by itself when sync recovers (26 s after
  unblocking). An offline browser gets a top banner instead.
- Evidence: Scripts and screenshots:
  scratch/agents/verify-S/.
  acct.mjs built a connected account with a virtual passkey, then aborted every /account/* request
  (navigator.onLine stayed true). The notice appeared after 31.2 s (Pixel 7) and 31.1 s (1440). Pixel 7:
  380x336 px at y=487, 37% of the viewport, z-index 100. elementFromPoint at the centres of Goals Next,
  Scheduled, Done and '…' returned the notice; on Today it covered the Scheduled field, Add and six card
  controls. No close control; Escape and a tap elsewhere left it. Codes: send:unreachable,
  receive:network-unavailable. Its 40vh cap clipped 'Retry receiving'. Set offline, it never appeared in
  50 s.
- Fix check: Removing the floating notice or the code breaks
  test/packaged-account/sync-status.spec.ts:36-45 (position fixed, 'receive:integrity', Retry inside
  it), sync-login.spec.ts:28-36 ('Reconnect sync' inside it), test/syncNotice.test.tsx:146-178 and :487,
  and test/inbound-native/group-cut.spec.ts:70. Safer: keep .sync-notice fixed with the same text in the
  DOM, show one sentence and Retry, move times and code into a closed details, add 'Hide until this
  changes', and keep it off the bottom edge on narrow screens.
- Still needs a device: Whether a real phone still reports online when the service is unreachable
  (captive portal, outage), which decides how often this shows; placement with the on-screen keyboard
  open and with a home-indicator inset. I used Chromium emulation only.

### S2 · Confirmed · `feedback-1`

- As corrected: Compose's 'Waiting to save…' and the editors' .admission-status sit in the flow with no
  CSS rule. While shown, the compose field loses 137 px and Add moves left; Goals text drops 27 to 54
  px; an open card grows 54 px. It reaches frames in Firefox at normal speed and in Chromium on slower
  keystrokes, and stays whenever storage stalls.
- Evidence: s2b.mjs made storage refuse writes with the fault the repo's own tests use; nothing was
  injected into the DOM. Compose at 1440: field 376.7 to 239.9 px, Add 136.8 px left, row 49.2 to 76.4.
  Pixel 7: field 329.5 to 192.7. Goals first line 64 to 91.2 px (1440) and 118.4 (Pixel 7); an open card
  82.4 to 136.8. Status: position static, 17 px, buttons with 0 border and padding. At normal speed
  (s2x.mjs) Firefox had the narrowed compose on a frame in 10 of 10 submissions; Chromium Pixel 7
  shifted the Goals line on 2 frames in 82 keys, 19 frames at 6x CPU. Chromium and WebKit compose: 0
  frames.
- Fix check: I injected the reviewer's CSS into my page only: compose field, Add and row did not move
  and the status fits the 24 px gap above the next heading; the Goals line stayed at 64; the card stayed
  82.4 px with static and editing lines identical. Keep it CSS-only:
  test/admittedEditorProjection.test.ts:205-212 and test/geometry/cut.spec.ts:200 read the status text,
  and test/workspaceUiStatus.test.tsx:104 pins immediate wording. Add position:relative to .editor-host
  (shell.css:609) and .card-surface.
- Still needs a device: How often a phone's storage write outlasts a frame, which sets how often people
  see this; iOS Safari; whether a status pinned to the editor's lower edge is hidden by the on-screen
  keyboard.

### S3 · Confirmed · `feedback-4`

- As corrected: The .workspace-status box is exactly half the viewport wide in Chromium, WebKit and
  Firefox. On a phone it covers card actions and the Scheduled field, stays until dismissed or the next
  action, and uses one sentence about destinations and frozen days for every refused action, including
  an empty name.
- Evidence: local.mjs: with one Next slot free, two Next clicks in one task raised the notice. Pixel 7:
  206x193 px on a 412 px screen (0.50), five lines of 17 px text, radius 0, Dismiss 59x27 px with no
  border or padding; it lay over eight card actions, two cards and the Scheduled field. 1440: 720x84 px.
  Present after 7 s, gone after the next action. The same sentence appeared for a full Next, an empty
  Name and an empty Device (s4.mjs). s3fix.mjs: WebKit iPhone 13 195 of 390 px, Firefox 206 of 412.
- Fix check: Injected the reviewer's rule: 388x92 px and centred in all three engines. The rule at
  src/styles/local-startup.css:249 is outside @layer app, so edit it in place; a new layered rule loses
  to it. No test measures the box. test/local-app/editor.spec.ts:51-78 and
  test/geometry/cut.spec.ts:174-204 find 'Retry storage' and 'Discard pending input' inside it by name,
  so keep those. No test pins the refusal sentence, so per-command wording at workspaceUi.tsx:161 is
  free.
- Still needs a device: Overlap with the home-indicator inset and the on-screen keyboard. A full-Next
  refusal needed two presses in one task; the only single-press route I found is Save preferences with
  an empty field.

### S4 · Confirmed · `menu-6` `feedback-14`

- As corrected: 'Save preferences' reports 'Preferences saved.' when nothing changed and keeps showing
  it over later unsaved edits. Saving an empty Name or Device shows the frozen-day sentence in the
  page-level bar, away from the field, with nothing marked on the field.
- Evidence: s4.mjs at 1440 and Pixel 7. Save with no edits: 'Preferences saved.' appears and the Editor
  heading moves 31.5 px. Typing 'Somebody Else' without saving: the line still says 'Preferences saved.'
  and the User row says 'You'; after reload the name is 'You'. Empty Name, Save: no inline alert, no
  required or aria-invalid; a fixed bar outside the menu reads 'That action could not be applied. Check
  the destination and whether the day is frozen.' (720 px wide at y=804 with the field at y=384; 206 px
  wide over the menu on the phone). An empty Device gives the same bar.
- Fix check: Clearing saved on each edit and a local 'Enter a name' through feedback:'local' are safe.
  Do not rename the button: test/geometry/workflow.spec.ts:303,322,394, sidebar-polish.spec.ts:32,83,
  test/first-device-setup/setup.spec.ts:498,675,720,1103, packaged-account/welcome.spec.ts:86 and
  device-list.spec.ts:113 find 'Save preferences' by name. sidebar-polish.spec.ts:84 expects the
  section's one status to read exactly 'Preferences saved.', so reuse that element. Each of those tests
  edits a field first, so disabling Save until something differs passes.
- Still needs a device: None needed. I ran it on a local list; the connected-account menu uses the same
  form and I did not repeat it there.

### S5 · Narrowed · `day-2` `feedback-3`

- As corrected: After Remove there is no acknowledgement and no undo control on the day view, and
  Cmd/Ctrl+Z outside an editor does not undo it. Workspace undo is in Menu, Data and the Goals '…' menu,
  and also on Cmd/Ctrl+Z whenever the caret is in Goals or an open card.
- Evidence: local.mjs and s5b.mjs, 1440 and Pixel 7. Remove: cards 3 to 2, no node added, no status
  text, focus on body, the next card's Remove under the pointer 150 ms later; the only Undo in the DOM
  was inside the closed Data section. Meta+Z and Control+Z on body: count unchanged, focus jumped into
  the Scheduled compose field. Meta+Z with the caret in Goals, and in an open card, restored the removed
  card. Goals '…' Undo and Menu, Data, Undo each restored it: 2 presses at 1440, 3 taps on the phone.
- Fix check: A Cmd/Ctrl+Z branch in src/ui/App.tsx before line 325 matches admittedEditor.ts:73, breaks
  no test, and must preventDefault and skip inputs and textareas. A 'Removed · Undo' line calling
  execute({kind:'undo'}) undoes the latest action, not this removal: show it only while snapshot.undo is
  unchanged. docs/PRD.md:441-447 records where Undo lives, so that line is the owner's decision.
  .card-action-danger (cards.css:304) has only a hover rule, so applying it changes nothing at rest.
- Still needs a device: Whether a real finger's second tap lands on the next card's Remove after the
  list closes up; Cmd+Z from a hardware keyboard on iPadOS and in Safari, where the focus jump may
  differ.

### S6 · Confirmed · `feedback-7`

- As corrected: Both stale-banner bulk actions run on one press with no confirmation and are outside
  undo by recorded decision; the next Undo removes the person's last earlier action instead. Further
  Undo presses can do nothing visible. The buttons are 24 px tall on a phone.
- Evidence: s6.mjs at 1440: two cards put in Next on yesterday, then one Done entry today. Banner: '2
  unfinished Next items in Yesterday, freezing in 2 days.' One click on 'To master': no dialog, banner
  gone, Goals gained two '- [ ]' lines, the Next section moved up 58.6 px. Undo then removed the
  unrelated Done entry (1 to 0) and left the Goals lines. 'Scheduled today' behaved the same. Undo
  presses 2 and 3 changed nothing visible. On Pixel 7 (s6phone.mjs) the three banner buttons measured
  109x24, 72x24 and 47x24 px.
- Fix check: Keep bulk out of undo: docs/PRD.md:948-950, docs/TRD.md:2339 and
  test/workspaceAdmission.test.ts:908 require it. A confirm step inside src/ui/StaleBanner.tsx and the
  label 'To Goals' break no test; no spec names 'To master' or 'Scheduled today'. The confirm does not
  cure the later Undo presses that do nothing. Give the buttons the 2.75rem touch height, which
  cards.css:298-301 scopes to .card only.
- Still needs a device: Accidental taps on 24 px buttons need a real finger. The undo sequence was run
  at 1440 only.

### S7 · Confirmed · `day-3`

- As corrected: With three cards in Next, every Next action on Scheduled and unlocked Done cards is a
  disabled button still titled 'Move to Next'; pressing it changes nothing and says nothing. The only
  cue is the 3/3 count turning accent-coloured.
- Evidence: local.mjs, 1440 and Pixel 7, three cards in Next. A Scheduled card's Next: disabled=true, no
  aria-disabled or aria-describedby, title still 'Move to Next', 11 px text at opacity 0.4. The day's
  text has no word of explanation; the only sign is '3/3' in rgb(180,85,42) with aria-label '3 of 3'. A
  mouse click at its centre (1440) and a touchscreen tap (Pixel 7) added no node, no status or alert
  text, and left the counts unchanged. An unlocked Done card's Next is disabled the same way.
- Fix check: Do not change the accessible name when full: test/geometry/task-ux.spec.ts:68-70 finds
  'Move to Next: …' by exact name and expects toBeDisabled. aria-disabled passes that check, but
  cards.css:260-269 keys hover and opacity on :disabled and onClick must then refuse. Simpler: keep
  disabled, change only title, and add aria-describedby to a visible 'Full' beside the count in
  Collection.tsx:204, as a sibling, because test/geometry/cards.spec.ts:166 expects .collection-count to
  read exactly '3/3'.
- Still needs a device: Whether a phone screen reader announces the disabled button and any added
  description; title text never shows on touch.

### S8 · Narrowed · `menu-3`

- As corrected: The four section headers read the same when sync is healthy, failing or offline, and
  nothing outside the opened Sync section confirms that writing has synced. Failure is shown outside it
  only by the floating notice after 30 s online, and offline by a top banner.
- Evidence: acct.mjs on a connected account. Summary texts were ['Account','Sync','Data','Install'] when
  healthy, at 10 s and 20 s of failure, after the notice, and offline; no .sync-dot element exists; the
  menu trigger and day header did not change. Outside the Sync section: nothing when healthy and nothing
  for the first 30 s of failure; after 31 s the floating notice; with the context offline a top banner
  'Offline. Saved workspaces remain available; sync resumes when connected.' that pushed the shell down
  53.75 px. Opened, Sync read 'Sending: idle | Last accepted upload: 9:59:23 PM' and, failing, 'Sending:
  retrying'.
- Fix check: A Sync-row notice for the failing state follows the recorded Data precedent ('Maintenance
  paused', docs/PRD.md sidebar section) and can reuse syncNeedsAttention. Routine labels break things:
  test/geometry/workflow.spec.ts:373 expects summaries to read exactly Account, Sync, Data, Install on a
  local list, so 'This browser only' fails it. A dot on the menu trigger conflicts with
  shell.css:1055-1058 and docs/PRD.md:300; that is the owner's call. Subscribe in a child component, not
  Menu, and widen MenuSection's notice from string.
- Still needs a device: Whether the top offline banner and its 54 px shift appear on a real phone when
  signal drops, and how quickly navigator.onLine changes there.

Found on the way:

- When storage refuses a write, the same sentence and the same two buttons show twice, at the top of the
  editor and in the page-level bar (src/editor/admittedEditor.ts:38, src/ui/workspaceUi.tsx:341).
- The editor status is inserted above the editor inside an overflow-hidden, full-height host, so while
  it shows the last 27 to 54 px of Goals are cut off (src/editor/admittedEditor.ts:39,
  src/styles/shell.css:609).
- The page-level 'Input is waiting to be saved.' bar flashed during ordinary Goals typing, 5 insertions
  and 13 frames in 59 keys at 6x CPU on 1440 (src/ui/workspaceUi.tsx:340; related to backlog
  BANNER-NOT-INPUT).
- Cmd/Ctrl+Z with focus on the page body undoes nothing and moves focus into the 'What's scheduled?'
  field in Chromium (src/ui/App.tsx:325).
- After Save preferences with a real change, focus falls to body because the focused button is disabled
  while saving (src/ui/Menu.tsx:272).
- After a stale-banner bulk action, two of the next four Undo presses changed nothing visible and gave
  no message (src/ui/StaleBanner.tsx:64).
- The stale banner's buttons are 24 px tall with 11 px text on a Pixel 7 profile, because the 2.75rem
  touch size is scoped to .card (src/styles/cards.css:298, src/ui/StaleBanner.tsx:45).
- The sync notice's 40vh cap cuts off its own 'Retry receiving' button at 412x839 and at 1440x900 when
  both lanes fail (src/styles/shell.css:1401).
- Going offline inserts a two-line banner above the app that pushes the whole shell down 53.75 px at 412
  px wide, against PRD principle 3's 'no reconnecting banner' (src/ui/AccountPreview.tsx:229,
  docs/PRD.md:300).
- In Firefox at 1440 the compose field visibly narrows for a frame on every submission at normal speed,
  10 of 10 (src/ui/Compose.tsx:86).

## Motion, layout and CSS

### M1 · Narrowed · `feedback-6`

- As corrected: With reduced motion on a device with no fine pointer, at any width, Chromium and Firefox
  open Today 20 px low until the first tap or day change; WebKit shows it only after going back a day.
  Every day change shows the incoming day dimmed and inert for about 200 ms.
- Evidence: Scripts and screenshots:
  scratch/agents/verify-M/
  (m1-rest, m1-seq, m1-tap, m12-daychange). With reducedMotion reduce, Chromium Pixel 7, 412x915 touch,
  360x640 touch, 1000x800 touch and Firefox touch: active day top 40, bottom gap 0 (20/20 without);
  scrollTop 787 against step 807. Same widths with a mouse, and desktop: 20/20. WebKit iPhone 13: 20/20
  at load, 40/0 after Alt+ArrowUp. Unchanged after 5 s idle; one tap in the day clears it. Pixel 7
  swipe: incoming day at its final position, opacity 0.45, inert, from 18 to 218 ms; swap at 229 ms. 280
  of 280 elements compute a non-zero transition-duration.
- Fix check: 0s works: with reset.css patched in the page only, Chromium, Firefox and WebKit rest at
  20/20 through load, back, forward and `t`. No transitionend listener exists in src;
  sidebar-polish.spec.ts is the only spec using reduce and does not depend on 1 ms. The 220 ms dim needs
  SNAP_MS (App.tsx:46) read from matchMedia inside afterSettlement and the Goals focus timer (233 ms
  measured), as App.tsx:164 already does in a callback. Safer still: DayPlane.tsx:68 should not derive
  the step from offsetTop.
- Still needs a device: Android Chrome with Remove animations and iOS Safari with Reduce Motion: the
  offset at open and the back-then-forward sequence. WebKit emulation differed from Chromium at load, so
  iOS needs hardware. An installed PWA was not tested.

### M2 · Confirmed · `feedback-9`

- As corrected: A day reached by swipe or Alt+Arrow is drawn at opacity 0.45 and inert during the drag
  and the whole 220 ms slide; it becomes 1 on the first frame after the date swap, about 228 ms after
  the release or key.
- Evidence: m12-daychange.mjs, sampled on animation frames, no reduced motion. Desktop Alt+ArrowDown:
  track translate eases 868 to 0 px over 215 ms; the incoming day reads opacity 0.45 and inert in every
  frame; the first frame at 1 is t=227 ms, after data-settling turns false and the dates swap. Pixel 7,
  CDP touch drag on the header: 0.45 during the held drag and the whole release slide; 1 at 228 ms. The
  outgoing day stays at 1. Peek click and header Today: already swapped at the first sampled frame, 0
  running animations.
- Fix check: A `data-incoming` attribute from the sign of `shift` (DayPlane.tsx:152) with opacity 1
  would work; it derives from props only and leaves the recognizer alone. Keep the resting 0.45:
  PRD.md:567 specifies faded, dimmed peeks. No test pins 0.45 or the timing (layout.spec.ts:227-250
  polls the title). Routing peeks through step(±1) needs a new prop; wheel navigation (DayPlane.tsx:90)
  must stay on goTo because the scroll has already moved.
- Still needs a device: How visible the pop is under a real finger at 60 and 120 Hz; emulated touch has
  no inertia and headless frames ran at about 120 Hz.

### M3 · Confirmed · `visual-1` `menu-14` `responsive-14`

- As corrected: Closed panels keep a 40 px shadow whose visible part is a gradient about 30 px wide: on
  the left edge at every width (.unfiled-panel, plus .menu below wide) and on the right edge at narrow
  only (.goals). At wide the right edge is clean.
- Evidence: m3-shadow.mjs and m3-diff.py: screenshots as-is and with `box-shadow:none` injected per
  panel in the page. 1440 light: only .unfiled-panel (box -400..0) changes pixels; x=0 is 225,223,219
  against 244,242,238; band of 4 or more levels is 28 px, any difference 42 px; right edge unchanged.
  1440 dark: 39 px band, 24 levels. 1000 wide: .menu and .unfiled-panel, 36 levels at x=0. Pixel 7
  light: left 39 levels (menu plus unfiled), right 26 levels (.goals at 412..748), bands 28 to 34 px;
  dark 34 to 40 px.
- Fix check: The `[data-...='closed'] { box-shadow: none }` rule clears the rest state, but sampled on
  close the shadow is gone at t=3 ms while 272 px of menu is still on screen. Adding `transition:
  box-shadow var(--duration-snap) var(--ease-snap)` to the three panels fades it with the slide
  (m3-fix.mjs). Place the rule after shell.css:194-212, which has equal specificity. No test or PRD line
  covers shadows. Scaling alpha by progress needs the token split in theme.css:32 and 57.
- Still needs a device: Perceptibility on an OLED phone in dark mode and under rounded display corners;
  pixel values are from headless Chromium only.

### M4 · Confirmed · `visual-14`

- As corrected: account-setup.css is unlayered, so its `.account-identity` rule (12px, margin 12px 0
  24px) beats the layered `.menu .account-identity` (13px, margin 0) in a connected account's menu. That
  is the only selector in shell.css it collides with.
- Evidence: m7-gates.mjs created a synced account with a virtual passkey at 360x640 and 1440x900, then
  opened Menu, Account. `.menu .account-identity` computes font-size 12px and margin 12px 0 24px; the
  layered rule at shell.css:991-995 asks for 13px and margin 0, and only its min-inline-size applies.
  Neighbouring .menu-row and .menu-note are 13px. The gap to the next block is 40 px against the
  section's 16 px. account-setup.css has no @layer and is imported apart from index.css
  (src/main.tsx:12).
- Fix check: Wrapping the file in `@layer app` works if it stays last in that layer:
  `.account-choice-section h2`, its `> p`, and `.setup-explanation p` tie at (0,1,1) with
  `.local-startup h2` and `p` (local-startup.css:20-26) and win only by order. `.setup-panel
  .setup-primary` and `.account-picker-row` win on specificity. No test references these classes.
  Smallest alternative: move the three declarations from shell.css:991 into account-setup.css.

### M5 · Narrowed · `visual-10` `visual-6`

- As corrected: 67 font-size declarations use 21 distinct written values (15 fixed sizes, the rest
  relative or inherited) and one size token. The shell has about 18 button classes that render as 13
  distinct treatments at 1440, 10 ignoring disabled states; the gate screens walked show 4, about 7 by
  rule with Welcome.
- Evidence: m5-source.py over src/styles/*.css and theme.ts: 67 font-size declarations, 21 distinct
  values as written, 3 through var(--font-size), the only size token. The 21 include inherit, 1em, three
  em heading sizes and one clamp; 15 are fixed sizes from 11 to 28.8 px. m5-live.mjs at 1440, populated,
  all menu sections open: 57 controls, 16 computed signatures; 13 without the scrim, peeks and
  current-day variant; 10 without the three disabled variants. Source: 21 button class strings in shell
  components, 18 visible. Gates: 4 computed signatures over 13 screens, 8 class strings.
- Fix check: Size tokens are safe for cards: both renders read var(--font-size) and one shared title
  rule (cards.css:215-219), checked by test/geometry/cards.spec.ts and card-context.spec.ts:170-186.
  Changing the 0.875rem and 0.8125rem menu text must pass sidebar-polish.spec.ts (labels fit at 280 px
  and a 32 px root). 550 to 600 rewraps titles the same in both renders. Editor sizes must stay in
  theme.ts as var(--token), per codebase.md:53-63.
- Still needs a device: Whether weights 550 and 650 render differently on Android and Windows system
  fonts; only macOS headless Chromium was measured.

### M6 · Confirmed · `responsive-7`

- As corrected: At 2560 wide, card lines run to about 100 to 107 characters (819 px) and the Goals
  header and footer start 370 to 375 px left of the centred 640 px text column. Card lines pass 90
  characters only above about 2240 px, and again near 767 px in the narrow layout.
- Evidence: m6-wide.mjs at 2560x1440: Today 915 px, card text 819 px; a 406-character card wraps to 4
  lines, 107 characters on the first, about 102 on average. Goals column 1373 px, .cm-content max-width
  640px and centred, 383 px empty each side; the breadcrumb starts 375 px and the footer buttons 370 px
  left of the text. At 1920: 73 characters, offset 178. At 1440: 44 characters, offset 34. At 767
  (narrow layout): 89 characters on the first line. Screenshot m6-2560.png viewed.
- Fix check: The padding formula matches the measured text edge ((1373-640)/2+16 = 382.5) and restores
  the intent written at shell.css:411; a classic scrollbar in .cm-scroller would shift the text by half
  its width. Capping `.day-body > *` leaves card geometry tests alone, since both renders share
  .card-surface. A 46rem cap cannot go inside `minmax(0, 2fr)`; use `min(46rem, calc((100% -
  var(--menu-width)) * 0.4))` at shell.css:1358-1361. No test runs above 1280 wide.
- Still needs a device: A real 27-inch or ultrawide display for the readability judgement; an iPad mini
  in portrait (744 px) for the narrow-layout line length.

### M7 · Confirmed · `gates-13`

- As corrected: At 360x640, five of 13 gate screens scroll, and on three the main button is cut by or
  below the fold: Protect on this device (627-677), Set up sync for this list (824-874) and Save your
  recovery code (673-723).
- Evidence: m7-gates.mjs at 360x640 through the real sync setup with a virtual passkey. 'Protect on this
  device': panel 742 px, Continue at y=627-677. 'Set up sync for this list': 939 px, primary at 824-874.
  'Save your recovery code': 788 px, primary at 673-723, and the warning that a lost code cannot be
  replaced is cut at the fold (screenshot viewed). 'Choose an account': 807 px, second primary at
  692-742. Five of 13 screens scroll. At 1440x900 the name step is 864 px and scrolls 904/900.
- Fix check: With the CSS part injected in the page (no border, shadow or gutter; 1.25rem padding;
  1.5rem h1), Continue moves to 561-611 and 'I saved my recovery code' to 581-631, 9 px above the fold.
  'Continue to passkey setup' stays at 739-789, 149 px below: that screen needs shorter content or a
  primary action pinned with `position: sticky; bottom: 0` inside .local-startup. The rules belong in
  local-startup.css's `@layer app` block.
- Still needs a device: A real small phone has less than 640 px once browser bars show, and the keyboard
  covers the name step; check Chrome Android, Safari and the installed app.

Found on the way:

- With prefers-reduced-motion: reduce, going back one day and then forward one day (Alt+ArrowUp then
  Alt+ArrowDown, or swipe down then up on Pixel 7) leaves the previous day on screen, dimmed and inert,
  with the active day 807 to 868 px off screen while the menu shows the right date; it survives 5 s idle
  and a mouse click, a tap clears it on touch, and on desktop a 40 px wheel then moves to the previous
  day; reproduced in Chromium and Firefox, and in WebKit desktop after the first Alt+ArrowUp
  (src/styles/reset.css:51 with src/ui/DayPlane.tsx:68).
- With reduced motion, a backward day change presents one frame with the Today column empty at the date
  swap (CDP screencast frame at 243 ms after the key), because the track's translate lags the scrollTop
  reset by the 1 ms transition (src/styles/reset.css:55, src/ui/DayPlane.tsx:71).
- With reduced motion, any backward day change sets `--day-scroll-step` to 0px, because the new and the
  old previous panel report the same offsetTop while the 1 ms transition is at its start value
  (src/ui/DayPlane.tsx:68-69), which also makes onScrollEnd return early at src/ui/DayPlane.tsx:82.
- The reduced-motion reset gives every element a 1 ms transition on every property (280 of 280 elements
  compute a non-zero transition-duration, against 4 without it), so a layout read straight after a style
  change returns the old value; this is the common cause of the three defects above
  (src/styles/reset.css:51-58).

## Goals, editor and account-screen behaviour

### G1 · Confirmed · `goals-1` `responsive-11`

- As corrected: Confirmed at 1440 and 412 wide. Clicking a Goals task box toggles it and puts the caret
  inside that line's brackets: the line shows raw `- [x]`, its text moves 12 to 16 px, and the next
  keystroke lands in the marker. In a Next or Scheduled card the click only opens the editor; in a Done
  card it does nothing.
- Evidence: Scripts g1.mjs, g1b.mjs, g1c.mjs, g1d.mjs in
  scratch/agents/verify-G/
  (Playwright Chromium, live app, 1440x900 and Pixel 7). Caret on line 1; clicked the centre of the
  first Goals box (16.14 px). Text became `- [x] ...`, caret line 0 to 2, boxes 3 to 2, text x 806.58 to
  823.00 (16.42 px); unticking another moved 12.28 px. Same with the editor blurred. DOM caret sat at
  `[x]` offset 1; typing Z gave `- [Zx] first task`. Scheduled card: clicking the box set
  data-editing=true, text stayed `- [ ] a task inside`. Done card: nothing happened.
- Fix check: Partly. The task command toggles the lines of the submitted selection and that selection
  becomes the accepted one (src/crdt/admittedWorkspace.ts:543), so it cannot be submitted 'without
  moving the caret'. Restoring the selection in project() for every change breaks
  test/admittedEditorProjection.test.ts:162; use a one-shot flag set at admittedEditor.ts:262, also
  stored in `selection` so the next key is not sent to the accepted caret. Cards: add a workspaceUi
  action like removeMasterLines; keep the Done guard. One box width cannot equal both `- [ ]` and `-
  [x]`; drop it.
- Still needs a device: Whether a tap on the box raises the on-screen keyboard on iOS and Android (in
  emulation focus stayed on body when the editor was blurred), how reliably a finger hits a 16 px box,
  and that the caret-inside-the-marker result is the same with a real on-screen keyboard and IME.

### G2 · Confirmed · `goals-7`

- As corrected: Confirmed in both themes. Opening a card leaves every line box where it was, but lines
  after the first change from --color-text-dim to --color-text (7.36:1 to 16.79:1 light, 6.92:1 to
  14.47:1 dark).
- Evidence: g2.mjs, 1440x900, a four-line Scheduled card opened with the caret on line 1. Light: lines 2
  to 4 static rgb(87,84,78) 7.36:1, editing rgb(28,27,25) 16.79:1. Dark: rgb(163,160,154) 6.92:1 to
  rgb(232,230,225) 14.47:1. Line 1 identical in both states (weight 550). Line boxes x, y, width and
  height equal on all four lines. Screenshots g2-light-static.png and g2-light-editing.png show it.
  Source: cardTheme sets color var(--color-text) on the editor (src/editor/theme.ts:124) over
  .card-surface's --color-text-dim (src/styles/cards.css:191). TRD 5.3 asks for reduced contrast on
  lines 2+ in the editor too.
- Fix check: Works. With `.card-surface .cm-editor{color:inherit!important}` injected live, all four
  lines matched their static colours in both themes; the title kept --color-text and weight 550 through
  cards.css:215. No test pins the editing colour: test/geometry/cards.spec.ts compares line boxes only,
  so add the colour assertion as proposed. cardTheme is shared with src/editor/createEditor.ts:82, the
  same card surface. The change matches TRD 5.3 and 8.2.
- Still needs a device: Nothing device-specific. One look in Safari and Firefox after the change is
  enough, because the colour arrives through CodeMirror's injected theme.

### G3 · Confirmed · `goals-13`

- As corrected: Confirmed. With the caret on a Goals heading all three destinations are enabled; the
  card body is the raw line (`# Work`) and renders at 25.5 px against 17 px. Transferring a heading is
  itself intended (PRD 4.10); keeping the `#` markup is what no document decides.
- Evidence: g3.mjs and g3b.mjs, 1440x900. Caret on `# Work`: Next, Scheduled and Done all enabled; blank
  lines disabled. Copy to Scheduled gave a card whose line has classes `md-line cm-md-heading cm-md-h1`,
  25.5 px font, 33.14 px tall, against 17 px and 27.19 px on an ordinary card; opening it showed raw `#
  Work`. `## Site` gave 22.1 px with context 'Work'. Destinations were also enabled on `> quote`,
  '```js', '```' and `---`; the `---` card shows only a rule (g3-cards.png). masterLineBody strips list
  and checkbox markers only (src/lib/masterLineBody.ts:2-3).
- Fix check: Stripping `#` and `>` works for both callers (Goals.tsx:91; src/crdt/moves.ts:395, 422,
  435) and fails no assertion I found, but it changes the rule stated at test/moves.test.ts:138 and
  discards the heading level that backlog UX-21 would need. Keep destinations enabled on headings:
  docs/PRD.md:751 and test/cardGoalsContextSource.test.ts:21 define that case. Making fence, rule and
  Setext-underline lines markup-only is safe and should include `---`. Whether to drop the `#` is the
  owner's call.

### G4 · Confirmed · `goals-11`

- As corrected: Confirmed. A `[label](url)` link in Goals or in a card is an accent-coloured underlined
  span with no href; click, modified click, middle click and tap never open it. Bare URLs and autolinks
  are not styled as links and cannot be opened either.
- Evidence: g4.mjs, 1440x900 and Pixel 7. In Goals `[design notes](https://example.com/notes)` is a
  SPAN.cm-md-link with no href, cursor auto, accent colour, underlined; 0 anchors. Plain, Meta, Control,
  Shift, Alt, middle and double click, and a tap: 0 popups, 0 window.open calls (counted by a stub), URL
  unchanged, 1 page; each only moved the caret and revealed the syntax. Static card: 0 anchors, span
  cursor text; click, Meta-click and tap opened the card editor. A bare URL and a `<https://...>`
  autolink on the next Goals line got no link styling at all.
- Fix check: Workable with conditions. Allow-list http, https and mailto before any href or window.open:
  this origin holds keys and card text arrives from synced devices, so a javascript: href would run
  script. The Mod-click handler must return true on mousedown, or CodeMirror adds a second cursor
  (allowMultipleSelections, admittedEditor.ts:120). One path for both surfaces: put the URL in the link
  mark's attributes in buildDecorations and copy it in staticRender's wrap(). Bare URLs and autolinks
  stay unstyled and dead under this fix. No test pins current behaviour.
- Still needs a device: Long-press on a link on iOS and Android (expected: no 'Open link' item, since it
  is a span). After a fix: that window.open with noopener leaves an installed PWA for the system browser
  on both platforms, and that any tap-to-open rule does not fight caret placement on touch.

### G5 · Confirmed · `gates-1`

- As corrected: Confirmed on all three screens: the in-panel Back closes the workspace and opens
  /accounts 'Choose an account'. It is browser Back by another name; finished steps are deliberately not
  rerun (src/ui/ceremonyNavigation.tsx:47), so the label is what is wrong.
- Evidence: g5a.mjs, g5c.mjs and g6.mjs (stopped at passkey), 1440x900, live app. Clicked the in-panel
  Back on: 'Protection is enabled' (/local/protected), landed on /accounts 'Choose an account' reading
  'No saved accounts are available.'; the lock screen (/local/unlock-required, after Lock workspace and
  after a cold open), landed on /accounts; 'Create your passkey' (/setup/local/passkey), landed on
  /accounts showing 'Alex, Setup in progress'. For comparison Back on 'Sync across devices' returned to
  the list. The button calls history.back() (src/ui/LocalApp.tsx:437-441, AccountSetupApp.tsx:293-297)
  and ceremonyNavigation.tsx:47-77 closes the workspace and redirects to the parent.
- Fix check: Sound and safe if only the button changes. Browser Back's leave-not-rerun rule is pinned by
  test/first-device-setup/setup.spec.ts:901-1010 through history.back(); no test presses the in-panel
  Back. A side-effect-free check exists for setup (visitableSteps,
  src/ui/firstDeviceSetupWorker.ts:113); LocalApp's visit allows only fresh, save-code and confirm-code
  (localStartup.ts:153). Simpler: hide Back when the previous step is not visitable, since each such
  screen already has a named exit. The same button is at AccountEnrollmentApp.tsx:333 and
  AccountRecoveryApp.tsx:218.
- Still needs a device: Android system Back and the iOS edge swipe use the same history path, so they
  should land on the chooser too; confirm on devices, and confirm that the native 'Leave setup?' confirm
  dialog appears inside an installed PWA.

### G6 · Confirmed · `gates-5`

- As corrected: Confirmed. The strip shows on 7 of 12 screens; the five without it are the sync choice
  screen, the three unlock-code screens and 'Protection is enabled'. Finished and upcoming steps are
  styled identically; only the current step differs.
- Evidence: g6.mjs at 1440x900 and Pixel 7 with a virtual passkey, walked from Set up sync to the
  connected list: 12 screens. `.setup-steps` is present on 7 (Set up sync for this list, Create your
  passkey, Try your new passkey, Save your recovery code, Check your saved copy, two approvals) and
  absent on Sync across devices, Protect on this device, Save your unlock code, Check your saved copy,
  Protection is enabled. On 'Save your recovery code' the finished steps and the upcoming 'Connect' all
  compute rgb(87,84,78) with a 2 px rgb(224,221,214) underline and no pseudo-element. Labels 12 px, 11.2
  px at 412.
- Fix check: Mostly safe. Keep the strip off the unlock and name screens:
  test/first-device-setup/setup.spec.ts:548, 553, 634 and 709 assert it is absent there. Renaming the
  recovery check breaks exact-heading assertions at
  test/packaged-account/recovery-progress-isolation.spec.ts:128 and multi-tab-protection.spec.ts:78;
  rename only ProtectionFlow.tsx:30. A fixed 'Step 2 of 5' is wrong when the list is already protected
  and those screens are skipped. Approval '1 of 2' needs a new field in src/account/setupProgress.ts:75
  and the worker protocol. Progress is the owner's open backlog item UX-02.
- Still needs a device: Legibility of the 11.2 px step labels on a phone. Nothing else.

### G7 · Confirmed · `menu-7` `responsive-12`

- As corrected: Confirmed, and the first half is a recorded decision: docs/PRD.md:2422-2425 says Install
  checks storage and offers 'the storage check alone' where no installation exists. At rest 'Local data:
  Best-effort' in the closed Data section is the only sign; pressing Install adds one sentence.
- Evidence: g7.mjs, fresh Chromium contexts at 1440x900 and Pixel 7. beforeinstallprompt fired 0 times;
  the note reads 'Check permission to keep local writing in this browser.' Clicking Install called
  navigator.storage.persist() (wrapped counter 1 to 2), opened no page, fired no appinstalled, and added
  'The browser did not grant persistent storage. Local storage is best-effort.'; persisted() stayed
  false. A search of every text node for persist, best-effort, evict or clear wording found one hit
  before the click: 'Best-effort' in the closed Data section. In src/ui only workspaceUi.tsx and
  InstallPanel.tsx carry such wording.
- Fix check: Both proposals break tests and a recorded decision: test/geometry/install.spec.ts:27-29 and
  sidebar-polish.spec.ts:118 require a region and button named Install in the no-prompt state, and
  docs/PRD.md:2422-2425 and 3253 record the behaviour. A warning cleared only by a grant would be
  permanent in Chromium, which decides silently; PRD 7.10 calls that noise and lets export or sync clear
  it. Smaller fix: give Data the existing MenuSection `notice` when storage is Best-effort
  (src/ui/Menu.tsx:387-390) and name export and sync in the denial sentence.
- Still needs a device: The development build registers no service worker (production only), so the
  'available' and 'installed' states were never seen. Needs Safari on iOS and Firefox, the true
  no-prompt browsers, for the help text and for whether persist() prompts or grants; and Chrome on
  Android with a production build for the prompt path.

### G8 · Confirmed · `gates-6`

- As corrected: Confirmed. Both generated codes render in the generic monospace face (Courier on this
  Mac), have no copy control (one click selects the whole code), and take two lines on phones, breaking
  after a hyphen: 4+1 groups at 412 and 390, 3+2 at 360. No group is split in Chromium.
- Evidence: g8.mjs, g8b.mjs and g6.mjs: 'Save your unlock code' at 1440, 412, 390, 360 and 320 wide,
  'Save your recovery code' at 1440 and 412. font-family computes to `monospace`; CDP
  getPlatformFontsForNode reports Courier for all 29 glyphs; 20.8 px, no border or background. No
  button, aria-label or title containing 'copy'; one click selects all 29 characters (user-select: all).
  One line at 1440; two lines on phones: 4 groups then 1 at 412 and 390, 3 then 2 at 360 and 320, always
  breaking after a hyphen, including five sample codes with digit-leading groups.
- Fix check: Font: one line, font-family: var(--font-mono) at src/styles/local-startup.css:59. Nowrap
  groups in a wrapping flex row gave 4+1 at 412 and 390 when I tried it, not 3+2; use fixed grid
  columns. Keep the hyphens as text: 17 test files read the code by aria-label. A Copy button puts the
  secret on the system clipboard; test/first-device-setup/setup.spec.ts:914-922 asserts the code is kept
  nowhere else in the page, and PRD 7.6 leaves confirmation UX to the protocol review. Copy and
  Show/Hide need the owner.
- Still needs a device: Which face `monospace` maps to on Android and iOS; where Safari and Firefox
  break the code (a hyphen followed by a digit may not be a break opportunity there, and overflow-wrap:
  anywhere could then split a group); and clipboard writes from a Copy button in iOS Safari and in
  installed PWAs.

Found on the way:

- Ticking a Goals task box leaves the caret between `[` and `x`, so the next typed character corrupts
  the marker (typing Z gave `- [Zx] first task`, rendered as a link),
  src/editor/admittedEditor.ts:263-267.
- A `---` line in Goals has its destinations enabled and transfers as a card that shows only a
  horizontal rule and no text, and '```js' and '```' lines also become cards,
  src/lib/masterLineBody.ts:2-3.
- The in-panel Back on 'Set up sync for this list' lands on the lock screen and asks for the unlock code
  just created, and on 'Try your new passkey' and 'Save your recovery code' it exits to /accounts (the
  latter after a native confirm dialog), src/ui/AccountSetupApp.tsx:293-297.
- The three unlock-code screens render without the blurred workspace backdrop and with an outlined
  rather than filled main button, so background and button style flip twice during one sync setup walk,
  src/ui/ProtectionFlow.tsx:21-22.
- The task box in a static card carries role=checkbox, aria-checked and cursor: pointer but has no
  tabindex or key handler, and in a guarded Done card a click on it does nothing,
  src/editor/livePreview.ts:76-83 with src/styles/markdown.css:121-130.
- Bare URLs and `<https://...>` autolinks in Goals and cards get no link styling at all; only
  `[label](url)` is recognised, src/editor/livePreview.ts:239-247.
- Two screens in one sync setup walk have the same title 'Check your saved copy', one for the unlock
  code and one for the recovery code, src/ui/ProtectionFlow.tsx:30 and src/ui/AccountSetupApp.tsx:281.
- The lock screen shows 'Back' and 'Use another account', and 'Sync across devices' shows 'Back' and
  'Back to Today'; in each pair both buttons lead to the same place, src/ui/LocalApp.tsx:437-441.

## The critic

### Are the scores fair?

Most scores sit within half a point of the anchors. Three do not follow from their own evidence. Goals
(6.5) is half a point harsh: it found nothing unstyled or broken and has the strongest measured
strengths, which is the anchor for 7; but it measured no typing latency, so it is unverified where
principle 1 puts the weight. Responsive (6.5) is generous if responsive-1 holds: a critical on the main
surface for every iOS user, plus Today at 300px on tablets, is 5.5 to 6; it rests on computed styles
alone. Feedback (5.5): its largest deduction (feedback-1, 0.6) never painted in its runs, while its
strengths credit an offline dot no component renders and a sync notice menu-1 measured covering
controls. Shared defects are deducted in three to five dimensions, so the 6.06 mean double-counts, and
visual's impacts sum to 10.1.

### Where reviewers proposed more than the product wants

Each of these was cut back or turned into a question in the plan.

- day-4: written as a fix with no recorded decision cited, but PRD §4.3 (lines 464-471) says Next,
  Later, Duplicate and Remove appear beside Unlock and that coarse-pointer controls keep the larger
  touch space. It hides three actions, including Tomorrow, on every touch device (not only where the row
  wraps) and shrinks the row to about 32px. responsive-9 asks the same thing correctly, as a question.
- day-2 and journeys-2: a transient Undo line after card actions is stated as a fix; PRD §4.2 (trial of
  2026-09-16) places workspace Undo in the Goals '…' menu, which only feedback-3 cites. journeys-2
  extends the line to every move, including Done, the most frequent action in the product: a toast in
  all but name on the everyday path. Cmd/Ctrl+Z needs no interface and should come first.
- day-5: adds bare-letter keys d, l and n. journeys-6 reports that no key is listed anywhere and a11y-13
  objects to the one bare key that exists (WCAG 2.1.4). Focus handling plus the Alt-arrow axis keys PRD
  §4.5 already describes solve the measured problem without new keys.
- feedback-3 (third part): moving focus to the next card's same action button means repeated Enter
  completes or removes a run of cards, which is the fault the finding itself reports for the pointer.
- journeys-6: a fifth menu section, 'Keys and gestures'. The PRD's sidebar clarification of 2026-10-23
  fixes four sections; the finding does not cite it or ask.
- menu-10: Undo and Redo beside the day buttons and a new 'About' block. The same sidebar clarification
  keeps only date navigation and an update notice outside the disclosures, and PRD §4.2 places Undo in
  the Goals '…' menu. It adds permanent controls to the resting menu that the same reviewer lists as a
  strength to keep.
- menu-4 and menu-3: menu-4 renames 'Gentle context' and 'Goals breadcrumbs on cards', both names fixed
  in PRD §4.9 and §4.10, without saying so. 'Syncing with your other devices.', 'Synced 9:06 PM' and the
  stated aim of showing whether writing 'has reached my other devices' claim more than the app knows:
  the service accepting an upload is not another device holding it (principle 9).
- menu-11: judged from code, never rendered. It replaces 'Maintenance paused', the header wording the
  PRD records (line 3264), and opens every paused or refused message with 'Your writing is safe', which
  is not true of a storage or verification halt (PRD lines 3266-3267 and §7.10: no 'saved' that is not
  yet true). Changing '40.0 MiB' to '40 MB' makes the figure wrong.
- menu-13: a custom six-swatch colour picker and a restyled hour select for two rarely used preferences;
  PRD §4.6 calls the rollover hour an affordance, not a feature. Larger than the problem. The spacing
  and monospace parts are fine.
- menu-7, responsive-12 and journeys-7: each moves the persistence request out of Install, but PRD §7.10
  (lines 2422-2425) records that the Install button checks and requests persistent storage. None flags
  it. menu-7's line clears only on grant, so in a browser that never grants it becomes the uncleared
  warning §7.10 calls noise.
- menu-8: an accent-filled primary for 'Set up sync' makes account acquisition the loudest control in
  the menu for a local-only user; §7.10's test is whether the surface would exist without a business
  model. A filled --color-text primary inside the opened Sync section is enough.
- goals-8: builds the UX-05 formatting strip. The backlog says no toolbar is selected and that the
  approach must be chosen on actual phones first; the finding sets no recorded decision. Letting Goals
  take the full phone width removes the visible strip of Today that PRD §4.5's sheet model and journeys'
  own strength (the card seen arriving) depend on.
- goals-2: a permanent idle line ('3 lines to Sun 29 Nov') and a second Undo in the footer. PRD §4.2
  keeps the footer at two rows on mobile and already puts Undo in the '…' menu beside it. feedback-5
  solves the same problem with no new element.
- goals-14 and visual-8: a colour transition on every .cm-line puts animation inside the editor. UX-06
  records that gentle context already slows typing in Goals, and principle 1 says the editor wins.
  visual-8's blanket rule on inputs and cards carries the same risk, and as written it animates opacity
  only.
- goals-1 (card part) and a11y-7: toggling a checkbox by clicking a static card, and exposing every card
  surface as an 'Edit' button, both ignore the Done guard and the freeze (PRD §4.3, §4.4). Neither says
  locked Done cards and frozen days are excluded.
- a11y-10: a 2px accent ring round the whole Goals body and each editing card while the caret is inside.
  The finding's own measurement is that no control lacked both ring and caret. A permanent ring round
  the writing surface is decoration on the one surface the PRD says must not get worse.
- a11y-3: a permanent hint in the Goals footer, a further shortcut and changed Escape behaviour at
  narrow. The WCAG 2.1.2 requirement is met by an aria-description and a hint shown when focus arrives
  by keyboard.
- journeys-4: keeping the first-run note until Next and Done each hold a card turns three sentences into
  a tutorial with a completion state. Keeping it until Dismiss is enough.
- visual-4: picks one direction for UX-03, where the backlog says to compare directions before choosing,
  and claims 0.5 for a change of taste. It removes resting card borders and changes radii everywhere,
  after the owner asked in the UX-19 review to preserve existing card styles and chrome. It should be a
  comparison study, not a plan item.
- day-7: an accent edge on Next cards is decoration for a section that is already first, headed and
  capped at three, and it conflicts with visual-11's narrowing of the accent. The contrast part of the
  finding stands.
- gates-6 and journeys-5: copying recovery and unlock codes to the clipboard, Show/Hide on code fields
  and password-manager autofill are stated as fixes. PRD §7.6 leaves confirmation UX to the protocol
  review, and the two findings contradict each other on autocomplete. These are custody decisions.
- gates-10: rebuilds Connect as three steps from a screen whose recovery branch and two-device states
  the reviewer did not see. The backlog entry it cites says not to change either flow's authority
  silently, and principle 8 asks each added security screen to name the requirement that forced it.
- visual-10, visual-6, visual-13 and the lint rule in visual-14: a type scale, a button taxonomy, an
  icon set and a token lint are system refactors with 0.1 to 0.25 of visible gain each. They are worth
  doing only as the carrier for fixes already required (faint token, focus ring, touch heights).
  visual-10 also changes the card title weight from 550, which day lists as a strength to keep.
- day-3: pulsing the Next heading on a refused press adds motion to a refusal. The sentence in the
  status slot and the live region are sufficient.

### The same problem reported more than once, and the one fix kept

- **Faint text token: --color-text-faint at 3.2 to 3.5:1 on labels, headings, notes and placeholders**
  (a11y-4, visual-2, day-1, day-7, menu-5, goals-3, day-6, day-13). Reviewers differed: Change the token
  (a11y-4, visual-2; dark value #8f8b85 against #8f8c86) or leave it and repoint selectors to
  --color-context-dim (day-1, day-7, goals-3) or to --color-text-dim (menu-5, which keeps faint for
  placeholders). Card action size: 12px (a11y-4) against 13px (visual-2, day-1). Done as a bordered
  primary (day-1) against quiet text for all card actions (visual-6) and fewer outlines (visual-4).
  Noted by no one: 13px labels without tracking widen the phone action row that already wraps below
  395px (day-4, responsive-9). feedback-1 and responsive-10 specify new text in the failing token. Kept:
  Change the token once (light #6e6a63, one dark value, both checked by a token-pair contrast test) and
  merge --color-context-dim into it. Card actions go to 12px now and to 13px only after the phone
  action-row decision. Done is set apart by --color-text and weight 600, first in the row, without a
  border.
- **List markers, syntax marks, checkbox outline and field borders under 3:1** (goals-3, a11y-11,
  menu-5, day-9). Reviewers differed: Two names and values for a stronger border: --color-border-control
  #8a857d (a11y-11), --color-border-strong with no value (menu-5), and --color-checkbox #8b877f for the
  box only (goals-3). List markers: an accent-tinted --color-list-mark (goals-3) against the corrected
  grey (a11y-11), while visual-11 wants accent taken off list markers. Stronger outlines on every field
  also pull against visual-4, which reads the many outlines as severe. Kept: One --color-border-control
  token with a11y-11's values, for text fields and the task box only; menu buttons lose the input look
  instead (visual-6). Syntax marks and list markers take the corrected faint grey. Cards and dividers
  keep --color-border.
- **Three focus-ring styles; compose field focus is a 1.58:1 border change** (visual-5, a11y-10,
  feedback-11, day-5, goals-10, gates-3, day-9, day-12). Reviewers differed: Where the one rule lives:
  shell.css (day-5), @layer app (visual-5) or reset.css (feedback-11). The gate rule is in @layer app
  (local-startup.css:1) and account-setup.css is unlayered (visual-14), so a reset-layer rule overrides
  neither; gates-3 edits it in place. Compose field: 2px outline (day-9, visual-5, a11y-10) against
  border colour plus a 1px inset shadow (feedback-11). a11y-10 also rings the whole Goals body and each
  editing card; day-5 moves the card ring to the whole card. Kept: One :where(...):focus-visible rule,
  2px accent with 2px offset, in reset.css; delete the component copies; change the gate rule in place
  from currentColor to accent. The compose field takes the same outline. The card ring goes round the
  whole card. No ring round the Goals editor, where the caret is the indicator.
- **Closed overlay panels stay in the Tab order and focus scrolls the shell sideways** (a11y-1,
  responsive-3, menu-2). Reviewers differed: Same core fix (inert while closed, scrim out of the tab
  order). The guard differs: a scroll listener that resets scrollLeft (a11y-1) against .shell overflow:
  clip (responsive-3). Severity and gain differ for one S-sized change: critical 0.6, major 0.25, major
  0.4. Stop counts (9 and 11) and offsets (242 and 336px) differ only because the widths tested differ.
  Kept: Set inert on #menu and #goals while they are closed overlays, as UnfiledPanel already does;
  scrim tabIndex -1 when nothing is open; .shell overflow: clip in place of a listener; a11y-1's 60-Tab
  test at three widths. Count the gain once.
- **Open overlays do not take or return focus; the menu date field navigates on every keystroke**
  (a11y-2, menu-2, menu-12, journeys-3). Reviewers differed: Focus target on open: the date control
  (menu-2) or the first control (a11y-2), which is the same date input that has four hidden stops and
  jumps a month on one arrow key (menu-12). Date field: navigate on each change and close on blur or
  Enter (a11y-2), navigate on Enter or blur (menu-12), or one showPicker button with no typed entry
  (menu-12's alternative). menu-2 adds a visible Close button; journeys-3 moves the date input after the
  day buttons. Kept: On open, focus the current-day button (with aria-current=date), make the page
  behind inert, and return focus to the trigger on Escape, scrim or Close. The date field commits on
  Enter or blur only and keeps typed entry (UX-16). Add a visible Close only if touch testing shows the
  scrim strip is missed.
- **Focus falls to the page body after card actions, Goals transfers and day changes** (a11y-5, day-5,
  journeys-3, goals-10, feedback-3, a11y-13). Reviewers differed: Target after a card action: the next
  card's surface (a11y-5, day-5, journeys-3) against the next card's same action button (feedback-3),
  which lets repeated Enter finish or remove a run of cards. New keys: bare d, l and n (day-5) against
  Alt+Left and Alt+Right (journeys-3, a11y-13); a11y-13 objects to bare-letter keys under WCAG 2.1.4.
  After a transfer: keep focus on the button through aria-disabled (goals-10) or send it back to the
  editor (journeys-3). Kept: Focus the surface of the card that takes the slot, else that section's
  compose field; one polite live region owned by App; after a footer transfer focus stays on the button
  (aria-disabled, not disabled). At wide, Alt+Right and Alt+Left move between Today and Goals. No new
  bare-letter keys.
- **No undo in view and no acknowledgement after card actions** (day-2, feedback-3, journeys-2,
  feedback-12). Reviewers differed: Scope: a line after Remove only (day-2, feedback-3) or after every
  move including Done (journeys-2). Duration 8 s, 4 s and 6 s. Place: the card's own slot, or the
  collection it left. Only feedback-3 cites PRD §4.2, which puts workspace Undo in the Goals '…' menu,
  and asks; day-2 and journeys-2 state it as a fix. feedback-12 asks separately for an arrival cue in
  Done. Kept: Bind Cmd/Ctrl+Z and Shift+Z outside editors now; it needs no interface and fits PRD §5.4.
  Ask the owner about one in-slot 'Removed · Undo' line, for Remove only, about 5 s, which also stops
  the next card sliding under the pointer. Nothing after Done or Later beyond the live-region
  announcement.
- **A full Next and other disabled controls give no reason** (day-3, journeys-8, feedback-10,
  feedback-4, goals-2, visual-11). Reviewers differed: Three sentences: 'Next is full (3 of 3). Move one
  to Later first.', 'Next is full. Finish or move one first.', 'Next already holds three'. Count shown
  as '3/3 Full', '3/3 full', or in plain text colour without the accent (visual-11). Mechanism:
  aria-disabled with a pulsing heading and live region (day-3), a hint only (journeys-8, feedback-10),
  or a sentence chosen in execute for the refusal bar (feedback-4). Kept: One sentence everywhere: 'Next
  is full. Finish one or move one to Later.' Next becomes aria-disabled; a press shows that sentence in
  the single status slot and announces it; the same text is the hint. No pulse. Disabled Undo and Redo
  get the shared disabled style.
- **Goals footer: transfer result, destination day, disabled reason and height** (goals-2, feedback-5,
  journeys-10, journeys-8, feedback-10, goals-8, responsive-8, goals-6). Reviewers differed: Five
  designs for text in one footer: a permanent idle line with its own Undo (goals-2); the count on the
  pressed button for 1.5 s and no new element (feedback-5); a reason line in .goals-meta (feedback-10);
  'Next has room for 1' in .goals-actions (journeys-8); 'To Sat 28 Nov' leading the destination row
  (journeys-10). Meanwhile goals-8 and responsive-8 want the footer shorter with a keyboard up and
  goals-6 wants its rows 44px tall. PRD §4.2 holds the footer to two rows on mobile. Kept: Use the
  existing out-of-flow error slot above the footer for all three messages: 'Copied 2 to Scheduled', the
  disabled reason, and the date when the day in view is not today. No idle line and no second Undo.
  Ignore repeat presses for about a second. Fold the footer to one row at short heights.
- **Touch targets under 44px outside cards** (goals-6, a11y-14, responsive-5, day-9, day-13, day-6,
  day-10, responsive-11). Reviewers differed: The value is agreed (2.75rem under pointer: coarse).
  Checkbox hit area: as tall as the line and into the left padding (goals-6) against inset -0.75rem
  (responsive-11), which reaches into the lines above and below and would take their taps. Whether the
  20px peek fails WCAG 2.5.8 (day-12) or passes by spacing (a11y-14). a11y-14 says none of these is an
  AA failure, so this is comfort, not conformance. Taller Goals rows conflict with the footer cluster.
  Kept: One coarse-pointer block giving 2.75rem hit areas through padding or pseudo-elements, not taller
  rows. The checkbox takes goals-6's line-tall hit area. Keep 8px of dead space between the top peek and
  the menu button (responsive-5's mis-tap).
- **Day peeks are unlabelled slivers, and another day looks like today** (day-12, responsive-10,
  journeys-10, feedback-9, day-13, responsive-5). Reviewers differed: Peek height: 24px everywhere
  (day-12), 28px on coarse pointers only (responsive-10), or unchanged with a label on hover and focus
  (journeys-10). Label colour: --color-context-dim (day-12) or faint text (responsive-10), both at 11px,
  below visual-10's 12px floor. Header: the relative word on every day including Today (day-13) or only
  on other days (journeys-10). Neighbour body hidden (day-12) or masked (responsive-10). Kept: One
  question to the owner, since PRD §4.5 draws labelled peeks: 24px strip, neighbour body clipped, an
  always-visible 12px relative-day label in the corrected faint colour, clicks animated through
  step(±1). The header carries the relative word on every day. Cost: 24px of day height.
- **Card action row on phones is half the card and wraps** (day-4, responsive-9, a11y-8, visual-2).
  Reviewers differed: What stays visible: day-4 hides Tomorrow, Duplicate and Remove on every coarse
  pointer and shrinks the row to about 32px; responsive-9 hides Duplicate and Remove only, and only
  inside a container under 22rem. day-4 is written as a fix; responsive-9 cites PRD §4.3 and asks.
  a11y-8 adds a second per-card menu on the grip (Move up, Move down). visual-2's larger labels make the
  wrap start on wider screens. Kept: responsive-9's version, as a question: only where the row would
  wrap, Duplicate and Remove go behind one 44px '…' button. Move up and Move down live in that same
  menu; where there is no '…' button, a tap on the grip opens them. Keep the 44px row.
- **Compose fields: at the foot, out of view on a busy day, and Add drops focus** (day-8, journeys-1,
  day-9). Reviewers differed: day-8 treats it wholly as an owner decision (move the field under the
  heading, or pin it above the bottom peek). journeys-1 separates a repair that needs no decision (keep
  the focused field in view) from the placement question. Impact 0.2 against 0.45. day-9 adds refocus
  after Add. Kept: Now, with no decision needed: scrollIntoView with a scroll margin after each accepted
  entry, and refocus the field after Add. Then ask the owner whether Done's field moves under its
  heading; PRD §4.2 and §4.3 both say foot.
- **Stale banner: wording, layout and bulk moves that cannot be undone** (day-6, journeys-11,
  feedback-7). Reviewers differed: Labels: 'Move to today's Scheduled / Move to Goals / Show' (day-6),
  'Move to today / Move to Goals' (journeys-11), 'To Goals' behind an in-place confirm (feedback-7).
  Message: 'freezes in 2 days' against 'can be changed for 2 more days'. Only feedback-7 cites PRD §5.4,
  which keeps bulk moves out of Undo. Kept: PRD §4.4's own labels with Goals for master: 'Move all to
  today's Scheduled', 'Move all to Goals'. Give the banner its own button class and one row; hide Show
  on the stale day. Ask the owner about feedback-7's single in-place confirm.
- **Shadows of closed panels on the screen edges** (visual-1, menu-14, responsive-14). Reviewers
  differed: Severity and gain: major 0.4 (visual-1) against minor 0.1 (menu-14, responsive-14). Measured
  width 40px against about 30px. Fix: selectors on the open and dragging states, or alpha scaled by the
  progress variable, which repaints a 40px shadow on every frame of a drag. Kept: Apply the shadow only
  when data-menu, data-goals or data-unfiled is open or dragging, and add visual-1's test that no
  shadowed element lies wholly off screen. Count it once, as a minor defect.
- **Status notices that cover controls or move content** (feedback-1, feedback-4, menu-1, menu-6,
  feedback-14, day-9, menu-3). Reviewers differed: Four surfaces, four placements: under the compose
  field in the failing faint colour after 400ms (feedback-1); a fit-content bar above the bottom peek
  (feedback-4); no floating sync notice at all, a dot and a line in the Sync row instead (menu-1,
  menu-3); inline under the form field (menu-6). feedback's strengths praise the sync notice as never
  displacing writing and an offline dot in the menu; menu-1 measured the notice covering fields, and no
  component renders .sync-dot (grep of src confirms). menu-3, menu-9 and PRD §4.4 would each put a dot
  on the one menu trigger. Kept: One notice style: out of flow, 13px, AA colour. Field problems sit
  under their field; refusals use one fit-content bar above the bottom peek with a 44px Dismiss; sync
  failure lives in the Sync row. One trigger dot with a stated priority and an aria-label that names the
  reason.
- **Storage durability is one word in a closed section, and Install does not install** (menu-7,
  responsive-12, journeys-7). Reviewers differed: Where the warning lives: a line outside the
  disclosures with three actions (menu-7), or a sentence in Data plus a notice on the closed Data row
  (journeys-7). Where the persistence request lives: a renamed Install section (menu-7) or a new button
  in Data (responsive-12, journeys-7). PRD §7.10 records that Install requests persistence, asks for a
  prominent persistent warning, names export first, and says the warning clears on grant, export or
  sync. None of the three cites it as a decision, and menu-7 clears the line only on grant. Kept: Follow
  §7.10: one line outside the disclosures while persistence is not granted, actions in the order
  Download a backup, Ask the browser to keep it, Set up sync; it clears on grant, after an export, or
  once sync is on. Install shows the browser's steps when no prompt exists. The owner confirms the
  wording.
- **Preferences form says saved when it is not; export gives no acknowledgement** (menu-6, feedback-14,
  journeys-7). Reviewers differed: No real disagreement. menu-6 also relabels the button, adds 'Not
  saved yet' and regroups the two switches; feedback-14 reserves a status line so nothing moves 32px.
  Kept: Disable Save until a field differs, clear the status on any edit, show it in a reserved line,
  put 'Enter a name' under the field, and print the exported file name after a download.
- **Task checkboxes: the tick shows raw syntax, the target is 16px, the box has no name** (goals-1,
  responsive-11, goals-6, a11y-7). Reviewers differed: Hit area as in the touch-target cluster. goals-1
  also makes a click on a box in a static card toggle it, without excluding locked Done cards or frozen
  days (PRD §4.3, §4.4). a11y-7 wants the card surface exposed as an 'Edit' button, which is likewise
  untrue of a locked Done card. Kept: Toggle without moving the caret, so the tick shows. Line-tall hit
  area. In static cards, toggle only on writable Next and Scheduled cards. Name each checkbox from its
  line. Expose 'Edit' only where a click does edit.
- **Syntax reveal rewraps and shifts lines on phones** (goals-4, responsive-11, goals-1). Reviewers
  differed: goals-4 puts the whole question to the owner (span-scoped reveal against PRD §4.8's
  line-scoped reveal). responsive-11 and goals-1 meet the same movement as a side effect of the checkbox
  toggle and treat it as a defect to fix without a decision. goals-1 adds a fixed box width equal to the
  hidden syntax. Kept: Fix the toggle so a tick never moves the caret, and give the box the width of the
  syntax it replaces; neither needs a decision. Then ask the owner about goals-4's span-scoped reveal,
  smaller step first: keep a link's URL hidden until the caret is inside that link.
- **Goals header and footer sit off the text column; nothing has a maximum width** (goals-12, visual-7,
  responsive-7). Reviewers differed: Technique only: an inner wrapper at --measure (goals-12, visual-7),
  a padding calc (responsive-7), or left-aligning the editor (visual-7's alternative). responsive-7 also
  caps card and Today width, which overlaps responsive-2's new grid. Kept: Inner wrapper at --measure in
  the Goals header and footer; cap card text near the measure; settle Today's track width together with
  responsive-2's breakpoints, once.
- **Buttons, codes and chrome differ between the shell and the gate screens** (visual-3, gates-8,
  gates-9, gates-14, menu-8, visual-6, menu-13, visual-14). Reviewers differed: Primary button: filled
  --color-text (visual-3, gates-8) against accent fill (menu-8), while visual-11 wants accent kept for
  interaction marks. Structure: class rules in local-startup.css (visual-3, gates-8), a GatePanel
  component (gates-9), or four shell-wide treatments on three heights (visual-6). Disabled opacity 0.4,
  0.45 or 45%. Removal as danger text (menu-8) or danger fill (gates-14). Kept: One button set for shell
  and gates: filled --color-text primary, one per panel or section; outlined secondary; text; danger in
  --color-danger. --opacity-disabled 0.45. --font-mono for every code and ID. Build gates-9's GatePanel
  and put account-setup.css in @layer app so the screens cannot drift again.
- **Code fields: not focused, errors far from the field, no copy, password managers shut out** (gates-2,
  journeys-5, gates-4, gates-6, journeys-13). Reviewers differed: autocomplete: gates-6 aligns every
  code field to 'off'; journeys-5 wants current-password with a hidden username so managers save and
  fill. Copy button: a fix in gates-6; journeys-13 leaves it to the owner in case codes should never
  touch the clipboard. Impact of the unfocused field: 0.4 (gates-2) against 0.2 (journeys-5). Kept: Now:
  autofocus the code field, refocus after a wrong code, one error line under the field with
  aria-describedby. Put Copy, Show/Hide and password-manager autofill to the owner as one custody
  decision; PRD §7.6 leaves confirmation UX to the protocol review.
- **Setup progress strip starts late and does not mark finished steps** (gates-5, journeys-13).
  Reviewers differed: Name of the leading step: 'Unlock code' (gates-5) or 'Protect' (journeys-13).
  Impact 0.3 against 0.05. gates-5 also reuses the strip in Connect and Recover, which no reviewer saw
  running. Kept: Show the strip from the first protection screen when it was entered from sync, mark
  finished steps, add 'Step n of m' in text, and title the two checks by which code they check. Leave
  Connect and Recover until they have been seen running.
- **One thing, several names: list and workspace, Later and Scheduled, master and Goals, Unlock twice**
  (gates-7, journeys-12, menu-4, day-11, journeys-9, journeys-11, journeys-14, menu-11). Reviewers
  differed: Noun: 'list' (gates-7, menu-4) against journeys-12, which reads PRD §1 as fixing
  'workspace'; that line (PRD:91) is about architecture terms and the PRD's own user-facing sentences
  say 'your list'. Exit label: 'Back to your list' and 'Accounts' (gates-7) or 'Back to Today'
  (journeys-12). 'Later': keep with a hint (journeys-9) or say Scheduled everywhere (day-11 asks). Two
  hint wordings for Done for now. menu-4 and menu-11 rename strings the PRD fixes. Kept: Agree a
  one-page glossary with the owner before changing any string: list, unlock code, recovery code,
  passkey, Goals, Next, Scheduled, Done, one exit label. Keep 'Later' (PRD §4.2) with a hint. Hints must
  be readable on touch, not title-only. Names the PRD fixes change only on the owner's word.
- **Startup and transition states flash unstyled text** (gates-12, feedback-8). Reviewers differed: A
  centred panel with brand and message after 300ms (gates-12) against a blank page in the app's colour,
  with the gate panel only when the person must act or after about 600ms, and no backdrop (feedback-8).
  Kept: feedback-8's: blank .boot in the page colour, quiet centred text after one threshold near 500ms,
  the panel only when a code or a choice is needed. Put the main.tsx failure screens in the gate panel.
  Set the threshold from a production build.
- **Transitions, pressed states and reduced motion** (visual-8, feedback-2, feedback-12, feedback-6,
  goals-14). Reviewers differed: visual-8 puts 120ms on every button, input and card, and its shorthand
  as written gives a duration to opacity only; feedback-2 wants the pressed state instant. Done fade:
  180ms (visual-8) against 600ms on .card (feedback-12), which would also slow the hover restore PRD
  §4.3 describes. visual-8 relies on the reduced-motion reset that feedback-6 shows misplaces the day by
  20px. goals-14 adds a colour transition to every editor line. Kept: Fix the reduced-motion reset first
  (feedback-6). Then: instant :active tint, hover rules inside @media (hover: hover), 120ms colour
  transitions on buttons only, 180ms on Done opacity. No transition on anything inside an editor.
- **touch-action on the day body: WebKit scrolling and pinch-zoom** (responsive-1, a11y-6). Reviewers
  differed: Both rewrite the same three declarations. responsive-1 adds an @supports fallback to pan-y;
  a11y-6 changes the values to 'pan-down pinch-zoom' and so on, which WebKit would also reject, bringing
  the fault back. Neither says what a zoomed shell does with the horizontal drags the recognizer owns.
  Kept: Design the values once: Chromium keeps pan-down and pan-up with pinch-zoom added; the WebKit
  fallback is 'pan-y pinch-zoom'. Decide what a zoomed shell does. Confirm on a real iPhone and a real
  Android phone, and add a WebKit Playwright project.
- **First-run note and empty, past and frozen day copy** (day-10, journeys-4, journeys-9). Reviewers
  differed: Next's empty line: 'Pick up to three from Goals or Scheduled.' (day-10) or 'Nothing chosen.
  Send up to three here from Goals or Scheduled.' (journeys-4). The note: restyle only (day-10), or also
  keep it until Next and Done each hold a card (journeys-4). Frozen and past days: 'Nothing recorded'
  with no count (day-10), or past-tense lines plus a visible frozen sentence (journeys-9, day-13). Kept:
  Where Goals is a panel, 'Open Goals' focuses its editor. The note stays until Dismiss, not until steps
  are completed. One Next empty line that names the route. Frozen days show one plain sentence and no
  0/3 count.
- **Done cards at 33% opacity; Unlock at 1.4:1** (day-14, a11y-9, feedback-12, journeys-14). Reviewers
  differed: All cite PRD §4.3 and ask. The proposals differ: title in faint with controls in context-dim
  (day-14); title in --color-text-dim and description in the corrected faint, no opacity (a11y-9 option
  b); keep 33% and add an arrival at full strength (feedback-12). journeys-14 asks whether the control
  should say Edit instead of Unlock. Kept: One owner question with one proposal: recede by colour
  (a11y-9 option b) so text and Unlock pass AA. If 33% stays, exempt the Unlock label and grip, set
  opacity 1 under forced colours, and add feedback-12's arrival settle.
- **Keys are listed nowhere, and reviewers add more** (journeys-6, a11y-13, a11y-3, day-5). Reviewers
  differed: journeys-6 adds a fifth menu section; a11y-13 says to list shortcuts in the menu and
  questions bare t, which PRD §4.5 records; a11y-3 adds a permanent hint in the Goals footer and another
  key; day-5 adds three bare keys. Kept: Put keys in existing titles and aria-keyshortcuts now. Give the
  editor an aria-description for the Escape-then-Tab exit, shown visibly only when focus arrives by
  keyboard. Ask the owner where a key list belongs, since the sidebar is fixed at four sections, and
  whether t stays bare.
- **Lock is 999px down inside Account** (journeys-5, menu-10). Reviewers differed: Both move Protection
  to the top of Account. journeys-5 also offers a Lock button beside the day buttons while protection is
  on; menu-10 also moves Undo, Redo, Version and IDs out of their sections. Kept: Reorder inside Account
  so Protection comes first and drop the duplicate User row. Nothing new outside the four sections; a
  Lock control beside the day buttons is an owner question.
- **Icon and manifest colours** (visual-9, responsive-13). Reviewers differed: visual-9 states the
  manifest background should become the light paper colour and the icon be redrawn; responsive-13 asks
  the owner whether the splash should be light or stay dark, and adds the opaque 180px apple-touch-icon
  and the orientation lock. Kept: Now: an opaque 180px apple-touch-icon and no orientation lock. Owner's
  calls, asked together: light or dark splash and tile, and whether the icon is redrawn before the
  mascot pass.

### What nobody examined

- (needs a real device) Typing and editing speed on the owner's own path: an Account workspace with real
  history, sync on, desktop and phone. No reviewer measured latency; all nine used fresh local
  workspaces on a fast Mac, and goals lists it under not examined. Why it matters: Principle 1 ranks
  text entry first, and the owner called editing latency catastrophic on 2026-10-10
  (docs/progress.md:67). Desktop journeys passed the 16ms gate on 2026-10-28, but phone deletion
  smoothness (UX-06) and the open and refocus stalls (PERF-STALL) are still open. A 9 for Goals or the
  day view cannot stand on an unmeasured path, and several recommendations add per-line decorations or
  transitions inside the editor (goals-5, goals-14, goals-1, a11y-10). To close: Run the existing
  latency gate (pnpm test:latency, scripts/record-latency.mjs) on the current build for Local and for an
  Account workspace seeded to the owner's size, sync on; record key-to-paint p50 and p95, long tasks,
  and whether 'Waiting to save…' paints. Then held backspace and two minutes of typing on the owner's
  phone. Re-run after any editor change in the plan.
- (needs a real device) A real iPhone and iPad. responsive-1 (critical) rests on WebKit computed styles
  in Playwright; nobody dragged a finger. Also unseen: the iOS keyboard (Safari ignores
  interactive-widget, so the Goals footer may be covered), safe areas, status-bar text, input zoom on
  13px menu inputs, the native date picker, pinch-zoom. Why it matters: If responsive-1 is real, the
  main surface cannot be scrolled on any iOS device and becomes the first item of the plan; if it is
  not, a critical leaves the audit. Either way the responsive score moves by half a point or more. To
  close: One 30-minute scripted pass on a physical iPhone and iPad, in Safari and installed: scroll a
  long Today from the top, type in Goals with the keyboard up, open both overlays, rotate, pinch. Add a
  WebKit project to Playwright for regression afterwards.
- (needs a real device) A real Android phone with Gboard. All touch work was Chromium emulation with
  synthetic events: no keyboard, no selection handles, no system gestures. Why it matters: Three
  owner-reported phone defects sit on the daily path and cannot be reproduced in emulation: invisible
  quick entry (UX-13), pauses on held backspace (UX-06), and whether opening Goals raises the keyboard
  (responsive-6). Also unseen: the system back gesture against drag-right for the menu, pull-to-refresh
  against drag-down for yesterday, hold-to-unlock timing, sticky hover. To close: Screen-record a
  scripted 15-step daily loop on the owner's phone, in Chrome and installed, and note each mismatch
  against the emulated findings.
- Firefox and Safari on desktop. Every measurement is Chromium, and playwright.config.ts has only
  Desktop Chrome and Pixel 7 projects. Why it matters: Wheel day navigation depends on the scrollend
  event with no fallback (src/ui/DayPlane.tsx:110); panel motion depends on a registered custom
  property; weights 550 and 650 depend on a variable system font; focus rings, date and colour inputs
  and backdrop blur differ by engine. The one open data-loss report in the backlog was on Firefox. To
  close: Run the existing capture script under Playwright's firefox and webkit engines from a scratch
  folder, compare 20 key screens with the Chromium set, and tab through Today in each.
- A production build, its service worker and an offline cold start. Everything ran on the Vite dev
  server, which registers no service worker; no reviewer set the browser offline. Why it matters:
  Principle 3 makes offline the normal state, so the offline open is a first-class screen that nobody
  has seen. Startup timings (feedback-8), the update notice (menu-9), the install prompt and the first
  paint all differ in production. To close: Build to a folder outside the repository, serve it, and use
  context.setOffline(true): cold open, type, reload, open an Account workspace with an expired session
  and check it says sync is offline, not locked. Trigger a real waiting worker and check 'Reload to
  update' keeps unsaved text. Time the boot sequence at 4x CPU.
- History maintenance and reduction as rendered: step n of m, time left, paused, refused, halted, and
  the service history controls. menu-11 judged the strings from code; no screenshot of the panel exists.
  Why it matters: Waits here run for minutes and the owner has spent recent weeks on this surface; it is
  also where the owner's rule that automatic work must not hold up input would show. The menu score
  excludes it. To close: Render LocalHistoryMaintenance and AccountHistory from the states already built
  in test/localHistoryMaintenance.test.tsx in a scratch harness, capture each state in both themes at
  360 and 1440, and watch one real run on a seeded account while typing.
- Two-device surfaces: invitation, waiting, comparison code, approval, mismatch and expiry; the new
  device's first catch-up wait; Devices with more than one device, removal and the detached state; an
  over-cap Next (four or more items); remote edits arriving while typing; reopening after hours away.
  Why it matters: Sync is the reason the account screens exist, and the first catch-up is the longest
  wait a new device meets. gates and menu scored without any of it, and gates-10 redesigns Connect
  unseen. To close: Two browser contexts against a development service with device removal and network
  sessions switched on; capture every state; seed an over-cap day by filling Next on both while apart.
- (needs a real device) Recovery and sign-in states. AccountRecoveryApp was never rendered (the
  development service has network sessions off) and passes raw String(cause) to the screen; sign out,
  reconnect and the network-login notices were read in code only. Real passkey sheets and real
  password-manager behaviour were replaced by a virtual authenticator. Why it matters: Recovery is the
  worst day a person has with the product and one of the three permitted security screens. The custody
  questions in gates-6 and journeys-5 cannot be settled without seeing what the platform sheets and
  managers actually do. To close: Run the service with network sessions on; walk recovery with a saved
  code and force each failure. Do one setup and one unlock with the platform passkey sheet and one
  password manager on a Mac and on a phone.
- The Unfiled panel in use. No reviewer could produce an unfiled card, so its layout, actions, warning
  pill, focus and safe-area behaviour were read in code only. Why it matters: The panel is always
  mounted (its shadow is visual-1) and appears exactly when something has gone wrong with a card's
  place, which is when the interface has to be clearest. To close: Seed the state used by
  test/unfiledPanel.test.tsx or a legacy-import fixture in a scratch harness; capture it at phone and
  desktop widths and walk it by keyboard.
- Failure surfaces. A grep of src finds no error boundary, router error component or global error
  handler, so a render error shows a blank root or the router library's default text; nobody triggered
  one. Also unseen: storage states (migration required, repair required, busy, unsupported, cleared,
  slot closed, storage blocked, quota), a second tab on the same list, and the migration screen. Why it
  matters: Every 'every state is designed' claim in the 9 anchor fails on these, and a blank page is the
  least trustworthy thing a writing tool can show. To close: In a scratch harness, throw inside a
  component and capture the result; drive each LocalApp state by fixture; open two tabs and remove data
  in one.
- Larger text. a11y tested 200% page zoom, which only switches to the narrow layout, and WCAG text
  spacing; nobody tested text-only scaling: a 24 to 32px root size, a browser minimum font size, Firefox
  text-only zoom, or Android's system font scale. Why it matters: Breakpoints and the 2.75rem targets
  are in rem, so larger text changes the layout itself: the action row that wraps at 395px will wrap far
  earlier, and the header may not hold date, Today, Frozen and Goals. To close: Playwright with html
  font-size at 150% and 200% at 360 and 412 wide, plus an Android emulator at font scale 1.3 and 2.0;
  capture Today, Goals and the lock screen.
- Other scripts and input methods in the person's own writing. The interface is English by design (fixed
  English dates in src/lib/date.ts, lang=en), but content is not: right-to-left text (src sets no dir
  anywhere), CJK and IME composition, emoji and combining marks in titles, and non-US keyboard layouts
  for Cmd-] and Cmd-[. Why it matters: Text entry is the product; a caret, checkbox or title that
  misbehaves in Arabic or Japanese is a defect on the main path for that person. Times use the browser
  locale while dates are fixed English, so the two can disagree on one screen. To close: Paste fixtures
  in Arabic, Hebrew, Japanese and emoji into Goals and cards; check wrap, caret, checkbox side, title
  detection and transfer. Run a composition test in Chromium, and try the indent keys on a German
  layout.
- (needs a real device) Slow devices and large content apart from typing: tap-to-response for Done,
  panel drag and day swipe frame rate on a low-end phone; a Goals document of thousands of lines; a day
  with 40 cards; a 40-line card. Reviewers used at most ten short cards, and only feedback throttled the
  CPU, for startup alone. Why it matters: The missing pressed state (feedback-2) and the instant list
  close-up (day-2) feel very different at 300ms than at 30ms, and the plan's priorities depend on which
  it is. To close: Seed a large workspace, throttle to 4x and 6x CPU in Playwright, and record
  interaction-to-next-paint for the six daily actions; then the same six on the oldest phone available.
- Tone of voice as a whole. Vocabulary was inventoried in pieces (menu-4, menu-11, gates-7, journeys-9,
  journeys-12), but nobody read every user-visible string together. Why it matters: The copy shifts
  between 'we can't replace a lost recovery code' and 'The service will be told'; three message maps
  (sync refusals, history failures, network login) were written at different times. The owner's rule
  that progress is never worded as a promise the app can break needs one pass, not five partial ones. To
  close: Extract every rendered string in src/ui into one sheet with a script, group by surface, and
  review against the glossary and a one-page voice guide the owner approves first.
- First impression before and at first paint: tab title and icon, link preview, the install sheet (the
  manifest has no screenshots), download size and time to a usable caret on a mid-range phone, and
  arrival by invitation link on a second device. journeys covered the first ten minutes inside the
  development build only. Why it matters: The audit's rating is of the app once loaded; a newcomer's
  rating starts earlier. First run asks nothing and explains little, so the first five seconds carry
  more weight here than in most products. To close: Production build measured at 4x CPU on a slow
  connection; then a five-minute think-aloud with two people who have not seen the product, one on a
  phone and one on a laptop.
- (needs a real device) Trackpad and wheel day navigation on a real Mac. journeys measured a threshold
  (430px stays, 450px moves a day) and flagged accidental day changes; day and feedback did not examine
  it, and inertial scrolling cannot be emulated. Why it matters: This is the owner's daily desktop path.
  If a flick over a short Today changes the day more than rarely, journeys-10 (another day looks like
  today) becomes a major defect, not a minor one. To close: Use the app with a trackpad for a working
  session while an in-memory counter (not a log) records wheel-triggered day changes and how many are
  undone within five seconds; or screen-record and count.
- (needs a real device) Screen reader output and an automated rule engine. Names and roles were read
  from the DOM and Chromium's accessibility snapshot; VoiceOver, TalkBack and NVDA were not used and
  axe-core is not installed. Why it matters: The accessibility score and any claim of 'no AA failure' at
  9 rest on inference. Live-region timing, the announcement of a card moving, and how the native
  disclosures report their state can only be heard. To close: A 20-minute scripted VoiceOver pass on
  this Mac over the daily loop and the lock screen; the same on one phone. Run axe-core from a scratch
  script against six screens.
- Paste, selection and phone keyboard hints. Nobody pasted multi-line or rich text into a compose field
  or Goals, measured selection highlight contrast across marks and dimmed context, or walked
  long-press-then-drag selection. The compose textarea sets no enterkeyhint, autocapitalize or
  spellcheck attribute (grep shows these only on code inputs). Why it matters: PRD §4.8 names clean
  selection across formatting marks as mattering disproportionately, and paste is a main way text enters
  Goals. On a phone the Return key label and autocapitalisation are felt on every entry. To close:
  Playwright clipboard tests for the paste cases and a contrast measurement of the selection colour; the
  long-press selection and the keyboard's Return key label belong to the Android and iPhone passes.
- The app left open across the day rollover, a time-zone change, or a changed rollover hour. Why it
  matters: An installed app stays open overnight. Whether Today changes under the person, whether the
  header and Today button update, and when the stale banner first appears were not looked at, and
  journeys-10 already shows the header does not say which day is today. To close: Playwright's clock
  control: load at 23:58 before the rollover hour, advance past it with focus in a compose field and in
  Goals, and capture what changes.
- Dark theme at tablet and small-phone widths, and on every status surface. No medium or small dark
  screenshots exist; the sync notice, refusal bar and state colours were measured in light only. Why it
  matters: Half of the palette's contrast claims are for dark, and the surfaces most likely to have been
  styled once and never revisited (notices, gates at phone width) are the ones not captured. To close:
  Re-run the capture script with colorScheme dark at 1000x800 and 360x640 and for the forced states
  (sync failure, refusal, wrong code, update ready).
