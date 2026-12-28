# Phase 997 · Candidate 2, start a new writer without translating the old branch

Patches 0392–0398 · [Candidate 1](990-candidate-one.md) · [multiplayer scope](../multiplayer-amendment.md)

**Carol can continue sharing new writing after a genuine dependency is lost.** Keep the old encrypted branch exactly as written. Have Carol request a distinct namespace with a new key and get an independently signed approval of her exact first command. Require proof of the new key on later contributions too. Keep the two authorities and the signed packets separate from Yjs. This is a working candidate under one trial approval policy.

## Reproduce the transition

The [generated fixture](branch.ts) creates Bob's disputed B/1, Carol's C/1 child `q`, the fresh C2/1 root `z` and the owner's decision. Receiving the original branch is unnecessary to read the new writing.

```ts
import { blocked, insert } from "./branch"
import { replay, edit } from "./lifetime"

const { scope, original, shared, child, holder, yes } = blocked()
const current = [...shared, holder.wire, yes]
const next = edit(scope, current, { writer: "C2", holder }, insert("!", 1))
const peer = replay(scope, [next.wire, yes, holder.wire, ...shared])
// peer.display.body === "z!" and !peer.state.status.has(child.id)
// Diagnostic preservation check only, never merge this note into the new view.
const saved = replay(scope, original).display.note?.text // "q"
```

| Question | Result |
|---|---|
| Can an earlier copy grant itself a second lifetime? | [991](991-grant.md) requires the existing C credential, a fresh signing key and approval by A. A2, a second device of the same owner, does not have that role. The approver needs an independent way to choose the right petition. |
| Can a peer use the fresh text without private history? | [992](992-successor.md) preserves the old bytes, verifies a peer reply and Undo, and keeps equal letters at different addresses distinct. No automatic translation or inheritance of the previous Undo suffix. |
| What if A approves twice? | [993](993-competition.md) matched all 1,200 prefixes of 240 deliveries. Both complete starts become disputed at C2/1. Dependent writing stops. Concurrent unrelated writing can continue. Copies with the new key can still fork at C2/2. |
| What if a withdrawal depended on a disputed start? | [994](994-withdrawal.md) requires the old failure to remain reproducible with the guard removed, including when A's own approvals cause the dispute. Use `display` for the trial view. The evidence and raw projections are diagnostic only. |
| What can Carol do while waiting? | [995](995-offline.md) appends provisional writing locally, survives an aborted append and lost completion, and releases only the newly signed packets after approval. No guarantee of a timely response. |
| When can a receiver silently choose a different lifetime? | [996](996-authority.md) rules this out for the authority gate with retained evidence. Losing evidence can break it. The executable comparison covered 512 unions of partial views. |

## Assumptions that matter

* One fixed roster and one reserved successor of C. Same-person and independently administered participants. A is another credential, held by Alice in multiplayer. Both public projections and historical decisions are computed locally from encrypted evidence. There is no ordering service. The transition neither revokes C nor rotates access. A justified old command can coexist with new ones.
* The grant and the first signed edit share an identity. A learns that command. Native validity is still checked separately. Neither C nor A can produce an approved start alone with only its own credential. The trial does not decide whether a document owner, another device of Carol, or a wider group should approve. It does not solve authentication of the human to that approver.
* A recipient cannot distinguish a sole approval from the first of two approvals in a partition. Stability requires an assumption about the approver across restores. Even a unique approval does not stabilize disputed editing dependencies. A frozen shared stream does not automatically destroy its signed local history.
* The experiment assumes retained keys and complete evidence. No proof of recoverability after losing credentials, key erasure, safe garbage collection, permanent disclosure policy, bounded memory or support for arbitrary untrusted serialization. The concrete program uses the small generated command grammar, full replay, and existing native Yjs. Earlier tests, reference algorithms, application, service and production formats remain intact. The only edits to earlier experiment modules expose the existing proposal function and reserve one fresh native client number.

## Checks and next decision

Run the [Candidate 1 commands](990-candidate-one.md) over this directory and add `lean "$k/Lifetime.lean" | diff -u "$k/lifetime-cases.json" -` with pipe failure propagation. TypeScript, all 46 tests across 18 files, the three prior Lean checks and the new authority theorem and table passed. The focused run includes both unguarded withdrawal counterexamples. These are isolated generated accounts.

**Next, separate permission to start from dependence on the first edit.** Start Carol against a real anchor, sign just one approval, and let the anchor become disputed only afterward. Compare this candidate to a separately authorized empty start with the exact same first command. Require an unrelated next edit to remain possible without skipping a publisher position or retargeting the disputed one. An empty start alone might simply move the hole one position later. If so, changing the approval message alone buys no continuity. Keep the private branch and both withdrawal controls in this comparison. No general lifetime-allocation or disclosure policy follows from this trial.
