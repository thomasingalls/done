# Phase 830 · Interrupt the ordinary owner inside the comparison

**The next attempt rechecks storage and reaches verification after one fresh slice.** The forced first pass took four slices on this generated Chromium account. The test stops the first comparison after admission of the verified delta view, before the independent full verifier. The interruption uses the existing maintenance exception. Subsequent attempts run without injection. The owner was offline with twenty separately saved edits. Advancing its audit clock made both deadlines due.

| Retry after the injected interruption | Observation |
| --- | --- |
| With only the independent retry branch removed | Three partial slices, then the last slice, then the fresh reference request. The new assertion failed. |
| With the branch restored | One partial slice, a new reference request after the authority check, verification, comparison and equality. Pressure cleared. The writing matched on a cold reopen. |

To reproduce, run `node --test test/unreduced-audit/native.test.mjs` and use `UNREDUCED_AUDIT_OMISSION=retry node --test --test-name-pattern=interrupted test/unreduced-audit/native.test.mjs` for the expected failure. The hooks live only in the native test bundle. No production timer or guard is bypassed.

All three unreduced browser cases passed, including settlement, quiet, owner close, disagreement and preservation of acknowledged writing on cold reopen. The two existing reduced-owner quiet and disagreement cases also passed. The focused CPU budget, maintenance, scheduler, pressure, storage, replay and fold suites passed all 120 tests. Audit, status, readback, pickup and preparation timing controls passed. No full campaign.
