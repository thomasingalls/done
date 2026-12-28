import { Y, hasPendingUpdates } from "../../../../../src/crdt/yjs";
import { authority } from "../fixtures";
import { edit, type Original } from "../original";
import { rebuild, type Projection, address } from "../collision/translate";
import { packet } from "../retention";
import { observation } from "../multiplayer/stream";
import { channel } from "../bridge/basis.mjs";
import { createHash } from "node:crypto";

export type Who = "A" | "A2" | "B" | "C";
export type Point = [string, number]; // immutable original label and UTF-16 offset
export type Run = [string, number, number, number]; // label, alias, first clock, length
export const grant = authority();
grant.grants.set(72, "A2");
grant.members.push("A2");
export const digest = (v: unknown) => createHash("sha256").update(JSON.stringify(v)).digest("hex");
export const label = (o: Original) => observation(packet(o)).label;
export const build = (ops: Original[]) => rebuild(grant, ops.map(packet));
export const table = (v: Projection): Run[] =>
  [...v.places]
    .sort(([a], [b]) => (a < b ? -1 : 1))
    .map(([k, p]) => [k, p.client, p.clock, p.length]);
export const root = (runs: Run[]) => digest(["generated", "950", runs]);
export const b64 = (b: Uint8Array) => Buffer.from(b).toString("base64");

// One restored writer branches three times after p. Use the actual allocator's
// ordering. The late sibling is chosen so that the two earlier slots both move.
export function example(single = false) {
  const make = (
    base: Original[],
    who: Who,
    id: number,
    name: string,
    text: string,
    field = "body",
  ) =>
    edit(base, who, id, name, (d) => {
      const t = d.getText(field);
      t.insert(t.length, text);
    });
  const p = make([], "A", 73, "seed", "p");
  const branches = ["x", "U", "z"]
    .map((s) => make([p], "A", 73, "restored", s))
    .sort((a, b) => (label(a) < label(b) ? -1 : 1));
  const late = branches[0]!,
    a = branches[1]!,
    b = branches[2]!;
  const extra = make([], "A2", 72, "side", "q", "other");
  const note = make([], "B", 74, "receipt", "r", "memo");
  const own = make([], "C", 75, "previous", "s", "mine");
  const base = [p, a, b],
    all = [...base, late, extra, note, own];
  const first: Point = [label(a), 0],
    next: Point = [label(b), 0],
    sibling: Point = [label(late), 0];
  return { p, a, b, late, extra, note, own, base, all, first, next, sibling, c: channel(single) };
}
export type Erase = { root: string; delta: string; names: Point[] };
export function capture(v: Projection, points: Point[]): Erase {
  const d = new Y.Doc({ gc: false });
  try {
    const t = d.getText("body");
    Y.applyUpdate(d, v.state);
    d.clientID = 100;
    const selected = new Map(
      points.map(([name, off]) => {
        const i = address(v.places, { label: name, offset: off });
        return [i.client + ":" + i.clock, [name, off] as Point];
      }),
    );
    const indexes: number[] = [];
    let index = 0;
    for (let it = t._start; it; it = it.right)
      if (!it.deleted)
        for (let j = 0; j < it.length; j++, index++)
          if (selected.has(it.id.client + ":" + (it.id.clock + j))) indexes.push(index);
    if (indexes.length !== points.length) throw Error("not live");
    const frames: Uint8Array[] = [];
    d.on("update", (b) => frames.push(b));
    d.transact(() => {
      for (const pos of indexes.reverse()) t.delete(pos, 1);
    });
    if (frames.length !== 1 || hasPendingUpdates(d)) throw Error("capture failed");
    const delta = frames[0]!;
    // Bind targets in decoder order, not caller order.
    const names: Point[] = [];
    for (const [w, ranges] of Y.decodeUpdate(delta).ds.clients)
      for (const r of ranges)
        for (let j = 0; j < r.len; j++) {
          const point = selected.get(w + ":" + (r.clock + j));
          if (!point) throw Error("unexpected effect");
          names.push(point);
        }
    return { root: root(table(v)), delta: b64(delta), names };
  } finally {
    d.destroy();
  }
}
