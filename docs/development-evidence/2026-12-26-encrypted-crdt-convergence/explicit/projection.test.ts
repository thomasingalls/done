import { writeFileSync } from 'node:fs';
import { isDeepStrictEqual as same } from 'node:util';
import { expect, test } from 'vitest';
import { authority, erase, letter, row } from './fixtures';
import { edit, inspect, type Original } from './original';
import { Replica, type Authority, type Receipt } from './replica';

function* permutations<T>(items: T[]): Generator<T[]> {
  if (!items.length) yield [];
  for (const [i, item] of items.entries()) {
    if (items.indexOf(item) !== i) continue;
    for (const tail of permutations(items.filter((_, j) => i !== j))) yield [item, ...tail];
  }
}

// Number structurally equal terms alike. Scope is one trace. Lean receives
// only numbers and independently recomputes all decisions from each subset.
function trace(auth: Authority, order: Receipt[], allPrefixes: boolean) {
  const tokens: unknown[] = [];
  function label(value: unknown) {
    const i = tokens.findIndex((t) => same(t, value));
    return i === -1 ? tokens.push(value) : i + 1;
  }
  const actor = (id: string) => auth.members.indexOf(id);
  const grants = Array.from(auth.grants, ([writer, id]) => ({ writer, actor: actor(id) }));
  const edge = (slot: string, target: unknown) => {
    const [writer, clock] = slot.split(':').map(Number);
    return { writer, clock, origin: label(target) };
  };
  function project(r: Receipt) {
    const { made, required } = inspect(r.source.bytes);
    const needs = required.map(({ role, slot }, i) => {
      const ref = r.source.references[i]!;
      if (ref.slot !== slot || ref.role !== role) throw Error('bad generated reference');
      return edge(slot, ref.target);
    });
    return {
      actor: actor(r.publisher),
      position: r.position - 1,
      event: label(r.source),
      made: [...made.keys()].map((slot, offset) => edge(slot, { source: r.source, offset })),
      needs,
    };
  }
  const reader = new Replica(auth);
  const seen = new Map<Receipt, ReturnType<typeof project>>();
  function observe() {
    const rows = [...seen.values()];
    const expected = [...seen.keys()].map((r) => reader.status(r.publisher, r.position));
    const { effects, streams, pending } = reader.shared();
    expect(pending).toBe(false);
    for (const stream of streams) {
      expect(stream.through).toBe(
        rows.filter(
          (r, i) =>
            r.actor === actor(stream.publisher) && ['admitted', 'repeat'].includes(expected[i]!),
        ).length,
      );
    }
    return JSON.stringify({ grants, rows, expected, effects });
  }
  const out: string[] = [];
  for (const r of order) {
    seen.set(r, project(r));
    reader.deliver(r);
    if (allPrefixes) out.push(observe());
  }
  return allPrefixes ? out : [observe()];
}

function chain(onOriginal: boolean, deletesOriginal: boolean) {
  const auth = authority();
  auth.grants.set(77, 'D');
  auth.members.push('D');
  const a = letter('A'),
    b = letter('B');
  function child(parent: Original) {
    return edit([parent], 'B', 74, 'child', (d) => d.getText('body').insert(1, '!'));
  }
  const x = child(a),
    y = child(b);
  expect(x.bytes).toEqual(y.bytes);
  const deletion = erase(deletesOriginal ? [a, x] : [b, y], 1);
  const rows = [
    row(a),
    row(b, 2),
    row(onOriginal ? x : y),
    row(deletion),
    row(letter('Z', 'suffix', 'C', 75), 2),
    row(letter('D', 'other', 'D', 77)),
  ];
  return { auth, rows };
}

test('project the reader to Lean after partial deliveries, disputes, gaps and repeats', () => {
  const output: string[] = [];
  // All subsets of the six deliveries of the Veil model. Repeat each with
  // reversed delivery and publisher order, including empty subsets.
  for (const parent of [false, true])
    for (const basis of [false, true]) {
      const { auth, rows } = chain(parent, basis);
      for (let mask = 0; mask < 64; mask++) {
        const subset = rows.filter((_, i) => mask & (1 << i));
        output.push(...trace(auth, subset, false));
        output.push(
          ...trace({ ...auth, members: [...auth.members].reverse() }, subset.reverse(), false),
        );
      }
    }
  expect(output.length).toBe(512);
  // Seven histories of phase 891, including one duplicate receipt.
  for (const kind of ['ordinary', 'two', 'restored', 'retyped']) {
    const a = letter('A');
    const b =
      kind === 'two'
        ? letter('B', 'competing', 'B')
        : kind === 'retyped'
          ? letter('A', 'retyped')
          : letter('B');
    for (const target of kind === 'ordinary' ? [a] : [a, b]) {
      const del = row(erase([target]));
      const rows = kind === 'ordinary' ? [row(a)] : [row(a), row(b, kind === 'two' ? 1 : 2)];
      for (const order of permutations([...rows, del, del]))
        output.push(...trace(authority(), order, true));
    }
  }
  expect(output.length).toBe(809);
  // A later position reoffers one exact source. A multi-unit edit has one
  // missing edge and one available but wrong edge in some subsets.
  const a = letter('A'),
    b = letter('B');
  const other = letter('!', 'independent', 'B', 74);
  const repeat = [row(a), row(a, 2), row(erase([a]))];
  const multi = [row(a), row(other), row(erase([b, other], 0, 2))];
  for (const rows of [repeat, multi])
    for (const order of permutations(rows)) output.push(...trace(authority(), order, true));
  expect(output.length).toBe(845);
  const path = process.env['DONE_EXPLICIT_PROJECTIONS'];
  if (path) writeFileSync(path, output.join('\n') + '\n', { flag: 'wx' });
});
