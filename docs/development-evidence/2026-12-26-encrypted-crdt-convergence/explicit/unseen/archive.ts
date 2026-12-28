import type { Summary } from "./metadata";
import { digest } from "./input";
import type { Floor } from "./full";

// Binary multi-inclusion over the recipient's independently checked archive.
// Archive order groups publisher prefixes. No property of order is trusted
// by the source checker. Completeness comes from the signed query and closure.
type Branch = string;
export type Proof = { rows: [number, Summary][]; side: Branch[] };
export type Anchor = Floor & { count: number; hash: string };
const leaf = (s: Summary) => digest(["event", s]);
const join = (left: string, right: string) => digest(["branch", left, right]);
export function archive(rows: Summary[], floor: Floor) {
  const index = new Map(rows.map((s, i) => [s.id, i]));
  if (!rows.length || rows.length !== index.size) throw Error("archive");
  const levels = [rows.map(leaf)];
  while (levels.at(-1)!.length > 1) {
    const prior = levels.at(-1)!,
      level: string[] = [];
    for (let i = 0; i < prior.length; i += 2)
      level.push(join(prior[i]!, prior[i + 1] ?? prior[i]!));
    levels.push(level);
  }
  const anchor = { ...floor, count: rows.length, hash: levels.at(-1)![0]! };
  function prove(ids: string[]): Proof {
    const side: string[] = [];
    let known = new Set(
      ids
        .map((id) => {
          const i = index.get(id);
          if (i === undefined) throw Error("wait");
          return i;
        })
        .sort((a, b) => a - b),
    );
    const selected: [number, Summary][] = [...known].map((i) => [i, rows[i]!]);
    for (const level of levels) {
      if (level.length === 1) break;
      const parents = new Set<number>();
      for (const i of known) {
        const sibling = i % 2 ? i - 1 : i + 1;
        if (!known.has(sibling) && sibling < level.length) side.push(level[sibling]!);
        parents.add(Math.floor(i / 2));
      }
      known = parents;
    }
    return { rows: selected, side };
  }
  return { anchor, prove, nodes: levels.reduce((n, x) => n + x.length, 0) };
}

// A bad auxiliary proof provides no basis for blaming the signed command.
export function recover(anchor: Anchor, proof: Proof) {
  const wait = (): never => {
    throw Error("wait");
  };
  const found = new Map<string, Summary>();
  let nodes = new Map<number, string>(),
    previous = -1;
  for (const [i, s] of proof.rows) {
    if (!Number.isSafeInteger(i) || i <= previous || i >= anchor.count || found.has(s.id)) wait();
    found.set(s.id, s);
    nodes.set(i, leaf(s));
    previous = i;
  }
  let used = 0;
  for (let width = anchor.count; width > 1; width = Math.ceil(width / 2)) {
    const up = new Map<number, string>();
    const read = (i: number) => nodes.get(i) ?? proof.side[used++] ?? wait();
    for (const i of nodes.keys()) {
      const k = Math.floor(i / 2);
      if (up.has(k)) continue;
      const left = read(2 * k),
        right = 2 * k + 1 < width ? read(2 * k + 1) : left;
      up.set(k, join(left, right));
    }
    nodes = up;
  }
  if (used !== proof.side.length || nodes.get(0) !== anchor.hash) wait();
  return found;
}

// Head compression applies only to a declared closed source. Store all
// incomparable tips. Never infer that the receiver actually saw this subset.
export function heads(source: string[], rows: Map<string, Summary>) {
  const needed = new Set(source.flatMap((id) => rows.get(id)!.needs));
  return source.filter((id) => !needed.has(id)).sort();
}
export function expand(tips: string[], rows: Map<string, Summary>) {
  const ids = new Set<string>(),
    todo = [...tips];
  while (todo.length) {
    const id = todo.pop()!;
    if (ids.has(id)) continue;
    const row = rows.get(id);
    if (!row) throw Error("wait");
    ids.add(id);
    for (const dep of row.needs) todo.push(dep);
  }
  return [...ids].sort();
}
