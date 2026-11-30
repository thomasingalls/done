// @vitest-environment node
import { it, expect, vi } from 'vitest';
import { appendFileSync } from 'node:fs';
import { depthStore } from './store.mjs';
import { task } from '../local-baseline/preparation-owner-fixture';
import { MaintenanceInterrupted } from '../../src/crdt/contentMaintenance';
import { preparationVerifierIdentity } from '../../src/crdt/localBaselineMode';

const size = Number(process.env.PLANNER_ROWS);
it.runIf([36864, 44900].includes(size))(
  'measure complete planner with authenticated progress across real-time interruptions',
  async () => {
    const f = await depthStore();
    try {
      await f.grow(size === 36864 ? 4096 : 5000, size === 36864 ? 4096 : 1100, size === 44900);
      expect(f.count()).toBe(size);
      expect(preparationVerifierIdentity()).toMatch(/^[0-9a-f]{64}$/);
      for (const interval of [0, 5, 10, 20]) {
        // The main database is read-only during preparation. Discard only the fake progress
        // database between arms so an earlier timeline cannot contribute receipts to a later one.
        for (const info of await indexedDB.databases())
          if (info.name.includes('preparation'))
            await new Promise((resolve, reject) => {
              const r = indexedDB.deleteDatabase(info.name);
              r.onsuccess = resolve;
              r.onerror = () => reject(r.error);
            });
        const owner = f.makeOwner();
        await owner.initialize(task);
        const attempts = [];
        const start = performance.now();
        const period = interval ? interval * 1000 : Infinity;
        let deadline = start + period,
          cutsWithoutGain = 0,
          atLastCut = 0,
          saved = 0;
        let result;
        try {
          while (!result) {
            const began = performance.now();
            let stage,
              opened = 0,
              fresh = 0,
              imported = 0;
            const check = () => {
              if (performance.now() >= deadline) throw new MaintenanceInterrupted();
            };
            const checked = {
              signal: task.signal,
              step(fn) {
                check();
                return fn();
              },
              async wait(fn) {
                check();
                return await fn();
              },
            };
            let kind;
            try {
              const p = await owner.prepareHistoryRemoval(
                checked,
                async () => check(),
                check,
                0,
                check,
                (v) => {
                  if (v.stage === 'opening') opened = v.completed;
                  stage = v.stage;
                  if (v.fresh !== undefined) {
                    fresh = v.fresh;
                    imported = v.saved;
                  }
                },
              );
              kind = p.kind;
              if (kind === 'preparation-checkpoint') {
                try {
                  const receipt = await p.persist(
                    task,
                    async () => {},
                    () => {},
                  );
                  saved += receipt.newEntries;
                } finally {
                  p.dispose();
                }
              } else if (kind === 'prepared-removal') {
                p.dispose();
                result = 'complete';
              } else result = kind + '/' + p.reason;
            } catch (e) {
              if (!(e instanceof MaintenanceInterrupted)) throw e;
              kind = 'cut';
              cutsWithoutGain = saved === atLastCut ? cutsWithoutGain + 1 : 0;
              atLastCut = saved;
              if (cutsWithoutGain >= 3) result = 'three cuts without new durable progress';
            }
            attempts.push({
              kind,
              stage,
              ms: Math.round(performance.now() - began),
              opened,
              fresh,
              imported,
              saved,
            });
            // Persistence owns the fence. A tick that elapsed during that save does not undo it.
            if (performance.now() >= deadline)
              deadline = start + (Math.floor((performance.now() - start) / period) + 1) * period;
          }
          const row = {
            version: process.env.PLANNER_VERSION,
            size,
            interval,
            result,
            ms: Math.round(performance.now() - start),
            attempts,
          };
          appendFileSync(process.env.PLANNER_RESULTS, JSON.stringify(row) + '\n');
          process.stderr.write(
            'Planner ' + JSON.stringify([size, interval, result, row.ms, attempts.length]) + '\n',
          );
          if (
            interval === 0 ||
            (process.env.PLANNER_VERSION === 'resumable' && size === 36864 && interval === 10)
          )
            expect(result).toBe('complete');
        } finally {
          owner.dispose();
        }
      }
    } finally {
      f.close();
      vi.unstubAllGlobals();
      vi.unstubAllEnvs();
    }
  },
);
