// @vitest-environment node
/** Phase 586: input reported while a local-reduction commit holds the page's input queue ends the
 * attempt before its era switch begins; from the switch on nothing changes. The real content owner
 * and its real commit (real WebCrypto, fake in-memory IndexedDB), the real watcher on an event
 * target shaped like the Worker's activity target, and the real scheduler. Input is reported at
 * each step by hooking the step timers the commit already calls after every step. */
import { afterEach, expect, it, vi } from 'vitest';
import { IDBObjectStore } from 'fake-indexeddb';
import { readFileSync } from 'node:fs';
import { preparationOwnerFixture } from './local-baseline/preparation-owner-fixture';
import { task } from './local-baseline/one-shot-fixture';
import { CONTENT_STORES, type OpenedRecord } from '../src/crdt/contentRecord';
import { MaintenanceInterrupted } from '../src/crdt/contentMaintenance';
import {
  fencedReductionCommit,
  reductionFailureCloses,
  watchReductionInput,
} from '../src/crdt/reductionInputCut';
import {
  createAutomaticLocalRetention,
  LOCAL_RETENTION_MIN_RECORDS as MIN,
  LOCAL_RETENTION_QUIET_MS as QUIET,
  LOCAL_RETENTION_RETRY_MS as RETRY,
} from '../src/crdt/automaticLocalRetention';
import type { OwnedReceiveQueue } from '../src/crdt/admissionQueue';

const hooks = vi.hoisted(() => ({ at: undefined as undefined | ((name: string) => void) }));
vi.mock('../src/crdt/accountLedgerMetrics', async (importOriginal) => {
  const actual = await importOriginal<typeof import('../src/crdt/accountLedgerMetrics')>();
  return {
    ...actual,
    measureLedgerWork(...args: Parameters<typeof actual.measureLedgerWork>) {
      actual.measureLedgerWork(...args);
      hooks.at?.(args[0]);
    },
  };
});
const cleanup: (() => void)[] = [];
afterEach(() => {
  hooks.at = undefined;
  cleanup.splice(0).forEach((f) => f());
  vi.useRealTimers();
  vi.restoreAllMocks();
  vi.unstubAllGlobals();
  vi.unstubAllEnvs();
});

/** Like the Worker runtime's `events`: the page's forwarded activity is dispatched on it. */
function activity() {
  const target = new EventTarget();
  let listening = 0;
  let deliveries = 0;
  const port = {
    onDocument(kind: string, listener: () => void, capture = false) {
      const notify = () => {
        deliveries++;
        listener();
      };
      target.addEventListener(kind, notify, { capture });
      listening++;
      return () => {
        target.removeEventListener(kind, notify, { capture });
        listening--;
      };
    },
  };
  return {
    port,
    report(kind = 'keydown') {
      const before = deliveries;
      target.dispatchEvent(new Event(kind));
      return deliveries - before;
    },
    listening: () => listening,
  };
}
type Census = Record<string, { keys: IDBValidKey[]; values: unknown[] }>;
async function store() {
  const f = await preparationOwnerFixture(cleanup);
  const owner = f.makeOwner();
  await owner.initialize(task);
  const census = () =>
    new Promise<Census>((resolve, reject) => {
      const t = f.db.transaction([...CONTENT_STORES]),
        out: Census = {};
      for (const name of CONTENT_STORES) {
        const s = t.objectStore(name),
          keys = s.getAllKeys(),
          values = s.getAll();
        values.onsuccess = () => (out[name] = { keys: keys.result, values: values.result });
      }
      t.oncomplete = () => resolve(out);
      t.onabort = () => reject(t.error);
    });
  const counter = (c: Census) =>
    c['meta']!.values[c['meta']!.keys.findIndex((k) => k === 'counter')] as {
      v: number;
      next_seq: number;
      reserved: Record<string, number>;
      baseline?: { journalEra?: { current: string }; firstSequence: number; chunks: number };
    };
  return { ...f, owner, census, counter };
}
type Store = Awaited<ReturnType<typeof store>>;
async function prepare(owner: Store['owner']) {
  const prepared = await owner.prepareHistoryRemoval(
    task,
    async () => {},
    () => {},
    0,
    () => {},
  );
  if (prepared.kind !== 'prepared-removal') throw Error(prepared.kind);
  return prepared;
}
/** One commit attempt, with input reported when the step `at` completes (or before it starts). */
async function attempt(owner: Store['owner'], at?: string, withInput = true) {
  const a = activity(),
    cut = watchReductionInput(a.port);
  let mutating = false;
  const prepared = await prepare(owner);
  if (at === 'start' && withInput) a.report();
  hooks.at = (name) => {
    if (name === at && withInput) a.report();
  };
  try {
    const result = await prepared.commit(
      task,
      async () => {},
      () => {},
      () => {
        mutating = true;
      },
      cut,
    );
    return { result, cut, mutating, a };
  } catch (error) {
    return { error, cut, mutating, a };
  } finally {
    hooks.at = undefined;
    cut.stop();
    prepared.dispose();
  }
}
const rows = (c: Census) => ['content', 'heads', 'outbound'].map((n) => c[n]!.keys.length);
/** Everything stored except the counter. */
const besidesCounter = (c: Census) =>
  JSON.stringify(
    CONTENT_STORES.map((n) =>
      c[n]!.keys.flatMap((k, i) => (k === 'counter' ? [] : [[k, c[n]!.values[i]]])),
    ),
    (_k, v) => (v instanceof Uint8Array ? Array.from(v) : v),
  );

const BEFORE_RESERVE = [
  'start',
  'retentionFinalAuthority',
  'retentionPlanCopy',
  'retentionEvidenceCopy',
  'retentionReservePrepare',
  'retentionReserveAuthority',
  'retentionReserveCensus',
  'retentionReserveCompare',
];
const AFTER_RESERVE = [
  'retentionReserveWrites',
  'retentionReserveExchange',
  'retentionExpectedCopy',
  'retentionSeal',
  'retentionReplaceAuthority',
  'retentionReplaceCensus',
  'retentionReplaceCompare',
];
const FROM_SWITCH = [
  'retentionReplaceWrites',
  'retentionReplaceExchange',
  'retentionAdapterCleanup',
  'retentionAdapter',
  'retentionReadback',
  'retentionReadbackCompare',
  'retentionReload',
  'retentionReplay',
  'retentionEndAuthority',
  'retentionCleanup',
];

it.each(BEFORE_RESERVE)(
  'input reported at %s ends the attempt with nothing stored; a later attempt completes',
  async (at) => {
    const s = await store(),
      before = await s.census();
    const cut = await attempt(s.owner, at);
    expect(cut.error).toBeInstanceOf(MaintenanceInterrupted);
    expect(cut.cut.owns(cut.error)).toBe(true);
    expect(cut.mutating).toBe(false);
    expect(reductionFailureCloses(cut.mutating, cut.error, cut.cut)).toBe(false);
    expect(await s.census()).toEqual(before);
    // The watcher stopped listening; a late report cannot cut anything.
    expect(cut.a.listening()).toBe(0);
    expect(() => cut.cut.check()).not.toThrow();
    const next = await attempt(s.owner, undefined);
    expect(next.result).toMatchObject({ kind: 'removed' });
    expect(s.counter(await s.census()).baseline?.journalEra).toBeDefined();
  },
);

it('aborts outstanding replacement reads on input before materializing the final census', async () => {
  const s = await store(),
    before = await s.census(),
    prepared = await prepare(s.owner);
  const a = activity(),
    cut = watchReductionInput(a.port),
    steps: string[] = [];
  hooks.at = (name) => {
    steps.push(name);
  };
  // Trigger on the first actual request, guaranteeing it is outstanding before input.
  const get = IDBObjectStore.prototype.getAll;
  const spy = vi.spyOn(IDBObjectStore.prototype, 'getAll').mockImplementation(function (
    this: IDBObjectStore,
    ...args
  ) {
    const request = get.apply(this, args);
    if (steps.includes('retentionReplaceAuthority')) queueMicrotask(a.report);
    return request;
  });
  try {
    const failure = await prepared
      .commit(
        task,
        async () => {},
        () => {},
        () => {},
        cut,
      )
      .then(
        () => undefined,
        (cause) => cause,
      );
    expect(cut.owns(failure)).toBe(true);
    expect(steps).not.toContain('retentionReplaceCensus');
    expect(steps).not.toContain('retentionReplaceWrites');
    const after = await s.census();
    expect(besidesCounter(after)).toBe(besidesCounter(before));
    expect(s.counter(after).next_seq).toBeGreaterThan(s.counter(before).next_seq);
    expect(s.counter(after).v).toBe(s.counter(before).v);
  } finally {
    spy.mockRestore();
    hooks.at = undefined;
    cut.stop();
    prepared.dispose();
  }
});

it.each(AFTER_RESERVE)(
  'input reported at %s ends the attempt before the switch: the reserved range is burned, the old era stays',
  async (at) => {
    const s = await store(),
      before = await s.census(),
      old = s.counter(before);
    const cut = await attempt(s.owner, at);
    expect(cut.error).toBeInstanceOf(MaintenanceInterrupted);
    expect(cut.cut.owns(cut.error)).toBe(true);
    // Past the first durable write, yet known: the session stays open.
    expect(cut.mutating).toBe(true);
    expect(reductionFailureCloses(cut.mutating, cut.error, cut.cut)).toBe(false);
    const after = await s.census(),
      burned = s.counter(after);
    expect(burned.v).toBe(old.v);
    expect(burned.baseline).toEqual(old.baseline);
    const k = burned.next_seq - old.next_seq;
    expect(k).toBeGreaterThan(0);
    expect(burned.reserved['1']! - old.reserved['1']!).toBe(k);
    expect(rows(after)).toEqual(rows(before));
    expect(besidesCounter(after)).toBe(besidesCounter(before));
    const next = await attempt(s.owner, undefined);
    expect(next.result).toMatchObject({ kind: 'removed' });
    const reduced = s.counter(await s.census());
    expect(reduced.baseline?.firstSequence).toBe(burned.next_seq);
    expect(reduced.baseline?.chunks).toBe(k);
  },
);

it.each(FROM_SWITCH)(
  'input reported at %s, from the switch on, does not cut: the commit completes as before',
  async (at) => {
    const s = await store();
    const run = await attempt(s.owner, at);
    expect(run.cut.input.aborted).toBe(false);
    expect(run.error).toBeUndefined();
    expect(run.result).toMatchObject({ kind: 'removed' });
    const after = await s.census();
    expect(s.counter(after).baseline?.journalEra).toBeDefined();
    expect(rows(after)).toEqual([0, 0, 0]);
    expect(run.a.listening()).toBe(0);
  },
);

it('a lost report changes nothing: the commit runs to its end', async () => {
  const s = await store();
  const run = await attempt(s.owner, 'retentionReserveCensus', false);
  expect(run.result).toMatchObject({ kind: 'removed' });
});

it('the watcher answers only to input kinds, and owns only the error it raised', () => {
  for (const kind of ['keydown', 'beforeinput', 'pointerdown']) {
    const a = activity(),
      cut = watchReductionInput(a.port);
    a.report(kind);
    expect(() => cut.check()).toThrow(MaintenanceInterrupted);
    expect(a.listening()).toBe(0);
  }
  const a = activity(),
    cut = watchReductionInput(a.port);
  a.report('visibilitychange');
  expect(() => cut.check()).not.toThrow();
  // Neither a foreign interruption nor any other failure is a cut: past the first write they
  // still close the session, input reported or not.
  a.report();
  expect(cut.owns(new MaintenanceInterrupted())).toBe(false);
  expect(reductionFailureCloses(true, new MaintenanceInterrupted(), cut)).toBe(true);
  expect(reductionFailureCloses(true, Error('integrity'), cut)).toBe(true);
  expect(reductionFailureCloses(false, Error('integrity'), cut)).toBe(false);
  // Input reported before the last point is honoured there.
  expect(() => cut.last()).toThrow(MaintenanceInterrupted);
  expect(a.listening()).toBe(0);
  // After the last point, a report is ignored and nothing is raised.
  const b = activity(),
    late = watchReductionInput(b.port);
  late.last();
  expect(b.listening()).toBe(0);
  b.report();
  expect(() => late.check()).not.toThrow();
  expect(() => late.last()).not.toThrow();
});

it('a failure inside the switch with input reported is not a cut and closes as before', async () => {
  const s = await store(),
    before = s.counter(await s.census());
  const a = activity(),
    cut = watchReductionInput(a.port);
  let mutating = false;
  const prepared = await prepare(s.owner);
  // A report too late for the last point, inside the switch, then the switch's own transaction
  // fails (as on a crash mid-exchange).
  hooks.at = (name) => {
    if (name === 'retentionReplaceCensus') {
      a.report();
      throw Error('exchange failed');
    }
  };
  const error = await prepared
    .commit(
      task,
      async () => {},
      () => {},
      () => {
        mutating = true;
      },
      cut,
    )
    .catch((e: unknown) => e);
  hooks.at = undefined;
  prepared.dispose();
  expect(cut.owns(error)).toBe(false);
  expect(reductionFailureCloses(mutating, error, cut)).toBe(true);
  // The aborted exchange left the old era: a cold owner reduces normally, as today.
  s.owner.dispose();
  const cold = s.makeOwner();
  await cold.initialize(task);
  expect(s.counter(await s.census()).baseline).toEqual(before.baseline);
  expect((await attempt(cold, undefined)).result).toMatchObject({ kind: 'removed' });
});

it('repeated cuts after the reserve burn only the same few invocations each, store nothing, and the open owner still completes', async () => {
  const s = await store(),
    first = await s.census();
  let last = s.counter(first),
    k = 0;
  for (let i = 0; i < 12; i++) {
    const cut = await attempt(s.owner, 'retentionReserveExchange');
    expect(cut.cut.owns(cut.error)).toBe(true);
    const now = await s.census(),
      c = s.counter(now);
    const step = c.next_seq - last.next_seq;
    if (i === 0) k = step;
    expect(step).toBe(k);
    expect(c.reserved['1']! - last.reserved['1']!).toBe(k);
    expect(besidesCounter(now)).toBe(besidesCounter(first));
    last = c;
  }
  expect(k).toBeGreaterThan(0);
  const done = await attempt(s.owner, undefined);
  expect(done.result).toMatchObject({ kind: 'removed' });
  expect(s.counter(await s.census()).baseline?.firstSequence).toBe(last.next_seq);
});

it.each(['retentionReserveCensus', 'retentionReserveExchange'])(
  'a crash right after a cut at %s reopens unreduced and reduces normally',
  async (at) => {
    const s = await store(),
      before = s.counter(await s.census());
    const cut = await attempt(s.owner, at);
    expect(cut.cut.owns(cut.error)).toBe(true);
    s.owner.dispose();
    const cold = s.makeOwner();
    await cold.initialize(task);
    expect(s.counter(await s.census()).baseline).toEqual(before.baseline);
    expect((await attempt(cold, undefined)).result).toMatchObject({ kind: 'removed' });
  },
);

it('a cut is a skipped attempt that the scheduler retries by its own clocks, however many times', async () => {
  vi.useFakeTimers();
  vi.setSystemTime(0);
  const root = new AbortController(),
    a = activity();
  const CUTS = 25;
  let calls = 0,
    flights = 0;
  // The fenced flight as the Worker queue runs it, reduced to its contract: one operation, one
  // empty handoff. The commit reports a cut while input keeps arriving, then completes.
  const enqueue: OwnedReceiveQueue = async (bytes, operation) => {
    flights++;
    let promoted = 0;
    const value = await operation(bytes, () => promoted++);
    expect(promoted).toBe(1);
    return value;
  };
  const run = createAutomaticLocalRetention({
    signal: root.signal,
    observe: () => ({ ready: true, synchronized: true, hint: { revision: 0, records: MIN } }),
    remove: () =>
      fencedReductionCommit(enqueue, a.port, async (cut) => {
        if (calls++ < CUTS) {
          a.report();
          cut.check();
        }
        return { kind: 'removed' as const, revision: 1, removed: MIN };
      }),
  });
  // As accountReceive.ts wires it: the same reported input wakes the scheduler.
  const stop = a.port.onDocument('keydown', run.wake, true);
  run.wake();
  await vi.advanceTimersByTimeAsync(QUIET);
  for (let i = 1; i < CUTS; i++) {
    expect(run.diagnostics).toMatchObject({ attempts: i, interruptions: i });
    expect(run.status.phase).not.toBe('halted');
    expect(run.status.reason).toBe('activity-or-journal');
    await vi.advanceTimersByTimeAsync(RETRY - 1);
    expect(run.diagnostics).toMatchObject({ attempts: i });
    await vi.advanceTimersByTimeAsync(1);
  }
  await vi.advanceTimersByTimeAsync(RETRY);
  expect(run.diagnostics).toMatchObject({
    attempts: CUTS + 1,
    interruptions: CUTS,
    completions: 1,
  });
  expect(run.status.phase).not.toBe('halted');
  expect(flights).toBe(CUTS + 1);
  expect(a.listening()).toBe(1); // only the scheduler's own listener remains
  stop();
  run.dispose();
  root.abort();
  expect(a.report()).toBe(0); // A real key reaches none of the retired listeners.
});

it('phase 586, at review: writing saved by the same open owner after a cut past the reserve takes sequence numbers above the burned range, and the store still reduces and reopens', async () => {
  const s = await store(),
    old = s.counter(await s.census());
  const cut = await attempt(s.owner, 'retentionReserveExchange');
  expect(cut.cut.owns(cut.error)).toBe(true);
  const before = await s.census(),
    burned = s.counter(before);
  expect(burned.next_seq).toBeGreaterThan(old.next_seq);
  // The key that cut the attempt is then saved, in the session the cut left open.
  const row = (s.f.rows as OpenedRecord[]).find(
    (r) => r.kind !== 'heads' && r.kind !== 'outbound',
  )!;
  await s.owner.append(task, [row]);
  const after = await s.census();
  const added = ['content', 'heads', 'outbound'].flatMap((n) =>
    after[n]!.keys.filter((k) => !before[n]!.keys.includes(k)),
  );
  expect(added.length).toBeGreaterThan(0);
  for (const key of added) expect(key as number).toBeGreaterThanOrEqual(burned.next_seq);
  expect(s.counter(after).next_seq).toBeGreaterThan(burned.next_seq);
  // The same owner then reduces with the new row in place, and a cold owner opens the result.
  expect((await attempt(s.owner, undefined)).result).toMatchObject({ kind: 'removed' });
  s.owner.dispose();
  const cold = s.makeOwner();
  await cold.initialize(task);
  expect(s.counter(await s.census()).baseline?.journalEra).toBeDefined();
});

it('phase 586, at review: the owner gives the fenced commit the watcher, passes it to the storage steps, and keeps the session open only for the watcher’s own cut (source text)', () => {
  // The owner's wiring runs only inside a native owner, which no unit test drives; the browser gate
  // ran it once. This pins its text and nothing more.
  const owner = readFileSync(new URL('../src/crdt/accountReceive.ts', import.meta.url), 'utf8');
  expect(
    /fencedReductionCommit\(enqueue, pageRuntimePorts\.activity, \(cut\) =>\s+prepared\.commit\(cut\),\s+\)/.test(
      owner,
    ),
  ).toBe(true);
  expect(owner.match(/fencedReductionCommit\(/g)).toHaveLength(1);
  // The commit consults the watcher before its first check and again before the storage steps,
  expect(
    /commit: \(cut\?: ReductionInputCut\) =>\s+runBaselineShadow\(async \(task, _owner, _route, checkJournal\) => \{\s+cut\?\.check\(\);\s+prepared\.check\(\);\s+const refused = await retentionReady\(task\);\s+if \(refused\) return refused;\s+cut\?\.check\(\);/.test(
      owner,
    ),
  ).toBe(true);
  // hands it to them,
  expect(/\(\) => \{\s+mutating = true;\s+\},\s+cut,\s+\);/.test(owner)).toBe(true);
  // and after the first write closes the session for every failure but the watcher's own cut.
  expect(
    /if \(reductionFailureCloses\(mutating, cause, cut\)\) void carrier\.close\(\)\.catch\(\(\) => \{\}\);/.test(
      owner,
    ),
  ).toBe(true);
  expect(owner).not.toMatch(/if \(mutating\) void carrier\.close\(\)/);
});
