import { test, expect } from 'vitest';
import { isDeepStrictEqual as same } from 'node:util';
import { writeFileSync } from 'node:fs';
import { make, replay, render, parents, type Atom } from './graph';
import { orders } from '../mailbox/facts';
import { Incremental, type Trial } from './reader';
import { committee } from './closure';
import { contentKey } from './invite';
import { pack, verify } from './wire';

function generated() {
  const n = make('A', 'base', ['node', 'n']),
    folder = make('D', 'base', ['node', 'folder']);
  const x = make('B', '2', ['put', n.id, '', 'x']),
    twin = make('B', '2', ['put', n.id, '', 'y']);
  const child = make('C', '3', ['put', n.id, x.id, '!']),
    cut = make('D', '2', ['erase', n.id, x.id]);
  const undo = make('D', '3', ['undo', cut.id]),
    bad = make('A', '2', ['undo', cut.id]);
  const move = make('A', '3', ['move', n.id, folder.id]),
    back = make('B', '3', ['move', folder.id, n.id]);
  const wrong = make('D', '4', ['erase', folder.id, x.id]);
  return { n, folder, x, twin, child, cut, undo, bad, move, back, wrong };
}
test('10 · compare every prefix through two replacements and an authority change', async () => {
  const { n, folder, x, twin, child, cut, undo, bad, move, back, wrong } = generated();
  const g = await committee(['A', 'B', 'C', 'D']),
    k = contentKey();
  const input = [n, folder, x, twin, child, cut, undo, bad, move, back, wrong];
  const remote = new Map<string, Atom>();
  for (const x of input) {
    const wire = await pack(g, k, x.who, x);
    remote.set(x.id, await verify(g.publicKeys, k, wire));
  }
  const trials: Trial[] = [];
  let cases = 0,
    comparisons = 0;
  for (const schedule of orders([n, x, twin, child, cut])) {
    const archive = new Map(),
      seen: Atom[] = [],
      denied = new Set<string>();
    let reader = new Incremental(archive);
    function compare() {
      const oracle = replay(seen, (x) => !denied.has(x.id));
      if (
        !same(reader.observe(), oracle) ||
        !same(reader.display(), { text: render(oracle.ok), links: parents(oracle.ok) })
      )
        throw Error('mismatch at ' + cases + ' / ' + comparisons);
      if (cases % 5 === 0) trials.push(reader.trial());
      comparisons++;
    }
    function accept(x: Atom, pos: number) {
      const item = remote.get(x.id)!;
      seen.push(item);
      reader.receive(item, pos);
      compare();
    }
    function replace() {
      const snap = reader.replace();
      const fresh = Incremental.reopen(archive, structuredClone(snap));
      reader = fresh;
      compare();
      if (snap.copy.denies.length) {
        const changed = structuredClone(snap);
        changed.copy.denies = [];
        expect(() => Incremental.reopen(archive, changed)).toThrow('stale permission');
      }
    }
    accept(undo, 3);
    accept(move, 3);
    for (const x of schedule.slice(0, 3)) accept(x, Number(x.stamp) || 1);
    replace();
    for (const x of schedule.slice(3)) accept(x, Number(x.stamp) || 1);
    accept(bad, 2);
    accept(wrong, 4);
    denied.add(x.id);
    reader.permission(x.id, false);
    compare();
    expect(reader.observe().no.has(child.id)).toBe(true);
    expect(reader.observe().no.has(undo.id)).toBe(true);
    replace();
    accept(back, 3);
    accept(folder, 1);
    accept(x, 2);
    denied.clear();
    reader.permission(x.id, true);
    compare();
    const view = reader.observe();
    view.ok.get(x.id)!.op[1] = 'mutated';
    view.ok.clear();
    compare();
    cases++;
  }
  expect([cases, comparisons, trials.length]).toEqual([120, 2040, 408]);
  const dest = process.env['INTENT_CASES'];
  if (dest)
    writeFileSync(dest, trials.map((x) => JSON.stringify(x)).join('\n') + '\n', { flag: 'wx' });
});
test('10 · three omitted invalidations are independently observable', () => {
  const { n, x, child, cut, undo } = generated();
  for (const omission of ['arrival', 'withdrawal', 'deep'] as const) {
    const r = new Incremental(new Map(), omission);
    if (omission === 'arrival') {
      r.receive(child, 3);
      r.receive(x, 2);
      r.receive(n, 1);
      expect(r.observe().ok.has(child.id)).toBe(false);
      expect(replay([n, x, child]).ok.has(child.id)).toBe(true);
    } else {
      r.receive(n, 1);
      r.receive(x, 2);
      r.receive(cut, 2);
      r.receive(undo, 3);
      r.permission(x.id, false);
      expect(r.observe().ok.has(undo.id)).toBe(true);
      expect(replay([n, x, cut, undo], (item) => item.id !== x.id).no.has(undo.id)).toBe(true);
    }
  }
});
