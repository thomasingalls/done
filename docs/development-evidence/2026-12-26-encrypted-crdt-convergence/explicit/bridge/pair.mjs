import * as Y from "yjs";
import assert from "node:assert/strict";
import {
  fixture,
  admitted,
  issue,
  at,
  resolve,
  check,
  full,
  footprint,
  same,
  observe,
  capture,
  targetDelta,
} from "./basis.mjs";

function live(f, to, raw = false) {
  const before = f.source.materialize(),
    dest = to.materialize(),
    oracle = new Y.Doc({ gc: false });
  oracle.clientID = 99;
  const um = (d) => new Y.UndoManager(d.getText("t"), { captureTimeout: 0 });
  const old = um(before),
    next = um(dest),
    ideal = um(oracle);
  const local = (d) =>
    capture(d, (t) => {
      const v = t.toString();
      t.delete(v.indexOf("V"), 1);
      t.delete(v.indexOf("x"), 1);
    });
  const result = [];
  try {
    const delta = local(before);
    const msg = issue(f.source, f.targets);
    assert.equal(Buffer.from(delta).toString("base64"), msg[2]);
    const translated = targetDelta(msg, to);
    // The oracle uses native local commands on the final addresses while
    // observing the same original pair. New runs arrive only after capture.
    const extra = to.frames.length - f.source.frames.length;
    for (const b of to.frames.slice(extra)) Y.applyUpdate(oracle, b, "remote");
    assert.deepEqual(local(oracle), translated);
    for (const b of to.frames.slice(0, extra)) Y.applyUpdate(oracle, b, "remote");
    Y.applyUpdate(dest, translated, "remote");
    Y.applyUpdate(dest, translated, "remote");
    assert.equal(old.undoStack.length, 1);
    // One grouped deletion with two one-unit ranges. No insertions, redo
    // links, selection metadata or old undo history exist before this move.
    const cuts = Y.createDeleteSet();
    for (const [a, spans] of old.undoStack[0].deletions.clients)
      for (const { clock, len } of spans) {
        assert.equal(len, 1);
        const [c, i] = raw ? [a, clock] : resolve(to.entries, at(f.source.entries, [a, clock]));
        cuts.clients.set(c, [{ clock: i, len: 1 }]);
      }
    next.undoStack.push({ deletions: cuts, insertions: Y.createDeleteSet(), meta: new Map() });
    const snapshot = () => {
      if (!raw) assert.deepEqual(observe(dest), observe(oracle));
      result.push(observe(dest)[0]);
    };
    snapshot();
    next.undo();
    ideal.undo();
    snapshot();
    next.redo();
    ideal.redo();
    snapshot();
    return result;
  } finally {
    old.destroy();
    next.destroy();
    ideal.destroy();
    before.destroy();
    dest.destroy();
    oracle.destroy();
  }
}

for (const single of [true, false]) {
  const f = fixture(single),
    { x, u, left, right, source, later, latest, targets, c } = f;
  const lookup = full([left, right, source, later, latest]);
  const a = issue(left, [
      [x.id, 0],
      [x.id, 1],
    ]),
    b = issue(right, [
      [u.id, 0],
      [u.id, 1],
    ]);
  assert.equal(a[2], b[2]);
  const fake = [...a.slice(0, 3), targets],
    real = issue(source, targets);
  // Both bindings pass if a caller can independently pick the branch per slot.
  assert(
    footprint(fake[2]).every((k, i) =>
      [left, right].some((v) => same(at(v.entries, k), targets[i])),
    ),
  );
  assert.deepEqual(real[3], fake[3]);
  assert.notEqual(real[2], fake[2]);
  const read = (body, pos = 1) => c.open(c.seal("C", pos, body));
  const retry = read(real);
  // A direct named action has no claim to a previous native namespace.
  const direct = (action) => action[3].map((p) => resolve(latest.entries, p));
  assert.deepEqual(direct(fake), direct(real));
  assert.equal(retry.id, read(real).id);
  for (const [m, want] of [
    [a, "eligible"],
    [b, "eligible"],
    [real, "eligible"],
    [fake, "dispute"],
    [[...real.slice(0, 3), [targets[0]]], "dispute"],
    [[real[0], issue(later, targets)[1], real[2], targets], "dispute"],
  ]) {
    const received = read(m);
    assert.equal(check(received.payload, lookup), want);
  }
  assert.equal(check(real, full([latest])), "wait");
  assert.throws(() => admitted(c.open, [...f.originals, f.make("A", 1, "UV")]), /publisher fork/);
  const damaged = c.seal("C", 1, real);
  damaged[14] ^= 1;
  assert.throws(() => c.open(damaged));
  for (const to of [later, latest]) {
    const bound = live(f, to),
      stale = live(f, to, true);
    assert.notEqual(bound[1], stale[1]);
    const d = to.materialize();
    try {
      Y.applyUpdate(d, Buffer.from(real[2], "base64"));
      assert.notEqual(observe(d)[0], bound[0]);
      if (!single) console.log({ untranslated: observe(d)[0], bound, stale });
    } finally {
      d.destroy();
    }
  }
}
