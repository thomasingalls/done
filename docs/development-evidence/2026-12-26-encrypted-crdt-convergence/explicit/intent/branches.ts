import { test, expect } from 'vitest';
import { Y } from '../../../../../src/crdt/yjs';
import { hash, orders, event, project } from '../mailbox/facts';
import { edit } from '../original';
import { authority } from '../fixtures';
import { replay, make, render, materialize } from './graph';

test('1 · two restored sessions reuse a Yjs slot, preserve distinct insertions and one shared prefix', () => {
  const seed = edit([], 'A', 73, 'seed', (d) => d.getMap('n').set('child', new Y.Text('p')));
  const add = (x: string) =>
    edit([seed], 'A', 73, '2', (d) => d.getMap<Y.Text>('n').get('child')!.insert(1, x));
  const s = event(seed),
    l = event(add('a'), s),
    r = event(add('b'), s);
  expect(project(authority(), [s, l, r]).admitted).toEqual([s]);
  const raw = new Set<string>();
  for (const order of [
    [l, r],
    [r, l],
  ]) {
    const d = new Y.Doc({ gc: false });
    try {
      for (const f of [s, ...order]) Y.applyUpdate(d, f.op.bytes);
      raw.add(d.getMap<Y.Text>('n').get('child')!.toString());
    } finally {
      d.destroy();
    }
  }
  expect(raw).toEqual(new Set(['pa', 'pb']));
  const n = make('A', 'seed', ['node', 'child']),
    p = make('A', '1', ['put', n.id, '', 'p']);
  const twin = (letter: string) => make('A', '2', ['put', n.id, p.id, letter]);
  const a = twin('a'),
    b = twin('b');
  const ca = make('C', '3', ['put', n.id, a.id, '!']),
    cb = make('D', '3', ['put', n.id, b.id, '?']);
  const del = make('B', '4', ['erase', n.id, a.id]),
    undo = make('B', '5', ['undo', del.id]);
  const other = make('D', '6', ['erase', n.id, a.id]);
  const read = (xs: (typeof n)[]) => render(replay(xs).ok).get(n.id)!;
  expect(read([n, p, b, ca, del])).toBe('pb');
  const intact = a.id < b.id ? 'pa!b?' : 'pb?a!';
  const removed = intact.replace('a', '');
  const base = [n, p, a, b, ca, cb, del];
  expect(read(base)).toBe(removed);
  expect(read([...base, undo])).toBe(intact);
  expect(read([...base, undo, other])).toBe(removed);
  expect(read([...base, make('D', '5', ['undo', del.id])])).toBe(removed);
  const states = new Set<string>();
  let count = 0;
  for (const perm of orders([a, b, ca, cb, del, undo])) {
    const rs = replay([...perm, p, n, n, twin('b')]);
    expect(rs.ok.size).toBe(8);
    expect(render(rs.ok).get(n.id)).toBe(intact);
    states.add(hash(materialize(rs.ok)));
    count++;
  }
  expect([states.size, count]).toEqual([1, 720]);
  // Same occurrence after a clone and same transaction payload can be indistinguishable.
  expect(twin('b')).toEqual(b);
  expect(read([n, p, b, make('A', 'other', ['put', n.id, p.id, 'b'])])).toBe('pbb');
});
