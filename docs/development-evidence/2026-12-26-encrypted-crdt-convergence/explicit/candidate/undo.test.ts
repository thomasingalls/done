import { expect, test } from "vitest";
import { Y } from "../../../../../src/crdt/yjs";
import { apply, clients, capture, empty, encode, group, withView, type Fact } from "./replica";
import { editing, type Editing } from "./undo";

function local(split: boolean) {
  const d = empty(),
    t = d.getText("body"),
    u = new Y.UndoManager(t, { captureTimeout: Infinity });
  d.clientID = clients.A;
  try {
    const x = capture(d, () => t.insert(0, "x"));
    if (split) u.stopCapturing();
    const y = capture(d, () => t.insert(1, "y"));
    const state = encode(Y.encodeStateAsUpdate(d));
    const undo = capture(d, () => u.undo());
    return { x, y, state, undo, visible: t.toString() };
  } finally {
    u.destroy();
    d.destroy();
  }
}

test("same updates and native state support two different private groupings", () => {
  const lump = local(false),
    split = local(true);
  expect([lump.x, lump.y, lump.state]).toEqual([split.x, split.y, split.state]);
  expect([lump.visible, split.visible]).toEqual(["", "x"]);
  expect(lump.undo).not.toEqual(split.undo);
  for (const single of [true, false]) {
    const { keys, device } = group(editing, single),
      a = device("A");
    const x = a.edit({ op: "insert", index: 0, text: "x" });
    const y = a.edit({ op: "insert", index: 1, text: "y" });
    const first = a.packets();
    const view = withView(a.state().prior, (d) => encode(Y.encodeStateAsUpdate(d)));
    expect([keys.open(x.wire).payload.frame, keys.open(y.wire).payload.frame, view]).toEqual([
      lump.x,
      lump.y,
      lump.state,
    ]);
    const together = a.edit({ op: "undo", of: [x.id, y.id] });
    const resumed = device("A");
    resumed.receive(...first);
    const last = resumed.edit({ op: "undo", of: [y.id] });
    const q = keys.open(last.wire).payload;
    expect(keys.open(together.wire).payload.frame).toEqual(lump.undo);
    expect(q.frame).toEqual(split.undo);
    // Correctly names y but pretends its deletion compensates both insertions.
    const wrong = keys.seal("A", 3, { ...q, command: { op: "undo", of: [x.id, y.id] } });
    const r = device("C");
    r.receive(wrong, ...first);
    expect(r.state().status.get(keys.open(wrong).id)).toBe("impossible");
    expect(withView(r.state().prior, (d) => d.getText("body").toString())).toBe("xy");
    const forged = keys.seal("B", 1, { ...q, command: { op: "undo", of: [y.id] } });
    r.receive(forged);
    expect(r.state().status.get(keys.open(forged).id)).toBe("invalid");
    // With ordinary edit rights B *can* directly delete y.
    const b = device("B");
    b.receive(...first);
    expect(keys.open(b.edit({ op: "delete", index: 1, count: 1 }).wire).payload.frame).toBe(
      split.undo,
    );
  }
});

function replayOrder(rows: Fact<Editing>[], track: string) {
  const d = empty(),
    u = new Y.UndoManager(d.getText("body"), { trackedOrigins: new Set([track]) });
  try {
    for (const f of rows) apply(d, f.payload.frame, f.id);
    d.clientID = clients.B;
    const state = encode(Y.encodeStateAsUpdate(d));
    const depth = u.undoStack.length;
    const frame = depth ? capture(d, () => u.undo()) : null;
    return { state, depth, frame, after: d.getText("body").toString() };
  } finally {
    u.destroy();
    d.destroy();
  }
}
test("a concurrent identical delete must not preempt the tracked deletion", () => {
  for (const single of [true, false]) {
    const { device, keys } = group(editing, single),
      a = device("A"),
      b = device("B"),
      c = device("C");
    const x = a.edit({ op: "insert", index: 0, text: "x" });
    b.receive(x.wire);
    c.receive(x.wire);
    const first = b.edit({ op: "delete", index: 0, count: 1 }),
      other = c.edit({ op: "delete", index: 0, count: 1 });
    b.receive(other.wire);
    const byID = new Map(b.state().prior.map((f) => [f.id, f]));
    const run = (order: string[]) =>
      replayOrder(
        order.map((id) => byID.get(id)!),
        first.id,
      );
    const actual = run([x.id, first.id, other.id]),
      wrong = run([x.id, other.id, first.id]);
    expect(actual.state).toBe(wrong.state);
    expect([actual.depth, wrong.depth, actual.after, wrong.after]).toEqual([1, 0, "x", ""]);
    const undo = b.edit({ op: "undo", of: [first.id] });
    expect(keys.open(undo.wire).payload.frame).toBe(actual.frame);
    // Independent live local Yjs operation between two remote updates.
    const d = empty(),
      t = d.getText("body");
    apply(d, keys.open(x.wire).payload.frame);
    d.clientID = clients.B;
    const u = new Y.UndoManager(t);
    try {
      expect(capture(d, () => t.delete(0, 1))).toBe(keys.open(first.wire).payload.frame);
      apply(d, keys.open(other.wire).payload.frame);
      expect(capture(d, () => u.undo())).toBe(actual.frame);
    } finally {
      u.destroy();
      d.destroy();
    }
    for (const order of [
      [first, other],
      [other, first],
    ]) {
      const r = device("A2");
      r.receive(undo.wire, x.wire, ...order.map((p) => p.wire));
      expect(r.state().status.get(undo.id)).toBe("admit");
      expect(withView(r.state().prior, (d) => d.getText("body").toString())).toBe("x");
      r.edit({ op: "insert", index: 1, text: "!" });
      expect(withView(r.state().prior, (d) => d.getText("body").toString())).toBe("x!");
    }
    // Wrong restoration with the same structural footprint and a genuine signature.
    const evil = device("B");
    evil.receive(x.wire, first.wire, other.wire);
    const substitute = keys.open(evil.edit({ op: "insert", index: 0, text: "Z" }).wire).payload;
    const q = keys.open(undo.wire).payload;
    const fake = keys.seal("B", 2, { ...substitute, command: q.command });
    const r = device("A2");
    r.receive(x.wire, first.wire, other.wire, fake);
    expect(r.state().status.get(keys.open(fake).id)).toBe("impossible");
  }
});
test("concurrent text survives a grouped inverse with the remote insert observed or late", () => {
  const { device } = group(editing),
    a = device("A"),
    b = device("B");
  const x = a.edit({ op: "insert", index: 0, text: "x" }),
    y = a.edit({ op: "insert", index: 1, text: "y" });
  b.receive(...a.packets());
  const add = b.edit({ op: "insert", index: 1, text: "!" });
  for (const late of [false, true]) {
    const branch = device("A");
    branch.receive(...a.packets());
    if (!late) branch.receive(add.wire);
    branch.edit({ op: "undo", of: [x.id, y.id] });
    if (late) branch.receive(add.wire);
    expect(withView(branch.state().prior, (d) => d.getText("body").toString())).toBe("!");
  }
});
