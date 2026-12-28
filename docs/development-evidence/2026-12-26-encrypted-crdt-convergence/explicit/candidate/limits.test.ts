import { test, expect } from "vitest";
import { group, evaluate, decode } from "./replica";
import { documentProgram as program, project } from "./notes";
import { isolated } from "./continuation";
import { Y } from "../../../../../src/crdt/yjs";
const insert = (text: string, index = 0) => ({ op: "insert" as const, index, text });

test("prior loss on the owner stream can redisplay an independently withdrawn note", () => {
  for (const single of [true, false]) {
    const { keys } = group(program, single),
      device = isolated(keys);
    const c = device("C"),
      b = device("B"),
      a = device("A");
    const note = c.edit({ op: "create" });
    c.edit({ op: "write", index: 0, text: "hidden", container: note.id });
    const anchor = b.edit(insert("x"));
    a.receive(anchor.wire, ...c.packets());
    const dependent = a.edit(insert("!", 1));
    const hide = a.edit({ op: "withdraw", container: note.id });
    expect(project(a.state().prior).note).toBeNull();
    const twin = device("B").edit(insert("y"));
    a.receive(twin.wire);
    const h = a.state();
    expect(h.status.get(dependent.id)).toBe("blocked");
    expect(h.historic.get(hide.id)).toBe("admit");
    expect(h.status.get(hide.id)).toBe("blocked");
    const old = evaluate(program, a.packets().map(keys.open));
    for (const prior of [h.prior, old.prior]) expect(project(prior).note?.text).toBe("hidden");
  }
});

test("a truly missing author position makes both native continuation choices fail", () => {
  const { keys } = group(program),
    device = isolated(keys);
  const n = device("B").edit({ op: "create" });
  const c = device("C");
  c.receive(n.wire);
  const child = c.edit({ op: "write", container: n.id, index: 0, text: "q" });
  const twin = device("B").edit(insert("x"));
  c.receive(twin.wire);
  const h = c.state();
  expect(h.status.get(child.id)).toBe("blocked");
  expect(() => c.edit(insert("z"))).toThrow();
  const original = keys.open(child.wire).payload;
  const fresh = device("C").edit(insert("z"));
  const proposed = keys.open(fresh.wire).payload;
  // Reusing the same position for a new root command creates an actual fork.
  const r = device("A2");
  r.receive(...c.packets(), fresh.wire);
  expect(r.state().status.get(child.id)).toBe("fork");
  // Moving the packet to the next position without C/1 leaves a gap.
  const skipped = keys.seal("C", 2, proposed);
  const s = device("A2");
  s.receive(...c.packets(), skipped);
  expect(s.state().status.get(keys.open(skipped).id)).toBe("blocked");
  // Reusing the native clock silently chooses between different creations.
  const [p, q] = [original, proposed].map(
    (payload) => Y.decodeUpdate(decode(payload.frame)).structs[0]!.id,
  );
  expect(p).toEqual(q);
  // Even skipping the old clock in a scratch recreation stalls native integration.
  const doc = new Y.Doc({ gc: false });
  try {
    const kept = device("C");
    kept.receive(n.wire, child.wire);
    const later = kept.edit(insert("z"));
    const update = keys.open(later.wire).payload;
    expect(
      update.links.some(
        (l: { role: string; event: string }) => l.role === "prior" && l.event === child.id,
      ),
    ).toBe(true);
    Y.applyUpdate(doc, decode(update.frame));
    expect(doc.store.pendingStructs).not.toBeNull();
    expect(doc.getText("body").toString()).toBe("");
  } finally {
    doc.destroy();
  }
  // The old isolated state is reproducible and is deliberately absent in the shared one.
  expect(h.prior).toEqual([]);
  const own = device("C");
  own.receive(n.wire, child.wire);
  expect(project(own.state().prior).note?.text).toBe("q");
});
test("isolating the container can newly unmask its text if the withdrawal is still blocked", () => {
  for (const single of [true, false])
    for (const depends of [true, false]) {
      const { keys } = group(program, single),
        device = isolated(keys);
      const c = device("C"),
        a = device("A");
      const anchor = device("B").edit(insert("x"));
      c.receive(anchor.wire);
      const note = c.edit({ op: "create" });
      c.edit({ op: "write", index: 0, text: "hidden", container: note.id });
      a.receive(...c.packets());
      // Same holder, same authority, only the genuine body dependency differs.
      if (depends) a.edit(insert("!", 1));
      const hide = a.edit({ op: "withdraw", container: note.id });
      expect(project(a.state().prior).note).toBeNull();
      const twin = device("B").edit(insert("y"));
      a.receive(twin.wire);
      const old = evaluate(program, a.packets().map(keys.open));
      expect(project(old.prior).note).toBeNull();
      for (const packets of [a.packets(), a.packets().reverse()]) {
        const r = device("A2");
        r.receive(...packets);
        const h = r.state();
        expect(h.historic.get(hide.id)).toBe("admit");
        expect(h.status.get(note.id)).toBe("admit");
        expect(h.status.get(hide.id)).toBe(depends ? "blocked" : "admit");
        expect(project(h.prior).note?.text ?? null).toBe(depends ? "hidden" : null);
      }
    }
});
