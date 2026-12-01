# Phase 683. First enrollment after more than 4,096 accepted uploads

One generated account, two independent Chromium storage contexts, one first-device invitation, virtual passkeys and the normal packaged editor, account service and enrollment UI. The service and wire implementation are those of phase 681. The scenario begins with a real admitted snapshot. Each subsequent small edit waits for the service to accept a new publisher position. A final card provides recognizable writing at the end of the backlog. A read-only SQLite query measures the distance from the admitted cut immediately before the invitation. Saving documents in the UI is insufficient evidence of this distance.

The fixture disables automatic *service* history for this account so another snapshot cannot close the specified gap during its construction. That is a setup condition specific to this run. The separate automatic-history cycle runs with it enabled. It keeps publication, verification, enrollment, factor checks, local storage and request limits in their ordinary product paths. The original and joining browsers share only the synthetic account passkey via the virtual authenticator. No personal installation, credentials or writing are used.

## Outcome

**Membership completed. Opening the writing did not.** At invitation, the original publisher was at accepted position 4,102 and the only admitted snapshot cut was 4. Both devices reached “Content access is installed and certified.” The original made its writing available, reopened its saved editor, and displayed the final card. The joining browser pressed “Open your writing” 128 times and received “More writing remains to load. Check again to continue.” On press 129 it showed **“Reader history limit or conflicting update”**, stayed at the certified screen and had no editor. The original still accepted a new local card after the refusal. We did not test transmission of that last card to a third device, a refreshed snapshot, or any repair.

| Product milestone | Time from the first admitted snapshot |
|---|---:|
| Fixture reaches a 4,098-upload gap | 82 min 8 s |
| Original editor reopened and joining device ready to open | 82 min 44 s |
| Joining device refused and original editing rechecked | 116 min 31 s |

The completion prompt at each of the first 128 attempts is emitted only after 32 accepted entries. This yields 4,096 saved entries before the refusal, independently of the writer-side count. The product checks this limit and an unexpected result kind in the same branch, so the message alone cannot distinguish them. The 4,096 limit suffices to refuse the next valid entry in this run. Generation used one honest writer and no injected conflicts. A Playwright pass means the observer captured the terminal outcome. It does not mean the second device could open. [Terminal states](result.json) · [Milestones](events.jsonl) · [Receipt bound in the reader](../../../../src/account/contentReader.ts).

## Reproduction

Use an empty disposable directory for `LAB_OUT` (its parent must exist), an absolute packaged build path for `LAB_BUILD`, and a separate scratch directory for `LAB_ARTIFACTS`. Use a free localhost port 53221. The development service creates its state there. The recorded artifacts are observations of synthetic public UI and aggregate counts. Keep the browser profiles and service keys out of a patch.

```sh
VITE_ACCOUNT_HISTORY_AUTO=0 VITE_ACCOUNT_LEDGER=incremental VITE_ACCOUNT_BATCH=coordinated-2000 \
VITE_ACCOUNT_RETENTION_AUTO=1 VITE_ACCOUNT_RETENTION_RESUME=1 VITE_ACCOUNT_RANGE_RECEIVE=1 \
node_modules/.bin/vite build --outDir "$LAB_BUILD"
node_modules/.bin/playwright test --config scripts/performance/deep-enrollment/playwright.config.ts
```

[Walkthrough driver](../../../../scripts/performance/deep-enrollment/first-join.spec.ts).
