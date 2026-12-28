import { test, expect } from "vitest";
import { group } from "./replica";
import { isolated } from "./continuation";
import { projectCut, slot, names } from "./isolation";
import { documentProgram } from "./notes";

test("restrict to each closed subset, preserving exact slot conflicts including witnesses outside the subset", () => {
  let compared = 0;
  for (const single of [true, false]) {
    const { keys } = group(documentProgram, single),
      device = isolated(keys);
    const a = device("A"),
      c = device("C"),
      d = device("A2");
    const note = device("B").edit({ op: "create" });
    const twin = device("B").edit({ op: "insert", index: 0, text: "z" });
    d.edit({ op: "insert", index: 0, text: "d" });
    a.receive(note.wire);
    c.receive(note.wire);
    const first = a.edit({ op: "insert", text: "x", index: 0 });
    const child = c.edit({ op: "write", container: note.id, index: 0, text: "q" });
    a.receive(twin.wire, child.wire);
    const next = a.edit({ op: "insert", index: 1, text: "!" });
    a.edit({ op: "undo", of: [next.id] });
    d.receive(...a.packets());
    const { certs, forks, prior } = d.state();
    expect(certs).toHaveLength(7);
    const cuts = new Set(forks.keys());
    for (let mask = 0; mask < 2 ** certs.length; mask++) {
      const smaller = certs.filter((_, i) => mask & (1 << i));
      const selected = new Set(smaller.map((c) => c.event.id));
      if (smaller.some((c) => [...c.observed].some((id) => !selected.has(id)))) continue;
      const localCut = new Set(smaller.map((c) => slot(c.event)).filter((key) => cuts.has(key)));
      const ids = projectCut(smaller, localCut).prior.map((f) => f.id);
      expect(ids).toEqual(prior.filter((r) => selected.has(r.id)).map((f) => f.id));
      compared++;
    }
    const local = certs.filter((c) => [note.id, first.id].includes(c.event.id));
    expect(names(projectCut(local, cuts).prior)).toEqual([first.id]);
    expect(names(projectCut(local, new Set()).prior)).toEqual([first.id, note.id].sort());
    // Remove the creator from a nonforked view containing the dependent.
    const before = certs.filter((c) => [note.id, child.id].includes(c.event.id));
    const onlyChild = before.filter((c) => c.event.id === child.id);
    expect(names(projectCut(before, new Set()).prior)).toContain(child.id);
    expect(projectCut(onlyChild, new Set()).prior).toEqual([]);
  }
  expect(compared).toBe(72);
});
