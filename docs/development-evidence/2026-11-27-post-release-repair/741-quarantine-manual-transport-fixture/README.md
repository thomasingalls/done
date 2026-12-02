# Phase 741 · Restore the manual History quarantine check

Running the full affected ceremony file exposed two pre-existing failures. The live and legacy identity-quarantine cases failed at the same assertion on signed parent e052c70c1 and on this candidate. On the signed control, the command rejected with `history-failed` because the test double lacked `forManualCommand()`. It never reached the assertion's intended owner check.

The browser fixture now supplies the manual entry point; its manual access throws if the command requests network admission or fetch. The product owner must return the original `coverage-identity-conflict` reason before either action. The existing assertions for Create, Verify and Prune remain in place. All eight Chromium quarantine cases passed with the corrected fixture. The other 175 cases in the full 183-case ceremony run passed before the fixture repair. This patch changes test code only.
