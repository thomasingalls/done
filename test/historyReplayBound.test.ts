// @vitest-environment node
// Phase 547: the replay bound is one number, counted the way the cold replay counts it.
import { expect, it } from 'vitest';
import {
  HISTORY_REPLAY_EVENTS,
  HistoryReplayLimit,
  historyReplayPositions,
} from '../src/account/historyReplayBound';
import { HISTORY_REPLAY_EVENTS as REPLAYED } from '../src/crdt/historySource';

const head = (credentialId: string, position: number) => ({
  credentialId,
  position,
  link: 'ab'.repeat(32),
});
it('keeps the bound at 4,096 and the replay reads the same constant', () => {
  expect(HISTORY_REPLAY_EVENTS).toBe(4096);
  expect(REPLAYED).toBe(HISTORY_REPLAY_EVENTS);
  const e = new HistoryReplayLimit(4097, 4096);
  expect(e).toBeInstanceOf(Error);
  expect(e.message).toBe('History replay exceeds its event bound');
  expect([e.needed, e.allowed]).toEqual([4097, 4096]);
});

it('counts every publisher from its own start, and a publisher without one from genesis', () => {
  const cuts = [head('a', 3000), head('b', 1200), head('c', 7)];
  expect(historyReplayPositions(cuts, [])).toBe(4207);
  expect(historyReplayPositions(cuts, [head('a', 1000), head('b', 1200)])).toBe(2007);
  // A start past a cut never counts negatively; the replay itself refuses such a baseline.
  expect(historyReplayPositions([head('a', 5)], [head('a', 9)])).toBe(0);
});

it('yields at a full work turn and rechecks the owner before allowing another page', async () => {
  const { historyReplayTurns } = await import('../src/account/historyReplayBound');
  let live = true;
  const turns = historyReplayTurns(() => {
    if (!live) throw Error('locked');
  });
  const first = turns.remaining;
  await turns.accepted(first - 1);
  expect(turns.remaining).toBe(1);
  const crossing = turns.accepted(1);
  live = false;
  await expect(crossing).rejects.toThrow('locked');
});
