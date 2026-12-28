import { test, expect } from "vitest";
import { example, build, capture, table, root } from "./input";
import { Y, hasPendingUpdates } from "../../../../../src/crdt/yjs";

test("966 · equal native bytes, equal receiver evidence and unequal private observations", () => {
  for (const single of [true, false]) {
    const { base, late, first, sibling, own, c } = example(single);
    const old = build([...base, own]),
      more = build([...base, own, late]);
    const fromOld = capture(old, [first]),
      fromNew = capture(more, [sibling]);
    expect(fromOld.delta).toBe(fromNew.delta);
    expect(fromOld.names).not.toEqual(fromNew.names);
    expect(fromOld.root).not.toBe(fromNew.root);
    const packet = c.seal("C", 2, fromOld);
    const histories = [...base, own, late];
    // World L has not integrated late. World R integrated it privately but
    // presents the valid old observation. Only this local trace differs.
    const compare = (sawLate: boolean) => {
      const actual = sawLate ? more : old;
      const d = new Y.Doc({ gc: false });
      try {
        Y.applyUpdate(d, actual.state);
        Y.applyUpdate(d, Buffer.from(fromOld.delta, "base64"));
        expect(hasPendingUpdates(d)).toBe(false);
        return {
          facts: {
            history: structuredClone(histories),
            table: table(build(histories)),
            open: c.open(packet),
          },
          accurate: root(table(actual)) === fromOld.root,
          visible: d.getText("body").toString(),
        };
      } finally {
        d.destroy();
      }
    };
    const L = compare(false),
      R = compare(true);
    expect(L.facts).toEqual(R.facts);
    expect([L.accurate, R.accurate]).toEqual([true, false]);
    expect(L.visible).toBe(old.text[0]! + old.text.slice(2));
    expect(R.visible).toBe(old.text);
    console.log({ old: old.text, late: more.text, fromOld: L.visible, onNew: R.visible });
  }
});
