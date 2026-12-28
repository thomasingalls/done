import { test, expect } from "vitest";
import { selectable, direct, onlyNames } from "./effect";
import { lab, decide, admit, full } from "./full";
import { metadata } from "./metadata";
import { cases } from "./subsets";
import { inspect } from "../original";
import { example, b64, label, build, capture } from "./input";
import { erase, letter } from "../fixtures";
import { packet } from "../retention";
test("separate promises at a signing boundary", () => {
  let compared = 0,
    live = 0,
    named = 0;
  const differences: Record<string, number> = {};
  for (const single of [true, false])
    for (const required of [true, false]) {
      const t = lab(required, single),
        h = t.history,
        m = metadata(h.rows);
      for (const { offer, ok, kind } of cases(t, required)) {
        const wire = t.sign(offer),
          directWire = t.f.c.seal("C", 2, onlyNames(offer));
        const stronger = () => selectable(t.open, wire, h);
        const byName = () => direct(t.open, directWire, h.floor, m, h.current.places);
        expect(decide(stronger)).toBe(ok ? "accept" : "dispute");
        expect(decide(() => direct(t.open, wire, h.floor, m, h.current.places))).toBe("dispute");
        expect(decide(() => full(t.open, directWire, h))).toBe("dispute");
        if (decide(byName) === "accept") {
          named++;
          if (!ok) differences[kind] = (differences[kind] ?? 0) + 1;
        }
        compared++;
        if (ok) {
          live++;
          expect(byName()).toEqual(
            inspect(stronger())
              .required.map((x) => x.slot)
              .sort(),
          );
        }
      }
    }
  expect({ compared, live, named, differences }).toEqual({
    compared: 592,
    live: 40,
    named: 72,
    differences: { swapped: 16, gap: 16 },
  });
});
test("repeatable live command excludes a redundant deletion in the alleged source", () => {
  const { c } = example(),
    p = letter("xy"),
    cut = erase([p], 0, 1);
  const wires = [p, cut].map((o) => {
    const proposal = packet(o);
    return c.seal(o.publisher, 1, {
      p: { ...proposal, bytes: b64(o.bytes) },
      prev: null,
      seen: [],
    });
  });
  const h = admit(c.open, wires);
  for (const i of [0, 1]) {
    const q = {
      ...h.floor,
      source: [...h.rows.keys()].sort(),
      ...capture(build([p]), [[label(p), i]]),
    };
    const wire = c.seal("C", 2, q);
    expect(decide(() => full(c.open, wire, h))).toBe("accept");
    expect(decide(() => selectable(c.open, wire, h))).toBe(i === 0 ? "dispute" : "accept");
    expect(
      decide(() =>
        direct(c.open, c.seal("C", 2, onlyNames(q)), h.floor, metadata(h.rows), h.current.places),
      ),
    ).toBe("accept");
  }
});
