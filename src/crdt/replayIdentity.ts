/** Notices two accepted originals that describe different writing at one identifier while a cold
 * replay rebuilds a document from them (phase 884). Yjs keeps the one it meets first and says
 * nothing. It can also change what it keeps: splitting an emoji replaces both halves, and an
 * erased item no longer says what it was. So this never asks the document. It keeps its own copy
 * of every distinct claim (phase 886). A claim that repeats a kept one is dropped, and typing that
 * continues a kept run joins it, so what is held stays close to the size of the document. */
import { Y, type YDoc } from './yjs';
import { identityOverlap, type IdentityClaim } from './identityCoverage';
import { lowerBound } from './ordinaryIdentity';
import { CoverageIdentityConflict } from './localBaselineError';

type Struct = IdentityClaim['struct'];
type Range = { clock: number; len: number };
/** The part [from, to) of one original's claim. `deleted` is what every original that made this
 * same claim deleted itself. `through` is the furthest end among this and all earlier claims. */
type Held = { struct: Struct; from: number; to: number; deleted: Range[]; through: number };
type Part = Omit<Held, 'through'>;

/** Longest joined run. Bounds the text a later comparison has to walk. */
const RUN = 1024;
const nothing: Range[] = [];

/** The parts of [start, end) outside these sorted, disjoint ranges. */
function outside(ranges: readonly Range[], start: number, end: number): Range[] {
  const out: Range[] = [];
  let at = start;
  for (
    let i = lowerBound(ranges.length, (i) => ranges[i]!.clock + ranges[i]!.len <= start);
    i < ranges.length && ranges[i]!.clock < end;
    i++
  ) {
    const r = ranges[i]!;
    if (r.clock > at) out.push({ clock: at, len: r.clock - at });
    at = Math.max(at, r.clock + r.len);
  }
  if (at < end) out.push({ clock: at, len: end - at });
  return out;
}
const inside = (ranges: readonly Range[], start: number, end: number) =>
  ranges.length ? outside(outside(ranges, start, end), start, end) : nothing;

function compare(a: Part, b: Part, from: number, to: number, own: boolean) {
  const claim = ({ struct, deleted }: Part): IdentityClaim => {
    const ds = Y.createDeleteSet();
    if (own && deleted.length) ds.clients.set(struct.id.client, deleted);
    return { struct, frame: { bytes: new Uint8Array(), structs: [], ds, cuts: new Map() } };
  };
  return identityOverlap(claim(a), claim(b), from, to, []);
}
const kind = (s: Struct) => (s instanceof Y.Item ? s.content.constructor : s.constructor);
/** The same writing in the same place. Whatever contradicts one contradicts the other, as long as
 * only the clocks that both deleted themselves count as deleted. */
const same = (a: Part, b: Part, from: number, to: number) =>
  kind(a.struct) === kind(b.struct) && compare(a, b, from, to, false) === 'agree';

/** Typing continues a run exactly as it does inside a stored Yjs item. */
function join(run: Held, next: Part) {
  const a = run.struct,
    b = next.struct;
  if (!(a instanceof Y.Item && b instanceof Y.Item)) return false;
  if (!(a.content instanceof Y.ContentString && b.content instanceof Y.ContentString)) return false;
  const { client, clock } = b.id,
    origin = next.from === clock ? b.origin : Y.createID(client, next.from - 1);
  if (
    run.to !== next.from ||
    run.to !== a.id.clock + a.length ||
    a.length >= RUN ||
    !Y.compareIDs(origin, Y.createID(client, run.to - 1)) ||
    !Y.compareIDs(a.rightOrigin, b.rightOrigin)
  )
    return false;
  a.content.str += b.content.str.slice(next.from - clock, next.to - clock);
  a.length = a.content.str.length;
  if (next.deleted.length) run.deleted = [...run.deleted, ...next.deleted];
  run.to = next.to;
  return true;
}
function keep(list: Held[], part: Part) {
  let next = lowerBound(list.length, (i) => list[i]!.from <= part.from);
  const before = list[next - 1];
  if (before && join(before, part)) before.through = Math.max(before.through, part.to);
  else list.splice(next++, 0, { ...part, through: Math.max(part.to, before?.through ?? 0) });
  while (next < list.length && list[next]!.through < part.to) list[next++]!.through = part.to;
}

/** Every distinct claim made so far. Adding an original says whether it contradicts an earlier one.
 * Both are kept, so later originals are compared with each. A difference the content cannot settle
 * is not a contradiction, as elsewhere (phase 599). */
export function identityClaims() {
  const held = new Map<number, Held[]>();
  return (bytes: Uint8Array): boolean => {
    let contradicts = false;
    // Decoded values can share the caller's buffer, which is wiped after use.
    const { structs, ds } = Y.decodeUpdate(bytes.slice());
    const deletions = Y.mergeDeleteSets([ds]).clients;
    for (const struct of structs) {
      if (struct instanceof Y.Skip) continue;
      const { client, clock } = struct.id,
        end = clock + struct.length,
        deleted = inside(deletions.get(client) ?? nothing, clock, end),
        next: Part = { struct, from: clock, to: end, deleted };
      let list = held.get(client);
      if (!list) held.set(client, (list = []));
      let fresh: Range[] = [{ clock, len: struct.length }];
      for (
        let i = lowerBound(list.length, (i) => list[i]!.through <= clock);
        i < list.length && list[i]!.from < end;
        i++
      ) {
        const known = list[i]!,
          from = Math.max(clock, known.from),
          to = Math.min(end, known.to);
        if (from >= to) continue;
        if (same(known, next, from, to)) {
          if (known.deleted.length) {
            const live = outside(deleted, from, to);
            known.deleted = known.deleted.flatMap((r) => outside(live, r.clock, r.clock + r.len));
          }
          const repeated = [{ clock: from, len: to - from }];
          fresh = fresh.flatMap((r) => outside(repeated, r.clock, r.clock + r.len));
        } else
          contradicts ||= compare(known, next, from, to, true) === 'coverage-identity-conflict';
      }
      for (const { clock: from, len } of fresh)
        keep(list, { struct, from, to: from + len, deleted: inside(deleted, from, from + len) });
    }
    return contradicts;
  };
}
/** Call with each original before applying it. Throws on a proved contradiction with `doc` as it
 * is now, or with any earlier original. */
export function replayIdentity(doc: YDoc) {
  const contradicts = identityClaims();
  const check = (bytes: Uint8Array) => {
    if (contradicts(bytes)) throw new CoverageIdentityConflict();
  };
  check(Y.encodeStateAsUpdate(doc));
  return check;
}
