# Phase 913 · Independent authors, verification and the limits of retirement

**Continue with the general replication design. Defer a permanent format.** The same rules handled ordinary shared notes and a generated done card tree, including a signed encrypted exchange without another author's private journal. The immediate design constraint is what a new member may learn and how the first state they receive is justified. Retention and key policy have to answer this together.

Patch 0314. All work here is local, generated and experimental. The existing product, stored formats, wire protocol and service remain unchanged. The experimental payloads are **not** compatible with production readers. Earlier [A–C and F results](../README.md) and [returning-author probes](../returning/README.md) remain separate.

## Where the pass reached

| Branch | Evidence | Limit |
| --- | --- | --- |
| [Scope · 903](903-scope.md) | Distinguishes owner, device, credential, writer, occurrence, scope, authority and visibility | Fixed initial bindings are inputs |
| [A–B · 904](904-effects.md) | 414 delivery orders, duplicate handling, restored collisions, withheld evidence, cross-author targeting and a real generated card structure | Explicit targets cannot describe every implicit effect of deleting a parent |
| [C · 905](905-permission.md) | Four Lean results about historical editing grants. Veil checked safety and two progress properties, with six required counterexamples | No proof of key distribution, computation of authority boundaries, or implementation equivalence for all inputs |
| [D · 906](906-journal.md) | Offline journal survives interrupted transactions, lost completion, undo/redo and restored copies in fake IndexedDB | No bounded retention of unsent local branches, physical crash guarantee or automatic branch recovery |
| [E · 907](907-exchange.md) | Fresh recipients independently check encrypted claims and signed positions. Real permission checks on pure deletes, changed roles and different generation keys | Assumes an independent authority history. Deliberate targeting by a permitted writer is possible |
| [F · 908](908-retirement.md) | Distinguishes creation and deletion facts, receipt links, local pages and externally held complete pages. Signed producer alterations failed | Withholding the last proof can prevent progress. A new member has no prior commitment |
| [G · 909](909-cost.md) and [910](910-ranges.md) | Measured replay, retained bytes and envelopes. A 7-byte Yjs deletion produced 751,566 reference payload bytes. Grouping preserved the exact references in 212 payload bytes for one paste | Fragmented edits remain costly. The scan still expands units |
| [Combined · 911](911-combined.md) | 120 orders through an authority change, interruption, retirement and a new credential | Returning with prior commitments differs from joining for the first time |
| [Disclosure · 912](912-visibility.md) | A new-key-only recipient learned old deleted writing from the lossless document | Membership in a current workspace does not settle permission to read its past |

## Candidate contract across applications

1. **Name an original offline.** The writer lifetime owns its slots. Keep exact occurrence, bytes and cross-transaction ancestry. A different ciphertext can reoffer the same original. A restored twin cannot silently replace it. A bit-for-bit clone of the entire identity is indistinguishable from a retry.
2. **Resolve authority independently.** Verify the signer, historical permission at its position, continuity, writer ownership and content. Resolve every required target against admitted evidence before applying. Missing evidence, contradictions, exact repeats, revoked work and a signed fork require different outcomes. A known fork defeats the shared-history assumption.
3. **Keep the local observation separate.** A visible edit can be recoverable locally and ineligible for shared history. A shared descendant can also become invisible. Give consumers access to these distinctions before destroying any recovery route.
4. **Replace only an independently checked prefix.** Specify the facts required to verify future effects and retries, the facts required for historic fork detection, the private recovery material and the custodian of each. The scheduler cannot solve absence of evidence. A valid independent operation needs a turn even when another participant withholds its own work.
5. **Expose the actual disclosure boundary.** A lossless checkpoint, a new visible document and an independently justified checkpoint are three different promises. Choose the supported join assumptions before disclosing the first byte.

These are proposed semantics. They do not require multiple people in done. Yjs-specific extraction, application rendering and identity-provider decisions must not become the general definition of admission. Application authors still have to define the meaning of container deletion and the recovery experience. No second engine is needed to test that split yet.

## Where to decide next

**First decide what a newly authorized principal is entitled to learn.** My recommendation is to distinguish full-history participants from those invited to see only a chosen starting view. Use full history with an explicit grant as the reference. If restricted joins are a goal, compare two worlds with the same visible starting text and different hidden origins. Require a fresh reader to explain what an old offline edit can name, who attests that starting view and what information is exposed. Withhold the join when the required independent basis is missing. This is a separate choice from allowing another device of an existing owner.

- If retaining the entire history is acceptable, keep independently verifiable replay available and price custody, metadata and access to old generations. Full-history replay and a trusted starting authority are distinct trust models.
- If prior deleted writing is out of scope, do not send the lossless checkpoint. A new independently authorized starting point may break continuity for old offline work. Keep the old branch available for explicit recovery and test both successful and impossible references.
- For either policy, choose what a parent deletion means to another author's unseen descendant. The least destructive starting assumption is to preserve a recovery route even if the CRDT makes the descendant invisible.
- Before a production design, test historical writer allocation across offline sessions, signed-fork handling after retirement, hostile resource bounds, atomic restore with real storage and authority transitions, and costs on actual application workloads. The experiment has not authorized any deployed change.

## Reproduce from the repository root

```sh
x=docs/development-evidence/2026-12-26-encrypted-crdt-convergence/explicit
./node_modules/.bin/tsc -p "$x/tsconfig.json"
./node_modules/.bin/vitest run --config "$x/vitest.config.ts" --no-cache
node "$x/controls.mjs"
python3 "$x/multiplayer/check.py" "$VEIL_CHECKOUT"
python3 "$x/formal/check.py" "$VEIL_CHECKOUT"
```

Set `VEIL_CHECKOUT` to the clean [phase 895 build](../formal/895-branches.md). For just the new generated cases and costs, add `multiplayer.test.ts --reporter=verbose --silent=false` to Vitest. The earlier [membership proof](../returning/README.md) has its own instructions.

**Combined check.** TypeScript passed. All 58 focused tests across nine files passed, including 23 new cases. All ten earlier removal controls detected their changes. The new Lean and Veil checks passed with six expected witnesses, and the unchanged phase C models, seven earlier counterexamples and returning-author proof still passed. The existing replay comparison agreed on 845 observations and detected 837 changed decisions. That replay covers the older model, not end-to-end equivalence of the new code. Node reported that localStorage was unavailable. The new journal cases explicitly use fake IndexedDB.

No production tests, user data, account service, live network, packaged app or physical storage were involved. Patches 0304–0314 keep the independent earlier experiments intact.
