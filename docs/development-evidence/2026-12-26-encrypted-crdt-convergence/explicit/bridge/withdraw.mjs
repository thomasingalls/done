import * as Y from "yjs";
import assert from "node:assert/strict";
import { channel, capture, observe } from "./basis.mjs";

function perms(xs) {
  return xs.length
    ? xs.flatMap((x, i) => perms(xs.slice(0, i).concat(xs.slice(i + 1))).map((p) => [x, ...p]))
    : [[]];
}
function trial(single) {
  const c = channel(single),
    docs = [];
  function doc(id, frames = [], gc = false) {
    const d = new Y.Doc({ gc });
    docs.push(d);
    d.clientID = id;
    d.getText("t");
    frames.forEach((f) => Y.applyUpdate(d, f, "remote"));
    return d;
  }
  const signed = (writer, n, frame, deps) =>
    c.seal(writer, n, [deps, Buffer.from(frame).toString("base64")]);
  const frame = (o) => Buffer.from(o.payload[1], "base64");
  function visible(d) {
    return observe(d)[0];
  }
  function contents(snapshot) {
    return Y.decodeUpdate(snapshot)
      .structs.filter((s) => s instanceof Y.Item && s.id.client === 20)
      .map((s) => [
        s.id.clock,
        s.length,
        s.content.constructor.name,
        s.content.getContent().join(""),
      ]);
  }
  try {
    const owner = doc(20);
    const a = capture(owner, (t) => t.insert(0, "b"));
    const anchor = signed("B", 1, a, []);
    const ref = c.open(anchor).id;
    const child = capture(doc(30, [a]), (t) => t.insert(1, "!"));
    const follow = signed("C", 1, child, [ref]);
    const extra = capture(owner, (t) => t.insert(1, "ERASED"));
    const sibling = signed("B", 2, extra, [ref]);
    const erase = capture(owner, (t) => t.delete(0, 7));
    const later = signed("B", 3, erase, [c.open(sibling).id]);
    const z = capture(doc(80), (t) => t.insert(0, "z"));
    const other = signed("A2", 1, z, []);
    // Alice's withdrawal has not seen the B branch. Both directions of
    // eligibility are modeled policy inputs. No authority log is inferred.
    const veto = c.seal("A", 1, ["withdraw", "B"]);
    const orderings = perms([anchor, sibling, follow, other, veto]);
    let exposed = 0;
    const states = new Set();
    for (const order of orderings) {
      const events = order.map((p) => c.open(p));
      const i = events.findIndex((e) => e.writer === "A");
      if (
        events.slice(0, i).some((e) => e.id === ref) &&
        events.slice(0, i).some((e) => e.writer === "C")
      ) {
        const prior = doc(95, events.slice(0, i).map(frame));
        assert(visible(prior).includes("!"));
        exposed++;
      }
      assert.deepEqual(events.find((e) => e.writer === "A").payload, ["withdraw", "B"]);
      const unpriv = events.filter((e) => e.writer === "A2" || e.writer === "C").map(frame);
      // Deliberate bypass of the admission fence exposes the pending consequence.
      const orphan = doc(91, unpriv);
      assert.equal(orphan.getText("t").toString(), "z");
      assert(orphan.store.pendingStructs);
      const replay = doc(92, events.filter((e) => e.writer !== "A").map(frame), true);
      assert.equal(visible(replay), "bERASED!z");
      // Disposable mask. No claim that withdrawn B could authorize an erase.
      replay.getText("t").delete(0, 7);
      assert.equal(visible(replay), "!z");
      states.add(observe(replay)[1]);
      assert.equal(
        contents(Y.encodeStateAsUpdate(replay))
          .map((s) => s[3])
          .join(""),
        "",
      );
    }
    assert.equal(states.size, 1);
    assert.equal(exposed, 40);
    assert.equal(visible(doc(90, [a, child, z])), "b!z");
    assert.equal(visible(doc(90, [z])), "z");
    const saved = doc(90, [a, child]); // private branch with the denied ancestor
    assert.equal(visible(saved), "b!");
    const all = [a, extra, child, z];
    const state = (gc) => {
      const d = doc(91, all, gc);
      d.getText("t").delete(0, 7);
      return Y.encodeStateAsUpdate(d);
    };
    const retained = contents(state(false)),
      cleared = state(true),
      gc = contents(cleared);
    assert.equal(retained.map((s) => s[3]).join(""), "bERASED");
    assert.equal(gc.map((s) => s[3]).join(""), "");
    assert.equal(
      gc.reduce((n, r) => n + r[1], 0),
      7,
    );
    const stranger = doc(93, [cleared], true);
    assert.equal(visible(stranger), "!z");
    const eligible = doc(94, all);
    for (const b of all) Y.applyUpdate(stranger, b);
    assert.notEqual(visible(stranger), visible(eligible)); // withdrawal cannot be undone by redelivery
    assert.equal(visible(stranger), "!z");
    const recovered = doc(96, [...all, frame(c.open(later))]);
    assert.equal(visible(recovered), "!z");
    // A new insertion after b still refers to that invisible position.
    const offline = capture(doc(50, [a]), (t) => t.insert(1, "?"));
    Y.applyUpdate(stranger, offline);
    Y.applyUpdate(recovered, offline);
    assert.equal(visible(stranger), visible(recovered));
    assert.equal(visible(stranger), "!?z");
    // A different native parent relationship defeats text-style masking.
    const root = doc(20),
      nested = root.getMap("root");
    const m = capture(root, () => nested.set("note", new Y.Text()));
    const n = doc(30, [m]);
    const body = capture(n, () => n.getMap("root").get("note").insert(0, "!"));
    const hidden = doc(92, [m, body], true);
    hidden.getMap("root").delete("note");
    const returned = doc(93, [Y.encodeStateAsUpdate(hidden), body]);
    assert(!returned.getMap("root").has("note"));
    assert.equal(n.getMap("root").get("note").toString(), "!");
    return {
      orders: orderings.length,
      childBeforeVeto: exposed,
      retained,
      gc,
      late: visible(stranger),
      nested: returned.getMap("root").size,
    };
  } finally {
    docs.forEach((d) => d.destroy());
  }
}
const result = trial(false);
assert.deepEqual(trial(true), result);
console.log(result);
