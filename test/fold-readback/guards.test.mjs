// @vitest-environment node
import { expect, it } from 'vitest';
import { canReadFoldSuffix } from './eligibility.mjs';
it('requires every prior-read binding before a fold suffix is eligible', () => {
  const make = () => [
    true,
    { counter: { v: 5 }, anchor: { hash: 'anchor', revision: 2 } },
    false,
    { matches: (c) => c === 'current' },
    { baseline: { anchor: { hash: 'anchor', revision: 2 } }, baselineChunks: ['chunk'] },
    'current',
    ['chunk'],
    (a, b) => a === b,
  ];
  expect(canReadFoldSuffix(...make())).toBe(true);
  for (const [name, change] of [
    ['exact sealed rows', (a) => (a[0] = false)],
    ['reduced store', (a) => (a[1].counter.v = 4)],
    ['forced read', (a) => (a[2] = true)],
    ['authority', (a) => (a[5] = 'changed')],
    ['anchor', (a) => (a[4].baseline.anchor.hash = 'other')],
    ['revision', (a) => a[4].baseline.anchor.revision++],
    ['chunk count', (a) => a[4].baselineChunks.push('extra')],
    ['chunk bytes', (a) => (a[6][0] = 'changed')],
  ]) {
    const args = make();
    change(args);
    expect(canReadFoldSuffix(...args), name).toBe(false);
  }
});
