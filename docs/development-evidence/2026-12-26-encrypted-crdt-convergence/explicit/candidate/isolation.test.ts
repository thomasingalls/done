import { test, expect } from "vitest";
import { group, evaluate, withView } from "./replica";
import { documentProgram as program, project } from "./notes";
import { resolve, type Event } from "./isolation";

test("same signed packets, independent writing, neither sibling promoted", () => {
  for (const single of [true, false]) {
    const { keys, device } = group(program, single);
    const note = device("B").edit({ op: "create" });
    const twin = device("B").edit({ op: "insert", index: 0, text: "z" });
    const a = device("A"),
      c = device("C");
    a.receive(note.wire);
    c.receive(note.wire);
    const post = a.edit({ op: "insert", index: 0, text: "independent" });
    const child = c.edit({ op: "write", index: 0, text: "!", container: note.id });
    const facts: Event[] = [note, twin, post, child].map((m) => keys.open(m.wire));
    expect(evaluate(program, facts).status.get(post.id)).toBe("blocked");
    for (const order of [facts, facts.slice().reverse()]) {
      const h = resolve(order);
      expect(h.historic.get(child.id)).toBe("admit");
      expect(h.status.get(child.id)).toBe("blocked");
      expect(h.status.get(post.id)).toBe("admit");
      expect(h.status.get(note.id)).toBe("fork");
      expect(h.status.get(twin.id)).toBe("fork");
      expect(h.prior.map((f) => f.id)).toEqual([post.id]);
      expect(project(h.prior).body).toBe("independent");
      expect(h.prior[0]!.payload.source).toEqual([note.id]);
    }
  }
});
test("a command impossible before exclusion never becomes acceptable by losing its obstacle", () => {
  const { device, keys } = group(program);
  const p = device("A").edit({ op: "insert", index: 0, text: "xy" });
  const c = device("C"),
    b = device("B");
  c.receive(p.wire);
  b.receive(p.wire);
  const fill = b.edit({ op: "insert", index: 1, text: "z" });
  const fork = device("B").edit({ op: "create" });
  const original = c.edit({ op: "insert", index: 1, text: "!" });
  const raw = keys.open(original.wire).payload;
  const invalid = keys.open(keys.seal("C", 1, { ...raw, source: [p.id, fill.id].sort() }));
  const rest = [p, fill, fork].map((m) => keys.open(m.wire));
  const broken = resolve([...rest, invalid]);
  expect(broken.historic.get(invalid.id)).toBe("impossible");
  expect(broken.status.get(invalid.id)).toBe("impossible");
  expect(project(broken.prior).body).toBe("xy");
  expect(project(resolve([...rest, keys.open(original.wire)]).prior).body).toBe("x!y");
});
test("losing evidence does not mean an observation is safe to ignore", () => {
  const { keys, device } = group(program);
  const b = device("B").edit({ op: "create" });
  const a = device("A");
  a.receive(b.wire);
  const seen = a.edit({ op: "insert", index: 0, text: "root" });
  const offer = keys.open(seen.wire);
  const h = resolve([offer]);
  expect(h.status.get(seen.id)).toBe("waiting");
  expect(withView(h.prior, (d) => d.getText("body").toString())).toBe("");
  const twin = device("B").edit({ op: "insert", index: 0, text: "q" });
  const alt = keys.open(twin.wire);
  const both = keys.open(keys.seal("A", 1, { ...offer.payload, source: [b.id, twin.id].sort() }));
  expect(resolve([keys.open(b.wire), alt, both]).historic.get(both.id)).toBe("invalid");
});
