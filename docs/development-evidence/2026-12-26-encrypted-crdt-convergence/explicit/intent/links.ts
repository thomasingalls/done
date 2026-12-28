import { test, expect } from 'vitest';
import { edit } from '../original';
import { orders } from '../mailbox/facts';
import { make, needs, replay, parents, type Op } from './graph';
test('2 · an untyped move has no checkable destination, typed moves require both incarnations', () => {
  const first = edit([], 'A', 73, 'note', (d) => d.getMap('n').set('n', 1));
  const raw = (which: string) => {
    const to = edit([], 'B', 74, which, (d) => d.getMap('n').set('same', which));
    return edit([first, to], 'C', 75, 'move', (d) => d.getMap('parents').set('n', 'same'));
  };
  expect(raw('x')).toEqual(raw('y'));
  expect(raw('x').references).toEqual([]);
  const n = make('A', 'seed', ['node', 'n']),
    x = make('B', 'x', ['node', 'same']),
    y = make('B', 'y', ['node', 'same']);
  const move = make('C', 'move', ['move', n.id, x.id]);
  expect(needs(move)).toEqual([n.id, x.id]);
  for (const op of [
    ['move', n.id],
    ['move', '', x.id],
    ['move', n.id, 'same'],
    ['move', n.id, x.id, 'extra'],
    ['raw', 'anything'],
  ]) {
    expect(() => make('C', 'move', op as Op)).toThrow('command');
  }
  for (const op of [
    ['move', n.id, y.id],
    ['move', y.id, x.id],
  ] as Op[]) {
    expect(() => replay([n, x, y, { ...move, op }])).toThrow('name');
  }
  const other = make('C', 'move', ['move', n.id, y.id]);
  expect(other.id).not.toBe(move.id);
  expect(replay([n, y, move]).waiting.has(move.id)).toBe(true);
  expect(replay([x, y, move]).waiting.has(move.id)).toBe(true);
  expect(parents(replay([n, y, x, move]).ok).get(n.id)).toBe(x.id);
  expect(parents(replay([n, y, x, other]).ok).get(n.id)).toBe(y.id);
  const c = make('A', 'char', ['put', n.id, '', 'z']),
    bad = make('C', 'move', ['move', n.id, c.id]);
  expect(replay([c, n, bad]).no.has(bad.id)).toBe(true);
  const back = make('D', 'move', ['move', x.id, n.id]);
  for (const xs of orders([n, x, move, back])) {
    const ok = replay(xs).ok;
    expect(ok.size).toBe(4);
    const rendered = parents(ok);
    expect([...rendered]).toEqual(move.id < back.id ? [[n.id, x.id]] : [[x.id, n.id]]);
  }
});
