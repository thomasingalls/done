import { expect, test } from "vitest";
import { build, b64, capture, table, root } from "./input";
import { admit, lab, decide, full } from "./full";
import { Y, hasPendingUpdates } from "../../../../../src/crdt/yjs";

test("the same offered native bytes and labels need the previously acknowledged peer only in one history", () => {
  for (const single of [true, false]) {
    for (const required of [false, true]) {
      const { f, history, open, wires, claim, sign, ids } = lab(required, single);
      const old = build([...f.base, f.own]);
      const action = capture(old, [f.first]);
      const q = claim([0, 1, 2, 6], action);
      const wire = sign(q);
      const result = (w: Buffer) => decide(() => full(open, w, history));
      expect(result(wire)).toBe(required ? "dispute" : "accept");
      // Omitting B breaks C's own observation when required. Including B but omitting A/4 breaks B's.
      expect(
        result(sign(claim([0, 1, 2, 5, 6], capture(build([...f.base, f.note, f.own]), [f.first])))),
      ).toBe("dispute");
      const complete = claim([0, 1, 2, 3, 4, 5, 6], capture(history.current, [f.first]));
      expect(result(sign(complete))).toBe("accept");
      const without = { ...history, rows: new Map(history.rows) };
      without.rows.delete(ids[5]!);
      expect(decide(() => full(open, sign(complete), without))).toBe("wait");
      if (required) continue;
      const dest = admit(open, [...wires].reverse().concat(wires[0]!));
      const delta = full(open, wire, dest);
      expect(b64(delta)).toBe(complete.delta);
      expect(b64(delta)).not.toBe(q.delta);
      const doc = new Y.Doc({ gc: false });
      try {
        Y.applyUpdate(doc, dest.current.state);
        for (let i = 0; i < 2; i++) Y.applyUpdate(doc, delta);
        expect(hasPendingUpdates(doc)).toBe(false);
        expect(doc.getText("body").toString()).toBe("pzx");
      } finally {
        doc.destroy();
      }
    }
  }
});
test("authorized wrong numbering, omitted or misleading dependencies and credentials", () => {
  const { history, f, sign, claim, open, wires, ids } = lab();
  const old = build([...f.base, f.own]);
  const q = claim([0, 1, 2, 6], capture(old, [f.first]));
  const wrong = build([...f.base, f.own, f.late]);
  const shifted = capture(wrong, [f.first]);
  const result = (w: Buffer) => decide(() => full(open, w, history));
  expect(result(sign({ ...q, ...shifted }))).toBe("dispute");
  expect(result(sign({ ...q, delta: shifted.delta }))).toBe("dispute");
  expect(result(sign({ ...q, root: root(table(wrong)) }))).toBe("dispute");
  expect(result(sign({ ...q, prev: ids[0]! }))).toBe("dispute");
  expect(result(sign({ ...q, names: [] }))).toBe("dispute");
  expect(result(sign({ ...q, names: [f.next] }))).toBe("dispute");
  expect(result(sign(claim([0, 1, 2], capture(build(f.base), [f.first]))))).toBe("dispute");
  expect(result(sign(claim([0, 2, 6], capture(build([f.p, f.b, f.own]), [f.next]))))).toBe(
    "dispute",
  );
  expect(result(f.c.seal("B", 2, q))).toBe("dispute");
  const bad = Buffer.from(sign(q));
  bad[13] = bad[13]! ^ 1;
  expect(result(bad)).toBe("dispute");
  expect(decide(() => admit(open, wires.slice(1)))).toBe("wait");
  expect(decide(() => admit(open, [...wires, f.c.seal("A", 1, open(wires[1]!).payload)]))).toBe(
    "dispute",
  );
});
