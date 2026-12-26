/** Notices two accepted originals that describe different writing at one identifier while a cold
 * replay rebuilds a document from them (phase 884). Yjs keeps the one it meets first and says
 * nothing. The document already holds every item it integrated, so this remembers only ranges of
 * clocks, and compares content only where an original overlaps an earlier one. The document must
 * keep deleted content (`gc: false`). */
import { Y, type YDoc } from './yjs';
import { identityOverlap, type IdentityClaim } from './identityCoverage';
import { Ranges } from './ordinaryIdentity';
import { CoverageIdentityConflict } from './localBaselineError';

type Struct = IdentityClaim['struct'];
type Range = { clock: number; len: number };

/** The parts of [start, end) outside these sorted ranges. */
function outside(ranges: readonly Range[] | undefined, start: number, end: number): Range[] {
  const out: Range[] = [];
  let at = start;
  for (const r of ranges ?? []) {
    if (r.clock >= end) break;
    if (r.clock > at) out.push({ clock: at, len: r.clock - at });
    at = Math.max(at, r.clock + r.len);
  }
  if (at < end) out.push({ clock: at, len: end - at });
  return out;
}
/** An integrated item as an update would describe it. Only an item without anchors names its
 * parent, and an integrated one holds the parent itself instead of its identifier. */
function described(struct: Struct): Struct {
  if (!(struct instanceof Y.Item) || struct.origin || struct.rightOrigin) return struct;
  const type = struct.parent;
  if (!(type instanceof Y.AbstractType)) return struct;
  const parent = (type._item ? type._item.id : Y.findRootTypeKey(type)) as typeof struct.parent;
  return new Y.Item(struct.id, null, null, null, null, parent, struct.parentSub, struct.content);
}

/** Call with each original before applying it to `doc`. Throws on a proved contradiction. A
 * difference the content cannot settle is not one, as elsewhere (phase 599). */
export function replayIdentity(doc: YDoc) {
  /** Clocks an original described and did not itself delete. A deletion that arrived in another
   * original says nothing about these: it may have been meant for the other claim. */
  const live = new Map<number, Ranges>();
  /** Clocks described since something last waited for a dependency. */
  const waiting = new Map<number, Ranges>();
  const add = (to: Map<number, Ranges>, client: number, range: Range) => {
    let ranges = to.get(client);
    if (!ranges) to.set(client, (ranges = new Ranges()));
    ranges.add(range.clock, range.clock + range.len);
  };
  for (const [client, items] of doc.store.clients)
    for (const item of items)
      if (!item.deleted) add(live, client, { clock: item.id.clock, len: item.length });
  const compare = (struct: Struct, next: IdentityClaim, from: number, to: number) => {
    const { client, clock } = struct.id,
      start = Math.max(from, clock),
      end = Math.min(to, clock + struct.length);
    if (start >= end) return;
    const ds = Y.createDeleteSet();
    ds.clients.set(client, outside(live.get(client)?.list, start, end));
    const held = { struct, frame: { bytes: new Uint8Array(), structs: [], ds, cuts: new Map() } };
    if (identityOverlap(held, next, start, end, []) === 'coverage-identity-conflict')
      throw new CoverageIdentityConflict();
  };
  return (bytes: Uint8Array) => {
    const { store } = doc;
    if (!store.pendingStructs) waiting.clear();
    const { structs, ds } = Y.decodeUpdate(bytes);
    const frame = { bytes, structs, ds, cuts: new Map() };
    let pending: readonly (Struct | Y.Skip)[] | undefined;
    for (const struct of structs) {
      if (struct instanceof Y.Skip) continue;
      const { client, clock } = struct.id,
        end = clock + struct.length,
        integrated = Y.getState(store, client),
        next = { struct, frame };
      if (clock < integrated) {
        const items = store.clients.get(client)!;
        for (let i = Y.findIndexSS(items, clock); i < items.length; i++) {
          if (items[i]!.id.clock >= end) break;
          compare(described(items[i]!), next, clock, end);
        }
      }
      const rest = Math.max(clock, integrated);
      const known = waiting.get(client)?.list;
      if (rest >= end || !known) continue;
      if (outside(known, rest, end).reduce((n, r) => n + r.len, 0) === end - rest) continue;
      pending ??= Y.decodeUpdateV2(store.pendingStructs!.update).structs;
      for (const held of pending)
        if (!(held instanceof Y.Skip) && held.id.client === client) compare(held, next, rest, end);
    }
    // Whether these integrate is known only once they are applied. Clocks the document already
    // holds are compared there, so keeping them here until nothing waits changes nothing.
    for (const struct of structs) {
      if (struct instanceof Y.Skip) continue;
      const { client, clock } = struct.id;
      const deleted = [...(ds.clients.get(client) ?? [])].sort((a, b) => a.clock - b.clock);
      add(waiting, client, { clock, len: struct.length });
      for (const r of outside(deleted, clock, clock + struct.length)) add(live, client, r);
    }
  };
}
