import { Y, forkDoc, hasPendingUpdates, provesIntegratedCoverage, sameDocState } from './yjs';
import {
  decodeIdentityFrame,
  identityOverlap,
  type IdentityClaim,
  type IdentityCoverage,
} from './identityCoverage';
import type { CpuCheckpoint } from './cpuBudget';
import { sameBytes } from './verifiedRecords';
import { CoverageIdentityConflict, LocalBaselineError } from './localBaselineError';

type Frame = ReturnType<typeof decodeIdentityFrame>;
type Range = { clock: number; len: number };
type Evidence = {
  saved: readonly Uint8Array[];
  originals: readonly Uint8Array[];
  forks: readonly Uint8Array[];
  // Original signed receive order only. A saved content row alone names no publisher.
  origins?: ReadonlyMap<Uint8Array, { sequence: number; publisher?: string }>;
};
type Pair = { a: IdentityClaim; b: IdentityClaim; from: number; to: number };
type Entry = { claim: IdentityClaim; end: number };
export function lowerBound(n: number, before: (i: number) => boolean) {
  let low = 0,
    high = n;
  while (low < high) {
    const mid = low + Math.floor((high - low) / 2);
    if (before(mid)) low = mid + 1;
    else high = mid;
  }
  return low;
}
function insertClaim(group: Entry[], claim: IdentityClaim) {
  const clock = claim.struct.id.clock,
    end = clock + claim.struct.length;
  const at = lowerBound(group.length, (i) => group[i]!.claim.struct.id.clock <= clock);
  group.splice(at, 0, { claim, end: Math.max(end, group[at - 1]?.end ?? 0) });
  for (let i = at + 1; i < group.length && group[i]!.end < end; i++) group[i]!.end = end;
}
// Disjoint half-open ranges. Recording a new adjacent interval has constant storage cost.
export class Ranges {
  readonly list: Range[] = [];
  add(start: number, end: number) {
    const a = this.list;
    const at = lowerBound(a.length, (i) => a[i]!.clock + a[i]!.len < start);
    let j = at;
    while (j < a.length && a[j]!.clock <= end) {
      start = Math.min(start, a[j]!.clock);
      end = Math.max(end, a[j]!.clock + a[j]!.len);
      ++j;
    }
    a.splice(at, j - at, { clock: start, len: end - start });
  }
  covers(start: number, end: number) {
    const i = lowerBound(this.list.length, (i) => this.list[i]!.clock + this.list[i]!.len <= start);
    const r = this.list[i];
    return !!r && r.clock <= start && end <= r.clock + r.len;
  }
  /** Whether any of [start, end) is here. */
  meets(start: number, end: number) {
    const i = lowerBound(this.list.length, (i) => this.list[i]!.clock + this.list[i]!.len <= start);
    const r = this.list[i];
    return !!r && r.clock < end;
  }
}
function ranges(map: Map<number, Ranges>, client: number) {
  let value = map.get(client);
  if (!value) map.set(client, (value = new Ranges()));
  return value;
}

/** Owned by one authenticated, append-only physical prefix. Never exported as a ledger view.
 * On failure the owner discards the entire index. Only the deletion planner can authorise removal. */
export function ordinaryIdentity(
  onLegacyConflict?: (publisher: string) => void,
  onUnattributed?: () => void,
) {
  const origins = new WeakMap<Frame, { sequence: number; publisher?: string }>();
  const doc = new Y.Doc({ gc: false });
  const claims = new Map<number, Entry[]>(),
    cuts = new Map<number, Range[]>();
  const savedIds = new Map<number, Ranges>(),
    savedDeletes = new Map<number, Ranges>();
  const allAdmittedDeletes = new Map<number, Ranges>();
  const ambiguous = new Map<number, Pair[]>();
  // Hash is solely a bucket selector. Byte equality decides sharing, including saved membership.
  const buckets = new Map<number, { bytes: Uint8Array; frame?: Frame; saved: boolean }[]>();
  const unknownSaved = new Set<Uint8Array>();
  const erasures = new Set<Frame>(),
    savedErasures = new Set<Frame>(),
    pending = new Set<Frame>();
  let unknown = false;
  function bucketKey(bytes: Uint8Array) {
    let hash = 2166136261;
    for (const b of bytes) hash = Math.imul(hash ^ b, 16777619);
    return hash;
  }
  function intern(bytes: Uint8Array) {
    const hash = bucketKey(bytes);
    let group = buckets.get(hash);
    if (!group) buckets.set(hash, (group = []));
    for (const held of group) if (sameBytes(held.bytes, bytes)) return { held, fresh: false };
    const held: (typeof group)[number] = { bytes: bytes.slice(), saved: false };
    try {
      held.frame = decodeIdentityFrame(held.bytes);
    } catch {
      unknown = true;
    }
    group.push(held);
    return { held, fresh: true };
  }
  function eraseJustified(frame: Frame, evidence: Map<number, Ranges>) {
    return frame.structs.every(
      (s) =>
        s instanceof Y.Skip ||
        (!(s instanceof Y.GC) && !(s.content instanceof Y.ContentDeleted)) ||
        evidence.get(s.id.client)?.covers(s.id.clock, s.id.clock + s.length),
    );
  }
  async function compare(pair: Pair, step: CpuCheckpoint) {
    const client = pair.a.struct.id.client;
    let unresolved = false;
    for (let i = pair.from; i < pair.to; i += 1024) {
      const wait = step();
      if (wait) await wait;
      const result = identityOverlap(
        pair.a,
        pair.b,
        i,
        Math.min(i + 1024, pair.to),
        cuts.get(client) ?? [],
      );
      if (result === 'coverage-identity-conflict') {
        const a = origins.get(pair.a.frame),
          b = origins.get(pair.b.frame);
        const later =
          a && b && (a.sequence !== b.sequence || a.publisher === b.publisher)
            ? a.sequence > b.sequence
              ? a
              : b
            : undefined;
        if (later?.publisher && onLegacyConflict) onLegacyConflict(later.publisher);
        else if (onUnattributed) onUnattributed();
        else throw new CoverageIdentityConflict();
        return;
      }
      unresolved ||= result === 'unresolved';
    }
    if (unresolved) {
      const list = ambiguous.get(client) ?? [];
      list.push(pair);
      ambiguous.set(client, list);
    }
  }
  async function addClaims(frame: Frame, step: CpuCheckpoint) {
    for (const struct of frame.structs) {
      if (struct instanceof Y.Skip) continue;
      const { client, clock } = struct.id;
      const group = claims.get(client) ?? [],
        end = clock + struct.length,
        claim = { frame, struct };
      // Entries are ordered by start. The prefix maximum end lets us skip every
      // earlier disjoint interval, including when a long old Item covers a new split.
      const first = lowerBound(group.length, (i) => group[i]!.end <= clock);
      for (let i = first; i < group.length; i++) {
        const old = group[i]!.claim,
          lo = Math.max(clock, old.struct.id.clock),
          hi = Math.min(end, old.struct.id.clock + old.struct.length);
        if (old.struct.id.clock >= end) break;
        if (lo < hi) await compare({ a: old, b: claim, from: lo, to: hi }, step);
      }
      insertClaim(group, claim);
      claims.set(client, group);
    }
  }
  function missing() {
    if (!unknownSaved.size) throw new LocalBaselineError('integrity');
  }
  function checkReplay(frame: Frame, positiveBase: () => ReturnType<typeof forkDoc> | undefined) {
    let incomplete = false;
    for (const s of frame.structs) {
      if (s instanceof Y.Skip) continue;
      if (!savedIds.get(s.id.client)?.covers(s.id.clock, s.id.clock + s.length)) return missing();
      incomplete ||= s.id.clock + s.length > Y.getState(doc.store, s.id.client);
    }
    for (const [client, rs] of frame.ds.clients)
      for (const r of rs) {
        const end = r.clock + r.len;
        incomplete ||= end > Y.getState(doc.store, client);
        // Yjs can derive a deletion while integrating a map replacement. In that
        // case consult the actual integrated deleted structs as well as explicit ranges.
        if (!savedDeletes.get(client)?.covers(r.clock, end)) {
          const stored = doc.store.clients.get(client);
          let clock = r.clock;
          while (clock < end) {
            const explicit = savedDeletes.get(client)?.list;
            const at =
              explicit &&
              lowerBound(explicit.length, (i) => explicit[i]!.clock + explicit[i]!.len <= clock);
            const part = explicit && at !== undefined ? explicit[at] : undefined;
            if (part && part.clock <= clock) {
              clock = part.clock + part.len;
              continue;
            }
            if (!stored || clock >= Y.getState(doc.store, client)) return missing();
            const item = stored[Y.findIndexSS(stored, clock)]!;
            if (!item.deleted) return missing();
            clock = item.id.clock + item.length;
          }
        }
      }
    if (hasPendingUpdates(doc) && incomplete) {
      if (!intern(frame.bytes).held.saved) pending.add(frame);
      return;
    }
    const base = positiveBase();
    if (base && provesIntegratedCoverage(base, frame.bytes)) return;
    const after = forkDoc(doc, false);
    try {
      Y.applyUpdate(after, frame.bytes);
      if (!sameDocState(doc, after)) missing();
    } finally {
      after.destroy();
    }
  }
  return {
    /** Read-only preflight of one publisher's authenticated incoming originals. The
     * per-call overlay includes earlier entries of this same page. Nothing is interned
     * into the durable prefix, even when verification yields, refuses or is cancelled. */
    async contradicts(updates: readonly Uint8Array[], step: CpuCheckpoint): Promise<boolean> {
      const frames: Frame[] = [];
      const incomingCuts = new Map<number, Range[]>();
      const pageClaims = new Map<number, Entry[]>();
      for (const bytes of updates) {
        const pause = step();
        if (pause) await pause;
        // A replayed exact original introduces no new claim, including when it came
        // from a different publisher and this device already holds a legacy dispute.
        if (buckets.get(bucketKey(bytes))?.some((row) => sameBytes(row.bytes, bytes))) continue;
        let frame: Frame;
        try {
          frame = decodeIdentityFrame(bytes);
        } catch {
          continue;
        }
        frames.push(frame);
        for (const [id, rs] of frame.ds.clients) {
          const list = incomingCuts.get(id) ?? [...(cuts.get(id) ?? [])];
          for (const range of rs) list.push(range);
          incomingCuts.set(id, list);
        }
      }
      for (const frame of frames)
        for (const struct of frame.structs) {
          if (struct instanceof Y.Skip) continue;
          const { client, clock } = struct.id,
            end = clock + struct.length;
          const next = { frame, struct },
            group = claims.get(client) ?? [];
          const previous = pageClaims.get(client) ?? [];
          const deletions = incomingCuts.get(client) ?? cuts.get(client) ?? [];
          const conflicts = async (other: IdentityClaim) => {
            const until = Math.min(end, other.struct.id.clock + other.struct.length);
            for (let i = Math.max(clock, other.struct.id.clock); i < until; i += 1024) {
              const wait = step();
              if (wait) await wait;
              if (
                identityOverlap(other, next, i, Math.min(i + 1024, until), deletions) ===
                'coverage-identity-conflict'
              )
                return true;
            }
            return false;
          };
          for (const index of [group, previous]) {
            const first = lowerBound(index.length, (i) => index[i]!.end <= clock);
            for (let i = first; i < index.length && index[i]!.claim.struct.id.clock < end; i++)
              if (await conflicts(index[i]!.claim)) return true;
          }
          insertClaim(previous, next);
          pageClaims.set(client, previous);
        }
      return false;
    },
    async append(
      e: Evidence,
      step: CpuCheckpoint,
    ): Promise<Exclude<IdentityCoverage, 'missing' | 'coverage-identity-conflict'>> {
      const newClaims: Frame[] = [],
        admitted = new Set<Frame>(),
        changedCuts = new Set<number>();
      for (const [kind, rows] of [
        ['saved', e.saved],
        ['admitted', e.originals],
        ['fork', e.forks],
      ] as const) {
        for (const bytes of rows) {
          const wait = step();
          if (wait) await wait;
          const { held, fresh } = intern(bytes),
            f = held.frame;
          if (!f) {
            if (kind === 'saved') unknownSaved.add(held.bytes);
            continue;
          }
          const origin = e.origins?.get(bytes);
          if (origin && (!origins.has(f) || origin.sequence < origins.get(f)!.sequence))
            origins.set(f, origin);
          if (fresh) {
            newClaims.push(f);
            for (const [client, rs] of f.ds.clients) {
              const list = cuts.get(client) ?? [];
              for (const r of rs) list.push(r);
              cuts.set(client, list);
              changedCuts.add(client);
            }
          }
          if (kind === 'fork') continue;
          for (const [client, rs] of f.ds.clients)
            for (const r of rs) ranges(allAdmittedDeletes, client).add(r.clock, r.clock + r.len);
          if (kind === 'admitted') {
            admitted.add(f);
            if (!eraseJustified(f, allAdmittedDeletes)) erasures.add(f);
            continue;
          }
          Y.applyUpdate(doc, bytes);
          if (held.saved) continue;
          held.saved = true;
          for (const s of f.structs)
            if (!(s instanceof Y.Skip))
              ranges(savedIds, s.id.client).add(s.id.clock, s.id.clock + s.length);
          for (const [client, rs] of f.ds.clients)
            for (const r of rs) ranges(savedDeletes, client).add(r.clock, r.clock + r.len);
          if (!eraseJustified(f, savedDeletes)) savedErasures.add(f);
        }
      }
      for (const client of changedCuts) {
        const previous = ambiguous.get(client);
        if (previous) {
          ambiguous.delete(client);
          for (const p of previous) await compare(p, step);
        }
      }
      for (const f of newClaims) await addClaims(f, step);
      for (const f of erasures) if (eraseJustified(f, allAdmittedDeletes)) erasures.delete(f);
      for (const f of savedErasures) if (eraseJustified(f, savedDeletes)) savedErasures.delete(f);
      if (e.saved.length) {
        for (const f of pending) admitted.add(f);
        pending.clear();
      }
      let base: ReturnType<typeof forkDoc> | undefined,
        equal = false;
      const positiveBase = () => {
        if (hasPendingUpdates(doc)) return;
        if (!base) {
          base = forkDoc(doc, false);
          equal = sameDocState(doc, base);
        }
        return equal ? base : undefined;
      };
      try {
        for (const f of admitted) {
          const wait = step();
          if (wait) await wait;
          checkReplay(f, positiveBase);
        }
      } finally {
        base?.destroy();
      }
      return unknown || ambiguous.size || pending.size || erasures.size || savedErasures.size
        ? 'unresolved'
        : hasPendingUpdates(doc)
          ? 'pending'
          : 'covered';
    },
    clear() {
      doc.destroy();
      for (const b of buckets.values()) for (const v of b) v.bytes.fill(0);
      buckets.clear();
      claims.clear();
      cuts.clear();
      ambiguous.clear();
      savedIds.clear();
      savedDeletes.clear();
      allAdmittedDeletes.clear();
      unknownSaved.clear();
      erasures.clear();
      savedErasures.clear();
      pending.clear();
    },
  };
}
