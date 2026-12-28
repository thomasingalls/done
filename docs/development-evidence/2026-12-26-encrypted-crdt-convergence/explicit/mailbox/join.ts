import { test, expect } from 'vitest';
import { Y } from '../../../../../src/crdt/yjs';
import { authority, letter, erase, row } from '../fixtures';
import { edit, type Original } from '../original';
import { cut, packet, probe } from '../retention';
import { observation } from '../multiplayer/stream';
import { value } from './facts';

function materialize(ops: Original[], gc: boolean) {
  const d = new Y.Doc({ gc });
  try {
    for (const o of ops) Y.applyUpdate(d, o.bytes);
    return Y.encodeStateAsUpdate(d);
  } finally {
    d.destroy();
  }
}
test('5 · current-only join hides erased text but cannot decide the old target from state', () => {
  const auth = authority();
  const a = letter('xprivate'),
    other = letter('xretired');
  const ops = [a, erase([a], 1, 7)],
    alt = [other, erase([other], 1, 7)];
  const del = edit([a], 'B', 74, 'late', (d) => d.getText('body').delete(0, 1));
  const check = (c: ReturnType<typeof cut>) => probe(auth, c, 'B', 1, packet(del));
  const old = cut(
      auth,
      ops.map((o) => row(o)),
      Infinity,
    ),
    second = cut(
      auth,
      alt.map((o) => row(o)),
      Infinity,
    );
  expect(Buffer.from(old.bytes).includes('private')).toBe(true);
  const gc = materialize(ops, true);
  expect(value(gc)).toBe('x');
  expect(Buffer.from(gc).includes('private')).toBe(false);
  expect(gc).toEqual(materialize(alt, true));
  expect(check(old)).toBeInstanceOf(Uint8Array);
  expect(check(second)).toBe('disputed');
  expect(
    check({
      ...cut(
        auth,
        ops.map((o) => row(o)),
        0,
      ),
      bytes: gc,
    }),
  ).toBe('unresolved');
  const linked = check({ ...old, bytes: gc });
  expect(typeof linked === 'string' ? linked : value(linked)).toBe('');
  // A low-entropy hidden suffix can be learned from a known occurrence and public equality label.
  const id = old.streams.get('A')!.entries[0]!.label;
  expect([a, other].filter((o) => observation(packet(o)).label === id)).toEqual([a]);
  const next = { ...auth, scope: 'fresh' };
  const seed = edit([], 'A', 73, 'seed', (d) => d.getText('body').insert(0, 'x'), 'fresh');
  const fresh = cut(next, [row(seed)], Infinity);
  expect(probe(next, fresh, 'B', 1, packet(del))).toBe('disputed');
  const intentional = edit(
    [seed],
    'B',
    74,
    'fresh-delete',
    (d) => d.getText('body').delete(0, 1),
    'fresh',
  );
  expect(probe(next, fresh, 'B', 1, packet(intentional))).toBeInstanceOf(Uint8Array);
  expect(value(materialize([seed, del], false))).toBe('');
});
