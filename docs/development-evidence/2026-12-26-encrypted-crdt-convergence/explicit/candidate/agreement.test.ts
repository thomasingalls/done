import { test, expect } from "vitest";
import { group, evaluate, withView, encode, decode, empty, type Keys } from "./replica";
import { documentProgram as program, project } from "./notes";
import { isolated, read } from "./continuation";
import { resolve, type Event } from "./isolation";
import { Y, hasPendingUpdates } from "../../../../../src/crdt/yjs";

type Message = { id: string; wire: Buffer };
function* orders(items: Message[]): Generator<Message[]> {
  if (!items.length) {
    yield [];
    return;
  }
  for (const [i, m] of items.entries())
    for (const rest of orders(items.filter((_, k) => i !== k))) yield [m, ...rest];
}
function after(d: Y.Doc) {
  expect(hasPendingUpdates(d)).toBe(false);
  const bytes = encode(Y.encodeStateAsUpdate(d));
  d.clientID = 119;
  d.getText("body").insert(0, "probe");
  return [bytes, encode(Y.encodeStateAsUpdate(d))];
}

test("replay the six-event Candidate 0 trace and compare native state before and after another edit", () => {
  let compared = 0,
    subsets = 0;
  for (const single of [true, false]) {
    const { keys, device } = group(program, single);
    const a = device("A"),
      a2 = device("A2"),
      b = device("B"),
      c = device("C");
    const note = b.edit({ op: "create" }),
      p = a2.edit({ op: "insert", index: 0, text: "xy" });
    c.receive(p.wire);
    const mid = c.edit({ op: "insert", index: 1, text: "!" });
    const undo = a2.edit({ op: "undo", of: [p.id] });
    c.receive(note.wire);
    const child = c.edit({ op: "write", container: note.id, index: 0, text: "saved" });
    a.receive(note.wire);
    const hide = a.edit({ op: "withdraw", container: note.id });
    const batch = [note, p, mid, undo, child, hide];
    const events = new Map(batch.map((m) => [m.id, keys.open(m.wire) as Event]));
    const old = evaluate(program, [...events.values()]);
    const native = withView(old.prior, after);
    const results = new Set<string>();
    for (const order of orders(batch)) {
      const r = isolated(keys)("C"),
        d = empty();
      const prefix: Event[] = [];
      try {
        for (const entry of order) {
          const event = events.get(entry.id)!;
          r.receive(entry.wire);
          if (event.payload.frame) Y.applyUpdate(d, decode(event.payload.frame));
          prefix.push(event);
          const id = prefix
            .map((f) => f.id)
            .sort()
            .join();
          if (results.has(id)) continue;
          results.add(id);
          const current = r.state(),
            reference = evaluate(program, prefix);
          expect(current.status).toEqual(reference.status);
          expect(current.prior.map((x) => x.id)).toEqual(reference.prior.map((x) => x.id));
          expect(read(current)).toEqual({ ...project(reference.prior), unresolved: null });
          subsets++;
        }
        const current = r.state();
        expect(current.status).toEqual(old.status);
        expect(withView(current.prior, after)).toEqual(native);
        expect(after(d)).toEqual(native);
        compared++;
      } finally {
        d.destroy();
      }
    }
  }
  expect([compared, subsets]).toEqual([1440, 126]);
}, 60000);

function trace(keys: Keys) {
  const device = isolated(keys);
  const note = device("B").edit({ op: "create" });
  const twin = device("B").edit({ op: "insert", index: 0, text: "z" });
  const a = device("A"),
    c = device("C");
  a.receive(note.wire);
  c.receive(note.wire);
  const original = a.edit({ op: "insert", index: 0, text: "x" });
  const child = c.edit({ op: "write", container: note.id, index: 0, text: "q" });
  a.receive(twin.wire, child.wire);
  const next = a.edit({ op: "insert", index: 1, text: "!" });
  return { note, twin, original, child, next };
}

test("all fork interleavings preserve exactly the independent text, never the substituted child", () => {
  let count = 0,
    prefixes = 0;
  for (const single of [true, false]) {
    const { keys } = group(program, single),
      device = isolated(keys);
    const { note, twin, original, child, next } = trace(keys);
    const events = [note, twin, original, child, next];
    const states = new Set<string>();
    const check = new Set<string>();
    const replay = keys.open(next.wire);
    const again = keys.seal(replay.writer, replay.pos, replay.payload);
    for (const order of orders(events)) {
      const r = device("A2"),
        seen = new Set<string>();
      for (const entry of order) {
        seen.add(entry.id);
        r.receive(entry.wire);
        const mask = [...seen].sort().join();
        if (check.has(mask)) continue;
        check.add(mask);
        const { status } = r.state();
        const both = seen.has(note.id) && seen.has(twin.id);
        if (seen.has(original.id))
          expect(status.get(original.id)).toBe(seen.has(note.id) ? "admit" : "waiting");
        if (seen.has(child.id))
          expect(status.get(child.id)).toBe(
            !seen.has(note.id) ? "waiting" : both ? "blocked" : "admit",
          );
        if (seen.has(next.id))
          expect(status.get(next.id)).toBe(both && seen.has(original.id) ? "admit" : "waiting");
        prefixes++;
      }
      r.receive(again);
      expect(r.packets().length).toBe(5);
      const { prior, status } = r.state();
      expect(prior.map((f) => f.id)).toEqual([original.id, next.id]);
      expect(r.read()).toEqual({ body: "x!", note: null, withheld: [], unresolved: null });
      states.add(JSON.stringify([[...status].sort(), withView(prior, after)]));
      count++;
    }
    expect(states.size).toBe(1);
  }
  expect([count, prefixes]).toEqual([240, 62]);
}, 30000);

test("a later branch need not be the same two signed records, and it cannot act as an unseen witness", () => {
  const { keys } = group(program);
  const { note, twin, original, child, next } = trace(keys);
  const extra = isolated(keys)("B").edit({ op: "insert", index: 0, text: "third" });
  const q = keys.open(next.wire).payload;
  const packets = [extra, note, child, original];
  const received = packets.map((e) => keys.open(e.wire));
  const waiting = resolve([...received, keys.open(next.wire)]);
  expect(waiting.status.get(next.id)).toBe("waiting");
  const other = keys.open(keys.seal("A", 2, { ...q, forks: [[extra.id, note.id].sort()] }));
  expect(resolve([...received, other]).status.get(other.id)).toBe("admit");
  const all = [...received, keys.open(next.wire), keys.open(twin.wire)];
  expect(resolve(all).status.get(next.id)).toBe("admit");
  // Different signed claims at A/2 themselves constitute a fork, even with identical text.
  const merged = resolve([...all, other]);
  expect(merged.status.get(next.id)).toBe("fork");
  expect(merged.status.get(other.id)).toBe("fork");
  expect(project(merged.prior).body).toBe("x");
});
