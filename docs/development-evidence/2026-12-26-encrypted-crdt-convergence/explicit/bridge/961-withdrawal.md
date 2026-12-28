# Phase 961 · Withdraw a writer, preserve an authorized dependent

Patch 0362 · [generated command comparison](withdraw.mjs) · run `node withdraw.mjs`

**Native text can keep a dependent visible across this particular withdrawal. A nested object and later restoration both expose limits.** Closest comparisons are [GUARDTs](https://arxiv.org/pdf/2611.08083), [Automerge masking](https://automerge.org/blog/2026-november/) and [929](../intent/929-dependents.md). The question is whether a disposable visible projection in Yjs can keep the meaning of C's ! without transmitting B's strings. If hiding a parent always preserved descendants we could use one general rule. It does not.

## Comparison

A withdraws B concurrently with B writing b and then ERASED. C only saw b and adds ! after it. A2 writes independent z. Five generated encrypted packets in 120 orders per configuration, first separate principals then one owner. The signed withdrawal is a supplied authority decision to exclude B's work in this view. The policy still permits C. The test replays the final evidence from scratch. In 40/120 orders per configuration C's ! could already be displayed when the withdrawal arrived. The count concerns these schedules only.

| Choice | Observed |
|---|---|
| Withhold the dependent and preserve a private branch | z remains shared. Private replay keeps b! for an already entitled device. Feeding C alone into the native engine leaves a pending dependency while z integrates. |
| Keep the direct prerequisite of ! | b!z reveals b, even if a separate B deletion eventually erases that text. |
| Replay both B originals then apply a disposable mask to B's seven cells | All 120 orders in each configuration had one encoded result with gc enabled. !z remained visible. A later offline ? anchored after b gave !?z, matching replay with B's actual later delete. |
| Inspect the masked state given to a new reader | gc disabled retained bERASED as a ContentString. With gc enabled the same range was a ContentDeleted of length 7. A new copy did not need those characters to display !z. Writer, extent and structural information survive. |
| Change the decision to permit B again before its own erase | Replaying the originals over the masked state left !z. Rebuilding without the mask gave bERASED!z. Synthetic deletion is irreversible in that merged state. |
| B instead creates a nested note and C writes ! inside | Removing the map entry hid the note. Replaying C's original over the collected snapshot did not restore it. C's prior local copy still had !. |

This was a native behavior comparison under a supplied policy. No actual GUARDTs, Automerge or Keyhive implementation ran. Only an already entitled holder built the masked projection. B's real erase is a comparator, never the source of authority for a local mask. The insert reference is an origin, unlike the containing object in the final row. The scope includes neither per-path authorization nor an independently verifiable sanitized snapshot for an unentitled recipient. gc on the tested characters proves no general privacy result. We did not revoke decryption keys, authenticate absence, run joins on real accounts, or prove that prior recipients forgot data.

**Consequence.** Keep immutable evidence separate from policy-dependent visible state. Never feed an irreversible local visibility choice back into the authoritative history. Preserve private work before withdrawal. A product rule is needed for an independently authorized child whose container cannot be shown. Hold it recoverably, keep an authorized shell, or give it a newly declared destination with explicit identity and disclosure behavior. No choice is made here. Keep sequence and tree algorithms unchanged.
