import { test, expect } from 'vitest';
import { packet } from '../retention';
import { observation } from '../multiplayer/stream';
import { authority, letter, erase } from '../fixtures';
import { edit, type Original } from '../original';
import { view } from '../replica';
import { orders } from '../mailbox/facts';
import { basic } from './base';
import { rebuild, type Projection } from './translate';

export const key = (o: Original) => observation(packet(o)).label;
export const id = (r: Projection, o: Original) => r.places.get(key(o))!.client;
test('943 · keeping the prefix once and naming both twins matches independent native reauthoring', () => {
  const { base, left, right, remove } = basic();
  const all = [base, left, right, remove].map(packet),
    original = structuredClone(all);
  const expected = rebuild(authority(), all);
  const prefix = letter('ac', 'before', 'A', id(expected, base));
  const l = edit([prefix], 'A', id(expected, left), 'left', (d) =>
    d.getText('body').insert(1, 'X'),
  );
  const r = edit([prefix], 'A', id(expected, right), 'right', (d) =>
    d.getText('body').insert(1, 'Y'),
  );
  const oracle = view([prefix, l, r, erase([prefix, l], 1)]);
  expect(oracle.text).toBe('aYc');
  expect(oracle.pending).toBe(false);
  let n = 0;
  for (const permutation of orders(all)) {
    const result = rebuild(authority(), [...permutation, permutation[0]!]);
    expect(result.state).toEqual(oracle.bytes);
    expect(result.text).toBe('aYc');
    n++;
  }
  expect(n).toBe(24);
  expect(all).toEqual(original);
  expect(rebuild(authority(), [base, left, remove].map(packet)).state).toEqual(
    view([base, left, remove]).bytes,
  );
  expect(rebuild(authority(), [base, left, right, erase([base, right], 1)].map(packet)).text).toBe(
    'aXc',
  );
});
test('943 · missing evidence, wrong offset, edge substitution and writer substitution cannot enter a view', () => {
  const { base, left, right, remove } = basic(),
    prefix = [base, left, right].map(packet);
  expect(() => rebuild(authority(), [base, right, remove].map(packet))).toThrow('missing creation');
  const bad = packet(remove);
  bad.links[0]!.offset++;
  expect(() => rebuild(authority(), [...prefix, bad])).toThrow('address');
  const fake = packet(left);
  fake.links[0]!.role = 'parent';
  expect(() => rebuild(authority(), [...prefix, fake])).toThrow('edge');
  expect(() => rebuild(authority(), [...prefix, { ...packet(right), publisher: 'B' }])).toThrow(
    'authority',
  );
});
