import { rebuild, type Projection, translate, address } from "../collision/translate";
import { inspect, type Original } from "../original";
import { packet } from "../retention";
import { observation } from "../multiplayer/stream";
import type { Proposal } from "../multiplayer/exchange";
import { b64, example, grant, root, table, type Erase } from "./input";
import { isDeepStrictEqual as same } from "node:util";

type Open = ReturnType<typeof example>["c"]["open"];
export type Claim = Erase & { base: string; prev: string; source: string[] };
export type Row = { id: string; label: string; needs: string[]; original: Proposal };
export type Outcome = "wait" | "dispute" | "accept";
export type Floor = { base: string; prev: string };
export type History = { floor: Floor; rows: Map<string, Row>; current: Projection };
function requireThat(condition: unknown): asserts condition {
  if (!condition) throw Error("dispute");
}
export function admit(open: Open, receipts: Buffer[]): History {
  const rows = new Map<string, Row>(),
    positions = new Map<string, string>(),
    names = new Map<string, string>();
  for (const wire of receipts) {
    const { id, writer, pos, payload } = open(wire);
    if (rows.has(id)) continue;
    const { p, seen, prev } = payload;
    requireThat(writer === p.publisher && Array.isArray(seen));
    const original: Proposal = { ...p, bytes: new Uint8Array(Buffer.from(p.bytes, "base64")) };
    const name = observation(original).label;
    // These are registrations of originals. One registration per label for this trial.
    requireThat(!positions.has(writer + "/" + pos) && !names.has(name));
    positions.set(writer + "/" + pos, id);
    names.set(name, id);
    rows.set(id, { id, label: name, original, needs: pos === 1 ? [...seen] : [prev, ...seen] });
  }
  const get = (k: string) => {
    const id = positions.get(k);
    if (!id) throw Error("wait");
    return id;
  };
  for (const wire of receipts) {
    const { writer, pos, id, payload } = open(wire);
    requireThat(payload.prev === (pos === 1 ? null : get(writer + "/" + (pos - 1))));
    const r = rows.get(id)!;
    for (const link of r.original.links) {
      const target = names.get(link.label);
      if (!target) throw Error("wait");
      r.needs.push(target);
    }
    r.needs = [...new Set(r.needs)];
  }
  const sorted = new Set<string>();
  while (sorted.size < rows.size) {
    const left = [...rows.values()].filter((r) => !sorted.has(r.id));
    if (left.some((r) => r.needs.some((id) => !rows.has(id)))) throw Error("wait");
    const ready = left.find((r) => r.needs.every((id) => sorted.has(id)));
    requireThat(ready);
    sorted.add(ready.id);
  }
  // Authority, every raw link, slot uniqueness within a command and native replay.
  const current = rebuild(
    grant,
    [...rows.values()].map((r) => r.original),
  );
  requireThat(!positions.has("C/2"));
  return { floor: { base: get("A/1"), prev: get("C/1") }, rows, current };
}

// Offers are generated, well-typed values. No decoder or resource policy for hostile bytes.
export function readClaim(open: Open, wire: Buffer, floor: Floor): Claim {
  const { writer, pos, payload: q } = open(wire);
  requireThat(writer === "C" && pos === 2 && q.base === floor.base && q.prev === floor.prev);
  requireThat(
    Array.isArray(q.source) && q.source.includes(floor.base) && q.source.includes(floor.prev),
  );
  requireThat(same(q.source, [...new Set(q.source)].sort()));
  return q;
}
export function closed<T extends { needs: string[] }>(source: string[], rows: Map<string, T>): T[] {
  const selected = new Set(source);
  return source.map((id) => {
    const r = rows.get(id);
    if (!r) throw Error("wait");
    requireThat(r.needs.every((d) => selected.has(d)));
    return r;
  });
}
export function decide(run: () => void): Outcome {
  try {
    run();
    return "accept";
  } catch (e) {
    return e instanceof Error && e.message === "wait" ? "wait" : "dispute";
  }
}
export function full(open: Open, wire: Buffer, h: History) {
  const q = readClaim(open, wire, h.floor);
  const rows = closed(q.source, h.rows);
  const source = rebuild(
    grant,
    rows.map((r) => r.original),
  );
  requireThat(q.root === root(table(source)));
  const raw = new Uint8Array(Buffer.from(q.delta, "base64"));
  const { made, required } = inspect(raw);
  requireThat(!made.size && required.length > 0 && required.length === q.names.length);
  const bySlot = new Map<string, { label: string; offset: number }>();
  for (const [i, e] of required.entries()) {
    const [label, offset] = q.names[i]!;
    const point = { label, offset },
      at = address(source.places, point);
    requireThat(e.role === "erase" && e.slot === at.client + ":" + at.clock && !bySlot.has(e.slot));
    bySlot.set(e.slot, point);
  }
  // This is an effect contract, not a reconstruction of cursor, field or gesture.
  return translate(raw, undefined, (k) => address(h.current.places, bySlot.get(k)!));
}

export function lab(required = false, single = false) {
  const f = example(single),
    { open, seal } = f.c;
  const wires: Buffer[] = [],
    ids: string[] = [];
  function register(o: Original, pos: number, prev: number | null, seen: number[]) {
    const p = packet(o);
    const w = seal(p.publisher, pos, {
      p: { ...p, bytes: b64(p.bytes) },
      prev: prev === null ? null : ids[prev],
      seen: seen.map((i) => ids[i]),
    });
    wires.push(w);
    ids.push(open(w).id);
  }
  register(f.p, 1, null, []);
  register(f.a, 2, 0, []);
  register(f.b, 3, 1, []);
  register(f.late, 4, 2, []);
  register(f.extra, 1, null, []);
  register(f.note, 1, null, [3]);
  register(f.own, 1, null, required ? [5] : []);
  const history = admit(open, wires);
  function claim(indexes: number[], erase: Erase): Claim {
    return { ...history.floor, source: indexes.map((i) => ids[i]!).sort(), ...erase };
  }
  return { f, open, wires, ids, history, claim, sign: (q: Claim) => seal("C", 2, q) };
}
