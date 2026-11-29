# Phase 596 — Conditional automatic Discard

Starting revision `8569c3b00`, 29 November 2026. This addresses AUTO-HIST-DISCARD-TARGET from [the correctness review](../595-codex-review-2026-11-29/README.md).

An inspection could select a blocked proposal, then wait for local durability and the history owner's turn. During that wait another device could withdraw the blocker, or the local producer could replace the proposal. The manual Discard that automation invoked allowed either healthy proposal to be cancelled.

The Worker now carries the observed hash through those waits. A hint that prompts another inspection compares the target as well as the catalog summary. Under the exclusive turn the owner verifies the retained producer attempt, reads the signed catalog and requires the expected hash and current eligibility before saving intent or sending a cancellation. An oversized saved proposal is measured again. On a mismatch the owner answers with its inspection. A cancellation that was already saved remains available to Resume. Eligibility refers to the signed catalog at that read. Another device can still change the catalog afterward, and the service's existing checks still govern the named request.

## Regression evidence

On the starting revision both new two-device regressions observed a service `discard` request where they expected none. On the repaired code the peer verified the surviving proposal in both cases. A different blocked attempt catches omission of the hash check even though its eligibility matches. A saved cancellation waits for Resume. A saved proposal just beyond the installable fixture boundary remains eligible for automatic cancellation.

| Check | Result |
| --- | --- |
| Account history automation and client Node suites | 26 and 18 passed |
| Automatic scheduler, history command steps, and session bridge Vitest suites | 142 passed |
| Packaged Chromium automatic history | 2 passed, covering manual coordination, prune, offline reopen and independent peer admission |
| Application TypeScript project and Git whitespace checks | Passed |

The browser checks used generated accounts. Timing and activation remain separate work. The default flag, service requests and stored progress format retain their existing contracts.
