# Phase 875 · Can the device work out what has to wait?

**Yes, from the evidence alone.** In 4,000 generated collisions the computed hold caused no damage and left nothing waiting inside Yjs. Stopping only the contradictory publisher, which is today's decision, damaged 1,785 of them.

26 December 2026 · patch 0276 · test only · [comparison](weigh.mjs) · [generated histories](dependents.mjs) · [output](dependents.txt) · [application, streams](order.mjs) · [output](order.txt) · [application, snapshot](order-cuts.mjs) · [output](order-cuts.txt).

## The rule

Start with the identifiers two pieces of evidence disagree about. An update has to wait if it does any of the following.

- Claims or deletes a disputed identifier
- Is anchored to one, on either side or as its container
- Refers to something that only a waiting update supplies
- Comes later in the same publisher's stream

Repeat until nothing changes. The result is one number per publisher: the last position that may be admitted. Nothing in the test tells the rule which identifier is disputed.

## In the application

In the [phase 872](872-scope.md) sequence the rule admitted `S`, held the deletion with `T`, and held `U` behind it. The device showed `B!_S` at 0/1 and kept that through a cold reopen, where it computed the same answer again. It worked with the original in a stream and with the original only in a pruned snapshot, on ordinary and reduced stores.

## Generated histories

Three devices insert, delete, create cards and edit titles, each having read a random part of the others. A fourth types offline at an identifier one of them also uses. Each history runs twice, the second time with the offline typing at its own identifier. No other device saw that typing, so their updates are identical in both runs. **Any difference on screen after receiving is damage from the shared identifier.**

| Policy, 4,000 histories | Damaged | Left waiting in Yjs | Admitted |
| --- | ---: | ---: | ---: |
| No hold | 4,000 | 0 | 38,013 of 38,013 |
| Stop only the contradictory publisher | 1,785 | 3,047 | 20,067 |
| **Computed hold** | **0** | **0** | 10,101 |
| Computed hold, one rule removed at a time (six variants) | 0 to 930 | 442 to 1,696 | |
| Computed hold, but the read missed `A` | 3,881 | 143 | 32,883 |

Each of those six is necessary. Removing any one produced damage or stuck updates. The last row repeats [phase 874](874-order.md): the calculation is only as good as the evidence it is given.

These histories are small, dense and always contain a collision. **The proportions compare policies. They are not rates anyone would see.** In a real account far more writing would be independent.

## One faulty device must not stop everyone

The rule above treats both sides of a dispute alike. That gives a faulty device leverage. If it re-claims old text that everyone started from, every healthy edit near that text would wait.

| Faulty device re-claims shared starting text | Healthy updates admitted | Damaged |
| --- | ---: | ---: |
| Both sides treated alike | 14,796 of 38,013 | 0 |
| Starting text counts as settled | **38,013 of 38,013** | 0 |

If every honest device began with that text, honest edits can only mean the original, so only the faulty stream has to stop. That matches the November 30 decision. **An admitted snapshot does not settle identifiers this way.** An earlier version of this record said it could. [Phase 878](878-premise.md) has the counterexample.

This distinction was tested on generated histories only. In the application the device has to know which of its writing came from the common starting point. A local reduction merges later writing with it, so that boundary may not survive one. **A faulty device can still make others wait** on anything written after that starting point.

## What a computed hold does not do

It does not decide which letter should win, repair writing already lost, or let a stream continue past its first dependent update. A held stream stays held until someone settles the dispute.

## Reproduce

```sh
p=docs/development-evidence/2026-12-26-encrypted-crdt-convergence/hold
node "$p/dependents.mjs"
for k in order order-cuts; do
  CUT_CASE="$k" node --import "./$p/order-load.mjs" --test --test-name-pattern='^creation across cuts$' test/account-ceremony/content-transfer.test.mjs
done
```

`SEEDS` changes the number of histories. The default took about 20 seconds.
