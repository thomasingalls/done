// @vitest-environment node
import { expect, it } from 'vitest';
import { createPreparationJournal } from '../src/crdt/retentionPreparation';
import {
  preparationWitnessBlocks,
  extendSpoolWitness,
  verifySpoolWitness,
  type SpoolState,
} from '../src/crdt/spoolRecord';
import { emptySpoolWitness, type ContentCounter } from '../src/crdt/contentRecord';

it('resumes bounded ordered blocks, and recomputes when any member differs', async () => {
  const events = Array.from({ length: 257 }, (_, i) => Uint8Array.of(i >> 8, i % 256));
  const state: SpoolState = {
    events,
    sources: new Map(),
    positions: [],
    attempts: 0,
    sourceRecords: [],
  };
  let spool = emptySpoolWitness();
  for (const event of events) spool = await extendSpoolWitness(spool, event, crypto.subtle);
  const counter: ContentCounter = {
    v: 2,
    intent: '01'.repeat(16),
    store_id: '02'.repeat(16),
    active_gen: 1,
    next_seq: 1,
    reserved: { 1: 0 },
    spool,
    mac: new Uint8Array(32),
  };
  const current = () => {},
    j = createPreparationJournal({ current, context: '03'.repeat(32), sliceMs: 1e9 });
  const run = () =>
    verifySpoolWitness(state, counter, crypto.subtle, {
      memo: j.memo,
      current,
      groupWitness: true,
    });
  try {
    await run();
    expect(j.statistics).toMatchObject({ misses: 17, hits: 0 });
    await run();
    expect(j.statistics.hits).toBe(17);
    [events[57], events[58]] = [events[58]!, events[57]!];
    await expect(run()).rejects.toThrow('commitment changed');
    await expect(verifySpoolWitness(state, counter, crypto.subtle)).rejects.toThrow(
      'commitment changed',
    );
  } finally {
    j.dispose();
  }
  expect([
    ...preparationWitnessBlocks([
      new Uint8Array(16384),
      new Uint8Array(1),
      new Uint8Array(16385),
    ]),
  ]).toEqual([
    { first: 0, end: 1 },
    { first: 1, end: 2 },
    { first: 2, end: 3 },
  ]);
});
