import { test, expect } from "vitest";
import { metadata, compressed, numberRuns } from "./metadata";
import { cases } from "./subsets";
import { lab, decide, full } from "./full";
import { build, table, capture } from "./input";

test("drop original payloads and recover all trial verdicts and destination bytes", () => {
  let compared = 0,
    accepted = 0;
  for (const single of [true, false])
    for (const required of [true, false]) {
      const t = lab(required, single),
        { history } = t;
      const kept = structuredClone(metadata(history.rows));
      for (const { offer, ok } of cases(t, required)) {
        const wire = t.sign(offer);
        const check = () => compressed(t.open, wire, history.floor, kept, history.current.places);
        expect(decide(check)).toBe(ok ? "accept" : "dispute");
        expect(decide(check)).toBe(decide(() => full(t.open, wire, history)));
        compared++;
        if (ok) {
          accepted++;
          expect(check()).toEqual(full(t.open, wire, history));
          const os = t.f.all.filter((_, i) => offer.source.includes(t.ids[i]!));
          expect(numberRuns(offer.source.map((id) => kept.get(id)!))).toEqual(table(build(os)));
        }
      }
    }
  expect([compared, accepted]).toEqual([592, 40]);
});
test("using only native links misses an independently authenticated observation", () => {
  const t = lab(true),
    { f, history } = t;
  const wire = t.sign(t.claim([0, 1, 2, 6], capture(build([...f.base, f.own]), [f.first])));
  const kept = structuredClone(metadata(history.rows));
  const check = () => compressed(t.open, wire, history.floor, kept, history.current.places);
  expect(decide(check)).toBe("dispute");
  // Removal control, mutate the *trusted input*. This cannot be accepted from a witness.
  kept.get(t.ids[6]!)!.needs = [];
  expect(decide(check)).toBe("accept");
});

import { example, b64, label } from "./input";
import { erase, letter } from "../fixtures";
import { packet } from "../retention";
import { admit } from "./full";
test("a valid slot can be invisible in the alleged source", () => {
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
  const h = admit(c.open, wires),
    point: [string, number] = [label(p), 0];
  expect(h.current.text).toBe("y");
  expect(() => capture(h.current, [point])).toThrow("not live");
  const wire = c.seal("C", 2, {
    ...h.floor,
    source: [...h.rows.keys()].sort(),
    ...capture(build([p]), [point]),
  });
  // C/1 already deleted x. C/2 is a redundant deletion of the same unit.
  expect(decide(() => full(c.open, wire, h))).toBe("accept");
  expect(compressed(c.open, wire, h.floor, metadata(h.rows), h.current.places)).toEqual(
    full(c.open, wire, h),
  );
});
