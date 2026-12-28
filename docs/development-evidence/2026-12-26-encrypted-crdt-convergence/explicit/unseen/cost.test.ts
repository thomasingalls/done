import { test, expect } from "vitest";
import { Y } from "../../../../../src/crdt/yjs";
import { observation } from "../multiplayer/stream";
import { inspect } from "../original";
import { packet } from "../retention";
import { type Projection } from "../collision/translate";
import { example, table, capture, b64, type Point } from "./input";
import { admit, full, type Row } from "./full";
import { compressed, metadata } from "./metadata";
import { archive, recover, heads, expand } from "./archive";
import { onlyNames, direct } from "./effect";

const size = (v: unknown) => Buffer.byteLength(JSON.stringify(v));
function measure(fn: () => unknown) {
  fn();
  const times = Array.from({ length: 5 }, () => {
    const start = performance.now();
    fn();
    return +(performance.now() - start).toFixed(3);
  }).sort((a, b) => a - b);
  return [times[2], times[4]];
}
// Linear fixture construction, one unit per registration, no fork. Compare
// this direct provisioning with actual admission and replay at the small size.
function create(n: number) {
  const { c, own } = example();
  const ids: string[] = [],
    names: Point[] = [],
    cuts: Projection[] = [],
    wires: Buffer[] = [];
  const rows = new Map<string, Row>();
  const places: Projection["places"] = new Map();
  const d = new Y.Doc({ gc: false });
  let frames = 0;
  function add(original: Row["original"], pos: number, prev: string | null) {
    const wire = c.seal(original.publisher, pos, {
      p: { ...original, bytes: b64(original.bytes) },
      prev,
      seen: [],
    });
    const { id } = c.open(wire),
      { label, span } = observation(original);
    rows.set(id, { id, label, original, needs: prev ? [prev] : [] });
    places.set(label, { client: span!.writer, clock: span!.start, length: span!.length });
    wires.push(wire);
    frames += original.bytes.length;
    return { id, label };
  }
  try {
    const previous = add(packet(own), 1, null).id;
    Y.applyUpdate(d, own.bytes);
    d.clientID = 73;
    const body = d.getText("body");
    for (let i = 0; i < n; i++) {
      const out: Uint8Array[] = [];
      d.once("update", (update: Uint8Array) => out.push(update));
      body.insert(i, String.fromCharCode(65 + (i % 26)));
      const bytes = out[0]!;
      const links = inspect(bytes).required.map((e) => {
        if (e.slot !== "73:" + (i - 1)) throw Error("wrong dependency");
        return { ...e, label: names[i - 1]![0], offset: 0 };
      });
      const { id, label } = add(
        { publisher: "A", scope: "generated", occurrence: "a" + i, bytes, links },
        i + 1,
        ids.at(-1) ?? null,
      );
      ids.push(id);
      names.push([label, 0]);
      if (i + 1 === n / 2 || i + 1 === n)
        cuts.push({
          state: Y.encodeStateAsUpdate(d),
          text: body.toString(),
          places: new Map(places),
          frames: new Map(),
        });
    }
    const floor = { base: ids[0]!, prev: previous };
    return { cuts, rows, names, ids, c, wires, floor, frames };
  } finally {
    d.destroy();
  }
}

test("storage, transfer and query costs for the actual generated envelopes", () => {
  for (const n of [16, 256, 4096]) {
    const { cuts, rows, names, ids, c, wires, floor, frames } = create(n);
    const destination = cuts[1]!,
      kept = metadata(rows),
      entries = [...kept.values()];
    const { anchor, prove, nodes } = archive(entries, floor);
    const checked = n === 16 ? admit(c.open, wires) : undefined;
    if (checked) expect(metadata(checked.rows)).toEqual(kept);
    const buildMs = measure(() => archive(entries, floor));
    for (const [k, wide] of [
      [n / 2, false],
      [n, false],
      [n, true],
    ] as const) {
      const source = [...ids.slice(0, k), floor.prev].sort();
      const tips = heads(source, kept);
      const points = wide ? names.filter((_, i) => i % 16 < 8) : [names[0]!, names[k - 1]!];
      const q = { ...floor, source, ...capture(cuts[k === n ? 1 : 0]!, points) };
      const proof = prove(source);
      const wire = c.seal("C", 2, q),
        named = c.seal("C", 2, onlyNames(q));
      const aux = c.seal("B", 1, { proof });
      const openEvidence = () => recover(anchor, c.open(aux).payload.proof);
      const verified = openEvidence();
      expect(expand(tips, verified)).toEqual(source);
      const read = () => compressed(c.open, wire, floor, verified, destination.places);
      const directRead = () => direct(c.open, named, floor, verified, destination.places);
      expect(directRead()).toEqual(
        inspect(read())
          .required.map((r) => r.slot)
          .sort(),
      );
      if (checked) expect(read()).toEqual(full(c.open, wire, checked));
      const out = {
        n,
        k,
        cells: points.length,
        frames,
        envelopes: wires.reduce((s, w) => s + w.length, 0),
        state: destination.state.length,
        destinationTable: size(table(destination)),
        allSummaries: size(entries),
        supplied: size(source.map((id) => verified.get(id))),
        treeRaw: nodes * 32,
        anchor: size(anchor),
        rawProof: size(proof),
        aux: aux.length,
        side: proof.side.length,
        fallback: c.seal("B", 1, { entries }).length,
        native: wire.length,
        direct: named.length,
        heads: tips.length,
        headsEstimate: c.seal("C", 2, { ...q, source: tips }).length,
        buildMs,
        proveMs: measure(() => prove(source)),
        sealMs: measure(() => c.seal("B", 1, { proof })),
        checkMs: measure(openEvidence),
        nativeMs: measure(read),
        directMs: measure(directRead),
      };
      console.log("COST " + JSON.stringify(out));
    }
  }
}, 45000);
