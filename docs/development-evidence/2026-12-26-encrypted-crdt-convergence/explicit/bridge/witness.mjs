import * as Y from "yjs";
import assert from "node:assert/strict";
import { fixture, issue, observe, bytes, at, check, targetDelta } from "./basis.mjs";
import { archive, selective } from "./index.mjs";
function accept(cut, anchor, open) {
  // Inputs on this side are the checked current snapshot, its own address
  // bindings, the retained old root, existing IDs and keys. No source frames.
  const d = new Y.Doc({ gc: false });
  d.clientID = 110;
  Y.applyUpdate(d, cut.state);
  const known = new Set(cut.known);
  return {
    receive(packet, paths) {
      const o = open(packet);
      if (known.has(o.id)) return "duplicate";
      const outcome = selective(o.payload, anchor, paths);
      if (outcome === "eligible") {
        Y.applyUpdate(d, targetDelta(o.payload, cut));
        observe(d);
        known.add(o.id);
      }
      return outcome;
    },
    observe: () => observe(d),
    saved: () => ({ entries: cut.entries, state: Y.encodeStateAsUpdate(d), known: [...known] }),
    follow() {
      d.getText("t").insert(1, "!");
      return observe(d);
    },
    close: () => d.destroy(),
  };
}
const counters = { matched: 0, waiting: 0, retries: 0 };
for (const single of [true, false]) {
  const { c, x, u, left, right, source, later, latest, targets } = fixture(single);
  const unshared = archive(source.entries);
  const localCommand = issue(source, targets, unshared.root);
  assert.equal(
    selective(
      localCommand,
      new Set([archive(left.entries).root, archive(right.entries).root]),
      unshared.offer(localCommand),
    ),
    "wait",
  );
  const badTable = {
    entries: [
      [[73, 0], targets[0]],
      [[73, 1], targets[1]],
    ],
  };
  const foreign = archive(badTable.entries);
  for (const v of [left, right, source]) {
    const table = archive(v.entries),
      anchors = new Set([table.root]);
    const wanted =
      v === left
        ? [
            [x.id, 0],
            [x.id, 1],
          ]
        : v === right
          ? [
              [u.id, 0],
              [u.id, 1],
            ]
          : targets;
    const good = issue(v, wanted, table.root);
    const bad = [...good.slice(0, 3), v === source ? targets.slice().reverse() : targets];
    const proofs = structuredClone(table.offer(good));
    // A competing well-formed commitment is not a trusted one.
    if (v === left) {
      const forged = ["erase", foreign.root, good[2], targets];
      const contradictory = c.open(c.seal("C", 1, forged)).payload;
      assert.equal(selective(contradictory, anchors, foreign.offer(forged)), "wait");
      assert.equal(
        selective(contradictory, new Set([foreign.root]), foreign.offer(forged)),
        "eligible",
      );
      assert.equal(selective(good, anchors, foreign.offer(forged)), "wait");
    }
    for (const dest of [later, latest]) {
      const oracle = dest.materialize();
      const cut = {
        entries: structuredClone(dest.entries),
        state: Y.encodeStateAsUpdate(oracle),
        known: [],
      };
      const restricted = accept(cut, new Set(), c.open);
      const reader = accept(cut, anchors, c.open);
      const before = observe(oracle);
      const packet = c.seal("C", 1, good);
      const damaged = structuredClone(proofs);
      damaged[1][0][1][0] = "altered";
      const invalid = structuredClone(proofs);
      invalid[1][2][0] = "altered";
      for (const path of [
        [],
        proofs.slice(1),
        proofs.slice(0, 1),
        [proofs[0], proofs[0]],
        damaged,
        invalid,
      ]) {
        assert.equal(reader.receive(packet, path), "wait");
        assert.deepEqual(reader.observe(), before);
        assert.deepEqual(reader.saved().known, []);
        counters.waiting++;
      }
      assert.equal(restricted.receive(packet, proofs), "wait");
      assert.deepEqual(restricted.observe(), before);
      restricted.close();
      for (const msg of [bad, good]) {
        // Independent source lookup. For each case the bad offer is a
        // counterfactual, never admitted as a receipt at C1.
        const want = check(msg, (_, k) => at(v.entries, k));
        assert.equal(want, msg === good ? "eligible" : "dispute");
        if (msg === good) {
          // Independent native effect for this fixture.
          const chars = v === left ? "xy" : v === right ? "UV" : "xV";
          const t = oracle.getText("t");
          oracle.transact(() => {
            for (const ch of chars) t.delete(t.toString().indexOf(ch), 1);
          });
        }
        const tested = msg === good ? reader : accept(cut, anchors, c.open);
        assert.equal(tested.receive(c.seal("C", 1, msg), proofs), want);
        assert.deepEqual(tested.observe(), observe(oracle));
        counters.matched++;
        if (tested !== reader) tested.close();
      }
      const again = accept(structuredClone(reader.saved()), anchors, c.open);
      assert.equal(again.receive(c.seal("C", 1, good), []), "duplicate");
      assert.deepEqual(again.observe(), observe(oracle));
      counters.retries++;
      oracle.clientID = 110;
      oracle.getText("t").insert(1, "!");
      assert.deepEqual(again.follow(), observe(oracle));
      again.close();
      reader.close();
      oracle.destroy();
    }
    if (!single && v === source)
      console.log({
        table: bytes(v.entries).length,
        paths: bytes(proofs).length,
        rootBytes: Buffer.from(table.root, "hex").length,
        latestBindings: bytes(latest.entries).length,
      });
  }
}
console.log(counters);
