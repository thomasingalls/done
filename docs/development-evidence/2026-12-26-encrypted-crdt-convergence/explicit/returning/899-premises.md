# Phase 899 · What could a returning editor prove?

**The missing fact is membership of the exact creation in the receiver's admitted history.** A copy of the old text tells us what the author saw. Authenticating the author tells us who is making the claim. Neither establishes that the receiver checked and admitted this occurrence. Two restorations of one device can both be honest about what they saw.

Patch 0300 · assessment before the returned-evidence trial. [Original protocol](../../README.md) · [orders](../891-orders.md) · [Lean assumptions](../formal/894-closure.md) · [last retention result](../898-depth.md).

## One owner and independent owners

| Existing result | What changes across principals |
| --- | --- |
| A and B. Exact external targets, atomic admission, idempotent repeats, preservation of a losing local branch | None requires that people share an owner. They require the same interpretation of identity, a non-conflicting publisher prefix and correct receiver checks. An author may choose a valid target deliberately. Knowing what a person intended is outside the rule. |
| C. A common admitted set and no substitution, plus bounded scheduling checks | The proof uses grants per writer, not human identity. It assumes fixed authorization, non-equivocating authenticated positions, correct source extraction, and readiness to integrate compatible rows. Safety is independent of scheduling. Progress requires available evidence and processing turns. A malicious writer can strand a dependent stream. |
| F. Retiring older evidence | A new reader cannot accept a producer's assertion that its snapshot means the same thing. It needs a separately established, content-checked prefix. A shared secret alone cannot identify which device made a claim. |
| Product-specific obligations | The single-person recovery policy, local journal and device custody, UI, account credential placement and existing service routes are consumer decisions. Possession of another device's local rows or keys is never a premise for a returning editor. |

For the trial distinguish principal, device, signing credential, Yjs writer, original occurrence, and document. Compare one person with several devices against Alice on two devices, Bob editing offline and Carol receiving. A restored Alice can reuse an existing credential. A separately managed Bob can withhold evidence or supply the wrong creation. Carol must decide using her own authority and anchor. An unrelated valid edit should still go through. Fix permissions for this step. Do not equate evidence of an old admission with current permission to submit.

## What the product already supplies

The [envelope body](../../../../../account-protocol/envelope.ts) contains actor information and Yjs updates. [An acceptance](../../../../../account-protocol/positionDecision.ts) signs a per-credential link covering scope, position, epoch, ciphertext digest and previous link. A reader still needs the historical route, proper keys and predecessor evidence. [The restored-device comparison](../../offline/862-restored.md) distinguishes a lost reply from a different sealed upload. Existing uploads do not bind the experimental occurrence and ancestry fields. A new interpretation supplied after the fact cannot fill that gap. No production message is being proposed here.

## Discriminating cases

1. Hold an accepted original, the same bytes from an independent restoration and an identical dependent edit with different ancestry. Try a bare original, a signed receipt and a proof anchored in the receiver's own cut.
2. Freeze the returning author's evidence **before** the publisher advances. Keep the two authorities apart. A later helper can supply only what it actually retained. Withhold later data and try a signed incompatible history.
3. Include a lost reply, a genuine unoffered creation, missing dependencies, a repeated delete-only event and a fresh deletion after an old deletion. Proof of an old occurrence is not proof of the absence of another.
4. Distinguish the ability to reconstruct a fact with outside help from the ability of a disconnected author to bring it back alone. Measure the receiver's retained evidence, the author's evidence and the cost of any later extension separately.

Keep the identity, authorization, admission and evidence source separable. A general reader needs an independently justified mapping from a historic name to an admitted creation. Making a service an unquestioned judge of plaintext meaning would change the trust model. No formal extension should assume such a mapping appears automatically at a checkpoint.

## Control result

[Generated fixture](lab.ts) · [focused test](../returning.test.ts). Two configurations with independent Ed25519 device keys, a generated acceptance key and a generated content key, fixed historical authority and position one. For each of three paired cases per configuration, seal one real v2 envelope, generate one service signature in memory, authenticate the position against the independently known initial link, open the envelope and compare the encoded body with the alternative.

All six accepted and opened bodies matched the paired alternative exactly. The pairs were independent identical insertions, identical children of different parents, and identical deletions of different letters. In every case the phase 897 observations differed. This does not equate two sealed envelopes. It shows the missing distinction **inside one authenticated plaintext**. A later author cannot supply it retroactively from the current receipt alone.

From the repository root use `x=docs/development-evidence/2026-12-26-encrypted-crdt-convergence/explicit`, then `./node_modules/.bin/tsc -p "$x/tsconfig.json"` and `./node_modules/.bin/vitest run --config "$x/vitest.config.ts" --no-cache --reporter=verbose --silent=false returning.test.ts`. Nothing is sent to a service.
