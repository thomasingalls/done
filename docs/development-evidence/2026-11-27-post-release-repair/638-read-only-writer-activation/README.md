# Phase 638 — Keep writer activation outside the read-only opening

An instrumented encrypted Account reproduced one call to upload-counter activation on a phase 637 read-only reopen. The helper physically reads the store and can sign and persist an upgrade for an interrupted older writer. The fixture already had an activated counter, so the observed call did not establish an actual counter change.

Joined and original Account initialization now stop writer activation as soon as authenticated replay classifies the view read-only. A storage-only receiver without a display capability keeps its original refusal. Account authentication, stored-row verification and journal recovery still run before a projection is offered.

| Generated joined device | Result |
| --- | --- |
| Before the fix | Read-only reopen advanced the writer-activation call count from 3 to 4. |
| After the fix | Across two offline reopens the call count stayed at 3. The Account content database opened zero read-write transactions. Both displays and exports preserved AX!. |

All eight focused Chromium Account journeys passed with fake IndexedDB. Six narrow Vitest files passed 281 tests, with one existing configuration-specific skip in workspaceAdmission.test.ts. Application TypeScript passed. The native fixture exercised the joined path. The original owner uses the same post-replay decision before upgrading its marker or entering writer activation.
