// @vitest-environment node
import { expect, it, vi } from 'vitest';
import { IDBDatabase } from 'fake-indexeddb';
import { depthStore } from './store.mjs';
import { scheduler } from '../compaction-guard/trigger';
import { task } from '../local-baseline/preparation-owner-fixture';

it('keeps every row and opens no transaction at three ordinary Account maintenance triggers', async () => {
  const f = await depthStore();
  let clock;
  try {
    const deep = process.env.TRIM_DEPTH === '36864';
    const seeds = await f.grow(deep ? 4032 : 1, deep ? 4032 : 1);
    const samples = [];
    clock = await scheduler(seeds, async () => {
      const tx = vi.spyOn(IDBDatabase.prototype, 'transaction');
      const auth = vi.spyOn(f.crypt, 'open');
      try {
        const at = performance.now();
        const outcome = await f.owner.compact(task, () => {
          throw Error('unexpected journal scan');
        });
        const elapsed = performance.now() - at;
        samples.push({
          rows: f.count(),
          ms: elapsed,
          transactions: tx.mock.calls.length,
          opens: auth.mock.calls.length,
        });
        expect(outcome).toMatchObject({ status: 'retained', removed: [], stateSequence: null });
        expect(tx).not.toHaveBeenCalled();
        expect(auth).not.toHaveBeenCalled();
      } finally {
        tx.mockRestore();
        auth.mockRestore();
      }
    });
    for (let i = 0; i < 3; i++) await clock.window(await f.grow(64, 64));
    process.stderr.write('Trim windows ' + JSON.stringify(samples) + '\n');
    if (deep) expect(samples[0].rows).toBe(36864);
    // Run the actual check, exchange, and authenticated readback on the never-trimmed image.
    const result = await f.owner.removeHistory(
      task,
      async () => {},
      () => {},
      0,
    );
    expect(result).toMatchObject({ kind: 'removed', removed: f.count() });
  } finally {
    await clock?.close();
    f.close();
    vi.unstubAllGlobals();
    vi.unstubAllEnvs();
  }
}, 600000);
