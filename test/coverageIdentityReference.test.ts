// @vitest-environment node
import fc from 'fast-check';
import { afterEach, describe, expect, it } from 'vitest';
import { Y, hasPendingUpdates } from '../src/crdt/yjs';
import { compareCoverage as referenceCoverage } from './coverage-identity/reference';
import { compareIdentityCoverage, compareOrdinaryCoverage } from '../src/crdt/identityCoverage';
import { ordinaryIdentity } from '../src/crdt/ordinaryIdentity';
import { CoverageIdentityConflict, LocalBaselineError } from '../src/crdt/localBaselineError';

const differential: {
  saved: Uint8Array[];
  originals: Uint8Array[];
  expected: ReturnType<typeof referenceCoverage>;
}[] = [];
function compareCoverage(saved: readonly Uint8Array[], originals: readonly Uint8Array[]) {
  const expected = referenceCoverage(saved, originals);
  differential.push({
    saved: saved.map((u) => u.slice()),
    originals: originals.map((u) => u.slice()),
    expected,
  });
  return expected;
}
afterEach(async () => {
  for (const c of differential.splice(0)) {
    expect(await compareIdentityCoverage(c.saved, c.originals, () => undefined)).toBe(c.expected);
    const index = ordinaryIdentity(),
      step = () => undefined;
    try {
      const actual = await index
        .append({ saved: c.saved, originals: c.originals, forks: [] }, step)
        .catch((error) => {
          if (error instanceof CoverageIdentityConflict) return error.code;
          if (error instanceof LocalBaselineError && error.reason === 'integrity') return 'missing';
          throw error;
        });
      expect(actual).toBe(await compareOrdinaryCoverage(c.saved, c.originals, [], step));
    } finally {
      index.clear();
    }
  }
});

const docs: Y.Doc[] = [];
function writer(id = 41, gc = false) {
  const d = new Y.Doc({ gc });
  docs.push(d);
  d.clientID = id;
  const rows: Uint8Array[] = [];
  d.on('update', (bytes: Uint8Array) => rows.push(bytes));
  return { d, rows };
}
afterEach(() => docs.splice(0).forEach((d) => d.destroy()));

function insert(text: string, root = 'goals', id = 41) {
  const { d, rows } = writer(id);
  d.getText(root).insert(0, text);
  return rows[0]!;
}
function update(act: (d: Y.Doc) => void) {
  const { d, rows } = writer();
  act(d);
  return rows.at(-1)!;
}
const conflict = 'coverage-identity-conflict';
function expectCollision(x: Uint8Array, y: Uint8Array, base: Uint8Array[] = []) {
  for (const [a, b] of [
    [x, y],
    [y, x],
  ] as const) {
    expect(compareCoverage([...base, a], [b])).toBe(conflict);
    expect(compareCoverage([...base, a, b], [a, b])).toBe(conflict);
    expect(compareCoverage(base, [a, b])).toBe(conflict);
    expect(compareCoverage([...base, a, b], [])).toBe(conflict);
  }
}

describe('same clock, independently constructed differing claims', () => {
  it('compares the middle of the overlapping string and its root', () => {
    expectCollision(
      insert('a'.repeat(1000) + 'X' + 'z'.repeat(1000)),
      insert('a'.repeat(1000) + 'Y' + 'z'.repeat(1000)),
    );
    expectCollision(insert('same'), insert('same', 'cards'));
  });
  it('compares explicit map keys and nested type identities', () => {
    const mapEntry = (key: string) => update((d) => d.getMap('root').set(key, 123));
    expectCollision(mapEntry('a'), mapEntry('b'));
    const nested = (type: Y.Text | Y.Array<unknown> | Y.XmlElement) =>
      update((d) => d.getMap('root').set('key', type));
    expectCollision(nested(new Y.Text()), nested(new Y.Array()));
    expectCollision(nested(new Y.XmlElement('h1')), nested(new Y.XmlElement('p')));
  });
  it.each(['origin', 'right origin', 'parent item'] as const)(
    'compares the %s even when its target is pending',
    (field) => {
      function suffix(baseId: number) {
        const { d, rows } = writer(baseId);
        if (field === 'parent item') {
          const child = new Y.Text();
          d.getMap('root').set('child', child);
          d.clientID = 41;
          child.insert(0, 'same');
        } else {
          const text = d.getText('root');
          text.insert(0, 'anchor');
          d.clientID = 41;
          text.insert(field === 'origin' ? text.length : 0, 'same');
        }
        return rows[1]!;
      }
      expectCollision(suffix(3), suffix(4));
    },
  );
  it('compares content kind, binary bytes, array values, embeds, and format values', () => {
    const array = (v: unknown) => update((d) => d.getArray('root').insert(0, [v]));
    const binary = (n: number) => array(new Uint8Array([1, n]));
    expectCollision(insert('x', 'root'), array('x'));
    expectCollision(binary(1), binary(2));
    expectCollision(array({ x: 1 }), array({ x: '1' }));
    const embed = (n: number) => update((d) => d.getText('root').insertEmbed(0, { n }));
    expectCollision(embed(1), embed(2));
    const styled = (value: string) =>
      update((d) => d.getText('root').insert(0, 'x', { color: value }));
    expectCollision(styled('red'), styled('blue'));
    expect(compareCoverage([array({ a: 1, b: 2 })], [array({ b: 2, a: 1 })])).toBe('covered');
  });
});

describe('coverage independent of physical frames', () => {
  it('covers independent clients in either order and partial intervals in a larger item', () => {
    const { d, rows } = writer();
    const t = d.getText('goals');
    t.insert(0, 'ab');
    const prefix = Y.encodeStateVector(d);
    t.insert(2, 'cd');
    const snapshot = Y.encodeStateAsUpdate(d),
      tail = Y.diffUpdate(snapshot, prefix);
    const peer = insert('elsewhere', 'goals', 52);
    for (const saved of [
      [snapshot, peer],
      [peer, snapshot],
      [peer, ...[...rows].reverse()],
    ]) {
      expect(compareCoverage(saved, [...rows, tail, peer])).toBe('covered');
    }
    expect(compareCoverage([rows[0]!], [snapshot])).toBe('missing');
    const changed = Y.diffUpdate(insert('abXd'), prefix);
    expectCollision(tail, changed, [rows[0]!]);
  });
  it('keeps a skipped clock missing until its actual row arrives', () => {
    const { d, rows } = writer();
    for (const s of ['a', 'b', 'c']) d.getText('goals').insert(d.getText('goals').length, s);
    const gap = Y.mergeUpdates([rows[0]!, rows[2]!]);
    expect(Y.decodeUpdate(gap).structs.some((s) => s instanceof Y.Skip)).toBe(true);
    expect(compareCoverage([gap], [rows[1]!])).toBe('missing');
    expect(compareCoverage([gap, rows[1]!], rows)).toBe('covered');
  });
  it('preserves exact pending insert and delete frames across reopen and dependency arrival', () => {
    const { d, rows } = writer();
    const t = d.getText('goals');
    t.insert(0, 'a');
    t.insert(1, 'X');
    t.delete(1, 1);
    const [base, tail, del] = rows as [Uint8Array, Uint8Array, Uint8Array];
    for (const saved of [
      [tail, del],
      [del, tail],
    ]) {
      expect(compareCoverage(saved, [tail, del])).toBe('pending');
      expect(
        compareCoverage(
          saved.map((r) => r.slice()),
          [tail, del],
        ),
      ).toBe('pending');
      const reopened = writer(99).d;
      saved.forEach((row) => Y.applyUpdate(reopened, row));
      expect(hasPendingUpdates(reopened)).toBe(true);
      Y.applyUpdate(reopened, base);
      expect(hasPendingUpdates(reopened)).toBe(false);
      expect(reopened.getText('goals').toString()).toBe('a');
      expect(compareCoverage([...saved, base], rows)).toBe('covered');
    }
    expect(compareCoverage([del], [del])).toBe('pending');
    expect(compareCoverage([base, tail], [del])).toBe('missing');
    expect(compareCoverage([tail, del], [Y.mergeUpdates([tail, del])])).toBe('unresolved');
    const differentTail = update((other) => {
      const text = other.getText('goals');
      text.insert(0, 'a');
      text.insert(1, 'Y');
    });
    expectCollision(tail, differentTail);
  });
  it('requires explicit evidence for erased payloads and never uses a later deletion to hide live originals', () => {
    function deleted(value: string, gc: boolean) {
      const { d, rows } = writer(41, gc);
      d.getText('goals').insert(0, value);
      d.getText('goals').delete(0, value.length);
      return { rows, snapshot: Y.encodeStateAsUpdate(d) };
    }
    const erased = deleted('abc', true),
      other = deleted('xyz', true);
    expect(erased.snapshot).toEqual(other.snapshot);
    expect(compareCoverage([erased.snapshot], erased.rows)).toBe('covered');
    expect(compareCoverage([erased.snapshot], [erased.rows[0]!, other.rows[0]!])).toBe(conflict);
    expect(compareCoverage([...erased.rows, ...other.rows], [])).toBe(conflict);
    expect(
      compareCoverage([deleted('abc', false).snapshot], [deleted('xyz', false).snapshot]),
    ).toBe('covered');
    // One short canonical V1 delete section follows the structs in this single-client fixture.
    expect([...erased.snapshot.slice(-5)]).toEqual([1, 41, 1, 0, 3]);
    const noDeletes = new Uint8Array([...erased.snapshot.slice(0, -5), 0]);
    expect(Y.decodeUpdate(noDeletes).ds.clients.size).toBe(0);
    expect(compareCoverage([noDeletes], [erased.rows[0]!])).toBe('unresolved');
  });
  it('covers a collected nested item whose parent was deleted', () => {
    const { d, rows } = writer(41, true);
    const root = d.getMap('root');
    const child = new Y.Text();
    root.set('child', child);
    child.insert(0, 'draft');
    root.delete('child');
    const snapshot = Y.encodeStateAsUpdate(d);
    expect(Y.decodeUpdate(snapshot).structs.some((s) => s instanceof Y.GC)).toBe(true);
    expect(compareCoverage([snapshot], rows)).toBe('covered');
    expect(compareCoverage(rows, [snapshot])).toBe('covered');
  });
  it('compares surviving clocks and placement inside partly deleted observations', () => {
    function partial(text: string, root = 'goals') {
      const { d } = writer();
      d.getText(root).insert(0, text);
      d.getText(root).delete(1, 1);
      return Y.encodeStateAsUpdate(d);
    }
    expect(compareCoverage([partial('abc')], [partial('aXc')])).toBe('covered');
    expectCollision(partial('abc'), partial('abX'));
    expectCollision(partial('abc'), partial('abc', 'other'));
  });
  it('still finds the missing clock alongside differently framed pending evidence', () => {
    const { d, rows } = writer();
    const t = d.getText('goals');
    t.insert(0, 'a');
    t.insert(1, 'x');
    t.delete(1, 1);
    const saved = rows.slice(1),
      packed = Y.mergeUpdates(saved),
      absent = insert('other', 'goals', 77);
    expect(compareCoverage(saved, [packed, absent])).toBe('missing');
    expect(compareCoverage(saved, [absent, packed])).toBe('missing');
  });
  it.each(['scalar', 'nested type'] as const)(
    'covers both V1 headers for an anchored map replacement (%s) and preserves pending bytes',
    (kind) => {
      const { d, rows } = writer();
      const meta = d.getMap('meta');
      meta.set('label', 'before');
      meta.set('label', kind === 'scalar' ? 'after' : new Y.Text());
      const [base, replacement] = rows as [Uint8Array, Uint8Array];
      const roundTrip = Y.diffUpdate(replacement, Uint8Array.of(0));
      const original = replacement.slice();
      expect(roundTrip).not.toEqual(replacement);
      for (const [saved, observed] of [
        [replacement, roundTrip],
        [roundTrip, replacement],
      ] as const) {
        expect(compareCoverage([base, saved], [observed])).toBe('covered');
        expect(compareCoverage([saved], [saved])).toBe('pending');
        expect(compareCoverage([saved], [observed])).toBe('unresolved');
      }
      expect(replacement).toEqual(original);
    },
  );
  it('recognizes the inherited-key flag with only a right origin', () => {
    const { d, rows } = writer();
    const text = d.getText('goals');
    text.insert(0, 'b');
    text.insert(0, 'a');
    const [base, before] = rows as [Uint8Array, Uint8Array];
    // One ContentString Item for client 41, clock 1, anchored to the initial 'b'.
    expect([...before.slice(0, 5)]).toEqual([1, 1, 41, 1, 0x44]);
    const flagged = before.slice();
    flagged[4] = 0x64;
    expect(compareCoverage([base, before], [flagged])).toBe('covered');
    expect(compareCoverage([base, flagged], [before])).toBe('covered');
  });
  it('still requires exact delete-set framing beside an accepted Item header', () => {
    const { d, rows } = writer();
    const meta = d.getMap('meta');
    meta.set('label', 'before');
    meta.set('label', 'after');
    const [base, replacement] = rows as [Uint8Array, Uint8Array];
    // This update deletes the original map entry at (41, 0). Add a covered peer deletion.
    expect([...replacement.slice(-5)]).toEqual([1, 41, 1, 0, 1]);
    const prefix = replacement.slice(0, -5);
    const peer = insert('x', 'peer', 52);
    const valid = Uint8Array.of(...prefix, 2, 52, 1, 0, 1, 41, 1, 0, 1);
    expect(compareCoverage([base, peer, valid], [valid])).toBe('covered');
    for (const invalid of [
      Uint8Array.of(...valid, 0),
      Uint8Array.of(...prefix, 2, 41, 1, 0, 1, 52, 1, 0, 1), // client sections out of order
      Uint8Array.of(...prefix, 2, 41, 1, 0, 1, 41, 1, 0, 1), // repeated client section
    ]) {
      expect(compareCoverage([base, peer, invalid], [invalid])).toBe('unresolved');
    }
  });
  it('holds unsupported framing instead of certifying an exact byte match', () => {
    const trailing = new Uint8Array([...insert('x'), 0]);
    expect(compareCoverage([trailing], [trailing])).toBe('unresolved');
  });
});

function splitEmoji(value: string) {
  const { d, rows } = writer();
  const t = d.getText('goals');
  t.insert(0, 'a' + value + 'z');
  t.insert(2, '|');
  expect(t.toString()).toBe('a\ufffd|\ufffdz');
  return { original: rows[0]!, snapshot: Y.encodeStateAsUpdate(d) };
}
it('accepts only position-specific native surrogate repair and keeps competing concrete originals', () => {
  const x = splitEmoji('😀'),
    y = splitEmoji('😁');
  expect(x.snapshot).toEqual(y.snapshot);
  expect(compareCoverage([x.snapshot], [x.original])).toBe('covered');
  expect(compareCoverage([x.snapshot], [y.original])).toBe('covered');
  expect(compareCoverage([x.snapshot], [x.original, y.original])).toBe(conflict);
  expect(compareCoverage([x.original, x.snapshot, y.original], [])).toBe(conflict);
  expect(compareCoverage([x.snapshot], [insert('aABz')])).toBe(conflict);
  expect(compareCoverage([x.snapshot], [insert('b😀z')])).toBe(conflict);
  expect(compareCoverage([insert('a\ufffd\ufffdz')], [x.original])).toBe('unresolved');
});

it('requires evidence tied to the lossy observation even when a later snapshot has a split', () => {
  const { original, snapshot } = splitEmoji('😀');
  const literal = insert('a\ufffd\ufffdz');
  expect(compareCoverage([literal, snapshot], [original])).toBe('unresolved');
  expect(compareCoverage([snapshot], [literal, original])).toBe('unresolved');
});
it('uses retained single-half deletions after the snapshot merges their delete ranges', () => {
  const { d, rows } = writer();
  const t = d.getText('goals');
  t.insert(0, '📝');
  t.delete(0, 1);
  t.delete(0, 1);
  const snapshot = Y.encodeStateAsUpdate(d);
  expect(compareCoverage([snapshot], [rows[0]!])).toBe('unresolved');
  expect(compareCoverage([snapshot], rows)).toBe('covered');
  expect(compareCoverage([snapshot], [...rows, insert('📚')])).toBe(conflict);
});

it('checks known overlaps across native segment layouts and catches a one-clock substitution', () => {
  fc.assert(
    fc.property(
      fc.array(
        fc.string({ unit: fc.constantFrom('a', 'b', 'c', 'd'), minLength: 1, maxLength: 8 }),
        { minLength: 2, maxLength: 9 },
      ),
      fc.nat(),
      (chunks, n) => {
        const { d, rows } = writer();
        const t = d.getText('goals');
        for (const chunk of chunks) t.insert(t.length, chunk);
        const full = Y.encodeStateAsUpdate(d),
          value = chunks.join(''),
          i = n % value.length;
        const altered = insert(value.slice(0, i) + '!' + value.slice(i + 1));
        expect(compareCoverage([full], [...rows].reverse())).toBe('covered');
        expect(compareCoverage([...rows].reverse(), [full])).toBe('covered');
        expect(compareCoverage([full], [...rows, altered])).toBe(conflict);
        expect(compareCoverage([altered, ...[...rows].reverse()], [full])).toBe(conflict);
      },
    ),
    { numRuns: 80, seed: 599600 },
  );
});
it('covers two writers replayed from update rows or a compacted snapshot', () => {
  fc.assert(
    fc.property(
      fc.array(
        fc.record({
          second: fc.boolean(),
          remove: fc.boolean(),
          at: fc.nat(60),
          payload: fc.constantFrom('A', 'xy', '📝', 'z'),
        }),
        { minLength: 3, maxLength: 20 },
      ),
      (ops) => {
        const writers = [writer(41), writer(52)] as const;
        const raw: Uint8Array[] = [];
        for (const op of ops) {
          const own = op.second ? writers[1] : writers[0],
            peer = op.second ? writers[0] : writers[1];
          const t = own.d.getText('goals');
          if (op.remove && t.length) t.delete(op.at % t.length, 1);
          else t.insert(op.at % (t.length + 1), op.payload);
          const bytes = own.rows.at(-1)!;
          raw.push(bytes);
          Y.applyUpdate(peer.d, bytes);
        }
        for (const { d } of writers) {
          const snapshot = Y.encodeStateAsUpdate(d);
          expect(compareCoverage([snapshot], raw)).toBe('covered');
          expect(compareCoverage([...raw].reverse(), [snapshot])).toBe('covered');
        }
      },
    ),
    { seed: 600599, numRuns: 100 },
  );
});

it('checks the growing ordinary index against an independent full traversal at every prefix', async () => {
  await fc.assert(
    fc.asyncProperty(
      fc.array(
        fc.record({
          second: fc.boolean(),
          at: fc.nat(50),
          remove: fc.boolean(),
          text: fc.constantFrom('a', 'xy', '📝'),
        }),
        { minLength: 4, maxLength: 19 },
      ),
      async (ops) => {
        const peers = [writer(41), writer(52)],
          raw: Uint8Array[] = [],
          proof = ordinaryIdentity();
        try {
          for (const op of ops) {
            const i = Number(op.second),
              own = peers[i]!,
              t = own.d.getText('goals');
            if (op.remove && t.length) t.delete(op.at % t.length, 1);
            else t.insert(op.at % (t.length + 1), op.text);
            const u = own.rows.at(-1)!;
            Y.applyUpdate(peers[1 - i]!.d, u);
            raw.push(u);
            expect(
              await proof.append({ saved: [u], originals: [u], forks: [] }, () => undefined),
            ).toBe(await compareOrdinaryCoverage(raw, raw, [], () => undefined));
          }
        } finally {
          proof.clear();
        }
      },
    ),
    { seed: 627, numRuns: 40 },
  );
});
