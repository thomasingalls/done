import { test, expect } from "vitest";
import { group } from "./replica";
import { isolated } from "./continuation";
import { documentProgram, project } from "./notes";
const post = (text: string, index = 0) => ({ op: "insert" as const, index, text });

test("continuing the observation-only note must not silently redisplay withdrawn text", () => {
  for (const single of [true, false])
    for (const exposed of [true, false]) {
      const { keys } = group(documentProgram, single),
        device = isolated(keys);
      const c = device("C"),
        a = device("A");
      const b = device("B").edit(post("x"));
      if (exposed) c.receive(b.wire);
      const note = c.edit({ op: "create" });
      const child = c.edit({ op: "write", index: 0, text: "hidden", container: note.id });
      a.receive(b.wire, ...c.packets());
      a.edit(post("!", 1));
      const hide = a.edit({ op: "withdraw", container: note.id });
      const clash = device("B").edit(post("y"));
      const markers = { container: note.id, evidence: [hide.id] };
      for (const order of [a.packets(), a.packets().reverse()]) {
        const r = device("A2");
        r.receive(...order);
        expect(r.read().note).toBeNull();
        r.receive(clash.wire);
        // Removal control: using only live commands exposes the original text again.
        expect(project(r.state().prior).note?.text).toBe("hidden");
        expect(r.read()).toEqual({
          body: "",
          note: null,
          unresolved: markers,
          withheld: [child.id],
        });
        expect(JSON.stringify(r.read())).not.toContain("hidden");
        const count = r.packets().length;
        expect(() => r.edit({ op: "write", container: note.id, index: 0, text: "?" })).toThrow();
        expect(() => r.edit({ op: "remove", container: note.id })).toThrow();
        expect(r.packets().length).toBe(count);
        r.edit(post("body"));
        const cold = device("C");
        cold.receive(...r.packets().reverse(), hide.wire);
        expect(cold.read()).toEqual({ ...r.read(), body: "body", unresolved: markers });
        expect(cold.state().status.get(child.id)).toBe("admit");
        expect(cold.state().status.get(hide.id)).toBe("blocked");
      }
    }
});

test("check the original authority and apply the hold only to the same creation", () => {
  const { keys } = group(documentProgram),
    device = isolated(keys);
  const c = device("C"),
    a = device("A");
  const note = c.edit({ op: "create" });
  c.edit({ op: "write", container: note.id, index: 0, text: "old" });
  a.receive(...c.packets());
  const hide = a.edit({ op: "withdraw", container: note.id });
  const unauthorized = keys.seal("B", 1, keys.open(hide.wire).payload);
  c.receive(unauthorized);
  expect(c.read().note?.text).toBe("old");
  expect(c.read().unresolved).toBeNull();
  c.edit({ op: "remove", container: note.id });
  const other = c.edit({ op: "create" });
  c.edit({ op: "write", container: other.id, index: 0, text: "replacement" });
  c.receive(hide.wire);
  expect(c.read().note).toEqual({ id: other.id, text: "replacement" });
  expect(c.read().unresolved).toBeNull();
});

test("a disputed owner makes this trial capable of indefinite suppression", () => {
  const { keys } = group(documentProgram),
    device = isolated(keys);
  const c = device("C"),
    a = device("A");
  const note = c.edit({ op: "create" });
  a.receive(note.wire);
  const hide = a.edit({ op: "withdraw", container: note.id });
  const equivocation = device("A").edit(post("other"));
  c.receive(equivocation.wire, hide.wire);
  expect(c.state().status.get(hide.id)).toBe("fork");
  expect(c.read().unresolved).toEqual({ container: note.id, evidence: [hide.id] });
  expect(c.read().note).toBeNull();
});
