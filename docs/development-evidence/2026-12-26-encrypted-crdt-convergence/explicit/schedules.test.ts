import { isDeepStrictEqual as same } from 'node:util';
import { expect, test } from 'vitest';
import { ordinary, wholeCut } from './baselines';
import { authority, erase, letter, row } from './fixtures';
import { edit, type Original } from './original';
import { Replica } from './replica';

function* permutations<T>(items: T[]): Generator<T[]> {
  if (!items.length) yield [];
  for (const [i, item] of items.entries()) {
    if (items.indexOf(item) !== i) continue;
    const rest = [...items.slice(0, i), ...items.slice(i + 1)];
    for (const tail of permutations(rest)) yield [item, ...tail];
  }
}

function trial(kind: 'ordinary' | 'two publishers' | 'restored' | 'retyped', useOther: boolean) {
  const a = letter('A');
  const b =
    kind === 'two publishers'
      ? letter('B', 'competing', 'B')
      : kind === 'retyped'
        ? letter('A', 'retyped')
        : letter('B');
  // Simulate what the author saw, independently of which originals the
  // receiving policy eventually accepts. May include a legacy losing branch.
  const intended = useOther ? b : a;
  const deletion = row(erase([intended]));
  const rows = [row(a)];
  if (kind === 'two publishers') rows.push(row(b));
  if (kind === 'restored' || kind === 'retyped') rows.push(row(b, 2));
  rows.push(deletion);
  const local = edit([b], b.publisher, 73, 'later', (d) => d.getText('body').insert(1, '!'));
  return { kind, useOther, intended, rows, deletion, a, b, local };
}

function effect(actual: Original | undefined, intended: Original) {
  return actual === undefined ? 'held' : same(actual, intended) ? 'intended' : 'wrong';
}

test('same delivery set settles identically across three replicas and every order', async () => {
  for (const kind of ['ordinary', 'two publishers', 'restored', 'retyped'] as const) {
    for (const useOther of kind === 'ordinary' ? [false] : [false, true]) {
      const { rows, deletion, intended, a, b, local } = trial(kind, useOther);
      const old = { held: 0, wrong: 0, intended: 0 };
      const held = wholeCut(rows);
      expect(held.pending).toBe(false);
      const schedules = [...permutations([...rows, deletion])];
      let deliveries = 0;
      let first: ReturnType<Replica['shared']> | undefined;
      const keys = new Map<string, ReturnType<Replica['shared']>>();
      for (const [i, order] of schedules.entries()) {
        const observed = await ordinary(order);
        expect(observed.pending).toBe(false);
        old[effect(observed.target, intended)]++;
        // Start three fresh readers per trial. Rotate both order and stream scan priority.
        for (const [j, branch] of [[], [a], [b, local]].entries()) {
          const grants = authority();
          grants.members.push(...grants.members.splice(0, j));
          const reader = new Replica(grants, branch);
          const seen = new Set<number>();
          for (const input of schedules[(i + j) % schedules.length]!) {
            reader.deliver(input);
            deliveries++;
            seen.add(rows.indexOf(input));
            const state = reader.shared();
            expect(state.pending).toBe(false);
            if (reader.status('C', 1) === 'admitted') {
              expect(state.creations.find(([id]) => id === '73:0')?.[1].source).toEqual(intended);
              expect(state.text).toBe('');
            }
            // Compare all equivalent partial observations, including the invisible
            // effects, cursor, blocked suffix, evidence and pending state.
            const key = [...seen].sort().join();
            if (keys.has(key)) expect(state).toEqual(keys.get(key));
            else keys.set(key, state);
          }
          const settled = reader.shared();
          first ??= settled;
          expect(settled).toEqual(first);
          expect(settled.text).toBe(useOther ? 'A' : '');
          expect(settled.effects).toBe(useOther ? 1 : 2);
          expect(reader.status('C', 1)).toBe(useOther ? 'disputed' : 'admitted');
          if (j === 2)
            expect(reader.localCopy()).toMatchObject({
              originals: [b, local],
              shared: [false, false],
              pending: false,
              text: kind === 'retyped' ? 'A!' : 'B!',
            });
        }
      }
      const wrong = kind === 'two publishers' ? 6 : useOther ? schedules.length : 0;
      expect(old).toEqual({ intended: schedules.length - wrong, wrong, held: 0 });
      const hold = effect(held.target, intended);
      expect(hold).toBe(
        kind === 'ordinary'
          ? 'intended'
          : kind === 'retyped'
            ? useOther
              ? 'wrong'
              : 'intended'
            : 'held',
      );
      console.log(
        [
          kind,
          useOther ? 'second' : 'first',
          schedules.length,
          old.intended,
          old.wrong,
          hold,
          useOther ? 'disputed' : 'intended',
          keys.size,
          deliveries,
        ].join(' | '),
      );
    }
  }
}, 30000);

test('valid out-of-order concurrent work progresses past a missing predecessor, even with a stopped stream', () => {
  const a = letter('A');
  const mid = edit([a], 'B', 74, 'b', (d) => d.getText('body').insert(1, '+'));
  const other = edit([a], 'A', 73, 'a', (d) => d.getText('body').insert(1, '*'));
  const bad = erase([letter('B')]);
  const later = letter('z', 'suffix', 'C', 75);
  const rows = [row(a), row(other, 2), row(mid), row(bad), row(later, 2)];
  let settled;
  let n = 0;
  for (const order of permutations(rows)) {
    const reader = new Replica(authority());
    for (const event of order) reader.deliver(event);
    const state = reader.shared();
    expect(state).toEqual((settled ??= state));
    expect(state.text).toBe('A*+');
    expect(state.pending).toBe(false);
    expect(state.streams.map((s) => s.through)).toEqual([2, 1, 0]);
    expect(reader.status('C', 1)).toBe('disputed');
    expect(reader.status('C', 2)).toBe('waiting-position');
    n++;
  }
  expect(n).toBe(120);
});
