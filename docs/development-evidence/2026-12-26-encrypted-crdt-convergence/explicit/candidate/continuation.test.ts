import { expect, test } from "vitest";
import { group, evaluate, withView, encode, type Writer } from "./replica";
import { documentProgram as program, project } from "./notes";
import { isolated } from "./continuation";
import { Y } from "../../../../../src/crdt/yjs";

function trial(single = false) {
  const { device: old, keys } = group(program, single);
  const note = old("B").edit({ op: "create" });
  const twin = old("B").edit({ op: "insert", index: 0, text: "z" });
  const actor = old("A");
  actor.receive(note.wire);
  const first = actor.edit({ op: "insert", index: 0, text: "independent" });
  const device = isolated(keys),
    a = device("A");
  a.receive(...actor.packets(), twin.wire);
  const next = a.edit({ op: "insert", index: 11, text: "!" });
  return { keys, device, note, twin, first, a, next };
}
test("the first signature survives and a peer can verify the continuation after delayed evidence", () => {
  for (const single of [true, false]) {
    const { keys, device, note, twin, first, a, next } = trial(single);
    expect(a.packets().some((w) => w.equals(first.wire))).toBe(true);
    const q = keys.open(next.wire).payload;
    expect(q.source).toEqual([first.id]);
    expect(q.forks).toEqual([[note.id, twin.id].sort()]);
    expect(
      evaluate(
        program,
        a.packets().map((w) => keys.open(w)),
      ).status.get(next.id),
    ).toBe("blocked");
    const c = device("C");
    c.receive(next.wire, first.wire, note.wire);
    expect(c.state().status.get(next.id)).toBe("waiting");
    expect(project(c.state().prior).body).toBe("independent");
    c.receive(twin.wire);
    expect(c.state().status.get(next.id)).toBe("admit");
    expect(project(c.state().prior)).toEqual({ body: "independent!", note: null, withheld: [] });
    const reply = c.edit({ op: "insert", index: 12, text: "?" });
    a.receive(reply.wire);
    const cold = device("A");
    cold.receive(...a.packets().reverse(), next.wire);
    expect(project(cold.state().prior).body).toBe("independent!?");
    const states = [a, c, cold].map((r) =>
      withView(r.state().prior, (d) => encode(Y.encodeStateAsUpdate(d))),
    );
    expect(new Set(states).size).toBe(1);
    cold.edit({ op: "insert", index: 13, text: "." });
    expect(project(cold.state().prior).body).toBe("independent!?.");
  }
});

test("no downgrade to an unauthorized omission, disguised restoration or changed target", () => {
  const { keys, note, twin, first, next, device } = trial();
  const { forks, ...bare } = keys.open(next.wire).payload;
  function check(payload: unknown, who: Writer = "A") {
    const r = device("C");
    const wire = keys.seal(who, 2, payload);
    r.receive(first.wire, note.wire, twin.wire, wire);
    return r.state().status.get(keys.open(wire).id);
  }
  expect(check(bare)).toBe("invalid");
  expect(check({ ...bare, forks: [[note.id, note.id]] })).toBe("invalid");
  expect(check({ ...bare, forks: [[note.id, first.id].sort()] })).toBe("invalid");
  expect(check({ ...bare, forks: [...forks, ...forks] })).toBe("invalid");
  expect(check({ ...bare, forks, source: [first.id, note.id].sort() })).toBe("invalid");
  expect(check({ ...bare, forks, source: [] })).toBe("invalid");
  expect(check({ ...bare, forks, links: [] })).toBe("invalid");
  expect(check({ ...bare, forks, command: { ...bare.command, index: 0 } })).toBe("impossible");
  // A valid historical offer remains valid *historically* even if it is received late.
  const r = device("C");
  r.receive(note.wire, twin.wire, first.wire);
  expect(r.state().historic.get(first.id)).toBe("admit");
});

test("a later signed contradiction with an unavailable prerequisite cannot freeze unrelated work", () => {
  const { keys, note, twin, first, device } = trial();
  const poison = keys.seal("B", 1, { ...keys.open(twin.wire).payload, source: ["missing"] });
  const a = device("A");
  a.receive(note.wire, poison, first.wire);
  const continuation = a.edit({ op: "insert", index: 11, text: "!" });
  const c = device("C");
  c.receive(...a.packets().reverse());
  expect(c.state().historic.get(keys.open(poison).id)).toBe("waiting");
  expect(c.state().status.get(continuation.id)).toBe("admit");
  expect(project(c.state().prior).body).toBe("independent!");
});
