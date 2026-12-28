import { test, expect } from "vitest";
import { Y, hasPendingUpdates } from "../../../../../src/crdt/yjs";
import { decode, empty, encode, group, withView, type Fact } from "./replica";
import { documentProgram, localCopy, project, type Command } from "./notes";

function* permutations<T>(xs: T[]): Generator<T[]> {
  if (!xs.length) {
    yield [];
    return;
  }
  for (const [i, x] of xs.entries())
    for (const rest of permutations(xs.filter((_, j) => i !== j))) yield [x, ...rest];
}

// Independent native arrival-order oracle for the known-honest trace only.
// The candidate never applies unverified or waiting frames this way.
function observe(d: Y.Doc) {
  expect(hasPendingUpdates(d)).toBe(false);
  const state = encode(Y.encodeStateAsUpdate(d));
  const t = d.getText("body");
  expect(t.toString()).toBe("!");
  d.clientID = 119;
  t.insert(0, "Q");
  return [state, encode(Y.encodeStateAsUpdate(d))];
}

test("encrypted full history interleaves insertion, Undo, note edit and withdrawal", () => {
  for (const single of [true, false]) {
    const { keys, device } = group(documentProgram, single);
    const a = device("A"),
      a2 = device("A2"),
      b = device("B"),
      c = device("C");
    const root = b.edit({ op: "create" });
    const p = a2.edit({ op: "insert", index: 0, text: "xy" });
    c.receive(p.wire);
    const mid = c.edit({ op: "insert", index: 1, text: "!" });
    const undo = a2.edit({ op: "undo", of: [p.id] });
    c.receive(root.wire);
    const child = c.edit({ op: "write", container: root.id, index: 0, text: "saved" });
    a.receive(root.wire);
    const hide = a.edit({ op: "withdraw", container: root.id });
    const all = [p, mid, undo, root, child, hide];
    const index = new Map(all.map((p) => [p.id, keys.open(p.wire) as Fact<Command>]));
    let count = 0;
    const finals = new Set<string>(),
      prefixes = new Set<string>();
    for (const order of permutations(all)) {
      const r = device("C"),
        d = empty();
      const seen: string[] = [];
      try {
        for (const msg of order) {
          seen.push(msg.id);
          r.receive(msg.wire);
          const frame = index.get(msg.id)!.payload.frame;
          if (frame) Y.applyUpdate(d, decode(frame));
          // Check every distinct intermediate set once against explicit dependencies.
          const k = [...seen].sort().join();
          if (seen.length < all.length && !prefixes.has(k)) {
            const prefix = r.state();
            for (const id of seen) {
              const ready = index.get(id)!.payload.source.every((x) => seen.includes(x));
              expect(prefix.status.get(id)).toBe(ready ? "admit" : "waiting");
            }
            prefixes.add(k);
          }
        }
        r.receive(order[0]!.wire);
        const h = r.state();
        expect(h.prior.length).toBe(6);
        const native = observe(d);
        expect(withView(h.prior, observe)).toEqual(native);
        expect(project(h.prior)).toEqual({ body: "!", note: null, withheld: [child.id] });
        expect(localCopy(h.prior, child.id, "C").text).toBe("saved");
        finals.add(JSON.stringify([native, [...h.status].sort()]));
        count++;
      } finally {
        d.destroy();
      }
    }
    expect([count, finals.size, prefixes.size]).toEqual([720, 1, 62]);
  }
}, 60000);

test("a later restored-writer collision cannot redirect a child and unrelated editing continues", () => {
  for (const single of [true, false]) {
    const { device, keys } = group(documentProgram, single);
    const first = device("B"),
      clone = device("B"),
      c = device("C"),
      a = device("A");
    const note = first.edit({ op: "create" });
    const sameSlot = clone.edit({ op: "insert", index: 0, text: "z" });
    c.receive(note.wire);
    const child = c.edit({ op: "write", container: note.id, index: 0, text: "saved" });
    const independent = a.edit({ op: "insert", index: 0, text: "free" });
    expect(project(c.state().prior).note?.text).toBe("saved");
    const final = new Set<string>();
    for (const order of permutations([sameSlot, child, note, independent])) {
      const r = device("A2");
      for (const msg of order) {
        r.receive(msg.wire);
        r.state();
      }
      const state = r.state();
      expect(state.status.get(note.id)).toBe("fork");
      expect(state.status.get(sameSlot.id)).toBe("fork");
      expect(state.status.get(child.id)).toBe("blocked");
      expect(project(state.prior)).toEqual({ body: "free", note: null, withheld: [] });
      r.edit({ op: "insert", index: 4, text: "!" });
      const restored = device("C");
      restored.receive(...r.packets().reverse());
      const h = restored.state();
      expect(project(h.prior).body).toBe("free!");
      expect(() => restored.edit({ op: "insert", index: 0, text: "?" })).toThrow();
      final.add(JSON.stringify([...h.status].sort()));
      // Evidence only. Reconstruct in isolation, no promotion of either fork.
      const snapshot = restored.packets();
      expect(snapshot.length).toBe(5);
      const privateReader = device("C");
      privateReader.receive(
        ...snapshot.filter((w) => [note.id, child.id].includes(keys.open(w).id)),
      );
      expect(localCopy(privateReader.state().prior, child.id, "C").text).toBe("saved");
    }
    expect(final.size).toBe(1);
  }
});
test("observation alone can strand an unrelated author under the provisional fork rule", () => {
  for (const single of [true, false]) {
    const { device, keys } = group(documentProgram, single);
    const b = device("B"),
      clone = device("B"),
      a = device("A"),
      r = device("C");
    const note = b.edit({ op: "create" });
    const contrary = clone.edit({ op: "insert", index: 0, text: "z" });
    a.receive(note.wire);
    const post = a.edit({ op: "insert", index: 0, text: "independent" });
    const { payload } = keys.open(post.wire);
    expect(payload.source).toEqual([note.id]);
    expect(payload.links).toEqual([]);
    expect(project(a.state().prior).body).toBe("independent");
    a.receive(contrary.wire);
    expect(a.state().status.get(post.id)).toBe("blocked");
    expect(project(a.state().prior).body).toBe("");
    expect(() => a.edit({ op: "insert", index: 0, text: "next" })).toThrow();
    r.receive(...a.packets().reverse());
    expect(r.state().status.get(post.id)).toBe("blocked");
    // Only an isolated counterfactual. Changing the source and signing again
    // would change the event ID. Never accept it as a retry of the original.
    const unexposed = device("A");
    const earlier = unexposed.edit({ op: "insert", index: 0, text: "independent" });
    expect(keys.open(earlier.wire).payload.frame).toBe(payload.frame);
    expect(earlier.id).not.toBe(post.id);
    unexposed.receive(note.wire, contrary.wire);
    expect(project(unexposed.state().prior).body).toBe("independent");
    expect(a.packets().length).toBe(3);
  }
});
