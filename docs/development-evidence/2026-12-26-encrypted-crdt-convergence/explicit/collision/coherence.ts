import { test, expect } from 'vitest';
import { authority, letter, erase } from '../fixtures';
import { edit, inspect, type Original } from '../original';
import type { Authority } from '../replica';
import { packet } from '../retention';
import { type Proposal, world } from '../multiplayer/exchange';
import { observation } from '../multiplayer/stream';
import { open, publish } from '../mailbox/facts';
import { basic } from './base';
import { key } from './bridge';
import { rebuild } from './translate';

// Only for the old, unprojected author namespace. Each transaction has
// its own dependency closure. Comparing the whole union forbids any fork.
function compatible(index: Map<string, Proposal>, root: string, recursive = true) {
  const todo = [root],
    seen = new Set<string>(),
    claims = new Map<string, string>();
  while (todo.length) {
    const label = todo.pop()!;
    if (seen.has(label)) continue;
    seen.add(label);
    const p = index.get(label);
    if (!p) throw Error('missing basis');
    for (const name of inspect(p.bytes).made.keys()) {
      if (claims.has(name) && claims.get(name) !== label) throw Error('mixed original namespace');
      claims.set(name, label);
    }
    if (recursive || label === root) for (const e of p.links) todo.push(e.label);
  }
}
function checked(grant: Authority, inputs: Proposal[], recursive = true) {
  const index = new Map(inputs.map((p) => [observation(p).label, p]));
  for (const label of index.keys()) compatible(index, label, recursive);
  return rebuild(grant, inputs);
}
test('948 · the encrypted mixed-range claim has no single native ancestry', async () => {
  const w = await world(),
    a = w.sender('A'),
    c = w.sender('C'),
    keys = w.reader();
  const first = letter('xy'),
    second = letter('UV'),
    mixed = erase([first], 0, 2);
  mixed.references[1]!.target = { source: second, offset: 1 };
  const offered = [await publish(a, first), await publish(a, second), await publish(c, mixed)];
  const set = await Promise.all(offered.map(async (m) => (await open(m.wire, keys)).op));
  expect(rebuild(keys.grant, set).text.split('').sort().join('')).toBe('Uy');
  expect(() => checked(keys.grant, set)).toThrow('mixed original namespace');
  for (const one of [first, second]) {
    const genuine = (await open((await publish(c, erase([one], 0, 2))).wire, keys)).op;
    expect(checked(keys.grant, [...set.slice(0, 2), genuine]).text).toBe(
      one === first ? 'UV' : 'xy',
    );
  }
});
test('948 · checking direct creators alone misses an incompatible ancestor behind each of two authors', () => {
  const first = letter('xy'),
    second = letter('UV');
  function peer(parent: Original, writer: number, publisher: string) {
    return edit([parent], publisher, writer, 'peer', (d) => d.getText('body').insert(2, publisher));
  }
  const b = peer(first, 74, 'B'),
    c = peer(first, 75, 'C'),
    c2 = peer(second, 75, 'C');
  expect(c2.bytes).toEqual(c.bytes);
  expect(key(c2)).not.toBe(key(c));
  const cut = erase([first, b, c], 2, 2);
  const mixed = structuredClone(cut);
  const ref = mixed.references.find((e) => e.slot === '75:0')!;
  ref.target.source = c2;
  const trial = [first, second, b, c2, mixed].map(packet);
  expect(checked(authority(), trial, false).text.split('').sort().join('')).toBe('UVxy');
  expect(() => checked(authority(), trial)).toThrow('mixed original namespace');
  expect(
    checked(authority(), [first, second, b, c, cut].map(packet)).text.split('').sort().join(''),
  ).toBe('UVxy');
});
test('948 · local coherence permits both branches and a genuine offline dependent with its exact target', () => {
  const { base, left, right, remove } = basic();
  expect(checked(authority(), [base, left, right, remove].map(packet)).text).toBe('aYc');
  expect(() => checked(authority(), [base, right, remove].map(packet))).toThrow('missing basis');
});
