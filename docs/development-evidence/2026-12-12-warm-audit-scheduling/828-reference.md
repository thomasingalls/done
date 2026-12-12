# Phase 828 · Refuse changes under the same authenticated counter

A replay retry could soon run before the rolling cursor revisits a changed row. The old independent full load could replace its view on a difference, even with no change in the authenticated counter. A rolling audit would have refused the same change.

Give the ordinary reference attempt its own full-read invocation. It reads all stores and keeps the existing counter, metadata, shape, sealed-record and semantic checks. On the same authenticated counter, require the same sealed records as the retained ordinary view before any replacement. A changed authenticated counter still takes the complete verification path. The operation has no authority to reuse a baseline. No outstanding reference read is transferred onto an unrelated foreground load. An outstanding resume obligation still survives an interruption.

## Controls

On generated IndexedDB stores, deleting an interior row and substituting a freshly sealed different row at that sequence both escaped when the same-counter refusal was absent. Both now refuse. A different valid counter and its additional writing still verify. An invalid counter MAC still fails. Interruption with resume outstanding still requires a full load. Existing reduced and fold checks remain in place.

Ran the warmContent and localBaselineWarm suites together, 54 tests passed. Type checking, changed-file lint and the audit probe controls passed. Updated the two profiling hooks for the explicit reference call. Scheduling is unchanged in this patch.
