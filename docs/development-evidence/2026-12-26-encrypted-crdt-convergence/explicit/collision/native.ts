import { test, expect } from 'vitest';
import { Y, hasPendingUpdates } from '../../../../../src/crdt/yjs';
import { type Original, edit, inspect, remember, type Creation } from '../original';
import { packet } from '../retention';
import { authority, letter, erase } from '../fixtures';
import { view } from '../replica';
import { rebuild } from './translate';
import { key, id } from './bridge';

function compare(trial: Original[], oracle: (ids: number[]) => Original[]) {
  const projected = rebuild(authority(), trial.map(packet).reverse());
  const source = oracle(trial.map((o) => projected.places.get(key(o))?.client ?? 99));
  expect(source).toHaveLength(trial.length);
  for (const [i, o] of trial.entries())
    expect(projected.frames.get(key(o))).toEqual(source[i]!.bytes);
  const result = view(source);
  expect(result.pending).toBe(false);
  expect(projected.state).toEqual(result.bytes);
  return projected;
}
test('944 · repeat the 128 cursor controls with a genuine collision elsewhere', () => {
  for (let seed = 0; seed < 32; seed++)
    for (let at = 0; at <= 3; at++) {
      function run([a = 73, x = 73, z = 73]: number[]) {
        const prefix = letter('abc', 'root/' + seed, 'A', a);
        const one = edit([prefix], 'A', x, 'same', (d) => d.getText('body').insert(at, 'X'));
        const other = edit([prefix], 'A', z, 'same', (d) =>
          d.getText('notes').insert(0, 'conflict ' + seed),
        );
        return [prefix, one, other];
      }
      expect(compare(run([]), run).text).toBe('abc'.slice(0, at) + 'X' + 'abc'.slice(at));
    }
});
test('944 · a shared prefix and two different-length branches require splitting a delete range', () => {
  function run([a = 73, x = 73, y = 73, b = 74]: number[]) {
    const o = letter('a', 'root', 'A', a);
    const add = (id: number, s: string) =>
      edit([o], 'A', id, 'restored', (d) => d.getText('body').insert(1, s));
    const one = add(x, '🐢'),
      two = add(y, 'XYZ');
    const peer = edit([o, two], 'B', b, 'peer', (d) => d.getText('body').insert(2, '+'));
    return [o, one, two, peer, erase([o, one], 0, 3)];
  }
  const trial = run([]),
    result = compare(trial, run);
  const deletes = (bytes: Uint8Array) => Y.decodeUpdate(bytes).ds.clients.size;
  expect(deletes(trial[4]!.bytes)).toBe(1);
  expect(deletes(result.frames.get(key(trial[4]!))!)).toBe(2);
  expect(result.text).toBe('X+YZ');
});
test('944 · explicit parents and peer formatting survive two restored map insertions', () => {
  function run([a = 73, b = 73, c = 74, d = 75, f = 74]: number[]) {
    const parent = (id: number, name: string) =>
      edit([], 'A', id, 'same', (doc) => doc.getMap('root').set(name, new Y.Text()));
    const x = parent(a, 'one'),
      y = parent(b, 'two');
    const child = (root: Original, name: string, who: string, id: number) =>
      edit([root], who, id, 'child', (doc) =>
        doc.getMap<Y.Text>('root').get(name)!.insert(0, 'abc'),
      );
    const p = child(x, 'one', 'B', c),
      q = child(y, 'two', 'C', d);
    const format = edit([x, p], 'B', f, 'style', (doc) =>
      doc.getMap<Y.Text>('root').get('one')!.format(1, 1, { bold: true }),
    );
    return [x, y, p, q, format];
  }
  const d = new Y.Doc({ gc: false });
  try {
    Y.applyUpdate(d, compare(run([]), run).state);
    const root = d.getMap<Y.Text>('root');
    expect(root.get('one')!.toDelta()).toEqual([
      { insert: 'a' },
      { insert: 'b', attributes: { bold: true } },
      { insert: 'c' },
    ]);
    expect(root.get('two')!.toDelta()).toEqual([{ insert: 'abc' }]);
    expect(hasPendingUpdates(d)).toBe(false);
  } finally {
    d.destroy();
  }
});

function withHistory(prefix: Original, id: number) {
  const d = new Y.Doc({ gc: false }),
    t = d.getText('body');
  Y.applyUpdate(d, prefix.bytes);
  d.clientID = id;
  const index = new Map<string, Creation>(),
    frames: Original[] = [];
  remember(index, prefix, inspect(prefix.bytes).made.keys());
  const undo = new Y.UndoManager(t, { captureTimeout: 0 });
  d.on('update', (bytes) => {
    const { made, required } = inspect(bytes);
    const frame: Original = {
      bytes: bytes.slice(),
      occurrence: 'A:' + frames.length,
      scope: prefix.scope,
      publisher: 'A',
      references: required.map((edge) => ({ ...edge, target: index.get(edge.slot)! })),
    };
    remember(index, frame, made.keys());
    frames.push(frame);
  });
  try {
    t.insert(1, 'X');
    t.insert(2, '+');
    undo.undo();
    undo.redo();
    expect(frames).toHaveLength(4);
    expect(t.toString()).toBe('aX+c');
    return frames;
  } finally {
    undo.destroy();
    d.destroy();
  }
}
test('944 · native historical undo and redo against a competing branch', () => {
  function run([a = 73, x = 73, y = 73]: number[]) {
    const p = letter('ac', 'before', 'A', a);
    return [
      p,
      ...withHistory(p, x),
      edit([p], 'A', y, 'A:0', (d) => d.getText('body').insert(1, 'Y')),
    ];
  }
  // Each subsequent frame of X stays on the same writer. The competitor is last.
  const result = compare(run([]), (ids) => run([ids[0]!, ids[1]!, ids[5]!]));
  expect(result.text).toMatch(/^a(X\+Y|YX\+)c$/);
});
test('944 · a fresh but unordered alias changes the order relative to an uninvolved peer', () => {
  const o = letter('ac', 'prefix'),
    insert = (id: number, s: string, who = 'A') =>
      edit([o], who, id, 'ins', (d) => d.getText('body').insert(1, s));
  const x = insert(73, 'X'),
    peer = insert(74, 'P', 'B');
  expect(view([o, x, peer]).text).toBe('aXPc');
  expect(view([o, insert(90, 'X'), peer]).text).toBe('aPXc');
  const other = edit([o], 'A', 73, 'ins', (d) => d.getText('other').insert(0, 'y'));
  const v = rebuild(authority(), [o, peer, other, x].map(packet));
  expect(id(v, x)).toBeLessThan(id(v, peer));
  expect(v.text).toBe('aXPc');
});
