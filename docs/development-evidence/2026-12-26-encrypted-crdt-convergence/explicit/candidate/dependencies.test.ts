import { test, expect } from "vitest";
import { group, compare, withView } from "./replica";
import { documentProgram as program, project, localCopy } from "./notes";
import { isolated } from "./continuation";
import { resolve, type Event } from "./isolation";

const insert = (text: string, index = 0) => ({ op: "insert" as const, index, text });
const remove = (index: number) => ({ op: "delete" as const, index, count: 1 });
test("targets survive but the signed insertion no longer matches the cursor", () => {
  const { device, keys } = group(program);
  const p = device("A").edit(insert("xy")),
    b = device("B"),
    c = device("C");
  b.receive(p.wire);
  const tombstone = b.edit(remove(0));
  c.receive(...b.packets());
  const post = c.edit(insert("!"));
  const h = keys.open(post.wire);
  expect(h.payload.links.map((e: { event: string }) => e.event)).toEqual([p.id, p.id]);
  const fork = device("B").edit({ op: "create" });
  const result = resolve([post, p, tombstone, fork].map((w) => keys.open(w.wire)));
  expect(result.historic.get(post.id)).toBe("admit");
  expect(result.status.get(post.id)).toBe("blocked");
  expect(project(result.prior).body).toBe("xy");
  const stripped = [keys.open(p.wire)];
  expect(compare(program, { prior: stripped, author: "C" }, h.payload)).toBe("impossible");
  // Reinterpreting it at another index would succeed, but that is a different promise.
  expect(
    compare(program, { prior: stripped, author: "C" }, { ...h.payload, command: insert("!", 1) }),
  ).toBe("admit");
});

test("an actual anchor, enclosing creation or tracked deletion cannot be treated as an observation", () => {
  for (const single of [true, false]) {
    const { keys } = group(program, single),
      device = isolated(keys);
    const b = device("B"),
      c = device("C"),
      a = device("A");
    const root = b.edit({ op: "create" });
    c.receive(root.wire);
    a.receive(root.wire);
    const child = c.edit({ op: "write", index: 0, text: "child", container: root.id });
    const hide = a.edit({ op: "withdraw", container: root.id });
    const fork = device("B").edit(insert("x"));
    const r = device("A2");
    r.receive(root.wire, child.wire, hide.wire, fork.wire);
    const h = r.state();
    expect(keys.open(hide.wire).payload.links).toEqual([]);
    for (const q of [child, hide]) {
      expect(h.historic.get(q.id)).toBe("admit");
      expect(h.status.get(q.id)).toBe("blocked");
    }
    expect(localCopy(c.state().prior, child.id, "C").text).toBe("child");
    c.receive(fork.wire);
    expect(() => c.edit(insert("unrelated"))).toThrow();
    const d = device("A2");
    d.receive(fork.wire);
    const anchored = d.edit(insert("!", 1));
    d.receive(root.wire);
    expect(d.state().status.get(anchored.id)).toBe("blocked");
  }
});

test("same remaining Undo targets, different native compensation", () => {
  const { keys } = group(program),
    device = isolated(keys);
  const a = device("A"),
    b = device("B");
  const x = a.edit(insert("x")),
    y = a.edit(insert("y", 1));
  b.receive(...a.packets());
  const deleted = b.edit(remove(0));
  a.receive(deleted.wire);
  const inverse = a.edit({ op: "undo", of: [x.id, y.id] });
  expect(keys.open(inverse.wire).payload.links.map((e: { event: string }) => e.event)).toEqual([
    y.id,
  ]);
  const variant = device("B").edit({ op: "create" });
  a.receive(variant.wire);
  const h = a.state();
  expect(h.status.get(x.id)).toBe("admit");
  expect(h.status.get(y.id)).toBe("admit");
  expect(h.historic.get(inverse.id)).toBe("admit");
  expect(h.status.get(inverse.id)).toBe("blocked");
  expect(project(h.prior).body).toBe("xy");
});

test("grouped compensations survive irrelevant exclusion before or after signing", () => {
  for (const early of [false, true]) {
    const { keys } = group(program),
      device = isolated(keys);
    const a = device("A"),
      b = device("B"),
      c = device("C");
    const note = b.edit({ op: "create" }),
      fork = device("B").edit(insert("z"));
    a.receive(note.wire);
    const x = a.edit(insert("x")),
      y = a.edit(insert("y", 1));
    c.receive(...a.packets());
    const mid = c.edit(insert("!", 1));
    a.receive(mid.wire);
    if (early) a.receive(fork.wire);
    const undo = a.edit({ op: "undo", of: [x.id, y.id] });
    if (!early) a.receive(fork.wire);
    const cold = device("A");
    cold.receive(...a.packets().reverse());
    expect(cold.state().status.get(undo.id)).toBe("admit");
    expect(project(cold.state().prior).body).toBe("!");
    cold.edit(insert("?", 1));
    expect(project(cold.state().prior).body).toBe("!?");
  }
});

test("two observers may continue across opposite branches without co-integrating them", () => {
  for (const single of [false, true]) {
    const { device: old, keys } = group(program, single);
    const a = old("A"),
      c = old("C");
    const left = old("B").edit({ op: "create" });
    // Same native slot, different event IDs, neither branch can be chosen.
    const alt = old("B"),
      seed = old("A2").edit(insert("aux"));
    alt.receive(seed.wire);
    const right = alt.edit({ op: "create" });
    a.receive(left.wire);
    c.receive(seed.wire, right.wire);
    const x = a.edit(insert("x")),
      y = c.edit(insert("y", 3));
    const device = isolated(keys),
      r = device("A2");
    r.receive(...a.packets(), ...c.packets());
    const h = r.state();
    expect([h.status.get(x.id), h.status.get(y.id)]).toEqual(["admit", "admit"]);
    expect(project(h.prior).note).toBeNull();
    const end = project(h.prior).body;
    const z = r.edit(insert("!", end.length));
    const packet = keys.open(z.wire);
    expect(packet.payload.forks).toEqual([[left.id, right.id].sort()]);
    const peer = device("C");
    peer.receive(z.wire, ...c.packets(), ...a.packets());
    expect(project(peer.state().prior).body).toBe(end + "!");
    // Both observations are required even though the forked payloads never enter Yjs together.
    const archive: Event[] = r.packets().map(keys.open);
    expect(resolve(archive.filter((e) => e.id !== left.id)).status.get(z.id)).toBe("waiting");
    expect(withView(peer.state().prior, (d) => d.getMap("notes").size)).toBe(0);
  }
});
