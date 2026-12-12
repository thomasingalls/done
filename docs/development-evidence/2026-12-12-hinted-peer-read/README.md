# Phase 776. Widen the first eligible primary peer read

**Question.** Does requesting up to four positions from the already authenticated cursor after a content signal reduce the repeated short reads observed in [phase 775](../2026-12-12-receive-scheduling/README.md)? Does that bring the peer's saved card on screen earlier while both writers continue to send?

## Scope

* Start at patch 0176, tree `040688bc8e8409d0067a2a3185a242d315f307af`. No phase 770 envelope candidate, scheduler priority change, format change, service change or new wire field.
* The existing notification callback invalidates quiet scheduling proofs. A content hint also sets one owner-local bit. Repeated hints coalesce. No position, publisher or grant is inferred. The first eligible fresh automatic peer range consumes the bit synchronously before signing, including if the current read is already wide enough or only one unit of publisher credit remains. A newer signal during preparation or I/O belongs to the next read. Invalidation and reset clear the bit.
* Self reconciliation, manual work, noncomposed readers, range-disabled builds, narrowed publishers, single-position recovery and replay of previously fetched pages cannot use it to widen a read. Quiet prefetch for other publishers keeps limit one. The signal covers the workspace. A different eligible peer can use the opportunity in a larger account.
* Compute the ordinary plan with the existing validation first. Only if the normal count would be below four, ask for up to four in one primary request. Both the signed width and the owner's matching maximum admission count respect remaining turn credit. Do not construct a second request from an unverified prediction. A known backlog of five through eight keeps its previous plan. The native eight-position rotation continues to charge only actual verified progress. The scheduler still yields to a due send under the same conditions.
* The existing grouped reader checks current authority, expiry, original request membership, signed page extent, publisher, prefix links, each envelope, identity coverage, native record/byte budgets and the completeness witness. Before publication it still checks the live prefix and authority, commits, then rereads. A request can return zero or fewer entries than requested. Empty is verified, a short page advances only through its actual prefix, and a size refusal keeps the narrower retry path. The earlier saved page may be retried only through the usual exact original and cursor checks.

## Comparison

Use the saved phase 686 fixture with 1,000 A and 101 B starting positions, fresh profiles and service copy each run. Two desktop Chromium writers, one Enter per writer every 400 ms for two minutes. No injected CPU slowdown or network delay. Keep automatic history, range receive, retention, resume, ledger profiling and the coordinated 2,000 ms publication window enabled. No other test or build runs during the timings.

Reuse phase 775's diagnostic client for the control. The wider build moves the lab selection observation to the same point after planning. No extra Worker events. After drain only, compute per-card time from commit to durability and observed peer display before taking percentiles. Count primary peer selections by total requested width, cached hits, self selections and transport starts. These are client observations over the listening window, including drain. A transport invocation can batch, fall back or retry. This is not a service request count or a service CPU measurement.

Read the matched pairs in both run orders, without pooling cards. Inspect the short-read-then-send frequency, pickup, commit-to-durable, peer display, local send delays and turnover in **both** directions. A drop in pickup alone would be insufficient if later verification costs or starvation offset it. Check tail consistency across pairs and the number of pages represented by the slow cards. These are development comparisons on a shared host.

Account Worker entry SHA-256 for the timed builds follows.

| Build | File | SHA-256 |
| --- | --- | --- |
| Control | accountOwner.worker-ciTt9LWl.js | `971906b7371eb6e987c94f27d902e64170f58b7b914ae1b5426f3193ced1ddf6` |
| Wider | accountOwner.worker-1ECTd_9j.js | `230a3f9b96279f4ecfe5f4843b5b006c9ac693143835cc5372164caa508ea210` |

Build the two clients using the [phase 774 settings](../2026-12-12-receive-scheduling/774-probe.md) into sibling directories `pickup-live` and `hinted-live`. Run the [trial wrapper](../2026-12-12-receive-scheduling/run-trials.mjs) from the checkout with the updated summary, setting LAB_SNAPSHOT to the saved generated fixture. Use four pairs in order.

```sh
node docs/development-evidence/2026-12-12-receive-scheduling/run-trials.mjs \
  widea1/pickup-live/120/pickup wideb1/hinted-live/120/pickup \
  wideb2/hinted-live/120/pickup widea2/pickup-live/120/pickup
node docs/development-evidence/2026-12-12-receive-scheduling/run-trials.mjs \
  wideb3/hinted-live/120/pickup widea3/pickup-live/120/pickup \
  widea4/pickup-live/120/pickup wideb4/hinted-live/120/pickup
```

## Focused checks

Three selector cases first failed against the earlier owner. The new cases exercise coalescing, invalidation, cached and restricted calls, all eight credit levels with zero through ten positions of known work, and repeated one-entry replies from a busy publisher alongside two more publishers. The signed-page fixture checks zero through four positions, exact durable extent on cold replay, expiry, a regressing tip, a reply exceeding its request, substituted evidence and an insufficient admission byte budget. The focused run passed 392 tests across 36 files. TypeScript, lint and the diagnostic timeline checks passed.

The [writing comparison](777-writing.md) and [signed retry checks](778-checks.md) follow in the next patches.
