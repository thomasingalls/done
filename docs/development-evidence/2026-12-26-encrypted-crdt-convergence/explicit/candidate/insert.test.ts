import { expect, test } from "vitest";
import {
  group,
  compare,
  withView,
  type Fact,
  type Body,
  clients,
  capture,
  type Writer,
} from "./replica";
import { text, type TextEdit } from "./text";
const insert = (index: number, value = "!") => ({ op: "insert" as const, index, text: value });

// Independent of the native insertion call. After the structural checks,
// compare the boundary in the selected plain-text projection. Never trust a
// sender-supplied boundary. Physical predecessor can be invisible.
function boundaries(prior: Fact<TextEdit>[]) {
  return withView(prior, (d) => {
    const result: [string | null, string | null][] = [];
    let left: string | null = null;
    for (let it = d.getText("body")._start; it; it = it.right)
      for (let j = 0; j < it.length; j++) {
        const slot = it.id.client + ":" + (it.id.clock + j);
        if (!it.deleted) result.push([left, slot]);
        left = slot;
      }
    result.push([left, null]);
    return result;
  });
}
const anchors = (payload: Body<TextEdit>) =>
  ["left", "right"].map((k) => payload.links.find((e) => e.role === k)?.slot ?? null);
function nativeAt(prior: Fact<TextEdit>[], author: Writer, index: number) {
  return withView(prior, (d) => {
    d.clientID = clients[author];
    return capture(d, () => d.getText("body").insert(index, "!"));
  });
}

test("even identical visible text can have a different insertion gap", () => {
  for (const single of [true, false]) {
    const { keys, device } = group(text, single),
      a = device("A"),
      b = device("B"),
      c = device("C");
    const base = a.edit(insert(0, "xy"));
    b.receive(base.wire);
    c.receive(base.wire);
    const offline = c.edit(insert(1));
    const z = b.edit(insert(1, "z"));
    const filled = b.state().prior;
    const erase = b.edit({ op: "delete", index: 1, count: 1 });
    const restored = b.state().prior;
    const unaltered = keys.open(offline.wire).payload;
    expect(anchors(unaltered)).toEqual(["73:0", "73:1"]);
    for (const prior of [filled, restored]) {
      const changed = { ...unaltered, source: prior.map((e) => e.id).sort() };
      const forged = keys.seal("C", 1, changed);
      const r = device("A2");
      r.receive(...b.packets(), forged);
      expect(r.state().status.get(keys.open(forged).id)).toBe("impossible");
      expect(compare(text, { author: "C", prior }, changed)).toBe("impossible");
      const gaps = boundaries(prior);
      // Exclude every legal index, not just the signed one.
      expect(gaps).not.toContainEqual(anchors(changed));
      expect(gaps.map((_, i) => nativeAt(prior, "C", i))).not.toContain(changed.frame);
    }
    expect(boundaries(restored)[1]).toEqual(["74:0", "73:1"]);
    const r = device("A2");
    r.receive(erase.wire, z.wire, ...c.packets());
    expect(r.state().status.get(offline.id)).toBe("admit");
    expect(withView(r.state().prior, (d) => d.getText("body").toString())).toBe("x!y");
    const now = device("C");
    now.receive(...b.packets());
    const fresh = keys.open(now.edit(insert(1)).wire).payload;
    expect(anchors(fresh)).toEqual(["74:0", "73:1"]);
    expect(fresh.frame).not.toBe(unaltered.frame);
  }
});
test("all insertion positions across concurrent fills and tombstones", () => {
  let compared = 0,
    passed = 0,
    impossible = 0,
    moved = 0;
  for (const single of [true, false]) {
    const { keys, device } = group(text, single),
      a = device("A");
    const base = a.edit(insert(0, "abc"));
    const old = [0, 1, 2, 3].map((i) => {
      const c = device("C");
      c.receive(base.wire);
      return keys.open(c.edit(insert(i)).wire).payload as Body<TextEdit>;
    });
    for (let mask = 0; mask < 8; mask++) {
      const b = device("B");
      b.receive(base.wire);
      for (let i = 2; i >= 0; i--)
        if (mask & (1 << i)) b.edit({ op: "delete", index: i, count: 1 });
      const n = withView(b.state().prior, (d) => d.getText("body").length);
      for (let fill = -1; fill <= n; fill++) {
        const r = device("A2");
        r.receive(...b.packets());
        if (fill >= 0) r.edit(insert(fill, "z"));
        const { prior } = r.state();
        const gaps = boundaries(prior);
        const achievable = gaps.map((_, i) => nativeAt(prior, "C", i));
        for (const [index, pair] of gaps.entries()) {
          const c = device("C");
          c.receive(...r.packets());
          const fresh = keys.open(c.edit(insert(index)).wire).payload;
          expect(anchors(fresh)).toEqual(pair);
          expect(fresh.frame).toBe(achievable[index]);
        }
        for (const [i, p] of old.entries()) {
          const q = { ...p, source: prior.map((f) => f.id).sort() };
          const exact = compare(text, { author: "C", prior }, q);
          const actual = achievable.indexOf(p.frame);
          expect(exact).toBe(actual === i ? "admit" : "impossible");
          expect(gaps.findIndex((g) => g[0] === anchors(q)[0] && g[1] === anchors(q)[1])).toBe(
            actual,
          );
          compared++;
          if (actual === i) passed++;
          else if (actual < 0) impossible++;
          else moved++;
        }
      }
    }
  }
  console.log({ compared, passed, impossible, moved });
  expect({ compared, passed, impossible, moved }).toEqual({
    compared: 224,
    passed: 56,
    impossible: 112,
    moved: 56,
  });
});
