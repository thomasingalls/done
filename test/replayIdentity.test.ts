// @vitest-environment node
import { afterEach, describe, expect, it } from 'vitest';
import { Y, hasPendingUpdates } from '../src/crdt/yjs';
import {
  decodeIdentityFrame,
  identityOverlap,
  type IdentityClaim,
} from '../src/crdt/identityCoverage';
import { replayIdentity } from '../src/crdt/replayIdentity';
import { contradictsSaved, isText, reducedIdentity } from '../src/crdt/reducedIdentity';
import { CoverageIdentityConflict } from '../src/crdt/localBaselineError';

const docs: Y.Doc[] = [];
const open = (...updates: Uint8Array[]) => {
  const doc = new Y.Doc({ gc: false });
  docs.push(doc);
  for (const u of updates) Y.applyUpdate(doc, u);
  return doc;
};
afterEach(() => docs.splice(0).forEach((d) => d.destroy()));

/** One edit by `writer` on a device that has seen exactly `seen`. */
function edit(writer: number, seen: Uint8Array[], act: (doc: Y.Doc) => void) {
  const doc = open(...seen);
  doc.clientID = writer;
  const out: Uint8Array[] = [];
  doc.on('update', (u: Uint8Array) => out.push(u));
  doc.transact(() => act(doc));
  expect(out).toHaveLength(1);
  return out[0]!;
}
/** The position of the first original the replay refuses, or -1. Yjs itself can fail on an anchor
 * into a contradiction whose second half has not been read yet. That ends a replay too. */
function refusedAt(updates: readonly Uint8Array[], failed?: (at: number) => void) {
  const doc = open(),
    check = replayIdentity(doc);
  for (const [i, bytes] of updates.entries()) {
    try {
      check(bytes);
    } catch (cause) {
      expect(cause).toBeInstanceOf(CoverageIdentityConflict);
      return i;
    }
    try {
      Y.applyUpdate(doc, bytes);
    } catch (cause) {
      if (!failed) throw cause;
      failed(i);
      return i;
    }
  }
  return -1;
}
/** The definition: compare every original with every earlier one, applying nothing. */
function reference(updates: readonly Uint8Array[]) {
  const earlier: IdentityClaim[] = [];
  for (const [i, bytes] of updates.entries()) {
    const frame = decodeIdentityFrame(bytes),
      claims = frame.structs
        .filter((s) => !(s instanceof Y.Skip))
        .map((struct) => ({ struct, frame }) as IdentityClaim);
    for (const a of earlier)
      for (const b of claims) {
        if (a.struct.id.client !== b.struct.id.client) continue;
        const from = Math.max(a.struct.id.clock, b.struct.id.clock),
          to = Math.min(a.struct.id.clock + a.struct.length, b.struct.id.clock + b.struct.length);
        if (from < to && identityOverlap(a, b, from, to, []) === 'coverage-identity-conflict')
          return i;
      }
    earlier.push(...claims);
  }
  return -1;
}
const text = (doc: Y.Doc) => doc.getText('master');
/** The same state from a document that drops deleted writing. */
function collected(...updates: Uint8Array[]) {
  const doc = new Y.Doc();
  docs.push(doc);
  for (const u of updates) Y.applyUpdate(doc, u);
  return Y.encodeStateAsUpdate(doc);
}
const start = edit(1, [], (d) => text(d).insert(0, 'abcdef'));
const sv = Y.encodeStateVectorFromUpdate(start);
const empty = new Y.Doc({ gc: false });

/** Three devices edit and exchange updates at random. Some sessions reuse another's writer. Yjs
 * can also fail on a device that met a contradiction. Such a history is drawn again. */
function history(seed: number) {
  try {
    return draw(seed);
  } catch {
    return undefined;
  }
}
function draw(seed: number) {
  const next = () => {
    seed = (seed + 0x6d2b79f5) | 0;
    let t = Math.imul(seed ^ (seed >>> 15), 1 | seed);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
  const pick = (n: number) => Math.floor(next() * n);
  const devices = [0, 1, 2].map((i) => ({
    doc: open(start),
    writer: 10 + i,
    sent: [] as Uint8Array[],
    seen: [0, 0, 0],
  }));
  const shared = pick(3) > 0;
  let glyph = 0x4e00;
  for (let step = 0; step < 24; step++) {
    const me = devices[pick(3)]!;
    if (pick(3) === 0) {
      const from = pick(3),
        other = devices[from]!;
      if (other === me) continue;
      while (me.seen[from]! < other.sent.length)
        Y.applyUpdate(me.doc, other.sent[me.seen[from]!++]!);
      continue;
    }
    if (pick(6) === 0) me.writer = shared && pick(2) ? 10 + pick(3) : 20 + step;
    me.doc.clientID = me.writer;
    const note = (u: Uint8Array) => me.sent.push(u.slice());
    me.doc.on('update', note);
    me.doc.transact(() => {
      for (let n = 1 + pick(3); n; n--) {
        const t = text(me.doc),
          at = pick(t.length + 1),
          kind = pick(8),
          letter = pick(3) ? 'x' : String.fromCharCode(glyph++);
        if (kind === 0) me.doc.getMap('cards').set('k' + pick(3), letter);
        else if (kind === 1) {
          const card = new Y.Map();
          card.set('text', new Y.Text(letter));
          me.doc.getMap('cards').set('c' + pick(3), card);
        } else if (kind === 2) t.insert(at, pick(2) ? '😀' : '😁');
        else if (kind < 5 && t.length) t.delete(Math.min(at, t.length - 1), 1);
        else t.insert(at, letter.repeat(1 + pick(3)));
      }
    });
    me.doc.off('update', note);
  }
  // A replay takes the starting text, then any handoffs, then one stream after another. A handoff
  // can come from a document that no longer holds what was deleted. A quarter arrive in any order.
  const handoffs = devices
    .filter(() => pick(3) === 0)
    .map(({ doc }) => {
      const state = Y.encodeStateAsUpdate(doc);
      return pick(3) ? state : collected(state);
    });
  const streams = devices.map((d) => d.sent);
  const all = [...handoffs, ...streams.flat(), ...streams[pick(3)]!.slice(-1)];
  if (pick(4) === 0)
    for (let i = all.length - 1; i > 0; i--) {
      const j = pick(i + 1);
      [all[i], all[j]] = [all[j]!, all[i]!];
    }
  return [start, ...all];
}

const insert = (writer: number, seen: Uint8Array[], at: number, value: string) =>
  edit(writer, seen, (d) => text(d).insert(at, value));
/** Originals that all claim the same identifier: letters, emoji that share a half, a map, a word,
 * and each of them deleted, half deleted, or dropped by a document that forgets. */
function awkward() {
  const make = (s: string) => insert(73, [start], 0, s),
    cut = (u: Uint8Array, at: number) => edit(74, [start, u], (d) => text(d).delete(at, 1));
  const word = make('Ab'),
    child = edit(73, [start], (d) => {
      const m = new Y.Map();
      m.set('text', 'x');
      d.getMap('cards').set('k', m);
    });
  const live = [
    make('A'),
    make('C'),
    word,
    make('😀'),
    make('😁'),
    insert(73, [start], 3, 'A'),
    child,
  ];
  const frames = [
    ...live,
    Y.diffUpdate(word, Y.encodeStateVector(open(start, make('A')))),
    ...[word, live[3]!].flatMap((u) => [0, 1].map((at) => cut(u, at))),
    ...live.slice(0, 6).flatMap((u) => {
      const del = edit(75, [start, u], (d) => {
        const now = text(d).toString();
        text(d).delete(now.startsWith('abc') ? 3 : 0, now.length - 6);
      });
      return [Y.mergeUpdates([u, del]), Y.diffUpdate(collected(start, u, del), sv)];
    }),
    Y.mergeUpdates([live[3]!, cut(live[3]!, 0)]),
    Y.diffUpdate(Y.encodeStateAsUpdate(open(start, live[3]!, cut(live[3]!, 0))), sv),
  ];
  return frames;
}

describe('contradictions during a cold replay', () => {
  it('refuses different writing or placement under one identifier, in either order', () => {
    const a = insert(73, [start], 0, 'A'),
      c = insert(73, [start], 0, 'C'),
      elsewhere = insert(73, [start], 3, 'A'),
      card = edit(73, [start], (d) => d.getMap('cards').set('k', 'A')),
      other = edit(73, [start], (d) => d.getMap('cards').set('j', 'A'));
    for (const [x, y] of [
      [a, c],
      [a, elsewhere],
      [a, card],
      [card, other],
    ] as const) {
      expect(refusedAt([start, x, y])).toBe(2);
      expect(refusedAt([start, y, x])).toBe(2);
    }
  });
  it('accepts the same original again, whole, in parts or inside a handoff', () => {
    const word = insert(73, [start], 0, 'word'),
      split = insert(74, [start, word], 2, '-'),
      cut = edit(75, [start, word, split], (d) => text(d).delete(1, 2)),
      emoji = insert(76, [start], 0, '😀'),
      half = edit(77, [start, emoji], (d) => text(d).delete(0, 1)),
      map = edit(78, [start], (d) => {
        const m = new Y.Map();
        m.set('text', new Y.Text('t'));
        d.getMap('cards').set('k', m);
        m.set('title', 'x');
      });
    const all = [start, word, split, cut, emoji, half, map];
    const handoff = Y.encodeStateAsUpdate(open(...all));
    expect(refusedAt([...all, ...all, handoff])).toBe(-1);
    expect(refusedAt([handoff, ...all])).toBe(-1);
    expect(refusedAt([start, Y.mergeUpdates([word, split]), cut, word])).toBe(-1);
  });
  it('sees a claim that is still waiting for a dependency', () => {
    const base = insert(80, [start], 0, 'base'),
      a = insert(73, [start, base], 1, 'A'),
      c = insert(73, [start], 0, 'C');
    expect(refusedAt([start, a, c])).toBe(2);
    expect(refusedAt([start, a, a, base, a])).toBe(-1);
    expect(refusedAt([start, a, base, c])).toBe(3);
  });
  it('does not let a deletion meant for one claim excuse the other', () => {
    // C is typed and deleted elsewhere. A is live, and the stray deletion removes it on arrival.
    const c = insert(73, [start], 0, 'C'),
      gone = edit(75, [start, c], (d) => text(d).delete(0, 1)),
      a = insert(73, [start], 0, 'A'),
      typedAndDeleted = Y.mergeUpdates([c, gone]);
    expect(open(start, gone, a).getText('master').toString()).toBe('abcdef');
    expect(refusedAt([start, gone, a, typedAndDeleted])).toBe(3);
    expect(refusedAt([start, a, typedAndDeleted])).toBe(2);
    // Two edits that each deleted their own writing leave nothing to disagree about (phase 599).
    const aGone = Y.mergeUpdates([a, edit(76, [start, a], (d) => text(d).delete(0, 1))]);
    expect(refusedAt([start, aGone, typedAndDeleted])).toBe(-1);
  });
  it('remembers what Yjs replaced, whatever it kept (phase 886)', () => {
    const make = (s: string) => insert(73, [], 0, s),
      first = (u: Uint8Array) => edit(74, [u], (d) => text(d).delete(0, 1)),
      gone = (u: Uint8Array) => Y.encodeStateAsUpdate(open(u, first(u)));
    const a = make('A'),
      c = make('C'),
      x = make('😀'),
      y = make('😁');
    // The kept letter is not the one the third original contradicts.
    expect(refusedAt([gone(a), gone(c), a])).toBe(2);
    expect(refusedAt([gone(a), gone(c), c])).toBe(2);
    expect(refusedAt([gone(a), gone(c)])).toBe(-1);
    // Deleting half an emoji replaces both halves in the document.
    expect(refusedAt([x, first(x), y])).toBe(2);
    expect(refusedAt([x, first(x), x])).toBe(-1);
    // What was already lost cannot contradict anything. What follows it still can.
    expect(refusedAt([gone(x), x, y])).toBe(2);
    expect(refusedAt([collected(a, first(a)), a, c])).toBe(2);
    // The same when the first of them is the snapshot a replay starts from.
    const check = replayIdentity(open(gone(a)));
    check(gone(c));
    expect(() => check(a)).toThrow(CoverageIdentityConflict);
  });
  it('does not depend on the caller keeping its bytes', () => {
    const value = { in: Uint8Array.of(1, 2, 3) } as unknown as string,
      bytes = edit(73, [start], (d) => d.getMap('cards').set('k', value)),
      wiped = bytes.slice(),
      check = replayIdentity(open(start));
    check(wiped);
    wiped.fill(0);
    expect(() => check(bytes)).not.toThrow();
  });
  it('compares with the document the replay starts from', () => {
    const a = insert(73, [start], 0, 'A'),
      c = insert(73, [start], 0, 'C');
    expect(() => replayIdentity(open(start, a))(a)).not.toThrow();
    expect(() => replayIdentity(open(start, a))(c)).toThrow(CoverageIdentityConflict);
  });
  it('finds a long claim that starts before a shorter one', () => {
    const word = (value: string, keep: boolean) =>
      edit(73, [start], (d) => {
        text(d).insert(0, value);
        if (!keep) text(d).delete(0, value.length);
      });
    const from = (u: Uint8Array, clock: number) =>
      Y.diffUpdate(u, Y.encodeStateVector(new Map([[73, clock]])));
    const updates = [from(word('ABCDEF', false), 5), word('abcdefgh', false)];
    const last = from(word('abcdefgX', true), 7);
    const check = replayIdentity(empty);
    for (const u of updates) check(u);
    expect(reference([...updates, last])).toBe(2);
    expect(() => check(last)).toThrow(CoverageIdentityConflict);
  });
  // DEPTH=4 widens this to every sequence of four, 456,976.
  it('agrees with the definition for every short sequence at one identifier', () => {
    const frames = awkward();
    const pairs = frames.map((a) => frames.map((b) => reference([a, b]) === 1));
    const depth = Number(process.env['DEPTH'] ?? 3),
      seen = { refused: 0, clean: 0, differ: [] as number[][] };
    for (let n = 0; n < frames.length ** depth; n++) {
      const at = Array.from({ length: depth }, (_, i) => Math.floor(n / frames.length ** i));
      const sequence = at.map((v) => v % frames.length);
      const theirs = sequence.findIndex((b, i) => sequence.slice(0, i).some((a) => pairs[a]![b]!));
      const check = replayIdentity(empty);
      const mine = sequence.findIndex((v) => {
        try {
          check(frames[v]!);
          return false;
        } catch (cause) {
          if (cause instanceof CoverageIdentityConflict) return true;
          throw cause;
        }
      });
      if (mine !== theirs) seen.differ.push(sequence);
      if (mine < 0) seen.clean++;
      else seen.refused++;
    }
    if (process.env['DEPTH']) process.stderr.write(JSON.stringify(seen) + '\n');
    expect(seen.differ).toEqual([]);
    expect(seen.clean).toBeGreaterThan(500);
    expect(seen.refused).toBeGreaterThan(500);
  });
  // SEEDS and FROM widen the search.
  it('agrees with comparing every pair of originals on random histories', () => {
    const seen = { refused: 0, clean: 0, waited: 0, failed: 0, differ: [] as unknown[] };
    const from = Number(process.env['FROM'] ?? 0);
    for (let seed = from + 1; seed <= from + Number(process.env['SEEDS'] ?? 400); seed++) {
      const updates = history(seed);
      if (!updates) continue;
      const theirs = reference(updates);
      let failed = -1;
      const mine = refusedAt(updates, (at) => (failed = at));
      if (failed >= 0) {
        seen.failed++;
        expect(theirs).toBeGreaterThan(failed);
        continue;
      }
      if (mine !== theirs) seen.differ.push([seed, mine, theirs]);
      if (mine >= 0) seen.refused++;
      else {
        seen.clean++;
        const doc = open();
        if (updates.some((u) => (Y.applyUpdate(doc, u), hasPendingUpdates(doc)))) seen.waited++;
      }
    }
    if (process.env['SEEDS']) process.stderr.write(JSON.stringify(seen) + '\n');
    expect(seen.differ).toEqual([]);
    for (const kind of ['refused', 'clean', 'waited'] as const)
      expect(seen[kind]).toBeGreaterThan(50);
  });
});

describe('an upload that reaches a reduced store (phase 888)', () => {
  type Rows = {
    seq: number;
    kind: 'state' | 'update' | 'outbound';
    bytes: Uint8Array<ArrayBuffer>;
  }[];
  const anchor = { revision: 1, hash: 'ab'.repeat(32) };
  const rowsOf = (state: Uint8Array | undefined, updates: readonly Uint8Array[]): Rows => [
    ...(state ? [{ seq: 0, kind: 'state' as const, bytes: state.slice() }] : []),
    ...updates.flatMap(
      (u, i): Rows => [
        { seq: 10 + 2 * i, kind: 'update', bytes: u.slice() },
        // A receipt or source capsule. Its bytes are not an update.
        { seq: 11 + 2 * i, kind: 'outbound', bytes: Uint8Array.of(7, 7, 7) },
      ],
    ),
  ];
  /** What receiving does. Also says whether the saved rows had to be read again. */
  const check = async (rows: Rows, page: readonly Uint8Array[]) => {
    const saved = reducedIdentity(anchor);
    // Rows arrive over time. Reading them again changes nothing.
    for (let n = 1; n <= rows.length; n++) saved.append(rows.slice(0, n));
    const touched = saved.touches(page);
    const text = rows.filter(isText).map((row) => row.bytes);
    const conflict = await contradictsSaved(text, page, () => undefined);
    // The shortcut must never let through what the comparison refuses.
    if (conflict) expect(touched).toBe(true);
    return { touched, conflict: touched && conflict };
  };
  const conflicts = (a: Uint8Array, b: Uint8Array) => reference([a, b]) === 1;
  const defined = (frames: readonly Uint8Array[], page: readonly Uint8Array[]) =>
    page.some((u, i) => [...frames, ...page.slice(0, i)].some((earlier) => conflicts(earlier, u)));

  it('lets ordinary new writing through without reading anything again', async () => {
    const saved = open(start, insert(73, [start], 0, 'A')),
      rows = rowsOf(Y.encodeStateAsUpdate(saved), [insert(74, [start], 0, 'B')]);
    const next = insert(75, [start], 0, 'C');
    expect(await check(rows, [next])).toEqual({ touched: false, conflict: false });
    // The same writing by another route is read again, and is no contradiction.
    expect(await check(rows, [insert(73, [start], 0, 'A')])).toEqual({
      touched: true,
      conflict: false,
    });
    for (const letter of [insert(73, [start], 0, 'C'), insert(74, [start], 0, 'C')])
      expect(await check(rows, [next, letter])).toEqual({ touched: true, conflict: true });
    // Two uploads in one page can also disagree with each other only.
    expect(await check(rows, [next, insert(75, [start], 0, 'D')])).toEqual({
      touched: true,
      conflict: true,
    });
  });
  it('starts over when another reduction replaces the snapshot', () => {
    const saved = reducedIdentity(anchor);
    expect(saved.follows({ ...anchor })).toBe(true);
    expect(saved.follows({ ...anchor, revision: 2 })).toBe(false);
    expect(saved.follows({ ...anchor, hash: 'cd'.repeat(32) })).toBe(false);
  });
  it('is not confused by saved writing that already disagrees', async () => {
    const [a, c, d] = ['A', 'C', 'D'].map((s) => insert(73, [start], 0, s)) as [
      Uint8Array,
      Uint8Array,
      Uint8Array,
    ];
    const rows = rowsOf(Y.encodeStateAsUpdate(open(start, a)), [c]);
    expect((await check(rows, [insert(74, [start], 0, 'x')])).conflict).toBe(false);
    for (const u of [a, c, d]) expect((await check(rows, [u])).conflict).toBe(true);
  });
  it('agrees with the definition for every pair of saved originals and an awkward third', async () => {
    const frames = awkward(),
      pairs = frames.map((a) => frames.map((b) => conflicts(a, b)));
    const seen = { refused: 0, clean: 0, differ: [] as number[][] };
    for (const [i, a] of frames.entries())
      for (const [j, b] of frames.entries()) {
        const rows = rowsOf(undefined, [a, b]);
        for (const [k, c] of frames.entries()) {
          const { conflict } = await check(rows, [c]);
          if (conflict !== (pairs[i]![k]! || pairs[j]![k]!)) seen.differ.push([i, j, k]);
          if (conflict) seen.refused++;
          else seen.clean++;
        }
      }
    expect(seen.differ).toEqual([]);
    expect(Math.min(seen.refused, seen.clean)).toBeGreaterThan(500);
  });
  it('agrees with the definition on random histories', async () => {
    const seen = { refused: 0, clean: 0, untouched: 0, differ: [] as unknown[] };
    const from = Number(process.env['FROM'] ?? 0);
    for (let seed = from + 1; seed <= from + Number(process.env['SEEDS'] ?? 400); seed++) {
      const updates = history(seed);
      if (!updates || updates.length < 6) continue;
      // The snapshot covers about half, some rows follow it, and a page of up to three arrives.
      const doc = open(),
        half = 2 + (seed % (updates.length - 4)),
        page = updates.slice(half + 2, half + 3 + (seed % 3));
      try {
        for (const u of updates.slice(0, half)) Y.applyUpdate(doc, u);
      } catch {
        continue; // Yjs failed on a contradiction. No such store exists.
      }
      if (hasPendingUpdates(doc) || !page.length) continue;
      const state = Y.encodeStateAsUpdate(doc),
        later = updates.slice(half, half + 2);
      const { touched, conflict } = await check(rowsOf(state, later), page);
      if (conflict !== defined([state, ...later], page)) seen.differ.push([seed, conflict]);
      if (conflict) seen.refused++;
      else seen.clean++;
      if (!touched) seen.untouched++;
    }
    if (process.env['SEEDS']) process.stderr.write(JSON.stringify(seen) + '\n');
    expect(seen.differ).toEqual([]);
    for (const kind of ['refused', 'clean', 'untouched'] as const)
      expect(seen[kind]).toBeGreaterThan(20);
  });
});
