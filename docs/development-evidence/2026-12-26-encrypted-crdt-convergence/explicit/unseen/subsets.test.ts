import { test, expect } from "vitest";
import { cases, slots, rawPair } from "./subsets";
import { lab, decide, full } from "./full";
import { b64, build, capture, table } from "./input";

test("all seven-event cuts and paired effects against a fixture-specific truth table", () => {
  let compared = 0,
    accepted = 0;
  for (const single of [false, true])
    for (const required of [false, true]) {
      const t = lab(required, single);
      const valid: number[] = [];
      for (const { offer, ok, mask, kind } of cases(t, required)) {
        compared++;
        const wire = t.sign(offer);
        const verdict = decide(() => full(t.open, wire, t.history));
        expect(verdict, mask + " " + kind).toBe(ok ? "accept" : "dispute");
        if (verdict === "accept") {
          accepted++;
          if (kind === "seed") valid.push(mask);
          else
            expect(b64(full(t.open, wire, t.history))).toBe(
              capture(t.history.current, [t.f.first, t.f.next]).delta,
            );
        }
      }
      expect(valid.length).toBe(required ? 2 : 10);
    }
  console.log({ compared, accepted });
  expect([compared, accepted]).toEqual([592, 40]);
});

test("there is no legal source of a splice even when each endpoint has one", () => {
  const t = lab();
  const pairs = [...cases(t, false)].filter((x) => x.kind === "pair");
  const possible = pairs.map((p) => slots(p.offer));
  expect(possible.some(([hi]) => hi === 4) && possible.some(([, lo]) => lo === 2)).toBe(true);
  expect(possible.some(([hi, lo]) => hi === 4 && lo === 2)).toBe(false);
  for (const { offer } of pairs) {
    const wire = t.sign({ ...offer, delta: rawPair(4, 2) });
    expect(decide(() => full(t.open, wire, t.history))).toBe("dispute");
  }
});
test("unrelated earlier writer shifts both slots without touching displayed text", () => {
  const t = lab(),
    { f } = t;
  const left = build([...f.base, f.own]),
    right = build([...f.base, f.own, f.extra]);
  expect(left.text).toBe(right.text);
  expect(table(left)).not.toEqual(table(right));
  const a = t.claim([0, 1, 2, 6], capture(left, [f.first, f.next]));
  const b = t.claim([0, 1, 2, 4, 6], capture(right, [f.first, f.next]));
  expect([slots(a), slots(b)]).toEqual([
    [3, 2],
    [4, 3],
  ]);
  expect(full(t.open, t.sign(a), t.history)).toEqual(full(t.open, t.sign(b), t.history));
  // Even if the target coordinate is a valid native ID in both, the meaning differs.
  expect(decide(() => full(t.open, t.sign({ ...a, source: b.source }), t.history))).toBe("dispute");
});
