# Phase 591 — decisions text

## The entry for `docs/decisions.md`

### 2026-11-29 — Installing an admitted snapshot uses the prepared handoff, fenced only for the fold (phase 591)

**Security review: pending.** It joins the operator's bulk Codex review ("i'll do codex reviews in
bulk before release"). `VITE_ACCOUNT_HISTORY_AUTO` stays 0.

**Who decided.** The coordinating session decided to have phase 588's option P built now, as a
patch the operator signs or refuses. Its reasons: the operator's condition of 2026-11-27 ("it's
important to me that we don't create an unskippable pause on user input if we're running
maintenance tasks automatically"); this finding is what keeps the lab gate of phase 583 from
passing; phase 588's prototype put a number on the fix; it uses the handoff receipts have used since
2026-10-12 and removes no check; and on 2026-11-29 the operator asked for work to continue as
patches while they are away. The operator has not ruled on amending the 2026-10-12 scope line:
signing the patch is their ruling, not yet given. The builder's own choices are listed in the
phase record.

**Before.** Every device installed an admitted snapshot through the fenced handoff: the page's
input queue was held from its journal flush to the end of one storage task (check, commit, full
readback) and a same-key journal rebind. Phase 588 measured that hold at 0.6 s on a device with
about 1,400 saved records and 2.8 s at 15,200; cards typed meanwhile showed up to 2.5 s late.

**Decision.**
- An installation that does not make a reduction due goes through the prepared handoff, as a
  receipt does: the same single storage task (verification, cut checks, witness compare, commit,
  readback, in that order) runs while the page keeps taking input, and the page applies the update
  in a short final job after the same fresh authority and context check a receipt gets.
- An installation that would make a reduction due (phase 550's `foldDue`) returns before any write
  and is done again on the fenced path, where every check, the unsent-writing check included, runs
  again with the page's journal flushed and no input admitted until the commit.
- Builds that select the fenced receipt path (`VITE_ACCOUNT_PREPARED_RECEIVE=0`) install fenced, as
  before.

**Unchanged:** what the install verifies and in what order; the single storage task; the witness
compare; the commit and its readback; the fold path and phase 550's hold rules; one handoff at a
time (a reduction commit, a baseline change or another receipt finds the slot busy, as behind a
receipt); every stored and wire format; the account service; product strings.

**Amends** the scope line of the 2026-10-12 prepared-handoff design ("History installation retains
the original fenced path", `docs/account-prepared-remote-handoff-design.md:15`), in place, with a
dated note. Authority, key and membership changes, and every operation that changes the page's
journal context, stay where they were. Also no longer exact, not edited (a shared contract): the
2026-10-09 sentence in `docs/account-history-management.md:402-404`, "The exact proof enters the
existing ordered admission FIFO. The native owner decrypts/validates it, commits its update,
evidence and completeness witness in one strict IndexedDB transaction, cold-checks the new state,
then promotes the update into the editor." The install now enters that FIFO only for the final
apply, except on the fold path; the order it states (validate, commit, cold-check, promote) holds.

**What it leaves.** The storage queue is still held for the whole install (0.6 to 4.2 s in phase
588), so sync both ways and journal flushes wait meanwhile, as before; only typing is freed.

Tests: a new packaged browser file, `test/packaged-account/history-install-prepared.spec.ts` (4 cases
on two paired devices, the real service, the real Account Worker and the real page queues), built
from the current source with test-only gates and seams (`history-install-build.ts`). Eleven wrong
variants: ten caught, one (dropping the verified retired-cut evidence on the prepared attempt) not
reachable without a reduced device whose cut lies in retired history. Gate: in the record.
[Evidence](development-evidence/2026-11-27-post-release-repair/591-snapshot-install-prepared/README.md).
