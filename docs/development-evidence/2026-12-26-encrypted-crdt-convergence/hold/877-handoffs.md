# Phase 877 · Writing that travels in a device handoff

**The gap left open in phase 874 is real, and reading the handoff closes it.** No new message was needed. The signed catalog reply lists every handoff, and an existing request returns each one.

26 December 2026 · patch 0278 · test only · [cases](order-handoff.mjs) · [output](order-handoff.txt) · [never offered](order-handoff-private.txt) · [fourth device](join.mjs).

A fourth device is certified while the reader is offline. The existing device has typed `A` and not uploaded it. The application's own handoff builder includes it, as it does today. The new device deletes `A` and uploads the deletion. No stream anywhere contains `A`.

| Reader's `B!`, ordinary and reduced stores | Handoffs not read | Handoffs read |
| --- | --- | --- |
| Already uploaded | **`!_`, no dispute seen** | Held, `B!_`, again after reopening |
| Never offered, judged by the handoff alone | `!_` | Held, `B!_`, again after reopening |
| At a different identifier | | Waits with nothing inside Yjs. Once `A` is uploaded, everything arrives: `B!_` at 1/0/1 |

The service ran its real enrolment, comparison, handoff publication, installation and certification. The reader adopted the new membership through the application's own entry point and opened the handoff with the application's own function. The fourth device's typing was simulated, like the other two.

## A handoff explains and does not supply

The reader compares a handoff and never installs it. In the last row it knows what the deletion means and still has no `A` to delete, so the update waits outside the document.

That wait can be long. If the source device is lost before it uploads, the original arrives only through a snapshot, which includes the handoffs it covers. Until then **one lost device can hold up a healthy new one** for everyone else. Today the same update would be admitted and wait inside Yjs. Admitting it once the handoff has explained it would remove the delay. That is a choice about the rule and was not tested.

## Also seen

A copy that was behind its own stream refused to adopt the new membership at all, with “Admission requires the complete matching accepted prefix”. An existing check stops a restored copy at that point, before this rule is reached.

## Limits

- **The uploaded case is simplified.** `B!` was uploaded before the fourth device joined, but the handoff was built from the starting document and not from the accepted history. [Phase 886](886-review.md) runs the app's own handoff with both letters. The new device then gets `B!` and never sees `A`.
- The reader began from the very first handoff, so that one was assumed known and not fetched. A general rule needs to know which handoffs its own starting point includes.
- The handoff made by lost-device recovery is listed the same way. It was not built or read here.
- Every handoff was fetched and opened on every turn. One read per new handoff should be enough.

## Reproduce

```sh
p=docs/development-evidence/2026-12-26-encrypted-crdt-convergence/hold
for k in order-handoff order-handoff-private; do
  CUT_CASE="$k" node --import "./$p/join-load.mjs" --test --test-name-pattern='^creation across cuts$' test/account-ceremony/content-transfer.test.mjs
done
```

Outputs here and in phase 879 also omit a Yjs warning about two copies in the test process. The host test and the handoff builder are separate bundles. Documents cross between them as encoded updates only.
