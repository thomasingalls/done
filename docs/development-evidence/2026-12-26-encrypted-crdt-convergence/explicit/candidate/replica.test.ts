import { test, expect } from "vitest";
import { group, withView, encode, type Replica } from "./replica";
import { text, type TextEdit } from "./text";
import { Y } from "../../../../../src/crdt/yjs";

function read(r: Replica<TextEdit>) {
  const { status, prior } = r.state();
  return withView(prior, (d) => ({
    state: encode(Y.encodeStateAsUpdate(d)),
    body: d.getText("body").toString(),
    status: [...status].sort(),
  }));
}
test("real signed offline edits, missing dependencies, re-encryption and cold reconstruction", () => {
  for (const single of [true, false]) {
    const { device, keys } = group(text, single),
      a = device("A"),
      b = device("B"),
      c = device("C");
    const p = a.edit({ op: "insert", index: 0, text: "ab" });
    b.receive(p.wire);
    const x = b.edit({ op: "insert", index: 1, text: "X" });
    const y = a.edit({ op: "delete", index: 1, count: 1 });
    c.receive(x.wire);
    expect(c.state().status.get(x.id)).toBe("waiting");
    expect(read(c).body).toBe("");
    c.receive(y.wire, p.wire);
    a.receive(x.wire);
    b.receive(y.wire);
    expect(read(a).body).toBe("aX");
    expect(read(a)).toEqual(read(b));
    expect(read(b)).toEqual(read(c));
    const r = device("A2"),
      { writer, pos, payload } = keys.open(x.wire);
    const repeated = keys.seal(writer, pos, payload);
    expect(repeated).not.toEqual(x.wire);
    r.receive(repeated, ...c.packets().reverse());
    expect(read(r)).toEqual(read(a));
    expect(r.packets().length).toBe(3);
    const broken = Buffer.from(p.wire);
    broken[19] = broken[19]! ^ 1;
    expect(() => r.receive(broken)).toThrow();
    expect(() =>
      r.receive(group(text, single).device("A").edit({ op: "insert", index: 0, text: "X" }).wire),
    ).toThrow();
    expect(read(r)).toEqual(read(a));
  }
});
test("authorized signer cannot substitute a name, owner or prior prefix", () => {
  const { device, keys } = group(text),
    a = device("A"),
    b = device("B");
  const p = a.edit({ op: "insert", index: 0, text: "abc" });
  b.receive(p.wire);
  const x = b.edit({ op: "insert", index: 1, text: "1" });
  const cont = b.edit({ op: "insert", index: 2, text: "2" });
  const q = keys.open(x.wire).payload;
  for (const [writer, pos, body] of [
    ["B", 1, { ...q, links: [] }],
    ["B", 1, { ...q, links: q.links.map((e: object) => ({ ...e, offset: 2 })) }],
    ["A2", 1, q],
    ["B", 2, { ...keys.open(cont.wire).payload, source: [x.id] }],
  ] as const) {
    const r = device("C"),
      wire = keys.seal(writer, pos, body);
    r.receive(p.wire, wire);
    if (pos === 2) r.receive(x.wire);
    expect(r.state().status.get(keys.open(wire).id)).toBe("invalid");
  }
});
