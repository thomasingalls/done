import { writeFileSync } from 'node:fs';
import { test, expect } from 'vitest';
import { authority } from '../fixtures';
import { view } from '../replica';
import { packet } from '../retention';
import { orders } from '../mailbox/facts';
import { key } from './bridge';
import { nested, display } from './nested';
import { local } from './later';
import { rebuild, type Projection } from './translate';

function ranks(v: Projection) {
  return [...v.places]
    .sort(([, a], [, b]) => a.client - b.client || a.clock - b.clock)
    .map(([label]) => label);
}
test('950 · subtree order is stable across every closed prefix of every delivery of the nested fork', () => {
  const { old, all, inNote, child } = nested();
  const prev = local(old),
    final = local(all),
    names = all.map(key),
    ops = all.map(packet);
  expect(display(prev.state)).toEqual(['xy', 'y', '']);
  expect(display(final.state)).toEqual(['xy', 'y', 'p']);
  // Independently issue the native operations. Client 2 precedes 3 and
  // 4 in its own subtree, and all three precede unrelated client 5.
  const common = inNote([], 'shared', 1);
  const firstName = key(inNote([all[0]!], 'first')) === names[1] ? 'first' : 'second';
  const first = inNote([common], firstName, 2),
    second = inNote([common], firstName === 'first' ? 'second' : 'first', 5);
  const xFirst = names[3]! < names[5]!;
  const x = child(common, first, 'x', xFirst ? 3 : 4),
    y = child(common, second, 'y', 5);
  const z = inNote([common, first], 'unrelated', xFirst ? 4 : 3);
  const control = view([common, second, first, y, x, z]);
  expect(control.pending).toBe(false);
  expect(final.state).toEqual(control.bytes);
  // This particular fixture is topologically indexed, so filtering any
  // delivered set once in index order finds exactly its closed subset.
  const full = ranks(final);
  const trials: unknown[] = [];
  const cache = new Map<number, Projection>();
  let count = 0;
  for (const permutation of orders([0, 1, 2, 3, 4, 5])) {
    let mask = 0;
    for (const i of permutation) {
      mask |= 1 << i;
      let v = cache.get(mask);
      if (!v) {
        const seen = new Set<string>();
        const closed = ops.filter((op, k) => {
          if (!(mask & (1 << k)) || !op.links.every((l) => seen.has(l.label))) return false;
          seen.add(names[k]!);
          return true;
        });
        v = rebuild(authority(), closed);
        cache.set(mask, v);
        if (process.env['COLLISION_RANKS'])
          trials.push({
            rows: names
              .flatMap((name, j) =>
                seen.has(name)
                  ? [{ name, parent: ops[j]!.links.find((l) => l.role === 'prior')?.label ?? '' }]
                  : [],
              )
              .reverse(),
            candidate: ranks(v),
            initial: ranks(rebuild(authority(), closed, 'initial')),
          });
        expect(ranks(v)).toEqual(full.filter((k) => seen.has(k)));
        if (seen.has(names[3]!) && seen.has(names[4]!))
          expect(display(v.state).slice(0, 2)).toEqual(['xy', 'y']);
      }
    }
    expect(
      rebuild(
        authority(),
        permutation.map((i) => ops[i]!),
      ).state,
    ).toEqual(control.bytes);
    count++;
  }
  expect(count).toBe(720);
  expect(cache.size).toBe(63);
  const out = process.env['COLLISION_RANKS'];
  if (out) writeFileSync(out, JSON.stringify(trials), { flag: 'wx' });
});
