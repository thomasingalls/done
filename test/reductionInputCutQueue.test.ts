// @vitest-environment node
/** Phase 586 on the real queue: the real Window admission, journal fence and Window/Worker
 * workspace queues over a real channel, with the real reduction commit (real content owner, fake
 * IndexedDB) running inside the fenced flight. A key typed before the era switch shows once the
 * cut unwinds, with the switch not done; a key typed from the switch on shows only after it. */
import { afterEach, expect, it, vi } from 'vitest';
import { fixture, cleanupMirrorFixtures } from './fixtures/accountMirror';
import { preparationOwnerFixture } from './local-baseline/preparation-owner-fixture';
import { task as storeTask } from './local-baseline/one-shot-fixture';
import { createWorkerWorkspaceQueues } from '../src/crdt/workerWorkspaceQueues';
import { createWindowWorkspaceQueues } from '../src/crdt/windowWorkspaceQueues';
import { createWorkerChannel } from '../src/crdt/workerChannel';
import { createAcknowledgedReceiveFinish } from '../src/crdt/acknowledgedReceive';
import { fencedReductionCommit } from '../src/crdt/reductionInputCut';
import type { PreparedReceiveFinish } from '../src/crdt/admissionQueue';
import type { AccountMirrorContext } from '../src/crdt/accountMirrorMaterial';
import type { SessionTask } from '../src/crdt/writeSession';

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
const cleanup: (() => Promise<void> | void)[] = [];
const storeCleanup: (() => void)[] = [];
afterEach(async () => {
  hooks.at = undefined;
  for (const stop of cleanup.splice(0)) await stop();
  storeCleanup.splice(0).forEach((f) => f());
  await cleanupMirrorFixtures();
  vi.unstubAllEnvs();
});
const sel = (at = 0) => ({ ranges: [{ anchor: at, head: at }], main: 0 });
const turn = () => new Promise<void>((r) => setTimeout(r, 0));

/** The workerWorkspaceQueues.test.ts wiring, kept to the fenced flight. */
async function connected() {
  const f = await fixture(),
    controller = await f.openController();
  await controller.workspace.whenDurable();
  await turn();
  const events: string[] = [],
    pair = new MessageChannel();
  let queues!: ReturnType<typeof createWorkerWorkspaceQueues>,
    windowQueues!: ReturnType<typeof createWindowWorkspaceQueues>,
    failed = 0;
  const current = () => f.cohort.write(() => {});
  const task: SessionTask = {
    signal: f.cohort.signal,
    step: (effect) => {
      current();
      return effect();
    },
    wait: async (start) => {
      current();
      const result = await start();
      current();
      return result;
    },
  };
  const finish = () => {
    const acknowledged = createAcknowledgedReceiveFinish<AccountMirrorContext>(
      async (work) => {
        await work(task, async () => {
          const { incarnation: _, ...context } = f.opening();
          return context;
        });
      },
      async () => current(),
      current,
      () => events.push('acknowledged'),
      () => failed++,
      { dispose: (c) => c.key.fill(0) },
    );
    const result: PreparedReceiveFinish = async (apply) => apply();
    result.acknowledged = acknowledged;
    result.acknowledgedWithContext = acknowledged.withContext;
    return result;
  };
  const windowChannel = createWorkerChannel(
    pair.port1,
    f.cohort.ticket.incarnation,
    {
      workspaceFence: (input) => {
        events.push('fence');
        return windowQueues.workspaceFence(input);
      },
      workspaceContext: (input) => {
        events.push('key-switch');
        return windowQueues.workspaceContext(input);
      },
    },
    () => {},
  );
  const workerChannel = createWorkerChannel(
    pair.port2,
    f.cohort.ticket.incarnation,
    {
      workspaceFrames: (input) => queues.methods.workspaceFrames(input),
      workspaceCommit: (input) => queues.methods.workspaceCommit(input),
    },
    () => {},
  );
  queues = createWorkerWorkspaceQueues({
    channel: workerChannel,
    signal: f.cohort.signal,
    live: current,
    failed: () => {
      failed++;
      void f.cohort.close().catch(() => {});
    },
    incarnation: f.cohort.ticket.incarnation,
    preparedPromotion: finish,
    withFence: async (_id, work) => work(),
  });
  windowQueues = createWindowWorkspaceQueues(controller, f.cohort, windowChannel);
  cleanup.push(async () => {
    windowChannel.close();
    workerChannel.close();
    await queues.close();
  });
  return { ...f, controller, queues, events, failed: () => failed };
}
/** The Worker's activity target, as the page forwards keys to it. */
function activity() {
  const target = new EventTarget();
  return {
    port: {
      onDocument(kind: string, listener: () => void, capture?: boolean) {
        target.addEventListener(kind, listener, capture);
        return () => target.removeEventListener(kind, listener, capture);
      },
    },
    report: () => target.dispatchEvent(new Event('keydown')),
  };
}

async function run(typeAt: string) {
  const s = await preparationOwnerFixture(storeCleanup);
  const owner = s.makeOwner();
  await owner.initialize(storeTask);
  const q = await connected();
  const prepared = await owner.prepareHistoryRemoval(
    storeTask,
    async () => {},
    () => {},
    0,
    () => {},
  );
  if (prepared.kind !== 'prepared-removal') throw Error(prepared.kind);
  const a = activity(),
    order: string[] = [],
    field = q.controller.workspace.text({ kind: 'master' });
  let ticket: ReturnType<typeof field.input> | undefined, shownWhileFenced: string | undefined;
  hooks.at = (name) => {
    if (name === 'retentionReplaceExchange') order.push('switched');
    if (name !== typeAt || ticket) return;
    // The key: the page forwards its keydown and queues the edit behind the fenced head.
    a.report();
    ticket = field.input({ name: 'insert', text: 'k' }, sel());
    shownWhileFenced = field.read().text;
    order.push('typed');
    void ticket.accepted.then(() => order.push('shown'));
  };
  const outcome = await fencedReductionCommit(q.queues.enqueue, a.port, (cut) =>
    prepared.commit(
      storeTask,
      async () => {},
      () => {},
      () => {},
      cut,
    ),
  );
  hooks.at = undefined;
  prepared.dispose();
  await ticket!.accepted;
  return { outcome, order, shownWhileFenced, text: field.read().text, q, field };
}

it.each(['retentionPreflightRead', 'retentionReserveExchange', 'retentionReplaceAuthority'])(
  'a key typed at %s ends the attempt: the fence ends, the key shows, nothing switched',
  async (at) => {
    const r = await run(at);
    expect(r.outcome).toEqual({ kind: 'skipped', reason: 'activity-or-journal' });
    expect(r.shownWhileFenced).toBe('');
    expect(r.order).toEqual(['typed', 'shown']);
    expect(r.text).toBe('k');
    // The fence was released through the normal end of the flight: one context copy, the same key.
    expect(r.q.events).toEqual(['fence', 'key-switch', 'acknowledged']);
    expect(r.q.failed()).toBe(0);
    expect(r.q.controller.workspace.status).toMatchObject({ state: 'active', pendingItems: 0 });
    // The queue is free for the next flight.
    expect(
      await r.q.queues.enqueue(Uint8Array.of(1), async (_b, promote) => (promote([]), 1)),
    ).toBe(1);
  },
);

it.each(['retentionReplaceCensus', 'retentionReload', 'retentionEndAuthority'])(
  'a key typed at %s, from the switch on, waits for the whole commit and then shows',
  async (at) => {
    const r = await run(at);
    expect(r.outcome).toMatchObject({ kind: 'removed' });
    expect(r.shownWhileFenced).toBe('');
    expect(r.order.indexOf('switched')).toBeGreaterThanOrEqual(0);
    expect(r.order.indexOf('shown')).toBeGreaterThan(r.order.indexOf('switched'));
    expect(r.order.indexOf('shown')).toBeGreaterThan(r.order.indexOf('typed'));
    expect(r.text).toBe('k');
    expect(r.q.events).toEqual(['fence', 'key-switch', 'acknowledged']);
    expect(r.q.failed()).toBe(0);
  },
);
