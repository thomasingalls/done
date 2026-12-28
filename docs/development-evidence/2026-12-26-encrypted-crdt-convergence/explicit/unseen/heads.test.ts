import { test, expect } from "vitest";
import { archive, recover, heads, expand, type Anchor, type Proof } from "./archive";
import { type Claim, decide, admit, lab, full } from "./full";
import { metadata, compressed, type Summary } from "./metadata";
import { cases } from "./subsets";
import { build, example, b64, label, digest, capture, table } from "./input";
import { edit } from "../original";
import { packet } from "../retention";
import { letter } from "../fixtures";
import { isDeepStrictEqual as same } from "node:util";

function shorten({ source, ...effect }: Claim, author: Map<string, Summary>) {
  return { ...effect, mode: "tips", tips: heads(source, author), selected: digest(source) };
}

function validate(
  open: Parameters<typeof full>[0],
  wire: Buffer,
  anchor: Anchor,
  proof: Proof,
  current: Parameters<typeof compressed>[4],
  removeDigest = false,
) {
  const authenticated = open(wire);
  const { mode, tips, selected, ...effect } = authenticated.payload;
  if (mode !== "tips") throw Error("wrong mode");
  const kept = recover(anchor, proof);
  const source = expand(tips, kept);
  if (!same(heads(source, kept), tips)) throw Error("noncanonical heads");
  if (!removeDigest && digest(source) !== selected) throw Error("selection changed");
  // Delegate the remaining checks using a projection of this *same*
  // authenticated input. No signing key, new registration or re-signing.
  return compressed(
    () => ({ ...authenticated, payload: { ...effect, source } }),
    wire,
    anchor,
    kept,
    current,
  );
}

test("signed heads plus exact set commitment agree with explicit claims", () => {
  let compared = 0;
  for (const single of [true, false])
    for (const required of [true, false]) {
      const t = lab(required, single),
        h = t.history,
        m = metadata(h.rows);
      const { anchor, prove } = archive([...m.values()], h.floor);
      for (const { offer, ok } of cases(t, required)) {
        const short = shorten(offer, m);
        const wire = t.f.c.seal("C", 2, short);
        // The independently checked holder resolves even an impossible request.
        const expected = expand(short.tips, m);
        const proof = prove([anchor.base, ...expected]);
        const check = () => validate(t.open, wire, anchor, proof, h.current.places);
        expect(decide(check)).toBe(ok ? "accept" : "dispute");
        if (ok) {
          expect(check()).toEqual(full(t.open, t.sign(offer), h));
          const id = offer.source.find((k) => !short.tips.includes(k));
          if (id)
            expect(
              decide(() =>
                validate(
                  t.open,
                  wire,
                  anchor,
                  prove(offer.source.filter((k) => k !== id)),
                  h.current.places,
                ),
              ),
            ).toBe("wait");
        }
        compared++;
      }
    }
  expect(compared).toBe(592);
});

test("an omitted pure deletion changes neither the heads nor the assignment", () => {
  const { c, own } = example(),
    p = letter("xy");
  const del = edit([p], "B", 74, "pure", (d) => d.getText("body").delete(0, 1));
  const wires: Buffer[] = [],
    ids: string[] = [];
  for (const o of [p, del, own]) {
    const row = packet(o);
    const w = c.seal(o.publisher, 1, {
      p: { ...row, bytes: b64(o.bytes) },
      prev: null,
      seen: o === own ? [ids[0], ids[1]] : [],
    });
    wires.push(w);
    ids.push(c.open(w).id);
  }
  const h = admit(c.open, wires),
    m = metadata(h.rows),
    { anchor, prove } = archive([...m.values()], h.floor);
  const old = build([p, own]);
  expect([old.text, h.current.text]).toEqual(["xy", "y"]);
  expect(table(old)).toEqual(table(h.current));
  // Include A/1 as an explicit tip in neither case. Give C/1 a
  // direct acknowledgment of A/1 as well as a transitive one.
  const effect = capture(old, [[label(p), 0]]);
  const missing = { ...h.floor, ...effect, source: [ids[0]!, ids[2]!].sort() };
  const complete = { ...missing, source: [...ids].sort() };
  const bad = shorten(missing, m),
    good = shorten(complete, m);
  expect(bad.tips).toEqual(good.tips);
  expect(bad.selected).not.toBe(good.selected);
  const msg = c.seal("C", 2, bad);
  const run = (remove = false) =>
    decide(() => validate(c.open, msg, anchor, prove(ids), h.current.places, remove));
  expect(run()).toBe("dispute");
  expect(run(true)).toBe("accept");
  expect(decide(() => full(c.open, c.seal("C", 2, missing), h))).toBe("dispute");
  expect(decide(() => full(c.open, c.seal("C", 2, complete), h))).toBe("accept");
});
