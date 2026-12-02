import { Y, forkDoc, hasPendingUpdates, sameDocState, provesIntegratedCoverage } from './yjs';
import { sameBytes } from './verifiedRecords';
import type { CpuCheckpoint } from './cpuBudget';

export type IdentityCoverage =
  | 'covered'
  | 'pending'
  | 'missing'
  | 'unresolved'
  | 'coverage-identity-conflict';
type Observation = 'agree' | 'unresolved' | 'coverage-identity-conflict';
type Range = { clock: number; len: number };
type Frame = ReturnType<typeof Y.decodeUpdate> & { bytes: Uint8Array; cuts: Cuts };
type Cuts = Map<number, Set<number>>;
type Claim = { struct: Y.Item | Y.GC; frame: Frame };

// Inputs are values decoded by pinned Yjs/lib0. Refuse unsupported prototypes.
function equalDecoded(a: unknown, b: unknown): boolean {
  if (Object.is(a, b)) return true;
  if (!a || !b || typeof a !== 'object' || typeof b !== 'object') return false;
  if (Object.getPrototypeOf(a) !== Object.getPrototypeOf(b)) return false;
  if (a instanceof Uint8Array && b instanceof Uint8Array) return sameBytes(a, b);
  if (a instanceof Y.ID && b instanceof Y.ID) return a.client === b.client && a.clock === b.clock;
  if (Array.isArray(a) && Array.isArray(b))
    return a.length === b.length && a.every((v, i) => equalDecoded(v, b[i]));
  if (Object.getPrototypeOf(a) !== Object.prototype && Object.getPrototypeOf(a) !== null)
    throw Error('Unsupported Yjs value');
  const keys = Object.keys(a),
    av = a as Record<string, unknown>,
    bv = b as Record<string, unknown>;
  return (
    keys.length === Object.keys(b).length &&
    keys.every((k) => Object.hasOwn(b, k) && equalDecoded(av[k], bv[k]))
  );
}

function readV1Frame(bytes: Uint8Array) {
  // decodeUpdate alone tolerates trailing bytes and collapses repeated delete-set sections.
  const canonical = Y.diffUpdate(bytes, Uint8Array.of(0));
  if (equalDecoded(bytes, canonical)) return Y.decodeUpdate(bytes);

  // Pinned Yjs writes parentSub (0x20) on integrated map Items. With either origin
  // the key is inherited. Re-encoding the detached Item clears just that header bit.
  const normalized = bytes.slice();
  class AnchoredItemDecoder extends Y.UpdateDecoderV1 {
    override readInfo() {
      const offset = this.restDecoder.pos;
      const info = super.readInfo();
      const hasOrigin = (info & 0xc0) !== 0;
      const contentRef = info & 0x1f; // V1 Item content refs are 1–9, GC is 0, Skip is 10.
      if (hasOrigin && contentRef >= 1 && contentRef <= 9) normalized[offset] = info & ~0x20;
      return info;
    }
  }
  const frame = Y.decodeUpdateV2(bytes, AnchoredItemDecoder);
  if (!equalDecoded(normalized, canonical)) throw Error('Outside supported V1 framing');
  return frame;
}

function decode(input: Uint8Array): Frame {
  const cuts: Cuts = new Map();
  const bytes = new Uint8Array(input.buffer, input.byteOffset, input.byteLength);
  const { structs, ds } = readV1Frame(bytes);
  function cut(client: number, clock: number) {
    const set = cuts.get(client) ?? new Set<number>();
    set.add(clock);
    cuts.set(client, set);
  }
  function checkRange(client: number, clock: number, len: number) {
    if (
      !Number.isSafeInteger(client) ||
      client < 0 ||
      !Number.isSafeInteger(clock) ||
      clock < 0 ||
      !Number.isSafeInteger(len) ||
      len <= 0 ||
      !Number.isSafeInteger(clock + len)
    ) {
      throw Error('Invalid clock interval');
    }
  }
  for (const struct of structs) {
    checkRange(struct.id.client, struct.id.clock, struct.length);
    if (struct instanceof Y.Item) {
      if (struct.origin) {
        checkRange(struct.origin.client, struct.origin.clock, 1);
        cut(struct.origin.client, struct.origin.clock + 1);
      }
      if (struct.rightOrigin) {
        checkRange(struct.rightOrigin.client, struct.rightOrigin.clock, 1);
        cut(struct.rightOrigin.client, struct.rightOrigin.clock);
      }
      if (struct.parent instanceof Y.ID) checkRange(struct.parent.client, struct.parent.clock, 1);
    }
  }
  for (const [client, ranges] of ds.clients) {
    for (const { clock, len } of ranges) {
      checkRange(client, clock, len);
      cut(client, clock);
      cut(client, clock + len);
    }
  }
  return { bytes, structs, ds, cuts };
}

function contains(ranges: readonly Range[], start: number, end: number): boolean {
  // Ranges may overlap or abut across independently captured rows.
  let next = start;
  for (const range of ranges) {
    if (range.clock > next) break;
    next = Math.max(next, range.clock + range.len);
    if (next >= end) return true;
  }
  return false;
}

function erased(struct: Y.Item | Y.GC) {
  return struct instanceof Y.GC || struct.content instanceof Y.ContentDeleted;
}

function originAt(item: Y.Item, clock: number) {
  return clock === item.id.clock ? item.origin : Y.createID(item.id.client, clock - 1);
}

function permitsReplacement(
  concrete: Y.ContentString,
  offset: number,
  itemStart: number,
  lossy: Claim,
  deletions: readonly Range[],
) {
  const unit = concrete.str.charCodeAt(offset);
  const boundary = unit >= 0xd800 && unit <= 0xdbff ? offset + 1 : offset;
  const pair = concrete.str.slice(Math.max(0, boundary - 1), boundary + 1);
  if (!/^[\uD800-\uDBFF][\uDC00-\uDFFF]$/.test(pair)) {
    return 'coverage-identity-conflict';
  }
  // Native ContentString.splice replaces BOTH units at this exact boundary. A different
  // clock or a replacement glyph alone cannot prove it. A separately recorded deletion
  // can retain the split after a snapshot has coalesced its delete ranges. The replay
  // check still requires coverage of every frame supplying this evidence.
  const clock = itemStart + boundary,
    client = lossy.struct.id.client;
  if (lossy.frame.cuts.get(client)?.has(clock)) return 'agree';
  const own = lossy.frame.ds.clients.get(client) ?? [];
  const corroborated = deletions.some(
    (r) =>
      (r.clock === clock || r.clock + r.len === clock) && contains(own, r.clock, r.clock + r.len),
  );
  return corroborated ? 'agree' : 'unresolved';
}

function payloadAt(a: Claim, b: Claim, clock: number, deletions: readonly Range[]): Observation {
  const left = a.struct as Y.Item,
    right = b.struct as Y.Item;
  const x = left.content,
    y = right.content;
  if (x.constructor !== y.constructor) return 'coverage-identity-conflict';
  const i = clock - left.id.clock,
    j = clock - right.id.clock;
  if (x instanceof Y.ContentString && y instanceof Y.ContentString) {
    if (x.str[i] === y.str[j]) return 'agree';
    if (x.str[i] === '\ufffd') return permitsReplacement(y, j, right.id.clock, a, deletions);
    if (y.str[j] === '\ufffd') return permitsReplacement(x, i, left.id.clock, b, deletions);
    return 'coverage-identity-conflict';
  }
  let same: boolean;
  if (
    (x instanceof Y.ContentAny || x instanceof Y.ContentJSON) &&
    (y instanceof Y.ContentAny || y instanceof Y.ContentJSON)
  )
    same = equalDecoded(x.arr[i], y.arr[j]);
  else if (x instanceof Y.ContentBinary && y instanceof Y.ContentBinary)
    same = equalDecoded(x.content, y.content);
  else if (x instanceof Y.ContentEmbed && y instanceof Y.ContentEmbed)
    same = equalDecoded(x.embed, y.embed);
  else if (x instanceof Y.ContentFormat && y instanceof Y.ContentFormat)
    same = x.key === y.key && equalDecoded(x.value, y.value);
  else if (x instanceof Y.ContentType && y instanceof Y.ContentType) {
    same = x.type.constructor === y.type.constructor;
    if (x.type instanceof Y.XmlElement && y.type instanceof Y.XmlElement)
      same = same && x.type.nodeName === y.type.nodeName;
    if (x.type instanceof Y.XmlHook && y.type instanceof Y.XmlHook)
      same = same && x.type.hookName === y.type.hookName;
  } else if (x instanceof Y.ContentDoc && y instanceof Y.ContentDoc) {
    same = x.doc.guid === y.doc.guid && equalDecoded(x.opts, y.opts);
  } else return 'unresolved';
  return same ? 'agree' : 'coverage-identity-conflict';
}

function overlap(
  a: Claim,
  b: Claim,
  start: number,
  end: number,
  deletions: readonly Range[],
): Observation {
  const x = a.struct,
    y = b.struct;
  if (x instanceof Y.Item && y instanceof Y.Item) {
    const origin = originAt(x, start);
    if (!equalDecoded(origin, originAt(y, start)) || !equalDecoded(x.rightOrigin, y.rightOrigin))
      return 'coverage-identity-conflict';
    // Canonical V1 supplies parent and map key only in the absence of both anchors.
    // Equal anchors inherit placement from the same IDs; their own raw claims are compared too.
    if (
      !origin &&
      !x.rightOrigin &&
      (!equalDecoded(x.parent, y.parent) || x.parentSub !== y.parentSub)
    )
      return 'coverage-identity-conflict';
  }
  if (erased(x) || erased(y)) return 'agree'; // The caller separately requires the deletion range.
  const dx = a.frame.ds.clients.get(x.id.client) ?? [],
    dy = b.frame.ds.clients.get(y.id.client) ?? [];
  let result: Observation = 'agree';
  for (let clock = start; clock < end; clock++) {
    // Only each observation's OWN deletion evidence can place both payloads outside the
    // adopted historical-content boundary. A later deletion cannot pardon two live originals.
    if (contains(dx, clock, clock + 1) && contains(dy, clock, clock + 1)) continue;
    const observation = payloadAt(a, b, clock, deletions);
    if (observation === 'coverage-identity-conflict') return observation;
    if (observation === 'unresolved') result = observation;
  }
  return result;
}

function claimsByClient(frames: readonly Frame[]) {
  const claims = new Map<number, Claim[]>();
  for (const frame of frames) {
    for (const struct of frame.structs) {
      if (struct instanceof Y.Skip) continue;
      const group = claims.get(struct.id.client) ?? [];
      group.push({ frame, struct });
      claims.set(struct.id.client, group);
    }
  }
  for (const group of claims.values()) group.sort((a, b) => a.struct.id.clock - b.struct.id.clock);
  return claims;
}

async function compareClaims(
  frames: readonly Frame[],
  checkpoint: CpuCheckpoint,
): Promise<Observation> {
  const deletions = deletionEvidence(frames);
  let result: Observation = 'agree';
  for (const group of claimsByClient(frames).values()) {
    for (const [i, a] of group.entries()) {
      const pause = checkpoint();
      if (pause) await pause;
      const end = a.struct.id.clock + a.struct.length;
      for (let j = i + 1; j < group.length; j++) {
        const b = group[j]!,
          start = b.struct.id.clock;
        if (start >= end) break;
        const through = Math.min(end, start + b.struct.length);
        // Even a single stored Item can contain a long text. Slice only within a known
        // overlap, retaining the original frame, item placement and deletion witnesses.
        for (let clock = start; clock < through; clock += 1024) {
          if (clock !== start || (j - i) % 64 === 0) {
            const wait = checkpoint();
            if (wait) await wait;
          }
          const observation = overlap(
            a,
            b,
            clock,
            Math.min(through, clock + 1024),
            deletions.get(a.struct.id.client) ?? [],
          );
          if (observation === 'coverage-identity-conflict') return observation;
          if (observation === 'unresolved') result = observation;
        }
      }
    }
  }
  return result;
}

function rangesByClient(entries: Iterable<readonly [number, readonly Range[]]>) {
  const result = new Map<number, Range[]>();
  for (const [client, ranges] of entries) {
    const all = result.get(client) ?? [];
    for (const range of ranges) all.push(range);
    result.set(client, all);
  }
  for (const all of result.values()) all.sort((a, b) => a.clock - b.clock);
  return result;
}

// Replay asks whether the saved union covers a range. Coalesce only for membership queries.
// Identity and split-witness checks above still see every original deletion endpoint.
function coverageRanges(entries: Iterable<readonly [number, readonly Range[]]>) {
  const groups = rangesByClient(entries);
  for (const [client, ranges] of groups) {
    const merged: Range[] = [];
    for (const r of ranges) {
      const last = merged.at(-1);
      if (last && r.clock <= last.clock + last.len)
        last.len = Math.max(last.len, r.clock + r.len - last.clock);
      else merged.push({ ...r });
    }
    groups.set(client, merged);
  }
  return groups;
}

function deletionEvidence(frames: readonly Frame[]) {
  return rangesByClient(frames.flatMap((f) => [...f.ds.clients]));
}

function justifiedErasures(frames: readonly Frame[], evidence: Map<number, Range[]>) {
  return frames.every((f) =>
    f.structs.every(
      (s) =>
        s instanceof Y.Skip ||
        !erased(s) ||
        contains(evidence.get(s.id.client) ?? [], s.id.clock, s.id.clock + s.length),
    ),
  );
}

async function replayCoverage(
  saved: Frame[],
  originals: Frame[],
  checkpoint: CpuCheckpoint,
  ordinary = false,
): Promise<IdentityCoverage> {
  const structs = coverageRanges(
    [...claimsByClient(saved)].map(
      ([client, claims]) =>
        [
          client,
          claims.map(({ struct }) => ({ clock: struct.id.clock, len: struct.length })),
        ] as const,
    ),
  );
  const savedDeletes = deletionEvidence(saved);
  const erasedWithoutWitness =
    !justifiedErasures(saved, savedDeletes) ||
    !justifiedErasures(originals, deletionEvidence([...saved, ...originals]));
  if (erasedWithoutWitness && !ordinary) return 'unresolved';
  const doc = new Y.Doc({ gc: false });
  let base: ReturnType<typeof forkDoc> | undefined;
  let equalBase = false;
  try {
    for (const frame of saved) {
      const pause = checkpoint();
      if (pause) await pause;
      Y.applyUpdate(doc, frame.bytes);
    }
    const deletions = coverageRanges([...savedDeletes, ...Y.snapshot(doc).ds.clients]);
    const pending = hasPendingUpdates(doc);
    let unresolved = erasedWithoutWitness;
    for (const frame of originals) {
      const pause = checkpoint();
      if (pause) await pause;
      for (const s of frame.structs) {
        if (
          !(s instanceof Y.Skip) &&
          !contains(structs.get(s.id.client) ?? [], s.id.clock, s.id.clock + s.length)
        )
          return 'missing';
      }
      for (const [client, ranges] of frame.ds.clients) {
        if (ranges.some((r) => !contains(deletions.get(client) ?? [], r.clock, r.clock + r.len)))
          return 'missing';
      }
      const incomplete =
        frame.structs.some(
          (s) =>
            !(s instanceof Y.Skip) && s.id.clock + s.length > Y.getState(doc.store, s.id.client),
        ) ||
        [...frame.ds.clients].some(([client, ranges]) =>
          ranges.some((r) => r.clock + r.len > Y.getState(doc.store, client)),
        );
      if (pending && incomplete) {
        if (!saved.some((f) => equalDecoded(f.bytes, frame.bytes))) unresolved = true;
        continue;
      }
      // Compare a clone once, then prove a positive no-op on that same immutable clone.
      // The slow reference also starts each original on a freshly encoded/decoded clone.
      // Checking equivalence once covers any difference introduced by the clone itself.
      if (!pending) {
        if (!base) {
          base = forkDoc(doc, false);
          equalBase = sameDocState(doc, base);
        }
        if (equalBase && provesIntegratedCoverage(base, frame.bytes)) continue;
      }
      const after = forkDoc(doc, false);
      try {
        Y.applyUpdate(after, frame.bytes);
        if (!sameDocState(doc, after)) return 'missing';
      } finally {
        after.destroy();
      }
    }
    if (unresolved) return 'unresolved';
    return pending ? 'pending' : 'covered';
  } finally {
    base?.destroy();
    doc.destroy();
  }
}

/** Verify raw observations from one authenticated workspace. Preserve individual frame boundaries.
 * Owner cancellation must escape; it must never become an inconclusive integrity verdict. */
export async function compareIdentityCoverage(
  savedRows: readonly Uint8Array[],
  originals: readonly Uint8Array[],
  checkpoint: CpuCheckpoint,
): Promise<IdentityCoverage> {
  return compareFrames(savedRows, originals, [], checkpoint, false);
}

/** Only ordinary replay may omit an authenticated competing envelope from the replay
 * obligations. It remains a raw observation for clock identity. Retention always uses the
 * stricter comparison above, including the saved competing receipt as an original. */
export function compareOrdinaryCoverage(
  saved: readonly Uint8Array[],
  admitted: readonly Uint8Array[],
  forks: readonly Uint8Array[],
  checkpoint: CpuCheckpoint,
) {
  return compareFrames(saved, admitted, forks, checkpoint, true);
}

async function compareFrames(
  savedRows: readonly Uint8Array[],
  originals: readonly Uint8Array[],
  forks: readonly Uint8Array[],
  checkpoint: CpuCheckpoint,
  ordinary: boolean,
): Promise<IdentityCoverage> {
  let interrupted = false;
  let unreadable = false;
  const step: CpuCheckpoint = () => {
    try {
      const pause = checkpoint();
      return pause?.catch((error) => {
        interrupted = true;
        throw error;
      });
    } catch (error) {
      interrupted = true;
      throw error;
    }
  };
  const read = async (rows: readonly Uint8Array[]) => {
    const frames: Frame[] = [];
    for (const bytes of rows) {
      const pause = step();
      if (pause) await pause;
      try {
        frames.push(decode(bytes));
      } catch (error) {
        if (!ordinary) throw error;
        unreadable = true;
      }
    }
    return frames;
  };
  try {
    const saved = await read(savedRows),
      savedUnknown = unreadable,
      other = await read(originals),
      competing = await read(forks);
    const agreement = await compareClaims([...saved, ...other, ...competing], step);
    if (ordinary) {
      if (agreement === 'coverage-identity-conflict') return agreement;
      // Uninterpreted saved bytes could cover a seemingly absent frame. The independently
      // authenticated receiver still checks admitted logical coverage before this comparison.
      if (savedUnknown) return 'unresolved';
      const replay = await replayCoverage(saved, other, step, true);
      if (replay === 'missing') return replay;
      return unreadable || agreement === 'unresolved' ? 'unresolved' : replay;
    }
    return agreement === 'agree' ? await replayCoverage(saved, other, step) : agreement;
  } catch (error) {
    if (interrupted) throw error;
    return 'unresolved';
  }
}

// Shared primitives for the ordinary owner's append index. The deletion comparator
// retains its independent traversal and replay obligations.
export { decode as decodeIdentityFrame, overlap as identityOverlap, type Claim as IdentityClaim };
