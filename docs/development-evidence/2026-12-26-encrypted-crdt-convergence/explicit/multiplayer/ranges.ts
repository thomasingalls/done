import { test, expect } from 'vitest';
import { isDeepStrictEqual as same } from 'node:util';
import { edit, inspect, type Original } from '../original';
import { letter, erase, row } from '../fixtures';
import { packet, probe, cut } from '../retention';
import { world, encode, type Proposal } from './exchange';
import { concurrent } from './interference';
import { pack } from './checkpoint';
import { sealNetworkEnvelope, openNetworkEnvelope } from '../../../../../account-protocol/envelope';

// Size probe only. Combine in original order, never across identities,
// roles, clock gaps, reused offsets or different writers.
type Segment = [
  writer: number,
  start: number,
  role: string,
  label: string,
  offset: number,
  count: number,
];
function group(p: Proposal) {
  const runs: Segment[] = [];
  for (const ref of p.links) {
    const [writer, start] = ref.slot.split(':').map(Number) as [number, number];
    const r = runs.at(-1);
    if (
      r &&
      r[0] === writer &&
      r[1] + r[5] === start &&
      r[2] === ref.role &&
      r[3] === ref.label &&
      r[4] + r[5] === ref.offset
    )
      r[5]++;
    else runs.push([writer, start, ref.role, ref.label, ref.offset, 1]);
  }
  return runs;
}
function bundled(p: Proposal, lineage: string, runs = group(p)) {
  return pack([
    'group-trial',
    lineage,
    p.scope,
    p.publisher,
    p.occurrence,
    Buffer.from(p.bytes).toString('base64'),
    runs,
  ]);
}
function expand(data: Uint8Array, lineage: string): Proposal {
  const [tag, chain, scope, publisher, occurrence, text, list] = JSON.parse(
    new TextDecoder('utf-8', { fatal: true }).decode(data),
  );
  if (tag !== 'group-trial' || chain !== lineage || !Array.isArray(list))
    throw Error('wrong experiment');
  const bytes = new Uint8Array(Buffer.from(text, 'base64'));
  // Constrain the expansion by the independently decoded frame. As in A,
  // assume bounded, well-formed Yjs input to the frame inspector itself.
  const { required } = inspect(bytes);
  const links: Proposal['links'] = [];
  for (const tuple of list) {
    if (!Array.isArray(tuple) || tuple.length !== 6) throw Error('run');
    const [writer, start, role, label, offset, count] = tuple;
    if (
      ![writer, start, offset, count].every((x) => Number.isSafeInteger(x) && x >= 0) ||
      count === 0 ||
      count > required.length - links.length ||
      !Number.isSafeInteger(offset + count) ||
      typeof label !== 'string' ||
      !/^[a-f0-9]{64}$/.test(label)
    )
      throw Error('range');
    for (let i = 0; i < count; i++) {
      const expected = required[links.length]!;
      if (expected.role !== role || expected.slot !== writer + ':' + (start + i))
        throw Error('edge');
      links.push({ slot: expected.slot, role, label, offset: offset + i });
    }
  }
  if (links.length !== required.length) throw Error('incomplete');
  const p = { scope, publisher, occurrence, bytes, links };
  if (!same(bundled(p, lineage), data)) throw Error('noncanonical');
  return p;
}

test('G · grouping across one paste, multiple transactions and separate authors preserves each named edge', async () => {
  const w = await world();
  const editor = w.sender('C');
  const keys = w.reader();
  const head = {
    v: 2 as const,
    workspace_id: editor.scope,
    credential_id: 'C',
    seq: 1,
    epoch: 1,
    gen: 1,
  };
  for (const n of [1, 2, 16, 128]) {
    const base: Original[] = [];
    const piece = 'x'.repeat(8192 / n);
    for (let j = 0; j < n; j++) {
      base.push(
        edit(base, 'A', 73, 'paste' + j, (d) => d.getText('body').insert(j * piece.length, piece)),
      );
    }
    const original = packet(erase(base, 0, 8192));
    const runs = group(original);
    expect(runs).toHaveLength(n);
    const payload = bundled(original, keys.lineage);
    const wire = await sealNetworkEnvelope(
      head,
      { actor_id: editor.principal, actor_kind: 'human', updates: [payload] },
      editor.key,
      editor.sign,
      crypto.getRandomValues(new Uint8Array(12)),
    );
    const opened = await openNetworkEnvelope(
      wire,
      head,
      keys.book.get('C')!.publicKey,
      keys.keys.get(1)!,
    );
    const result = expand(opened.updates[0]!, keys.lineage);
    expect(same(original, result)).toBe(true);
    console.log(
      'group',
      JSON.stringify({
        n,
        edges: result.links.length,
        original: encode(original, keys.lineage).length,
        bundled: payload.length,
        wire: wire.length,
      }),
    );
  }
  for (const done of [false, true])
    for (const r of concurrent(done)) {
      const p = packet(r.source);
      expect(expand(bundled(p, keys.lineage), keys.lineage)).toEqual(p);
    }
  const a = letter('xy', 'a'),
    b = edit([a], 'B', 74, 'b', (d) => d.getText('body').insert(1, 'b'));
  const mixed = packet(erase([a, b], 0, 3));
  expect(expand(bundled(mixed, keys.lineage), keys.lineage)).toEqual(mixed);
}, 60000);

test('G · joining adjacent occurrences or moving the source offset changes the verdict', async () => {
  const w = await world();
  const keys = w.reader();
  const a = letter('ab', 'a'),
    b = edit([a], 'A', 73, 'b', (d) => d.getText('body').insert(2, 'cd'));
  const p = packet(erase([a, b], 0, 4)),
    runs = group(p);
  expect(runs).toHaveLength(2);
  const c = cut(keys.grant, [row(a), row(b, 2)], Infinity);
  const run = (r: Segment[]) =>
    probe(keys.grant, c, 'C', 1, expand(bundled(p, keys.lineage, r), keys.lineage));
  expect(run(runs)).toBeInstanceOf(Uint8Array);
  // Omit both identity and offset boundaries. Clock coverage alone would pass.
  const merged = structuredClone(runs[0]!);
  merged[5] = 4;
  expect(run([merged])).toBe('disputed');
  const offset = structuredClone(runs);
  offset[1]![4]++;
  expect(run(offset)).toBe('disputed');
  const wrong = structuredClone(runs);
  wrong[1]![3] = wrong[0]![3];
  expect(run(wrong)).toBe('disputed');
  for (const i of [0, -1, 1.5, Number.MAX_SAFE_INTEGER]) {
    const altered = structuredClone(runs);
    altered[0]![5] = i;
    expect(() => run(altered)).toThrow('range');
  }
  expect(() => run(runs.slice(0, 1))).toThrow('incomplete');
  const reordered = structuredClone(runs).reverse();
  expect(() => run(reordered)).toThrow('edge');
  const bad = structuredClone(runs);
  bad[0]![2] = 'parent';
  expect(() => run(bad)).toThrow('edge');
});
