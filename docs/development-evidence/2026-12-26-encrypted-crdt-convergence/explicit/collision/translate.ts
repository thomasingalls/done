// Disposable projection of *already authenticated* generated originals.
// A native address is local to this reconstruction, never a creation identity.
import { Y, hasPendingUpdates } from '../../../../../src/crdt/yjs';
import { inspect } from '../original';
import type { Authority } from '../replica';
import type { Proposal } from '../multiplayer/exchange';
import { observation } from '../multiplayer/stream';

export type Point = { label: string; offset: number };
type Run = { client: number; clock: number; length: number };
type RecordOfEdit = ReturnType<typeof observation> & { p: Proposal; before?: string };
export const slot = (id: Y.ID) => id.client + ':' + id.clock;
export function address(places: Map<string, Run>, point: Point) {
  const r = places.get(point.label);
  if (!r || !Number.isSafeInteger(point.offset) || point.offset < 0 || point.offset >= r.length)
    throw Error('unresolved point');
  return Y.createID(r.client, r.clock + point.offset);
}

function collect(auth: Authority, inputs: Proposal[]) {
  const graph = new Map<string, RecordOfEdit>();
  for (const p of inputs) {
    const { span, label } = observation(p);
    if (
      p.scope !== auth.scope ||
      !auth.members.includes(p.publisher) ||
      (span && auth.grants.get(span.writer) !== p.publisher)
    )
      throw Error('authority');
    graph.set(label, { p, span, label });
  }
  const children = new Map<string, string[]>();
  for (const row of graph.values()) {
    const { p, span, label } = row,
      { required } = inspect(p.bytes);
    if (required.length !== p.links.length) throw Error('edge count');
    const seen = new Map<string, string>();
    for (const [i, e] of required.entries()) {
      const link = p.links[i]!;
      if (link.slot !== e.slot || link.role !== e.role) throw Error('edge');
      const t = graph.get(link.label)?.span;
      if (!t) throw Error('missing creation');
      if (
        !Number.isSafeInteger(link.offset) ||
        link.offset < 0 ||
        link.offset >= t.length ||
        link.slot !== t.writer + ':' + (t.start + link.offset)
      )
        throw Error('address');
      if (seen.has(e.slot) && seen.get(e.slot) !== link.label) throw Error('mixed address');
      seen.set(e.slot, link.label);
      if (e.role === 'prior') {
        if (
          !span ||
          link.offset !== t.length - 1 ||
          span.start !== t.start + t.length ||
          span.writer !== t.writer
        )
          throw Error('split original');
        row.before = link.label;
      }
    }
    if (!span) continue;
    if (Boolean(span.start) !== Boolean(row.before)) throw Error('prior');
    const prev = row.before ?? 'root/' + span.writer;
    const next = children.get(prev) ?? [];
    next.push(label);
    children.set(prev, next);
  }
  return { graph, children };
}

// Keep all branches of writer i before every branch of writer j for i < j.
// For a new fork, start *each* child in a fresh Yjs run. Share the prefix once.
function allocate({ graph, children }: ReturnType<typeof collect>) {
  const places = new Map<string, Run>();
  const roots = [...graph.values()].flatMap((r) => (r.span && !r.before ? [r.span.writer] : []));
  let last = 0;
  const split = [...children.values()].some((list) => list.length > 1);
  for (const writer of [...new Set(roots)].sort((a, b) => a - b)) {
    const todo = ['root/' + writer];
    while (todo.length) {
      const key = todo.pop()!,
        group = children.get(key) ?? [],
        parent = places.get(key);
      for (const label of group.sort()) {
        const run = graph.get(label)!.span!;
        const next = parent && group.length === 1;
        const client = next ? parent.client : split ? ++last : writer;
        if (client > 0xffff_ffff) throw Error('address space');
        places.set(label, {
          client,
          clock: next ? parent.clock + parent.length : 0,
          length: run.length,
        });
        todo.push(label);
      }
    }
  }
  return places;
}

// Native V1 Item.write handles payload and formatting. Only structural
// addresses change. Do not copy the delete set as one range across a fork.
export function translate(
  bytes: Uint8Array,
  run: Run | undefined,
  external: (key: string) => Y.ID,
) {
  const { structs, ds } = Y.decodeUpdate(bytes),
    e = new Y.UpdateEncoderV1();
  const internal = new Map<string, Y.ID>();
  if (run) {
    let i = 0;
    for (const key of inspect(bytes).made.keys())
      internal.set(key, Y.createID(run.client, run.clock + i++));
    if (i !== run.length) throw Error('span');
  }
  function lookup(id: Y.ID) {
    return internal.get(slot(id)) ?? external(slot(id));
  }
  e.writeLen(run ? 1 : 0);
  if (run) {
    e.writeLen(structs.length);
    e.writeClient(run.client);
    e.writeLen(run.clock);
    for (const s of structs) {
      if (!(s instanceof Y.Item)) throw Error('not original');
      if (s.origin) s.origin = lookup(s.origin);
      if (s.rightOrigin) s.rightOrigin = lookup(s.rightOrigin);
      if (s.parent instanceof Y.ID) s.parent = lookup(s.parent);
      s.write(e, 0);
    }
  } else if (structs.length) throw Error('missing run');
  const cuts = new Map<number, number[]>();
  for (const [c, rs] of ds.clients)
    for (const r of rs)
      for (let i = 0; i < r.len; i++) {
        const { client, clock } = lookup(Y.createID(c, r.clock + i));
        const part = cuts.get(client) ?? [];
        part.push(clock);
        cuts.set(client, part);
      }
  e.writeLen(cuts.size);
  for (const [client, clocks] of [...cuts].sort(([a], [b]) => b - a)) {
    const ranges: { clock: number; len: number }[] = [];
    for (const clock of clocks.sort((a, b) => a - b)) {
      const prev = ranges.at(-1);
      if (prev && prev.clock + prev.len === clock) prev.len++;
      else ranges.push({ clock, len: 1 });
    }
    e.resetDsCurVal();
    e.writeClient(client);
    e.writeLen(ranges.length);
    for (const r of ranges) {
      e.writeDsClock(r.clock);
      e.writeDsLen(r.len);
    }
  }
  return e.toUint8Array();
}

// Derive the order by walking each full branch, including descendants,
// before the next sibling. The first client of each run fixes its rank.
// Cases with no fork retain the exact original native IDs.
function orderSubtrees(plan: ReturnType<typeof collect>, places: Map<string, Run>) {
  if (![...plan.children.values()].some((list) => list.length > 1)) return;
  const ranks = new Map<number, number>();
  const roots = [...plan.children.keys()]
    .filter((k) => k.startsWith('root/'))
    .sort((a, b) => Number(b.slice(5)) - Number(a.slice(5)));
  while (roots.length) {
    const k = roots.pop()!,
      place = places.get(k);
    if (place) {
      const old = place.client;
      if (!ranks.has(old)) ranks.set(old, ranks.size + 1);
      place.client = ranks.get(old)!;
    }
    const children = plan.children.get(k) ?? [];
    for (let i = children.length - 1; i >= 0; i--) roots.push(children[i]!);
  }
}

export function rebuild(
  auth: Authority,
  inputs: Proposal[],
  order: 'initial' | 'subtree' = 'subtree',
) {
  const plan = collect(auth, inputs),
    places = allocate(plan);
  if (order === 'subtree') orderSubtrees(plan, places);
  const frames = new Map<string, Uint8Array>(),
    doc = new Y.Doc({ gc: false });
  try {
    const pending = [...plan.graph.keys()].sort();
    while (pending.length) {
      const i = pending.findIndex((k) =>
        plan.graph.get(k)!.p.links.every((l) => frames.has(l.label)),
      );
      if (i < 0) throw Error('no closed basis');
      const label = pending.splice(i, 1)[0]!;
      const { p } = plan.graph.get(label)!;
      const refs = new Map(p.links.map((l) => [l.slot, l]));
      const frame = translate(p.bytes, places.get(label), (k) => address(places, refs.get(k)!));
      frames.set(label, frame);
      Y.applyUpdate(doc, frame);
      if (hasPendingUpdates(doc)) throw Error('pending');
    }
    return {
      places,
      frames,
      state: Y.encodeStateAsUpdate(doc),
      text: doc.getText('body').toString(),
    };
  } finally {
    doc.destroy();
  }
}
export type Projection = ReturnType<typeof rebuild>;
