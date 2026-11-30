# Phase 607 — Opening an Account editor after its first content trim

On this generated Account the cold receiving editor became active in **16.18 s before trim and 15.33 s after trim**. The complete workspace snapshot matched byte for byte by SHA-256. Each open ran one full ledger check, two inbound verifications and five loads. After trim the owner used 8,192 direct coverage proofs. Neither run built a fallback coverage baseline. [Raw counts and times](open.json)

| Layout | Content | Heads | Outbound | Total records | Active editor |
| --- | ---: | ---: | ---: | ---: | ---: |
| Whole | 8,198 | 16,384 | 12,292 | 36,874 | 16.18 s |
| First trim | 1 | 16,384 | 12,292 | 28,677 | 15.33 s |

A disposable promoted single-member Account holds 4,096 accepted positions and 4,096 signed reads of the same publisher. The fixture seals the rows and advances the authenticated counter and spool witness. The unchanged Account startup verifies them on both opens. The current storage compactor makes the merged row. The timer starts at entry to `openOwnedReceivingAccountWorkspace` with a synthetic passkey responder and ends when an active workspace returns its writing. Both generated owners use Chromium and a single document’s fake IndexedDB. This measures the page-hosted receiving owner. It excludes browser launch, rendering, the packaged Worker bridge, human credential time and network catch-up.

Phase 605 used independent peer writing, a different document shape and the detached full-replay reader. Its increase from 18.47 s to 58.10 s cannot be applied directly to a user's unlock. This experiment does not establish that trimming improves opening either. There was one run in fixed order. A true two-publisher owner, mixed deletions, native IndexedDB and phones remain unmeasured. [Detached comparison](../605-ordinary-compaction-dry-run/README.md)

**Operator choice.** Ordinary trim saved 280,749 sealed bytes out of 37,672,894 on the first deep window in phase 605. The guard declined the next two windows. Keeping the physical rows until a verified reduction protects the observations at the cost of temporary storage. A guarded writer could recover space on eligible layouts, including some promoted stores, and needs its own publication, abort, readback and retry checks. The existing unguarded Account writer can lose the only observation needed to detect a later conflict. The Local-only compactor has a separate contract.

Reproduce with `OPEN_PAIRS=4096 node --test test/compaction-guard/owner-open.mjs`. `OPEN_RESULT` optionally names the JSON output file. The four-position pilot exercised the same opens and trim. Automatic service-history maintenance was off. No service request logging was enabled.
