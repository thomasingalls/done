# Phase 1005 · Candidate 3, one signing lifetime across a lost insertion

Patches 0399–0406 · [Candidate 2](997-candidate-two.md) · [scope](../multiplayer-amendment.md)

**Separate permission to write from the first command. That alone preserves permission, but leaves the publisher stuck.** In the bounded alternative a single approval reserves two native addresses. A peer can then check a transition to the second address using the exact lost command and its dispute evidence. This keeps the same credential, publisher and consecutive signed positions while giving the new native history a fresh clock zero.

| Trial | After the first insertion loses its real anchor | Can Carol share a new root edit? |
|---|---|---|
| [998 · approval bound to the first edit](998-attached.md) | The approval exists but its position leaves the eligible projection. | No |
| [999 · empty authorization position](999-detached.md) | The authority position stays eligible. The same insertion with the same native bytes and targets is still blocked. | No. Signatures can pass while independent replay refuses the hole. |
| [1000 · empty authorization with one reserve](1000-reserve.md) | The original stays in verified history. The effective source excludes it on positive evidence. | Yes, for this direct anchor dispute. The new insertion and its continuation use 77:0 and 77:1. |

## Run the example

```ts
import { reserve } from "./reserve"
import { inspect, resume, write } from "./detached"
import { insert } from "./branch"

const { scope, holder, after, before, key, original } = reserve()
const r = resume(scope, after, holder, "r")
const more = write(scope, [...after, r.wire], key, insert("!", 1))
const peer = inspect(scope, [more.wire, r.wire, ...after.slice().reverse()])
// peer.display.body === "r!"
// Preservation diagnostics for the author only
const earlier = inspect(scope, before).display.body // "xz"
const privateNote = inspect(scope, original).display.note?.text // "q"
```

Both configurations use generated keys, ordinary Yjs insertions and independent replay. The approving role is still trial policy. A direct dispute is required. No renewal from missing evidence, arbitrary reinterpretation of signed updates or trusted ordering service. The new approval has to be chosen before the loss. An earlier single-address approval cannot be silently upgraded.

## Checks and boundaries

* [1001](1001-evidence.md) withholds each prerequisite and substitutes signed claims. A fresh key restored with the old branch can sign a competing position. Both contributions at that position stop once known.
* [1002](1002-withdrawal.md) requires both raw visibility failures and preserves the guarded result, including after a late conflict on the very position used to justify the restart. Use `display`. Raw state and earlier cuts are diagnostic. There is still no permanent rule for resolving an owner's conflicting instructions.
* [1003](1003-disclosure.md) separates two privacy outcomes. The original C/1 note `q` stays private. The later C2/2 insertion `z` **must be available as complete evidence** to readers that admit this restart. They can read it even when it never appears on screen. If it has never left Carol's device, do not infer permission to send it. Keeping it private leaves the peer waiting. A second lost anchor exhausts the single reserve.
* [1004](1004-gap.md) proves the native address constraint in Lean under explicit premises. Across 1,024 reconstructions the display matched a separate executable prediction, and encoded state matched independently executed Yjs commands. This covers the generated trace. Neither the general protocol nor cryptography is proved.

Run the [candidate commands](990-candidate-one.md) plus `lean "$k/Lifetime.lean" | diff -u "$k/lifetime-cases.json" -` and `lean "$k/Gap.lean" | diff -u "$k/gap.json" -` with pipe failure propagation. All 60 tests in 25 files passed, including every earlier candidate check. TypeScript, five Lean files and both prediction tables passed. No change to production verification, storage, messages or service.

## Next decision

Keep the detached grant as a comparison point. Keep the spare as a feasibility result. A fixed supply is exhaustible. A larger supply cannot solve the disclosure problem.

**Next test the boundary between private acceptance and publication.** [995](995-offline.md) already distinguishes the local journal from release. Can an offline author give a private creation an exact identity immediately, and allocate a shared publisher position only at explicit release? Compare a never-released draft with a packet that may already have reached a peer before a lost reply. Include a restored copy and a dependent edit. Require the original private bytes to survive, no position reuse after possible release, no implicit sharing and no reinterpretation of existing references. This determines whether two kinds of history can avoid the disclosure cost for genuinely private writing. It does not repair evidence that has already escaped.
