import { test, expect } from "vitest";
import { lab, decide, full } from "./full";
import { metadata, compressed } from "./metadata";
import { archive, recover, heads, expand, type Proof } from "./archive";
import { cases } from "./subsets";
import { build, capture } from "./input";
import { onlyNames, direct } from "./effect";

test("one receipt archive anchor serves every previously unseen source", () => {
  let compared = 0,
    eligible = 0;
  for (const single of [true, false])
    for (const required of [true, false]) {
      const t = lab(required, single),
        h = t.history,
        m = metadata(h.rows);
      const { anchor, prove } = archive([...m.values()], h.floor);
      for (const { offer, ok } of cases(t, required)) {
        const wire = t.sign(offer),
          directWire = t.f.c.seal("C", 2, onlyNames(offer));
        // Include the base even on invalid empty offers.
        const proof = structuredClone(prove([anchor.base, ...offer.source]));
        const checked = recover(anchor, proof);
        const check = () => compressed(t.open, wire, anchor, checked, h.current.places);
        expect(decide(check)).toBe(ok ? "accept" : "dispute");
        expect(decide(() => direct(t.open, directWire, anchor, checked, h.current.places))).toBe(
          decide(() => direct(t.open, directWire, h.floor, m, h.current.places)),
        );
        compared++;
        if (ok) {
          eligible++;
          expect(check()).toEqual(full(t.open, wire, h));
          const tips = heads(offer.source, m);
          expect(expand(tips, checked)).toEqual(offer.source);
        }
      }
    }
  expect([compared, eligible]).toEqual([592, 40]);
});
test("unavailable archive, false trust anchor, withheld and damaged evidence and reprovision", () => {
  const t = lab(),
    { f, history: h } = t,
    m = metadata(h.rows);
  const { anchor, prove } = archive([...m.values()], h.floor);
  const q = t.claim([0, 1, 2, 6], capture(build([...f.base, f.own]), [f.first]));
  const wire = t.sign(q);
  const check = (p: Proof) =>
    decide(() => compressed(t.open, wire, anchor, recover(anchor, p), h.current.places));
  const proof = prove(q.source);
  expect(proof.side.length).toBeGreaterThan(0);
  expect(check(proof)).toBe("accept");
  const old = archive(
    [...m.values()].filter((r) => q.source.includes(r.id)),
    h.floor,
  );
  expect(check(old.prove(q.source))).toBe("wait");
  for (const id of q.source) expect(check(prove(q.source.filter((x) => x !== id)))).toBe("wait");
  for (const [i] of proof.rows.entries()) {
    const copy = structuredClone(proof);
    copy.rows[i]![1].needs.push(t.ids[3]!);
    expect(check(copy)).toBe("wait");
  }
  for (const [i] of proof.side.entries()) {
    const copy = structuredClone(proof);
    copy.side[i] = "0".repeat(64);
    expect(check(copy)).toBe("wait");
  }
  expect(check({ ...proof, rows: [...proof.rows, proof.rows[0]!] })).toBe("wait");
  expect(check(prove(q.source))).toBe("accept");
});
test("a witness issuer cannot rewrite the author observation", () => {
  const t = lab(true),
    { f, history: h } = t,
    m = structuredClone(metadata(h.rows));
  const trusted = archive([...m.values()], h.floor);
  const q = t.claim([0, 1, 2, 6], capture(build([...f.base, f.own]), [f.first]));
  const wire = t.sign(q);
  m.get(h.floor.prev)!.needs = [];
  const altered = archive([...m.values()], h.floor);
  const proof = altered.prove(q.source);
  expect(decide(() => recover(trusted.anchor, proof))).toBe("wait");
  expect(
    decide(() =>
      compressed(t.open, wire, h.floor, recover(altered.anchor, proof), h.current.places),
    ),
  ).toBe("accept");
  expect(decide(() => full(t.open, wire, h))).toBe("dispute");
});
