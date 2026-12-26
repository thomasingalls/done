// @vitest-environment node
import { afterEach, describe, expect, it } from 'vitest';
import { Y, hasPendingUpdates } from '../src/crdt/yjs';
import {
  decodeIdentityFrame,
  identityOverlap,
  type IdentityClaim,
} from '../src/crdt/identityCoverage';
import { replayIdentity } from '../src/crdt/replayIdentity';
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
const start = edit(1, [], (d) => text(d).insert(0, 'abcdef'));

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
        } else if (kind === 2) t.insert(at, '😀');
        else if (kind < 5 && t.length) t.delete(Math.min(at, t.length - 1), 1);
        else t.insert(at, letter.repeat(1 + pick(3)));
      }
    });
    me.doc.off('update', note);
  }
  // A replay takes the starting text, then perhaps a handoff, then one stream after another.
  const handoff = pick(3) ? [] : [Y.encodeStateAsUpdate(devices[pick(3)]!.doc)];
  const streams = devices.map((d) => d.sent);
  const repeat = pick(4) ? [] : streams[pick(3)]!.slice(-1);
  return [start, ...handoff, ...streams.flat(), ...repeat];
}

describe('contradictions during a cold replay', () => {
  const insert = (writer: number, seen: Uint8Array[], at: number, value: string) =>
    edit(writer, seen, (d) => text(d).insert(at, value));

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
  // SEEDS and FROM widen the search. 48,000 histories agreed when this was written.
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
