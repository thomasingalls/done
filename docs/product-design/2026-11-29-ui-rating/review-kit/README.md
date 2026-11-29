# Review kit

Two scripts that photograph the app in the states the 2026-11-29 review used. They are probes, not
tests: they assert nothing, they live outside `test/`, and they write only where you point them.
Run them again when the plan calls for a re-review, so the next review looks at the same states.

The 2026-11-29 set (346 files, about 42 MB) is in [`../screenshots/`](../screenshots/), one folder
per profile, stored with Git LFS so the images stay out of ordinary history. The rule is in the
repository's `.gitattributes` and covers that folder only. A checkout without Git LFS shows small
pointer files there; `git lfs pull` fetches the images. The reviewers' own working captures (about
1,500 more) were not kept in git.

## Run

Start the development account service on a spare port, with its state in a throwaway folder:

```
ACCOUNT_SETUP_PORT=53291 ACCOUNT_SETUP_STATE=/tmp/ui-review-state node scripts/dev-account-setup.mjs
```

Then, from the repository root:

```
node docs/product-design/2026-11-29-ui-rating/review-kit/capture.mjs "$PWD" test-results/ui-review/shots http://localhost:53291
node docs/product-design/2026-11-29-ui-rating/review-kit/account.mjs "$PWD" test-results/ui-review/shots http://localhost:53291 wide-light
```

`capture.mjs` takes optional profile names after the URL (`wide-light`, `wide-dark`,
`medium-light`, `narrow-light`, `narrow-dark`, `small-light`); with none it runs all six, about
three minutes each. `account.mjs` takes one profile (`wide-light`, `wide-dark`, `narrow-light`,
`narrow-dark`) and creates a new account on the development service with a virtual passkey each
time it runs.

Both resolve Playwright from the repository's `node_modules`. Each run starts from an empty browser
context, so nothing persists between runs except the accounts in the service's state folder.

## What they cover

`capture.mjs`: first run; Goals empty, filled, caret in a section, lines selected, after a copy,
the "…" menu, the outline and a breadcrumb menu; Today with content at top, middle and bottom; a
Next card hovered, focused and being edited; a Done card guarded and unlocked; a Scheduled card
with Next full; keyboard focus after 4 and 10 Tab presses; each sidebar section; yesterday, the
stale-Next banner, a frozen day, tomorrow; the sync choice; the four protection steps, a wrong
code, the lock screen; the removal confirmation.

`account.mjs`: Connect devices; sync setup from an unprotected list through protection, name,
passkey, recovery code and both approvals; the connected list and its Account, Sync and Data
sections; Devices; the invitation unlock; the account chooser with a saved account.

## What they do not cover

A second device, recovery, device removal, sign out, the update notice, a failing sync, the
Unfiled panel, Firefox and WebKit, and anything that needs a real phone. The second round of the
review reached most of these by hand; see [second-round.md](../second-round.md) and the
second-round sections of [findings.md](../findings.md).
