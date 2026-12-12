// @vitest-environment node
import { expect, it, vi } from 'vitest';
import { budgetedTask, createCpuBudget } from '../src/crdt/cpuBudget';
import {
  maintenanceTask,
  warmAuditInterruptible,
  MaintenanceInterrupted,
} from '../src/crdt/contentMaintenance';
import type { SessionTask } from '../src/crdt/writeSession';
import { createVerifiedRecords, sameRecordsCooperatively } from '../src/crdt/verifiedRecords';
import type { OpenedRecord } from '../src/crdt/contentRecord';
const row = (size = 200000): OpenedRecord => ({
  kind: 'update',
  seq: 1,
  gen: 1,
  bytes: new Uint8Array(size).fill(7),
});
it('yields at the budget and rechecks cancellation after the task boundary', async () => {
  let now = 0,
    live = true,
    yields = 0;
  const budget = createCpuBudget(
    () => {
      if (!live) throw Error('closed');
    },
    () => now,
    async () => {
      yields++;
      live = false;
    },
  );
  expect(budget()).toBeUndefined();
  now = 9;
  await expect(budget()).rejects.toThrow('closed');
  expect(yields).toBe(1);
});
it('compares every byte including differences across chunk boundaries', async () => {
  for (const index of [0, 65535, 65536, 199999]) {
    const a = row(),
      b = row();
    let checkpoints = 0;
    expect(
      await sameRecordsCooperatively([a], [b], () => {
        checkpoints++;
        return Promise.resolve();
      }),
    ).toBe(true);
    expect(checkpoints).toBeGreaterThan(3);
    b.bytes[index] = b.bytes[index]! ^ 1;
    expect(await sameRecordsCooperatively([a], [b], () => Promise.resolve())).toBe(false);
  }
});
it('invalidation during a yielded exact match cannot install or return a stale view', async () => {
  const view = createVerifiedRecords<number>({ ownResults: true }),
    records = [row()],
    token = {};
  await view.verify(
    records,
    token,
    async () => 1,
    () => {},
  );
  let cut = false;
  await expect(
    view.verify(
      records,
      token,
      async () => 1,
      () => {},
      undefined,
      () => {
        if (!cut) {
          cut = true;
          view.clear();
        }
        return Promise.resolve();
      },
    ),
  ).rejects.toThrow('invalidated');
  expect(view.matches(records)).toBe(false);
  expect(records[0]!.bytes[0]).toBe(7);
});

it('shares a completed pause only inside the same audit turn, including across nested waits', async () => {
  // Wake after 4 ms. Two sibling waits would spend the entire next budget.
  let now = 0,
    pauses = 0,
    pending = false;
  const signal = new AbortController().signal;
  vi.spyOn(performance, 'now').mockImplementation(() => now);
  vi.stubGlobal('setTimeout', (wake: () => void) => {
    pauses++;
    now += 4;
    queueMicrotask(wake);
  });
  const base: SessionTask = {
    signal,
    step: (f) => f(),
    wait: async (f) => f(),
  };
  const make = () => {
    const clock = { yieldedAt: performance.now() };
    const outer = budgetedTask(base, clock);
    const guard = warmAuditInterruptible(
      outer,
      { recordingOracle: () => false },
      {
        suspended: () => false,
        inputSince: () => false,
        foregroundPending: () => pending,
      },
    );
    return maintenanceTask(budgetedTask(guard, clock), signal, clock);
  };
  try {
    const first = make(),
      second = make(),
      independent = budgetedTask(base);
    const work = async () => true;
    now = 8;
    for (let i = 0; i < 100; i++) await first.wait(work);
    expect(pauses).toBe(1);
    await second.wait(work);
    expect(pauses).toBe(2);
    await independent.wait(work);
    expect(pauses).toBe(3);
    await first.wait(work);
    expect(pauses).toBe(4);
    // A recent yield never exempts a checkpoint from checking queue priority.
    pending = true;
    const effect = vi.fn(work);
    await expect(first.wait(effect)).rejects.toBeInstanceOf(MaintenanceInterrupted);
    expect(effect).not.toHaveBeenCalled();
  } finally {
    vi.unstubAllGlobals();
    vi.restoreAllMocks();
  }
});
