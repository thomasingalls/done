import { afterEach, expect, it, vi } from 'vitest';
import * as yjs from '../../src/crdt/yjs';
import { compareCoverageFast } from './fast';
import { compareCoverage } from './reference';
afterEach(() => vi.restoreAllMocks());
function edits(write) {
  const d = new yjs.Y.Doc({ gc: false }),
    frames = [];
  d.clientID = 412;
  d.on('update', (u) => frames.push(u.slice()));
  try {
    write(d);
    return frames;
  } finally {
    d.destroy();
  }
}

it('proves repeated complete text on a single unchanged reference fork', () => {
  const frames = edits((d) => {
    const t = d.getText('writing');
    for (const c of 'abc') t.insert(t.length, c);
  });
  const wanted = compareCoverage(frames, frames);
  const forks = vi.spyOn(yjs, 'forkDoc'),
    proof = vi.spyOn(yjs, 'provesIntegratedCoverage');
  expect(compareCoverageFast(frames, frames)).toBe(wanted);
  expect(wanted).toBe('covered');
  expect(forks).toHaveBeenCalledTimes(1);
  expect(proof.mock.results.map((r) => r.value)).toEqual([true, true, true]);
});
it('falls back for a valid inherited-key header the positive proof cannot read', () => {
  const frames = edits((d) => {
    const m = d.getMap('m');
    m.set('key', 1);
    m.set('key', 2);
  });
  const wanted = compareCoverage(frames, frames);
  const forks = vi.spyOn(yjs, 'forkDoc'),
    proof = vi.spyOn(yjs, 'provesIntegratedCoverage');
  expect(compareCoverageFast(frames, frames)).toBe(wanted);
  expect(wanted).toBe('covered');
  expect(proof.mock.results.some((r) => !r.value)).toBe(true);
  expect(forks.mock.calls.length).toBeGreaterThan(1);
});
it('uses independent per-original replay if the first fork fails the equality check', () => {
  const frames = edits((d) => d.getText('t').insert(0, 'test'));
  const wanted = compareCoverage(frames, frames);
  vi.spyOn(yjs, 'sameDocState').mockReturnValueOnce(false);
  const proof = vi.spyOn(yjs, 'provesIntegratedCoverage'),
    forks = vi.spyOn(yjs, 'forkDoc');
  expect(compareCoverageFast(frames, frames)).toBe(wanted);
  expect(wanted).toBe('covered');
  expect(proof).not.toHaveBeenCalled();
  expect(forks).toHaveBeenCalledTimes(2);
});
it('never short-circuits a raw collision or unresolved pending state', () => {
  const live = edits((d) => d.getText('t').insert(0, 'A')),
    other = edits((d) => d.getText('t').insert(0, 'X'));
  const frames = edits((d) => {
    const t = d.getText('t');
    t.insert(0, 'a');
    t.insert(1, 'b');
  });
  const cases = [
    [live, other],
    [[frames[1]], [frames[1]]],
  ];
  const wanted = cases.map(([saved, input]) => compareCoverage(saved, input));
  const proof = vi.spyOn(yjs, 'provesIntegratedCoverage');
  expect(cases.map(([saved, input]) => compareCoverageFast(saved, input))).toEqual(wanted);
  expect(wanted).toEqual(['coverage-identity-conflict', 'pending']);
  expect(proof).not.toHaveBeenCalled();
});
