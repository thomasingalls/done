# Phase 876 · Restored copies and identical typing

**The reviewer was right. The first version of the rule let a restored copy lose its own writing.** Reading the device's own stream as evidence fixes it. Identical typing is caught only while it has never been uploaded.

26 December 2026 · patch 0277 · test only · [review](review-2026-12-26.md) · [restored copies](order-restored.mjs) · [output](order-restored.txt) · [identical typing](order-identical.mjs) · [output](order-identical.txt).

## One device, two lives

A backup is restored while the original copy keeps writing under the same credential. The restored copy types `B!`. The original types `C?` at the same identifier and uploads it. Another device reads `C` and deletes it, honestly.

| Reader | Rule | Result |
| --- | --- | --- |
| The copy that wrote `C` | Either | `?_`, the genuine deletion applied |
| Restored copy | [Phase 874](874-order.md) as first written | **`!_`, its own `B` deleted, no dispute seen** |
| Restored copy | Own stream read too | Held at 0/0, `B!_`, the same after reopening |
| Restored copy that typed `D` elsewhere | Own stream read too | Waits at 0/0, `D_` untouched, nothing waiting inside Yjs |

The first version saw that the service had more of this device's stream than it knew about, and stopped protecting **all** of its unsent writing. A position says that something was uploaded, not what. The rule now reads that stream up to the signed position and compares it like any other. Local writing found there unchanged was offered after all. Anything else stays protected.

The stream is compared and never admitted this way. When the restored copy then tried to upload, the **existing signed-fork rule took over unchanged**: status conflict, nothing accepted, `B!_` still shown after reopening.

## The same text, typed twice

Two devices type `B!` in the same place with the same identifier. The two insertions match in every field. A third device deletes the one it saw.

| This device's `B!` | Compared by content | Full rule |
| --- | --- | --- |
| Never offered to the service | Deleted | Held, `B!_` |
| Already uploaded | | **Deleted, no dispute seen** |

Never-offered writing cannot be what anyone else saw, however alike it looks, so another device creating or naming that identifier is a contradiction in itself. Once both are uploaded, nothing in the evidence tells them apart. Only a reference that names the creation could.

[Generated histories](dependents.mjs) now include this case. In 4,000 of them, comparing content found no disputes and lost some or all of the typed text in 687. With the never-offered rule it lost none. The collision and the match are both forced, so 687 is not a rate.

Whether losing one of two identical insertions matters to a person is a product question. Here a deletion of one removed both.

## Limits

The signed-fork check ran on the unreduced store. The other new rows ran on reduced stores too, apart from the uploaded identical case and the copy that typed elsewhere. If this device's own positions were already pruned into a snapshot, the rule cannot tell its earlier writing from an identical stranger's and will hold. That is a false alarm, not damage, and was not tested.

## Reproduce

```sh
p=docs/development-evidence/2026-12-26-encrypted-crdt-convergence/hold
for k in order-restored order-identical order-shared; do
  CUT_CASE="$k" node --import "./$p/order-load.mjs" --test --test-name-pattern='^creation across cuts$' test/account-ceremony/content-transfer.test.mjs
done
node "$p/dependents.mjs"
```
