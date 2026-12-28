# Phase 990 · Candidate 1, continue writing after a peer contradicts itself

Patches 0384–0391 · [unchanged Candidate 0](README.md) · [amendment](../multiplayer-amendment.md)

**Alice can keep publishing when she merely observed Bob's disputed note.** Alice's old message stays byte-for-byte intact. She can append, receive a reply and continue after reopening the encrypted packets. Neither of Bob's claims is integrated. When Alice really needs the disputed creation, continuity is still unresolved. A separate visibility problem prevents unrestricted adoption.

## What changed in the candidate

The replicated value remains a set of authenticated, encrypted operations. Use [the new device factory](continuation.ts) and its `read()` method for the trial display. `state()` is a diagnostic view of complete evidence. No claim that `project(state.prior)` alone is now a safe display.

```ts
import { isolated } from "./continuation"

const device = isolated()
const b = device("B"), restored = device("B"), a = device("A")
const note = b.edit({ op: "create" })
a.receive(note.wire)
a.edit({ op: "insert", index: 0, text: "independent" })
const twin = restored.edit({ op: "insert", index: 0, text: "z" })
a.receive(twin.wire)
a.edit({ op: "insert", index: 11, text: "!" })
const peer = device("C")
peer.receive(...a.packets().reverse())
// peer.read().body is "independent!" and peer.read().note is null
```

| Decision | Evidence |
|---|---|
| Keep the historical check independent of today's eligibility. A valid contribution must also reproduce its exact signed command after relevant exclusions. | [983](983-isolation.md) preserves the old command, refuses a falsely declared insertion even when later removal would make it possible. |
| Require positive evidence for a new command that omits an earlier observation. | [984](984-continuation.md) signs a pair of existing event IDs in an optional experimental field. Supplying the actual signed facts late changes waiting into acceptance. Never regenerate an already signed continuation. |
| Keep the second native replay for now. | [985](985-dependencies.md) shows that the original targets can all survive while the cursor or the meaning of Undo changes. |
| Require separate treatment for visibility. | [986](986-limits.md) reproduces a new exposure. [987](987-visibility.md) withholds an uncertain note without deciding permanent authority. |
| Keep the older implementation as an independent oracle. | [988](988-agreement.md) matches all 1,440 honest deliveries. In 240 fork deliveries only the original independent text and its continuation survive. |
| Restrict projection to closed observations only if relevant disputed positions are also preserved. | [989](989-restriction.md) proves the model result in Lean. All 72 generated closed subsets agree. |

## Two choices to keep explicit

**1. When a historically valid withdrawal can no longer be applied, who may restore visibility?** A legitimate owner typed after a disputed creation, then withdrew an unrelated note. Losing the earlier command blocks the withdrawal under the contiguous prefix rule. In one case isolating the note's author now saves the note while losing the instruction hiding it. Candidate 1's trial reader withholds the note and signals uncertainty. This can let a conflicting owner suppress the note indefinitely. Using only live commands can silently redisplay it. The comparison concerns already entitled key holders. No new reader gained a key. My recommendation is to keep the uncertain state until an independently authorized decision resolves it. Before making that a requirement, settle whether these controls need their own authority history independent of text positions.

**2. What starts a new writer after a genuine dependency is lost?** C/1 wrote q inside Bob's note. C then wants to write z in an unrelated root. Reusing the position creates another fork. Jumping to C/2 omits the required predecessor. Reusing clock zero creates a second meaning for one native address. Skipping it leaves Yjs pending. The old branch remains recoverable from the packets. No automatic copy or authority transition was introduced.

**Next candidate change.** Test an explicitly authorized new writer lifetime for C while preserving the original private branch. Require that a second restored holder cannot silently authorize a competing lifetime, that old references never retarget, and that an independent peer can verify the transition. Compare the cost of requiring another authorized device with a provisional, offline-only branch. Preserve the visibility counterexample as a required check. Do not select the authority or disclosure policy by accident.

## Scope and checks

Generated, bounded, in-memory examples with a fixed set of credentials, complete retained evidence, existing Yjs and no trusted ordering service. Recovering a packet set is not a durable journal test. The reader reopens and replays history repeatedly. No complexity claim, bounded storage, hostile-input decoder, revocation of keys, general history convergence proof or product behavior change. The experimental witness IDs are inside the private encrypted command only. Earlier experiments, application formats and service code remain unchanged.

From the repository root with installed dependencies and Lean 4.36:

```sh
x=docs/development-evidence/2026-12-26-encrypted-crdt-convergence/explicit
k="$x/candidate"
./node_modules/.bin/tsc -p "$k/tsconfig.json" --pretty false
./node_modules/.bin/vitest run --configLoader runner --config "$k/vitest.config.ts" --no-cache
export LEAN_PATH="$(mktemp -d)"
lean --root="$x/unseen" -o "$LEAN_PATH/Source.olean" "$x/unseen/Source.lean"
lean "$k/Undo.lean"
lean "$k/Isolation.lean"
```

33 tests passed in 12 files, including all 12 earlier candidate checks and positive reproductions of the failures. TypeScript and the three Lean files passed. These checks cover the candidate directory only.
