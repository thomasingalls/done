import { observation } from "../multiplayer/stream";
import { inspect } from "../original";
import { closed, readClaim, type Row, type Floor } from "./full";
import { root, type Run, type Point } from "./input";
import { translate, address, type Projection } from "../collision/translate";

export function summary(r: Row) {
  const { span } = observation(r.original);
  const before = r.original.links.find((l) => l.role === "prior")?.label ?? null;
  return { id: r.id, label: r.label, needs: r.needs, writer: r.original.publisher, span, before };
}
export type Summary = ReturnType<typeof summary>;
type Open = Parameters<typeof readClaim>[0];
type Places = Projection["places"];
export function metadata(rows: Map<string, Row>) {
  return new Map([...rows].map(([id, r]) => [id, summary(r)]));
}

// Precondition: each summary was computed from independently admitted bytes.
// A pure delete still participates in closure. It allocates no new position.
// Separate derivation of the run ranks, no replay of the native frames.
export function numberRuns(selected: Summary[]): Run[] {
  const children = new Map<string, Summary[]>(),
    roots = new Set<number>();
  for (const s of selected) {
    if (!s.span) continue;
    const parent = s.before ?? "root/" + s.span.writer;
    if (!s.before) roots.add(s.span.writer);
    const group = children.get(parent) ?? [];
    group.push(s);
    children.set(parent, group);
  }
  const branches = [...children.values()].some((list) => list.length > 1);
  let last = 0;
  const byName = new Map(selected.filter((s) => s.span).map((s) => [s.label, s]));
  const rows: Run[] = [];
  const stack = [...roots]
    .sort((a, b) => a - b)
    .reverse()
    .map((w) => ({ parent: "root/" + w, client: w, clock: 0 }));
  while (stack.length) {
    const { parent, client, clock } = stack.pop()!;
    const kids = children.get(parent) ?? [];
    // Schedule each child individually. Allocate a new client on entry to
    // a split path so that its entire subtree precedes the next sibling.
    if (parent.startsWith("item/")) {
      const label = parent.slice(5);
      const rank = client === -1 ? ++last : client;
      const { length } = byName.get(label)!.span!;
      rows.push([label, rank, clock, length]);
      stack.push({ parent: label, client: rank, clock: clock + length });
    } else {
      const fork = branches && (parent.startsWith("root/") || kids.length > 1);
      for (const k of kids.sort((a, b) => (a.label < b.label ? 1 : -1)))
        stack.push({
          parent: "item/" + k.label,
          client: fork ? -1 : client,
          clock: fork ? 0 : clock,
        });
    }
  }
  if (rows.length !== byName.size) throw Error("missing run");
  return rows.sort(([a], [b]) => (a < b ? -1 : 1));
}

export function compressed(
  open: Open,
  wire: Buffer,
  floor: Floor,
  summaries: Map<string, Summary>,
  current: Places,
) {
  const q = readClaim(open, wire, floor);
  const runs = numberRuns(closed(q.source, summaries));
  if (root(runs) !== q.root) throw Error("wrong assignment");
  const raw = new Uint8Array(Buffer.from(q.delta, "base64"));
  const { made, required } = inspect(raw);
  if (made.size || !required.length || q.names.length !== required.length) throw Error("effect");
  const index = new Map(runs.map(([label, w, c, n]) => [label, { w, c, n }]));
  const resolved = new Map<string, Point>();
  for (const [i, edge] of required.entries()) {
    const [label, offset] = q.names[i]!,
      run = index.get(label);
    if (
      !run ||
      !Number.isSafeInteger(offset) ||
      offset < 0 ||
      offset >= run.n ||
      edge.role !== "erase" ||
      edge.slot !== run.w + ":" + (run.c + offset) ||
      resolved.has(edge.slot)
    )
      throw Error("slot");
    resolved.set(edge.slot, [label, offset]);
  }
  return translate(raw, undefined, (k) => {
    const [label, offset] = resolved.get(k)!;
    return address(current, { label, offset });
  });
}
