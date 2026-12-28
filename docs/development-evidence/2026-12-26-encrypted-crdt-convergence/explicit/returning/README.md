# Phase 902 · Can the editor bring back a forgotten creation?

**Sometimes.** An editor can carry a proof of an earlier creation across an absence. A receiver needs an independent reason the creation belongs to the history it admitted. If both sides have forgotten the link, the returning editor's assertion cannot recreate it. Preserve the local edit, withhold that shared decision and allow unrelated work where the existing ordering rules permit it.

Patch 0303 · generated data only. [Phase 898 question](../898-depth.md) · [899 current receipts](899-premises.md) · [900 authenticated histories](900-membership.md) · [901 cost and limitations](901-distance.md) · [Lean result](Membership.lean).

## What a returning author can do

| Available evidence | What the receiver can independently conclude |
| --- | --- |
| The product's existing acceptance and encrypted update | The ciphertext and its position can be authenticated. In six controls the same opened body fit two different experimental observations. No retrospective occurrence binding follows. |
| A new opening bound before absence, plus a signed acceptance in a stream assumed to have exactly one history | An independently admitted contiguous prefix covering that position suffices. Under a split issuer the same method admitted the wrong deletion. |
| The experimental opening, signed acceptance and a path to the receiver's checked head | The exact creation is recoverable even if a different branch was also signed. Only that publisher's intervening positions matter. An untrusted helper may supply the path. |
| A creation that never reached an admitted prefix | Keep the local work. The original needs ordinary admission before an edit referring to it can take effect. |
| A positive observation of one historic deletion | It settles an exact repeat. It does not generally establish that some other deletion never occurred. |

This leaves an availability obligation. Returning authors cannot have collected positions that did not yet exist when they went offline. A service holding a digest archive, a peer keeping an index or a receiver retaining the compact label table would each put the cost somewhere different. The present trial does not give a pruning policy permission to destroy the last source.

## What was proved

The standalone Lean file imports [the original partial-reader proof](../formal/Retained.lean) unchanged. It separates the facts available when Carol retired the originals from what a later presenter supplies. One stream, one independently held head, and the same distance from that head on both paths are explicit. The relation between a head, its meaning and predecessor is assumed binding wherever used. Neither fairness nor a unique global signed history is assumed for the anchored result.

1. `sameFact` follows both paths backwards. A common head and equal distance force the same bound fact.
2. `preserve` adds only positive observations of previously admitted slots to a supported partial lookup. It preserves support, including when a single source created several slots.
3. `anchored` combines these results with `Retained.sound`. Any definite dependency decision made after that addition agrees with the full reader.
4. `splitHistory` exhibits two distinct heads with locally unambiguous histories. An issuer acknowledging both branches supplies incompatible facts at the same depth. The same dependency query must be accepted in one and disputed in the other.

These are safety results for the abstract lookup. A correct interpretation at admission and a trustworthy retained head are premises. No proof here covers the TypeScript implementation, cryptographic primitives, frame capture, permission changes, eventual availability, duplicate detection or local recovery. Do not infer eventual convergence of devices following different histories.

## Reproduce

From the repository root with Lean 4.36.0 on PATH, use a fresh output directory for the imported proofs.

```sh
x=docs/development-evidence/2026-12-26-encrypted-crdt-convergence/explicit
(
  set -e
  export LEAN_PATH="$(mktemp -d)"
  cd "$x/formal"
  for unit in Closure Reader Retained; do
    lean "$unit.lean" -o "$LEAN_PATH/$unit.olean"
  done
  lean ../returning/Membership.lean
)
./node_modules/.bin/tsc -p "$x/tsconfig.json"
./node_modules/.bin/vitest run --config "$x/vitest.config.ts" --no-cache
node "$x/controls.mjs"
```

[Run the existing Veil comparison and replay independently](../formal/895-branches.md). For just the new generated tests and byte counts add `--reporter=verbose --silent=false returning.test.ts` to the Vitest command.

**Checked here.** TypeScript passed. All 35 tests in eight focused files passed, including 12 returning-author tests. All ten pre-existing removal controls detected their changes. Node warned about unavailable localStorage, which these fixtures do not use. Four new Lean theorems used only standard axioms. The unchanged Veil model still passed its 540-state safety and 2,760-product-state liveness checks, with seven expected counterexamples. All 845 existing projections agreed and 837 changed decisions were detected. Those older checks cover the original model independently. No new Veil search was claimed for the receipt extension.

## Next discriminating case

Compare retaining a compact observation per creation with keeping independently verifiable evidence elsewhere. Retire originals, make the original publisher disappear, and let an editor return with only the evidence available before absence. Check both an exact retry and a genuinely new delete after a previous deletion. Account for the last usable copy of the evidence, including what happens if its custodian is unavailable. Keep the protocol and format choices open until that comparison can explain progress as well as safety.
