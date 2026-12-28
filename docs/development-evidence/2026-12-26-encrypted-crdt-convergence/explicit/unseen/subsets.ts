import { type Claim, lab } from "./full";
import { build, capture, b64, label, type Point } from "./input";
import { Y } from "../../../../../src/crdt/yjs";

type Trial = ReturnType<typeof lab>;
export function* cases(t: Trial, required: boolean) {
  const { f, claim } = t;
  const seed: Point = [label(f.p), 0];
  // No p means some of the native originals themselves cannot be assembled.
  // Use the bare seed effect as a decoy for that half of the search space.
  const decoy = capture(build([f.p]), [seed]);
  for (let mask = 0; mask < 128; mask++) {
    const indices = f.all.map((_, i) => i).filter((i) => (mask & (1 << i)) !== 0);
    const [p, , b, late, extra, note, own] = f.all.map((_, i) => indices.includes(i));
    const a = mask & 15;
    const ok = !!(own && [1, 3, 7, 15].includes(a) && (!note || late) && (!required || note));
    const v = p ? build(indices.map((i) => f.all[i]!)) : null;
    const offer = claim(indices, v ? capture(v, [seed]) : decoy);
    yield { ok, offer, mask, kind: "seed" };
    if (!ok || !v || !b) continue;
    const names = [f.first, f.next];
    const pair = claim(indices, capture(v, names));
    // For this graph alone, U and x are adjacent singleton ranks whenever both exist.
    const u = 2 + Number(extra) + Number(late);
    if (slots(pair).join() !== [u + 1, u].join()) throw Error("wrong pair");
    yield { ok: true, offer: pair, mask, kind: "pair" };
    yield {
      ok: false,
      offer: { ...pair, names: pair.names.slice().reverse() },
      mask,
      kind: "swapped",
    };
    yield { ok: false, offer: { ...pair, delta: rawPair(u + 1, u - 1) }, mask, kind: "gap" };
    yield {
      ok: false,
      offer: { ...pair, names: [pair.names[0]!, pair.names[0]!] },
      mask,
      kind: "repeated",
    };
    yield {
      ok: false,
      offer: { ...pair, names: [pair.names[0]!, [pair.names[1]![0], 1]] as Point[] },
      mask,
      kind: "offset",
    };
  }
}
export function rawPair(hi: number, lo: number) {
  const e = new Y.UpdateEncoderV1();
  e.writeLen(0);
  e.writeLen(2);
  for (const client of [hi, lo]) {
    e.resetDsCurVal();
    e.writeClient(client);
    e.writeLen(1);
    e.writeDsClock(0);
    e.writeDsLen(1);
  }
  return b64(e.toUint8Array());
}
export function slots(q: Claim) {
  return [...Y.decodeUpdate(Buffer.from(q.delta, "base64")).ds.clients.keys()];
}
