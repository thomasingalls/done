// @vitest-environment node
// Phase 569: the history command's storage work is a few short, self-contained steps around work
// that needs no storage. These cases drive the real orchestrator (`runHistoryCommand`, as the
// native owner drives it) with its real timeline check, transports, cold replay, checkpoint work
// and `runHistoryMaintenance`, on a real single-device account with signed service pages. Only
// the storage operations are fakes, and each refuses to run outside a step of its own.
// Phase 571: Create no longer reads this device's own writing. The fake storage still offers that
// read (`local`, as the storage of 0976dd619 did), holding an edit the service never accepted, so
// that a command which still read it would show it.
// Phase 575: the command runs beside sync. The cases at the end drive the production composition
// (`createHistoryCoordination`, as accountReceive.ts composes it) on a queue with accountCapture's
// `run` semantics; the cases before them still drive the runner with direct steps.
import { afterEach, expect, it, vi } from 'vitest';
import { readFileSync } from 'node:fs';
import {
  copyHistorySource,
  eraseHistorySource,
  keptFrom,
  runHistoryCommand,
  type HeldHistorySource,
  type HistoryCommandSteps,
  type HistoryCommandStorage,
  type HistoryCustodyOwner,
} from '../src/crdt/historyCommand';
import { readHistorySource } from '../src/crdt/historySource';
import { openHistoryCheckpoint } from '../src/crdt/historyCheckpoint';
// The released build's producer, frozen in test code: it merged this device's own writing.
import { createHistoryCheckpoint as releaseCreateHistoryCheckpoint } from './account-history/release-checkpoint';
import { createContentCheckpoint } from '../src/crdt/contentCheckpoint';
import { Y, genesisCoverage, genesisCoverageParts, sameDocState, type YDoc } from '../src/crdt/yjs';
import { verifyCheckpointTimeline } from '../account-protocol/checkpointTimeline';
import { historyMembership } from '../account-protocol/admissionHistory';
import { membershipState } from '../account-protocol/membership';
import { verifyMembershipChain } from '../account-protocol/membershipLocator';
import {
  historyCatalogMessage,
  historyCheckpointPageMessage,
  historyExchangeHash,
} from '../account-protocol/historyExchange';
import {
  historyCheckpointHash,
  type HistoryCheckpoint,
  type HistoryCheckpointAdmission,
} from '../account-protocol/historyCheckpoint';
import {
  parseHistoryMaintenanceProgress,
  type HistoryMaintenanceCommand,
  type HistoryMaintenanceProgress,
} from '../src/account/historyMaintenance';
import { HistoryAccountMoved, HistoryRefusal } from '../src/account/historyFailure';
import { HistoryTransportUnavailable } from '../src/account/historyHttp';
import { createHistoryCoordination, type HistoryOwnerPorts } from '../src/crdt/historyBesideSync';
import { createAutomaticServiceHistory } from '../src/account/automaticHistoryMaintenance';
import {
  BackgroundHeldBack,
  NetworkThrottled,
  type BackgroundAccess,
  type ScopedAccess,
} from '../src/account/scopedTransport';
import { RequestAllowance } from '../src/account/requestPacing';
import { trackHistoryCommand, type HistoryCommandEvent } from '../src/crdt/historyCommandProgress';
import { namedHistoryFailure } from '../src/account/historyFailure';
// @ts-expect-error Shared real-protocol JavaScript fixture.
import { sourceFixture } from './account-membership/replacement-source-fixture.mjs';
// @ts-expect-error Shared real-protocol JavaScript fixture.
import { signed, hash } from './account-membership/fixtures.mjs';

const ZERO = '00'.repeat(32);
const clean: (() => void)[] = [];
afterEach(() => {
  clean.splice(0).forEach((f) => f());
  vi.restoreAllMocks();
  vi.unstubAllEnvs();
});
const json = (v: unknown) => new Uint8Array(Buffer.from(JSON.stringify(v)));
const hexOf = (v: Uint8Array) => Buffer.from(v).toString('hex');
/** Every wait here has a deadline and fails loudly when it passes. */
function within<T>(promise: Promise<T>, ms: number, what: string): Promise<T> {
  let timer: ReturnType<typeof setTimeout> | undefined;
  return Promise.race([
    promise,
    new Promise<never>((_, reject) => {
      timer = setTimeout(() => reject(Error(`${what} (no answer within ${ms} ms)`)), ms);
    }),
  ]).finally(() => clearTimeout(timer));
}
function deferred() {
  let resolve!: () => void;
  const promise = new Promise<void>((r) => (resolve = r));
  return { promise, resolve };
}
/** A FIFO queue with the semantics of accountCapture's `run`: each task starts once the one before
 * it has settled, and a failure does not stop the queue. */
function fifo() {
  let tail: Promise<unknown> = Promise.resolve();
  const order: string[] = [];
  // Phase 575: which task holds the queue now, and who is told when a task is queued.
  const state = { current: null as string | null, queued: [] as ((label: string) => void)[] };
  return {
    order,
    get current() {
      return state.current;
    },
    onQueued(listener: (label: string) => void) {
      state.queued.push(listener);
    },
    run<T>(label: string, operation: () => Promise<T>): Promise<T> {
      const previous = tail;
      const result = (async () => {
        await previous;
        order.push(label);
        state.current = label;
        try {
          return await operation();
        } finally {
          state.current = null;
        }
      })();
      tail = result.then(
        () => {},
        () => {},
      );
      for (const listener of [...state.queued]) listener(label);
      return result;
    },
  };
}

// Phase 575: a task of the production composition is a 'step' of either kind; its writes are
// checked by the refresh that must follow them (`besideSync` below).
type Task = { live: boolean; kind: 'read' | 'write' | 'step'; ops: string[] };

/** A real single-device account (early membership) with `positions` accepted edits by its one
 * device, a signed history service, a signed delivery reader and fake custody storage. */
async function account(positions: number) {
  const client = {
    Y,
    genesisCoverage,
    genesisCoverageParts,
    createContentCheckpoint,
    verifyMembershipChain,
    historyMembership,
  };
  const f = await sourceFixture({ client });
  clean.push(() => f.cleanup());
  const base = f.input.authority.base,
    binding = f.input.checkpoint.binding,
    producer: string = f.input.producer,
    key1: Uint8Array<ArrayBuffer> = f.input.keys.get(1),
    timeline = await verifyCheckpointTimeline(base, null, null),
    authority = historyMembership(timeline.history),
    p = membershipState(authority);
  // The genesis baseline, then `positions` accepted edits from this device.
  const genesis = await readHistorySource({
    base,
    proofs: null,
    binding,
    producer,
    keys: new Map([[1, key1]]),
    heads: [...p.heads],
    sources: [],
    previous: null,
    lifetime: { assertCurrent() {} },
    sign: async (b) => signed(f.x.f.keys.existing, b),
    read: async () => {
      throw Error('No suffix');
    },
    exchange: async () => {
      throw Error('No source');
    },
  });
  const expected = new Y.Doc({ gc: false });
  clean.push(() => expected.destroy());
  Y.applyUpdate(expected, Y.encodeStateAsUpdate(genesis));
  genesis.destroy();
  expected.clientID = 9001;
  const rows: { envelope: Uint8Array; proof: Uint8Array; link: string }[] = [];
  for (let i = 1; i <= positions; i++) {
    const before = Y.encodeStateVector(expected);
    expected.getText('master').insert(expected.getText('master').length, ` ${i};`);
    rows.push(
      f.entry(
        producer,
        f.x.f.keys.existing,
        Y.encodeStateAsUpdate(expected, before),
        (i % 250) + 3,
        {
          epoch: 1,
          position: i,
          previous: rows.at(-1)?.link ?? ZERO,
        },
      ),
    );
  }
  const heads = [{ credentialId: producer, position: positions, link: rows[positions - 1]!.link }];
  const signing = await crypto.subtle.importKey(
    'pkcs8',
    f.x.f.keys.existing.export({ format: 'der', type: 'pkcs8' }),
    'Ed25519',
    false,
    ['sign'],
  );

  // The service: a signed catalog and pages, publish and admit, and the accepted writing.
  const service = {
    sequence: 0,
    latest: ZERO,
    previous: ZERO,
    pending: ZERO,
    records: new Map<
      string,
      { checkpoint: HistoryCheckpoint; admission: HistoryCheckpointAdmission | null }
    >(),
  };
  const catalog = async () => {
    const c = {
      v: 1,
      kind: 'history-checkpoint-catalog',
      workspaceId: p.workspaceId,
      lineageId: p.lineageId,
      sequence: service.sequence,
      latest: service.latest,
      previous: service.previous,
      pending: service.pending,
      signature: ZERO.repeat(2),
    };
    c.signature = signed(f.x.f.f.keys.authority, await historyCatalogMessage(c));
    return c;
  };
  const page = async (
    request: unknown,
    checkpoint: HistoryCheckpoint | null,
    admission: HistoryCheckpointAdmission | null,
  ) => {
    const v = {
      v: 1,
      kind: 'history-checkpoint-page',
      requestHash: await historyExchangeHash(request),
      catalog: await catalog(),
      checkpoint,
      admission,
      heads,
      sources: [],
      source: null,
      signature: ZERO.repeat(2),
    };
    v.signature = signed(f.x.f.f.keys.authority, await historyCheckpointPageMessage(v));
    return v;
  };
  const exchange = async (r: { action: string; payload: unknown }) => {
    if (r.action === 'read') {
      const at =
        r.payload === 'latest'
          ? service.latest
          : r.payload === 'previous'
            ? service.previous
            : r.payload === 'pending'
              ? service.pending
              : ZERO;
      const held = service.records.get(at);
      return page(
        r,
        held?.checkpoint ?? null,
        r.payload === 'pending' ? null : (held?.admission ?? null),
      );
    }
    if (r.action === 'publish') {
      const cp = r.payload as HistoryCheckpoint,
        h = await historyCheckpointHash(cp);
      // Phase 575: a retry of a publish the service already admitted answers with the admission.
      const admitted = service.records.get(h)?.admission;
      if (admitted) return page(r, cp, admitted);
      service.pending = h;
      service.records.set(h, { checkpoint: cp, admission: null });
      return page(r, cp, null);
    }
    if (r.action === 'admit') {
      const a = r.payload as HistoryCheckpointAdmission,
        held = service.records.get(a.checkpointHash)!;
      // Phase 575: a retry of an admission the service already committed answers with it.
      if (held.admission) return page(r, held.checkpoint, held.admission);
      expect(a.checkpointHash).toBe(service.pending);
      held.admission = a;
      service.previous = service.latest;
      service.latest = a.checkpointHash;
      service.pending = ZERO;
      service.sequence++;
      return page(r, held.checkpoint, a);
    }
    if (r.action === 'discard') {
      // Phase 571: the producer cancels its own pending proposal.
      expect(r.payload).toBe(service.pending);
      service.records.delete(service.pending);
      service.pending = ZERO;
      return page(r, null, null);
    }
    throw Error('Unexpected history action ' + r.action);
  };
  const requests: string[] = [];
  // Phase 575: told of each request as it is sent; told of each history action once the service
  // has applied it; and one action whose reply is lost after the service applied it.
  let onRequest: ((label: string) => void) | null = null,
    afterExchange: ((action: string) => void) | null = null,
    loseReply: string | null = null,
    exchangeGate: { action: string; promise: Promise<void>; reached: () => void } | null = null;
  // Phase 578: told of each request's signed expiry and nonce as it is sent; and a refusal for
  // capacity (what the background transport throws at once) for requests it picks.
  let onSent: ((label: string, signed: { nonce: string; expires: number }) => void) | null = null,
    throttle: ((label: string) => boolean) | null = null;
  // At phase 578's review: the request bytes of each replay read refused for capacity, as the
  // command handed them over (the same array, not a copy).
  const refusedReads: Uint8Array[] = [];
  let readGate: { promise: Promise<void>; reached: () => void } | null = null,
    readFails = false,
    onRead: (() => void) | null = null,
    opsAtFault = -1;
  const access: ScopedAccess = {
    kind: 'scoped-account',
    pin: base.pin,
    fetch: async (path: string, init: RequestInit) => {
      const signal = init.signal!;
      if (path === '/account/history/v1/checkpoint') {
        const r = JSON.parse(String(init.body));
        requests.push(r.action + (r.action === 'read' ? ':' + r.payload : ''));
        onRequest?.(requests.at(-1)!);
        onSent?.(requests.at(-1)!, { nonce: r.nonce, expires: r.expiresAt });
        if (throttle?.(requests.at(-1)!)) throw new NetworkThrottled();
        const gate = exchangeGate;
        if (gate && gate.action === r.action) {
          exchangeGate = null;
          gate.reached();
          await new Promise<void>((resolve, reject) => {
            void gate.promise.then(resolve);
            signal.addEventListener('abort', () => reject(signal.reason), { once: true });
          });
        }
        const reply = await exchange(r);
        afterExchange?.(r.action);
        if (loseReply === r.action) {
          loseReply = null;
          throw new TypeError('The reply was lost after the service applied the request');
        }
        const body = JSON.stringify({ ok: true, page: reply });
        return new Response(body, {
          status: 200,
          headers: { 'content-type': 'application/json' },
        });
      }
      expect(path).toBe('/account/delivery/read-v2');
      const request = init.body as Uint8Array,
        r = JSON.parse(Buffer.from(request).toString());
      requests.push('read-v2');
      onRequest?.('read-v2');
      onSent?.('read-v2', { nonce: r[12], expires: r[13] });
      if (throttle?.('read-v2')) {
        refusedReads.push(request);
        throw new NetworkThrottled();
      }
      onRead?.();
      const gate = readGate;
      if (gate) {
        readGate = null;
        gate.reached();
        await new Promise<void>((resolve, reject) => {
          void gate.promise.then(resolve);
          signal.addEventListener('abort', () => reject(signal.reason), { once: true });
        });
      }
      if (readFails) return new Response(null, { status: 503 });
      const selected = rows.slice(r[10], r[10] + r[11]);
      const body = [
        'done/private-read-page/v2',
        2,
        hash(request),
        positions,
        r[10] + selected.length,
        selected.map((e) => [hexOf(e.envelope), hexOf(e.proof)]),
      ];
      return new Response(json([...body, signed(f.x.f.f.keys.acceptance, json(body))]), {
        status: 200,
        headers: { 'content-type': 'application/octet-stream' },
      });
    },
  };

  // Storage: every operation checks that it runs inside a live step of the right kind.
  let saved: HistoryMaintenanceProgress | null = null,
    custodyOwner: HistoryCustodyOwner = { authority, credentialId: producer };
  const ops: string[] = [],
    handed: { keys: Map<number, Uint8Array>; arrays: Uint8Array[]; held: HeldHistorySource }[] = [];
  // What the read of this device's own writing returned at 0976dd619, had a command made it: the
  // accepted writing and one edit the service never accepted (phase 571).
  const UNSENT = ' unsent on this device;';
  const docs: YDoc[] = [];
  // A fault inside a storage operation's own scope after it made its value, as the check an
  // enclosing native scope makes when it ends would be.
  let openScopeFault: Error | null = null;
  let custodyFault: Error | null = null,
    afterSave: ((before: unknown, next: HistoryMaintenanceProgress) => void) | null = null;
  const use = (task: Task, op: string, kind: Task['kind'] = 'read') => {
    if (!task?.live) throw Error(`${op} outside a storage step`);
    if (task.kind !== 'step' && task.kind !== kind) throw Error(`${op} in a ${task.kind} step`);
    task.ops.push(op);
    ops.push(op);
  };
  const storage: HistoryCommandStorage<Task> = {
    // The fakes make their values through the product's own `copyHistorySource` and `keptFrom`, as
    // the native binding does.
    open: (task) =>
      keptFrom<HeldHistorySource>(async (keep) => {
        use(task, 'open');
        // As in the native source, the open source's own key array is erased when its scope ends.
        const own = key1.slice();
        try {
          const held = keep(
            copyHistorySource(
              {
                base,
                proofs: null,
                earlySuccessor: null,
                binding,
                history: timeline.history,
                producer,
                keys: new Map([[1, own]]),
                snapshot: null,
              },
              signing,
            ),
          );
          handed.push({ keys: held.keys, arrays: [...held.keys.values()], held });
          if (openScopeFault) throw openScopeFault;
        } finally {
          own.fill(0);
        }
      }, eraseHistorySource),
    custody: async (task, agree) => {
      use(task, 'custody');
      if (custodyFault) throw custodyFault;
      agree(custodyOwner);
    },
    load: async (task, agree) => {
      use(task, 'load');
      agree(custodyOwner);
      return structuredClone(saved);
    },
    replace: async (task, agree, before, next) => {
      use(task, 'replace', 'write');
      agree(custodyOwner);
      if (JSON.stringify(before) !== JSON.stringify(saved)) throw Error('History custody changed');
      saved = structuredClone(parseHistoryMaintenanceProgress(next));
      afterSave?.(before, next);
      // Phase 575: what custody holds once saved, read back in the same step.
      return structuredClone(saved);
    },
  };
  // Not part of the phase 571 interface: a command that still read this device's own writing would
  // find this edit there, which the service never accepted.
  Object.assign(storage, {
    local: async (task: Task) => {
      use(task, 'local');
      const doc = new Y.Doc({ gc: false });
      docs.push(doc);
      Y.applyUpdate(doc, Y.encodeStateAsUpdate(expected));
      doc.getText('master').insert(doc.getText('master').length, UNSENT);
      return doc;
    },
  });

  /** Steps that each run on a task of their own, valid only while the step runs. */
  let guardFault: Error | null = null,
    stepFault: { op: string; fault: Error } | null = null;
  const steps: Task[] = [];
  const step = async <T>(kind: Task['kind'], work: (task: Task) => Promise<T>) => {
    const task: Task = { live: true, kind, ops: [] };
    steps.push(task);
    try {
      const value = await work(task);
      // A step can still fail after its work returned, as a check made when it ends would.
      if (stepFault && task.ops[0] === stepFault.op) throw stepFault.fault;
      return value;
    } finally {
      task.live = false;
    }
  };
  const control = new AbortController();
  const direct: HistoryCommandSteps<Task> = {
    signal: control.signal,
    guard: () => {
      if (guardFault) throw guardFault;
    },
    read: (work) => step('read', work),
    write: (work) => step('write', work),
  };
  return {
    p,
    authority,
    /** The account's base with its certified successor: a later membership of the same account. */
    chain: f.input.authority as { base: typeof base; successor: unknown; certification: unknown },
    producer,
    access,
    storage,
    direct,
    control,
    requests,
    ops,
    steps,
    handed,
    service,
    saved: () => saved,
    /** Hold the next replay read until `release`; `reached` resolves once it is pending. */
    holdRead() {
      const gate = deferred(),
        reached = deferred();
      readGate = { promise: gate.promise, reached: reached.resolve };
      return { release: gate.resolve, reached: reached.promise };
    },
    failReads() {
      readFails = true;
    },
    /** From the first replay read on, the command may not continue. */
    failGuardOnRead(fault: Error) {
      onRead = () => {
        onRead = null;
        opsAtFault = ops.length;
        guardFault = fault;
      };
    },
    opsAtFault: () => opsAtFault,
    /** The custody step's storage fails with a plain error. */
    failCustody(fault: Error) {
      custodyFault = fault;
    },
    custodyOwnedBy(owner: HistoryCustodyOwner) {
      custodyOwner = owner;
    },
    /** After the first save, custody belongs to `owner`. Returns how many operations ran by then. */
    custodyOwnedAfterFirstSave(owner: HistoryCustodyOwner) {
      let at = -1;
      afterSave = () => {
        afterSave = null;
        at = ops.length;
        custodyOwner = owner;
      };
      return () => at;
    },
    /** Once the last save of a successful Create is done, the command may not continue. */
    failGuardAfterLastSave(fault: Error) {
      afterSave = (before, next) => {
        if (
          (before as HistoryMaintenanceProgress | null)?.attempt?.admission &&
          next.attempt === null
        )
          guardFault = fault;
      };
    },
    /** The step running `op` fails after its storage operation returned. */
    failStepAfter(op: string, fault: Error) {
      stepFault = { op, fault };
    },
    failOpenScope(fault: Error) {
      openScopeFault = fault;
    },
    docs,
    UNSENT,
    expected,
    heads,
    key1,
    sign: async (b: Uint8Array) => signed(f.x.f.keys.existing, b) as string,
    /** Saved progress as an earlier build left it. */
    seed(progress: HistoryMaintenanceProgress) {
      saved = structuredClone(parseHistoryMaintenanceProgress(progress));
    },
    /** Phase 575 hooks: see where they are declared. */
    onRequest(listener: ((label: string) => void) | null) {
      onRequest = listener;
    },
    afterExchange(listener: ((action: string) => void) | null) {
      afterExchange = listener;
    },
    loseReplyTo(action: string) {
      loseReply = action;
    },
    /** Hold the next history exchange of `action` until `release` (or until it is stopped). */
    holdExchange(action: string) {
      const gate = deferred(),
        reached = deferred();
      exchangeGate = { action, promise: gate.promise, reached: reached.resolve };
      return { release: gate.resolve, reached: reached.promise };
    },
    /** Saved progress changed behind the command, as no device writer may. */
    overwriteSaved(progress: HistoryMaintenanceProgress | null) {
      saved = structuredClone(progress);
    },
    /** Phase 578 hooks: see where they are declared. */
    onSent(listener: typeof onSent) {
      onSent = listener;
    },
    throttle(pick: typeof throttle) {
      throttle = pick;
    },
    refusedReads,
    run: (
      command: HistoryMaintenanceCommand,
      steps = direct,
      through: ScopedAccess | BackgroundAccess = access,
    ) => runHistoryCommand(steps, storage, command, through),
  };
}
type Account = Awaited<ReturnType<typeof account>>;

/** Every key array the opening steps handed out is zero, every map is empty and no signing key is
 * held any longer. */
function erased(a: Account) {
  expect(a.handed.length).toBeGreaterThan(0);
  for (const h of a.handed) {
    expect(h.keys.size).toBe(0);
    for (const k of h.arrays) expect(k.every((b) => b === 0)).toBe(true);
    expect(h.held.signing).toBeNull();
  }
}

it('runs Create and Check with every storage operation inside a step of its own, and saves only in write steps', async () => {
  const a = await account(3);
  expect(a.p.certificate.members).toHaveLength(1);
  const status = await within(a.run('create'), 20000, 'create');
  expect(status).toMatchObject({ sequence: 1, pending: 'none' });
  // One device: it prepared, published, verified its own snapshot and admitted it.
  expect(a.requests.filter((r) => r !== 'read-v2')).toEqual([
    'read:latest',
    'read:pending',
    'read:latest',
    'read:pending',
    'publish',
    'read:latest',
    'admit',
  ]);
  for (const op of ['open', 'custody', 'load', 'replace']) expect(a.ops).toContain(op);
  // Phase 571: no step reads this device's own writing.
  expect(a.ops).not.toContain('local');
  // Each step did exactly one storage operation, and every save was a write step.
  for (const s of a.steps) expect(s.ops).toHaveLength(1);
  expect(a.steps.filter((s) => s.kind === 'write').map((s) => s.ops[0])).toEqual(
    a.ops.filter((op) => op === 'replace'),
  );
  expect(a.saved()).toMatchObject({ attempt: null });
  expect((await within(a.run('inspect'), 20000, 'inspect')).sequence).toBe(1);
  erased(a);
});

it('keeps the number of storage steps the same however many pages the replay reads (2,207 positions)', async () => {
  const counts = [];
  for (const positions of [3, 2207]) {
    const a = await account(positions);
    await within(a.run('create'), 120000, 'create at ' + positions);
    counts.push({
      positions,
      steps: a.steps.length,
      reads: a.requests.filter((r) => r === 'read-v2').length,
    });
  }
  // Two replays (preparing, then admitting its own snapshot) of 8 positions per page.
  expect(counts.map((c) => c.reads)).toEqual([2, 2 * Math.ceil(2207 / 8)]);
  expect(counts[1]!.steps).toBe(counts[0]!.steps);
}, 180000);

it('erases every key copy and drops the signing key after success, a refusal, a thrown error and an abort mid-replay', async () => {
  const ok = await account(3);
  await within(ok.run('create'), 20000, 'create');
  erased(ok);

  // A refusal after the replay used the keys: the service has no accepted writing to give.
  const refused = await account(3);
  refused.failReads();
  const refusal = await within(
    refused.run('create').then(
      () => null,
      (e: unknown) => e,
    ),
    20000,
    'refused create',
  );
  expect(refusal).toBeInstanceOf(HistoryRefusal);
  expect((refusal as HistoryRefusal).message).toBe(
    'Accepted writing is unavailable. Retry history maintenance when connected.',
  );
  erased(refused);

  // A plain error from a storage step (phase 571: the custody step; the own-writing step is gone).
  const thrown = await account(3);
  thrown.failCustody(Error('Custody unreadable'));
  await expect(within(thrown.run('create'), 20000, 'thrown create')).rejects.toThrow(
    'Custody unreadable',
  );
  expect(thrown.ops).toEqual(['open', 'custody']);
  erased(thrown);

  // The command is stopped while a replay read is pending.
  const aborted = await account(3);
  const held = aborted.holdRead();
  const run = aborted.run('create').then(
    () => null,
    (e: unknown) => e,
  );
  await within(held.reached, 20000, 'the replay never read');
  aborted.control.abort(Error('Stopped'));
  expect(await within(run, 20000, 'aborted create')).toMatchObject({ code: 'history-stopped' });
  erased(aborted);

  // The opening step fails after its storage operation returned the copies.
  const opening = await account(3);
  const fault = Error('Opening step ended badly');
  opening.failStepAfter('open', fault);
  await expect(within(opening.run('create'), 20000, 'opening')).rejects.toBe(fault);
  expect(opening.ops).toEqual(['open']);
  erased(opening);

  // The opening step's storage scope fails after it made the copies, before returning them.
  const scoped = await account(3);
  const late = Error('Enclosing scope check failed');
  scoped.failOpenScope(late);
  await expect(within(scoped.run('create'), 20000, 'opening scope')).rejects.toBe(late);
  expect(scoped.ops).toEqual(['open']);
  erased(scoped);
});

it("Create reads none of this device's own writing: one storage step fewer, and the snapshot it publishes is exactly the accepted replay (phase 571)", async () => {
  for (const positions of [3, 2207]) {
    const a = await account(positions);
    await within(a.run('create'), 120000, 'create at ' + positions);
    // The read of own writing was one step of its own at 0976dd619: 27 steps then, 26 after.
    // Phase 578, second round: each of the five exchanges checks progress before it creates its
    // expiry and again once it is signed; these direct steps have no custody to answer the second
    // from memory, so it is a step of its own: 31 now.
    expect(a.ops).not.toContain('local');
    expect(a.docs).toEqual([]);
    expect(a.steps).toHaveLength(31);
    // The proposal it published and admitted: opened with the key, it is the accepted replay.
    const published = [...a.service.records.values()];
    expect(published).toHaveLength(1);
    const opened = await openHistoryCheckpoint(published[0]!.checkpoint, a.key1, a.authority);
    try {
      expect(sameDocState(opened, a.expected)).toBe(true);
      expect(opened.getText('master').toString()).not.toContain(a.UNSENT);
      expect(opened.getText('master').toString().endsWith(` ${positions};`)).toBe(true);
    } finally {
      opened.destroy();
    }
    erased(a);
  }
}, 180000);

it('a saved snapshot an earlier build made with writing the service never accepted is refused on Resume by a sole device, nothing is admitted, and Discard then Create is admitted (phase 571)', async () => {
  const a = await account(3);
  // As the released producer made it: the accepted replay merged with this device's own writing.
  const local = new Y.Doc({ gc: false });
  clean.push(() => local.destroy());
  Y.applyUpdate(local, Y.encodeStateAsUpdate(a.expected));
  local.getText('master').insert(local.getText('master').length, a.UNSENT);
  const old = await releaseCreateHistoryCheckpoint(
    a.expected,
    local,
    a.key1,
    a.authority,
    a.producer,
    a.heads,
    null,
    a.sign,
  );
  a.seed({
    v: 1,
    kind: 'history-maintenance-progress',
    workspaceId: a.p.workspaceId,
    lineageId: a.p.lineageId,
    credentialId: a.producer,
    catalog: null,
    discard: null,
    attempt: { checkpoint: old, admission: null },
  });
  const refusal = await within(
    a.run('resume').then(
      () => null,
      (e: unknown) => e,
    ),
    20000,
    'resume',
  );
  expect(refusal).toBeInstanceOf(HistoryRefusal);
  expect(refusal).toMatchObject({
    code: 'history-unaccepted-writing',
    message: 'History checkpoint holds writing that was not accepted',
  });
  // Published as saved, never admitted; the attempt stays saved for Discard.
  expect(a.requests).toContain('publish');
  expect(a.requests).not.toContain('admit');
  expect(a.service.sequence).toBe(0);
  expect(a.saved()?.attempt?.admission).toBeNull();
  erased(a);
  expect(await within(a.run('discard'), 20000, 'discard')).toMatchObject({
    sequence: 0,
    pending: 'none',
  });
  expect(a.saved()).toMatchObject({ attempt: null, discard: null });
  expect(await within(a.run('create'), 20000, 'create')).toMatchObject({
    sequence: 1,
    pending: 'none',
  });
  const latest = a.service.records.get(a.service.latest)!;
  const opened = await openHistoryCheckpoint(latest.checkpoint, a.key1, a.authority);
  try {
    expect(sameDocState(opened, a.expected)).toBe(true);
  } finally {
    opened.destroy();
  }
  expect(a.ops).not.toContain('local');
});

it('a refused custody step ends the command with the same refusal, and nothing is saved after it', async () => {
  const a = await account(3);
  a.custodyOwnedBy({ authority: a.authority, credentialId: 'ff'.repeat(16) });
  const e = await within(
    a.run('create').then(
      () => null,
      (cause: unknown) => cause,
    ),
    20000,
    'create',
  );
  expect(e).toBeInstanceOf(HistoryRefusal);
  expect(e).toMatchObject({
    code: 'history-authority-changed',
    message: 'History custody and source differ',
  });
  expect(a.ops).toEqual(['open', 'custody']);
  erased(a);
});

it('every custody step opens custody again: one that finds another owner mid-command refuses the same way, and nothing is saved after it', async () => {
  const a = await account(3);
  const changedAt = a.custodyOwnedAfterFirstSave({
    authority: a.authority,
    credentialId: 'ff'.repeat(16),
  });
  const e = await within(
    a.run('create').then(
      () => null,
      (cause: unknown) => cause,
    ),
    20000,
    'create',
  );
  expect(e).toBeInstanceOf(HistoryRefusal);
  expect(e).toMatchObject({
    code: 'history-authority-changed',
    message: 'History custody and source differ',
  });
  // The next custody step after the first save refused; nothing ran after it.
  expect(changedAt()).toBeGreaterThan(0);
  expect(a.ops.slice(changedAt())).toEqual(['load']);
  expect(a.requests).not.toContain('publish');
  erased(a);
});

it('a save checks whose custody it opened even when every load before it agreed: it refuses and saves nothing (phase 569, at review)', async () => {
  const a = await account(3);
  const other: HistoryCustodyOwner = { authority: a.authority, credentialId: 'ff'.repeat(16) };
  const replace = a.storage.replace;
  // Loads still find this device's custody; only the save's own opening finds another owner.
  a.storage.replace = (task, agree, before, next) =>
    replace(task, () => agree(other), before, next);
  const e = await within(
    a.run('create').then(
      () => null,
      (cause: unknown) => cause,
    ),
    20000,
    'create',
  );
  expect(e).toBeInstanceOf(HistoryRefusal);
  expect(e).toMatchObject({
    code: 'history-authority-changed',
    message: 'History custody and source differ',
  });
  expect(a.ops.at(-1)).toBe('replace');
  expect(a.saved()).toBeNull();
  expect(a.requests).not.toContain('publish');
  erased(a);
});

it("custody that names this device's credential under another membership of the account is refused (phase 569, at review)", async () => {
  const a = await account(3);
  // The same account after its certified successor: a verified membership that is not this one.
  const later = historyMembership(
    (
      await verifyMembershipChain(
        {
          successor: a.chain.successor,
          certification: a.chain.certification,
          continuations: [],
        },
        a.chain.base,
      )
    ).history,
  );
  expect(JSON.stringify(membershipState(later))).not.toBe(JSON.stringify(a.p));
  a.custodyOwnedBy({ authority: later, credentialId: a.producer });
  const e = await within(
    a.run('create').then(
      () => null,
      (cause: unknown) => cause,
    ),
    20000,
    'create',
  );
  expect(e).toBeInstanceOf(HistoryRefusal);
  expect(e).toMatchObject({
    code: 'history-authority-changed',
    message: 'History custody and source differ',
  });
  expect(a.ops).toEqual(['open', 'custody']);
  expect(a.saved()).toBeNull();
  erased(a);
});

it('a source whose own authority differs from the verified timeline is refused before custody is opened (phase 569, at review)', async () => {
  const a = await account(3);
  const open = a.storage.open;
  a.storage.open = async (task) => {
    const held = await open(task);
    held.current = { ...held.current, head: 'ee'.repeat(32) };
    return held;
  };
  const e = await within(
    a.run('create').then(
      () => null,
      (cause: unknown) => cause,
    ),
    20000,
    'create',
  );
  expect(e).toBeInstanceOf(HistoryRefusal);
  expect(e).toMatchObject({
    code: 'history-authority-changed',
    message: 'History source authority changed',
  });
  expect(a.ops).toEqual(['open']);
  expect(a.requests).toEqual([]);
  erased(a);
});

it('an exchange is not signed or sent once the command may no longer continue (phase 569, at review)', async () => {
  const a = await account(3);
  const fault = Error('Task closed before the exchange');
  let dead = false;
  const load = a.storage.load;
  // After its first progress load a command signs and sends its first exchange.
  a.storage.load = async (task, agree) => {
    const value = await load(task, agree);
    dead = true;
    return value;
  };
  const steps: HistoryCommandSteps<Parameters<typeof load>[0]> = {
    ...a.direct,
    guard: () => {
      if (dead) throw fault;
    },
  };
  await expect(within(a.run('create', steps), 20000, 'create')).rejects.toBe(fault);
  // Phase 578, second round: an exchange checks progress before it creates its expiry and signs, so
  // the first exchange's progress check (a second load here, where these direct steps check no
  // liveness themselves; the owner's steps refuse a stopped command at entry) comes before the
  // liveness check at signing that ends the command. Still nothing is signed or sent.
  expect(a.ops).toEqual(['open', 'custody', 'load', 'load']);
  expect(a.requests).toEqual([]);
  erased(a);
});

it('a replay read that returns nothing once the command may no longer continue ends with that failure, not with a refusal (phase 569, at review)', async () => {
  const a = await account(3);
  const fault = Error('Task closed during the read');
  a.failReads();
  a.failGuardOnRead(fault);
  await expect(within(a.run('create'), 20000, 'create')).rejects.toBe(fault);
  expect(a.requests.filter((r) => r === 'read-v2')).toHaveLength(1);
  erased(a);
});

it('a request signed for the replay is not sent if the command could no longer continue once it was signed (phase 569, at review)', async () => {
  const a = await account(3);
  const fault = Error('Task closed while signing');
  let dead = false;
  const real = crypto.subtle.sign.bind(crypto.subtle);
  // The two catalog reads are signed by the exchanges' signer. The next signature is the replay
  // signer's, for the read of the latest snapshot that begins preparation.
  vi.spyOn(crypto.subtle, 'sign').mockImplementation(
    async (...args: Parameters<SubtleCrypto['sign']>) => {
      const signature = await real(...args);
      if (a.requests.length === 2) dead = true;
      return signature;
    },
  );
  const steps: HistoryCommandSteps<Parameters<typeof a.storage.load>[0]> = {
    ...a.direct,
    guard: () => {
      if (dead) throw fault;
    },
  };
  await expect(within(a.run('create', steps), 20000, 'create')).rejects.toBe(fault);
  expect(a.requests).toEqual(['read:latest', 'read:pending']);
  erased(a);
});

it('a liveness failure once the last save is done still ends the command, as the scopes that enclosed it checked on settling', async () => {
  const a = await account(3);
  const fault = Error('Task closed at the end');
  a.failGuardAfterLastSave(fault);
  await expect(within(a.run('create'), 20000, 'create')).rejects.toBe(fault);
  expect(a.saved()).toMatchObject({ attempt: null });
  expect(a.requests).toContain('admit');
  erased(a);
});

it('a liveness failure between steps ends the command, and no storage step runs after it', async () => {
  const a = await account(3);
  const fault = Error('Task closed');
  a.failGuardOnRead(fault);
  const e = await within(
    a.run('create').then(
      () => null,
      (cause: unknown) => cause,
    ),
    20000,
    'create',
  );
  expect(e).toBe(fault);
  const at = a.requests.indexOf('read-v2');
  expect(at).toBeGreaterThan(0);
  // A save happened before (the first catalog); after the failure nothing reached storage or the
  // service again.
  expect(a.ops.slice(0, a.opsAtFault())).toContain('replace');
  expect(a.ops.slice(a.opsAtFault())).toEqual([]);
  expect(a.requests.slice(at + 1)).toEqual([]);
  erased(a);
});

it('queue arm A: with each step its own queued task, a send and a receive run while a replay read is pending', async () => {
  const a = await account(3),
    queue = fifo();
  const queued: HistoryCommandSteps<Task> = {
    signal: a.direct.signal,
    guard: a.direct.guard,
    read: (work) => queue.run('step', () => a.direct.read(work)),
    write: (work) => queue.run('step', () => a.direct.write(work)),
  };
  const held = a.holdRead();
  const run = a.run('create', queued);
  await within(held.reached, 20000, 'the replay never read');
  const others = Promise.all([
    queue.run('send', async () => 'sent'),
    queue.run('receive', async () => 'received'),
  ]);
  expect(await within(others, 2000, 'sync waited for the replay read')).toEqual([
    'sent',
    'received',
  ]);
  held.release();
  expect(await within(run, 20000, 'create')).toMatchObject({ sequence: 1, pending: 'none' });
  expect(queue.order.slice(queue.order.indexOf('send'), queue.order.indexOf('send') + 2)).toEqual([
    'send',
    'receive',
  ]);
  erased(a);
});

it('queue arm B (production until phase 575, now the control): with the whole command one queued task, a send and a receive wait for it to end', async () => {
  const a = await account(3),
    queue = fifo();
  const held = a.holdRead();
  const run = queue.run('history', () => a.run('create'));
  await within(held.reached, 20000, 'the replay never read');
  let settled = false;
  const others = Promise.all([
    queue.run('send', async () => 'sent'),
    queue.run('receive', async () => 'received'),
  ]).then((v) => {
    settled = true;
    return v;
  });
  await new Promise((r) => setTimeout(r, 100));
  expect(settled).toBe(false);
  held.release();
  expect(await within(run, 20000, 'create')).toMatchObject({ sequence: 1, pending: 'none' });
  expect(await within(others, 2000, 'sync after the command')).toEqual(['sent', 'received']);
  expect(queue.order).toEqual(['history', 'send', 'receive']);
  erased(a);
});

it('the live owner runs each history command beside sync through the one coordination, and every authority transition and baseline change retires it (source text; phase 575)', () => {
  // The native wiring runs only inside the Account Worker, which no unit or node test drives. The
  // coordination it hands its storage and network tasks to is the one the cases below drive.
  const owner = readFileSync(new URL('../src/crdt/accountReceive.ts', import.meta.url), 'utf8');
  const start = owner.indexOf(
      "history: (command: import('../account/historyMaintenance').HistoryOwnerCommand) =>",
    ),
    end = owner.indexOf('remove: (target: string) =>', start);
  expect(start).toBeGreaterThan(0);
  const block = owner.slice(start, end);
  expect(block).toMatch(/=>\s+historyTurns\.command\(async \(steps\) => \{/);
  expect(block).not.toMatch(/runCaptureTask|runNetworkTask|pendingPromotions|refresh/);
  expect(block).toMatch(/return runNativeHistoryMaintenance\(\s+steps,/);
  // The coordination's ports are the owner's own tasks and checks.
  expect(owner).toMatch(
    /const historyTurns = createHistoryCoordination<SessionTask>\(\{\s+network: runNetworkTask,\s+storage: \(work\) => runCaptureTask\(\(task\) => work\(task\)\),\s+enter: async \(task\) => \{\s+await assertCurrent\(task\);\s+checkHistoryPermission\(\);\s+\},\s+refresh: refreshHistoryCustody,\s+pendingHandoffs: \(\) => pendingPromotions,\s+custody: \(\) => expectedRecord,\s+\}\);/,
  );
  expect(owner.match(/createHistoryCoordination\(|createHistoryCoordination</g)).toHaveLength(1);
  // A staged handoff's application wakes a waiting write.
  expect(owner).toMatch(/pendingPromotions--;\s+\/\/[^\n]*\n\s+historyTurns\.handoffSettled\(\);/);
  expect(owner.match(/pendingPromotions--/g)).toHaveLength(1);
  // Nothing runs a history command again as a whole, and nothing refuses one for a pending receive.
  expect(owner).not.toMatch(/afterReceivedHandoffs|HistoryReceivePending/);
  expect(owner).toMatch(
    /historyFlights\+\+;\s+try \{\s+(\/\/[^\n]*\n\s+)*await workspace\.whenDurable\(\);\s+return await devices\.history!\(command\);/,
  );
  // Manual and automatic commands both come through that one entry.
  expect(owner.match(/devices\.history!\(/g)).toHaveLength(1);
  expect(owner).toMatch(/run: runHistory,/);
  expect(owner).toMatch(/runHistory\(command\)\.catch\(/);
  // Retired synchronously before each transition or baseline change can yield.
  for (const site of [
    /return \{ epoch: 2 as const, head: artifact\.head \};\s+\}\s+\/\/[^\n]*\n\s+historyTurns\.retire\(\);\s+const records = await owner\.carrier\.load\(task\);/,
    /\/\/[^\n]*\n\s+\/\/[^\n]*\n\s+historyTurns\.retire\(\);\s+suspendCapture\(\);\s+handoff = true;\s+try \{\s+const disposition/,
    /throw Error\('Membership cannot regress'\);\s+\/\/[^\n]*\n\s+historyTurns\.retire\(\);/,
    /throw Error\('Choose another saved device'\);\s+historyTurns\.retire\(\);\s+suspendCapture\(\);\s+handoff = true;/,
    /checkJournal\(\);\s+historyTurns\.retire\(\);\s+const release = retentionReads\.begin\(\);/,
    /await assertCurrent\(task\);\s+\}\s+historyTurns\.retire\(\);\s+const release = retentionReads\.begin\(\);/,
    /retireIdentityMaintenance = \(\) => historyTurns\.retire\(\);/,
    /\} catch \(cause\) \{\s+historyTurns\.retire\(\);\s+handoff = true;\s+void carrier\.close\(\)/,
  ])
    expect(owner).toMatch(site);
  expect(owner.match(/historyTurns\.retire\(\);/g)).toHaveLength(8);
  expect(owner.match(/retentionReads\.begin\(\)/g)).toHaveLength(2);
  expect(owner.match(/handoff = true;/g)).toHaveLength(3);
  // Every local baseline change from the composed owner waits for the turn outside its fence;
  // the one reachable from inside a fence only takes it if it is free.
  expect(owner.match(/historyExclusive\(carrier\.signal, \(\) =>/g)).toHaveLength(5);
  // At review: all five wait for the turn outside the fence, so what each wraps is the fenced queue
  // itself. One that waited inside its fence would hold typed input for the whole command.
  expect(
    owner.match(/historyExclusive\(carrier\.signal, \(\) =>\s+(?:enqueue|enterRetentionFence)\(/g),
  ).toHaveLength(5);
  // Phase 586: the reduction commit's fenced flight moved into `fencedReductionCommit`, which is
  // handed the same queue and calls it as before; the turn is still taken outside the fence.
  expect(owner).toMatch(
    /return await historyExclusive\(carrier\.signal, \(\) =>\s+enterRetentionFence\(\(\) =>\s+fencedReductionCommit\(enqueue, /,
  );
  expect(
    readFileSync(new URL('../src/crdt/reductionInputCut.ts', import.meta.url), 'utf8'),
  ).toMatch(/return enqueue\(new Uint8Array\(\[1\]\), async \(_input, promote\) => \{/);
  expect(owner.match(/installLocalBaseline\([^)]*\btrue,?\s*\)/g)).toHaveLength(4);
  expect(owner).toMatch(
    /if \(leased\) return installLeasedBaseline\(expectedRevision, advanceEra, operation\);\s+const release = historyTurns\.tryExclusive\(\);\s+if \(!release\) return \{ kind: 'skipped' as const, reason: 'activity-or-journal' as const \};/,
  );
  // Refresh follows only history writes, now through the coordination.
  expect(owner.match(/refreshHistoryCustody/g)).toHaveLength(2);
});

it('the native binding erases what its opening step made if its scope fails, checks every custody owner, and reads no own writing (source text; phase 569, at review; phase 571)', () => {
  // No unit or node test reaches the native binding, and no browser case makes these paths fail.
  const owner = readFileSync(new URL('../src/crdt/historyOwner.ts', import.meta.url), 'utf8');
  const source = readFileSync(new URL('../src/crdt/membershipSource.ts', import.meta.url), 'utf8');
  const command = readFileSync(new URL('../src/crdt/historyCommand.ts', import.meta.url), 'utf8');
  // The opening step: the copy is kept the moment it exists, and erased if the scope then fails.
  expect(owner).toMatch(
    /open: \(task\) =>\s+keptFrom<HeldHistorySource>\(\s+\(keep\) =>\s+openNativeHistorySource\(\{ task, kind, slotId, code \}, async \(source, hold\) => \{\s+keep\(copyHistorySource\(source, hold\.signing\)\);\s+\}\),\s+eraseHistorySource,\s+\),/,
  );
  expect(owner.match(/openNativeHistorySource\(/g)).toHaveLength(1);
  // Every custody step checks its owner before it reads or writes; there is one way into custody.
  expect(owner).toMatch(
    /withHistoryCustody\(task, kind, slotId, code, async \(owner\) => \{\s+agree\(owner\);\s+return work\(owner\);\s+\}\);/,
  );
  expect(owner.match(/withHistoryCustody\(/g)).toHaveLength(1);
  // Phase 571: no own-writing read, no pin, and the history command itself reads none.
  expect(owner).not.toMatch(/local|pin|readNativeHistoryLocal/);
  expect(source).not.toMatch(/readNativeHistoryLocal|NativeHistoryPin|pinned/);
  expect(command).not.toMatch(/storage\.local|\blocal\(task/);
  // `source.local()` stays for the add-a-device handoff only, and a local baseline it reads is
  // checked against the slot as that source opened it.
  expect(source.match(/source\.local\(\)/g)).toHaveLength(1);
  expect(source).toMatch(
    /progress\(\{ stage: 'local-writing' \}\);\s+const local = await source\.local\(\);/,
  );
  expect(source).toMatch(
    /!same\(current\.marker, state\.marker\) \|\|\s+!recordEqual\(current\.record, state\.record\)/,
  );
});

// ---------------------------------------------------------------------------------------------
// Phase 575: the command runs beside sync. The cases below drive the production composition: the
// owner's coordination (`createHistoryCoordination`, which accountReceive.ts gives its own network
// task, storage queue, authority check and custody refresh), with a queue that has the semantics
// of accountCapture's `run`. Only the queue, the tasks and the owner's checks are fakes.

type StepTask = Task & {
  signal: AbortSignal;
  step<T>(effect: () => T): T;
  wait<T>(start: () => T | PromiseLike<T>): Promise<T>;
};
const inactive = () => Error('This write capability is no longer live.');

/** The owner side, as accountReceive.ts composes it, on a FIFO queue. `stage` and `apply` are what
 * a receive does to `pendingPromotions` (and `apply` wakes a waiting write, as the owner does). */
function besideSync(a: Account) {
  const queue = fifo(),
    session = new AbortController();
  let pending = 0,
    token: object = {},
    stagedDuringWrite = 0;
  const tasks: StepTask[] = [],
    refreshes: StepTask[] = [],
    writing = new Set<StepTask>();
  // Runs as each history step's task ends, after its refresh, before the command goes on.
  let afterTask: ((t: StepTask) => void) | null = null;
  const task = (): StepTask => {
    const t: StepTask = {
      live: true,
      kind: 'step',
      ops: [],
      signal: session.signal,
      step(effect) {
        if (!t.live || session.signal.aborted) throw inactive();
        return effect();
      },
      async wait(start) {
        t.step(() => {});
        const value = await start();
        t.step(() => {});
        return value;
      },
    };
    return t;
  };
  let enterFault: Error | null = null;
  const ports: HistoryOwnerPorts<StepTask> = {
    network: async (work) => {
      const t = task();
      try {
        return await work(t);
      } finally {
        t.live = false;
      }
    },
    storage: (work) =>
      queue.run('history', async () => {
        if (session.signal.aborted) throw inactive();
        const t = task();
        tasks.push(t);
        try {
          return await work(t);
        } finally {
          t.live = false;
          afterTask?.(t);
        }
      }),
    enter: async (t) => {
      t.step(() => {});
      if (enterFault) throw enterFault;
      writing.add(t);
    },
    refresh: async (t) => {
      refreshes.push(t);
      token = {};
    },
    pendingHandoffs: () => pending,
    custody: () => token,
  };
  const coordination = createHistoryCoordination(ports);
  return {
    queue,
    session,
    coordination,
    tasks,
    refreshes,
    get pending() {
      return pending;
    },
    /** Handoffs staged while a step that went on to save was running, before its refresh. */
    get stagedDuringWrite() {
      return stagedDuringWrite;
    },
    stage() {
      pending++;
      for (const t of writing) if (t.live && t.ops.includes('replace')) stagedDuringWrite++;
    },
    apply() {
      pending--;
      coordination.handoffSettled();
    },
    replaceCustody() {
      token = {};
    },
    failEnter(fault: Error | null) {
      enterFault = fault;
    },
    afterTask(listener: ((t: StepTask) => void) | null) {
      afterTask = listener;
    },
    run: (
      command: HistoryMaintenanceCommand,
      storage = a.storage,
      through: ScopedAccess | BackgroundAccess = a.access,
    ) => coordination.command((steps) => runHistoryCommand(steps, storage, command, through)),
  };
}
type BesideSync = ReturnType<typeof besideSync>;

/** Every save ran in a step whose custody refresh followed it, and only such steps refreshed. */
function writesRefreshed(s: BesideSync) {
  const saving = s.tasks.filter((t) => t.ops.includes('replace'));
  expect(saving.length).toBeGreaterThan(0);
  expect(s.refreshes).toEqual(saving);
}
/** Polls `ready` until it holds; fails loudly after `ms`. */
async function until(ready: () => boolean, ms: number, what: string) {
  const deadline = Date.now() + ms;
  while (!ready()) {
    if (Date.now() > deadline) throw Error(`${what} (not within ${ms} ms)`);
    await new Promise((r) => setTimeout(r, 5));
  }
}
const settled = <T>(work: Promise<T>) =>
  work.then(
    (value) => ({ value }),
    (error: unknown) => ({ error }),
  );
const ONE_CREATE = [
  'read:latest',
  'read:pending',
  'read:latest',
  'read:pending',
  'publish',
  'read:latest',
  'admit',
];

it('production (phase 575): each storage step is its own queued task, so a send and a receive run while a replay read is pending', async () => {
  const a = await account(3),
    s = besideSync(a);
  const held = a.holdRead();
  const run = s.run('create');
  await within(held.reached, 20000, 'the replay never read');
  const others = Promise.all([
    s.queue.run('send', async () => 'sent'),
    s.queue.run('receive', async () => 'received'),
  ]);
  expect(await within(others, 2000, 'sync waited for the replay read')).toEqual([
    'sent',
    'received',
  ]);
  held.release();
  expect(await within(run, 20000, 'create')).toMatchObject({ sequence: 1, pending: 'none' });
  expect(a.requests.filter((r) => r !== 'read-v2')).toEqual(ONE_CREATE);
  writesRefreshed(s);
  // Every step did one storage operation; loads after the first were answered from memory.
  for (const t of s.tasks) expect(t.ops).toHaveLength(1);
  expect(s.tasks.map((t) => t.ops[0])).toEqual([
    'open',
    'custody',
    'load',
    ...Array(6).fill('replace'),
  ]);
  erased(a);
});

it('at 2,207 positions sync waits for one short step at most beside the command, where the command as one queued task held it throughout (both arms, phase 575)', async () => {
  const arms: Record<string, { ms: number; maxWait: number; sends: number; steps: number }> = {};
  for (const arm of ['beside', 'one-task'] as const) {
    const a = await account(2207),
      s = besideSync(a);
    let done = false;
    const waits: number[] = [];
    const lane = (async () => {
      while (!done) {
        const t0 = performance.now();
        await s.queue.run('send', async () => {});
        waits.push(performance.now() - t0);
        await new Promise((r) => setTimeout(r, 10));
      }
    })();
    const t0 = performance.now();
    const status =
      arm === 'beside'
        ? await within(s.run('create'), 120000, 'create beside sync')
        : await within(
            s.queue.run('history', () => a.run('create')),
            120000,
            'create as one task',
          );
    const ms = performance.now() - t0;
    done = true;
    await lane;
    expect(status).toMatchObject({ sequence: 1, pending: 'none' });
    arms[arm] = {
      ms,
      maxWait: Math.max(...waits),
      sends: waits.length,
      steps: arm === 'beside' ? s.tasks.length : a.steps.length,
    };
    erased(a);
    // Exact snapshot (phase 571): what it published and admitted is the accepted replay.
    const opened = await openHistoryCheckpoint(
      a.service.records.get(a.service.latest)!.checkpoint,
      a.key1,
      a.authority,
    );
    try {
      expect(sameDocState(opened, a.expected)).toBe(true);
    } finally {
      opened.destroy();
    }
  }
  console.log('phase 575 pause at 2,207 positions', JSON.stringify(arms));
  const beside = arms['beside']!,
    oneTask = arms['one-task']!;
  expect(beside.sends).toBeGreaterThan(20);
  expect(beside.maxWait).toBeLessThan(Math.min(500, beside.ms / 4));
  expect(oneTask.maxWait).toBeGreaterThan(oneTask.ms * 0.8);
  expect(beside.steps).toBe(9);
}, 300000);

it('a write that meets a staged receive handoff after an admission committed waits for its own turn and saves once; the command is never started again (finding 1)', async () => {
  const a = await account(3),
    s = besideSync(a);
  // As the reviewer injected it: a receive stages a handoff once the service has admitted.
  a.afterExchange((action) => {
    if (action === 'admit') s.stage();
  });
  const run = settled(s.run('create'));
  await until(() => a.requests.includes('admit'), 20000, 'never admitted');
  await new Promise((r) => setTimeout(r, 100));
  // The save after the admission waits; the queue is free meanwhile.
  expect(a.saved()?.attempt?.admission).toBeTruthy();
  expect(
    await within(
      s.queue.run('send', async () => 'sent'),
      1000,
      'sync waited',
    ),
  ).toBe('sent');
  s.apply();
  const outcome = await within(run, 20000, 'create');
  expect(outcome).toEqual({ value: expect.objectContaining({ sequence: 1, pending: 'none' }) });
  expect(a.saved()).toMatchObject({ attempt: null });
  // One Create: one of each request, in order, and one opening.
  expect(a.requests.filter((r) => r !== 'read-v2')).toEqual(ONE_CREATE);
  expect(a.ops.filter((op) => op === 'open')).toHaveLength(1);
  expect(s.stagedDuringWrite).toBe(0);
  writesRefreshed(s);
  erased(a);
});

it.each([
  { auto: '0', inspected: true, request: 'publish' },
  { auto: '1', inspected: true, request: 'read:latest' },
  { auto: '1', inspected: false, request: 'publish' },
])(
  'an admission whose reply was lost is reconciled by Resume without a new Create (auto=$auto, inspected=$inspected)',
  async ({ auto, inspected, request }) => {
    vi.stubEnv('VITE_ACCOUNT_HISTORY_AUTO', auto);
    const a = await account(3),
      s = besideSync(a);
    a.loseReplyTo('admit');
    const lost = await within(settled(s.run('create')), 20000, 'create');
    expect('error' in lost && lost.error).toBeInstanceOf(HistoryTransportUnavailable);
    const hash = a.service.latest;
    const committed = a.service.records.get(hash)!;
    expect(committed.admission).toBeTruthy();
    expect(a.service.sequence).toBe(1);
    expect(a.saved()?.attempt).toEqual(committed);
    erased(a);

    if (inspected) {
      // Create may read the catalog, but cannot start over while the exact attempt is saved.
      const before = a.requests.length;
      const again = await within(settled(s.run('create')), 20000, 'create again');
      expect('error' in again && again.error).toMatchObject({ code: 'history-finish-saved' });
      expect(a.requests.slice(before)).toEqual(['read:latest', 'read:pending']);
      expect(await within(s.run('inspect'), 20000, 'inspect')).toMatchObject({ pending: 'resume' });
    }
    const saved = structuredClone(a.saved());
    expect(saved?.catalog?.sequence).toBe(inspected ? 1 : 0);
    expect(saved?.attempt).toEqual(committed);

    // Phase 619 permits a fresh signed latest read once the retained catalog covers this
    // admission. Otherwise Resume republishes the saved checkpoint for its existing receipt.
    // Losing the reconciliation reply still cannot clear the attempt in either path.
    let at = a.requests.length;
    a.loseReplyTo(request === 'read:latest' ? 'read' : 'publish');
    const interrupted = await within(settled(s.run('resume')), 20000, 'interrupted resume');
    expect('error' in interrupted && interrupted.error).toBeInstanceOf(HistoryTransportUnavailable);
    expect(a.requests.slice(at)).toEqual([request]);
    expect(a.saved()).toEqual(saved);

    at = a.requests.length;
    expect(await within(s.run('resume'), 20000, 'resume')).toMatchObject({
      sequence: 1,
      pending: 'none',
    });
    expect(a.requests.slice(at)).toEqual([request]);
    // The first admission has no previous snapshot to prune.
    expect(a.saved()).toMatchObject({ attempt: null, catalog: { sequence: 1, latest: hash } });
    expect(a.service.sequence).toBe(1);
    expect(a.service.latest).toBe(hash);
    expect(a.service.records.size).toBe(1);
    erased(a);
  },
);

it('a publish whose reply was lost is resumed with its exact saved bytes (finding 4)', async () => {
  const a = await account(3),
    s = besideSync(a);
  a.loseReplyTo('publish');
  const lost = await within(settled(s.run('create')), 20000, 'create');
  expect('error' in lost && lost.error).toBeInstanceOf(HistoryTransportUnavailable);
  const saved = a.saved()!.attempt!.checkpoint;
  expect(a.service.pending).toBe(await historyCheckpointHash(saved));
  expect(await within(s.run('resume'), 20000, 'resume')).toMatchObject({
    sequence: 1,
    pending: 'none',
  });
  expect(a.service.latest).toBe(await historyCheckpointHash(saved));
  expect(a.service.records.size).toBe(1);
  erased(a);
});

it('a handoff staged just after the storage task before a write, outside any task, makes that write wait: no save runs while a handoff is pending (finding 1)', async () => {
  const a = await account(3),
    s = besideSync(a);
  let armed = true;
  // When the publish reaches the service, a status-like task is queued. Its caller stages an empty
  // handoff a few microtasks after it ends, as the Worker's empty read does after `status`; the
  // write that follows the publish reply is queued right behind it.
  a.onRequest((label) => {
    if (label !== 'publish' || !armed) return;
    armed = false;
    let behind!: () => void;
    const queuedBehind = new Promise<void>((r) => (behind = r));
    s.queue.onQueued((l) => {
      if (l === 'history') behind();
    });
    void s.queue
      .run('status', () => within(queuedBehind, 20000, 'no write was queued behind status'))
      .then(async () => {
        for (let hop = 0; hop < 3; hop++) await Promise.resolve();
        s.stage();
      });
  });
  const run = settled(s.run('create'));
  await until(() => s.pending === 1, 20000, 'the handoff was never staged');
  await new Promise((r) => setTimeout(r, 50));
  const savesBefore = a.ops.filter((op) => op === 'replace').length;
  s.apply();
  expect(await within(run, 20000, 'create')).toEqual({
    value: expect.objectContaining({ sequence: 1, pending: 'none' }),
  });
  expect(s.stagedDuringWrite).toBe(0);
  expect(a.ops.filter((op) => op === 'replace').length).toBeGreaterThan(savesBefore);
  expect(s.tasks.some((t) => t.ops.length === 0)).toBe(true);
  writesRefreshed(s);
  erased(a);
});

it('neither a foreground task every tick nor a receive that stages and applies a handoff back to back can starve a waiting write (phase 575)', async () => {
  const a = await account(3),
    s = besideSync(a);
  let done = false,
    foreground = 0,
    receives = 0;
  const ticks = (async () => {
    while (!done) {
      await s.queue.run('send', async () => {
        foreground++;
      });
      await new Promise((r) => setImmediate(r));
    }
  })();
  // One receive at a time, as the owner's receive lane: it stages inside its commit; the Window
  // acknowledges a macrotask later and the handoff is applied in its final task; the next page is
  // already fetched (a range receive), so the next commit is queued at once. No handoff is pending
  // only between that final task and the next commit.
  const receive = (async () => {
    while (!done) {
      await s.queue.run('receive', async () => s.stage());
      await new Promise((r) => setImmediate(r));
      await s.queue.run('finish', async () => s.apply());
      receives++;
    }
  })();
  const status = await within(s.run('create'), 20000, 'the write starved');
  done = true;
  await Promise.all([ticks, receive]);
  expect(status).toMatchObject({ sequence: 1, pending: 'none' });
  expect(foreground).toBeGreaterThan(0);
  expect(receives).toBeGreaterThan(0);
  expect(s.stagedDuringWrite).toBe(0);
  writesRefreshed(s);
  erased(a);
});

it('the command never holds the queue across a request: every exchange and replay read is sent with no history step queued (phase 575)', async () => {
  const a = await account(3),
    s = besideSync(a);
  const holders: (string | null)[] = [];
  a.onRequest(() => holders.push(s.queue.current));
  expect(await within(s.run('create'), 20000, 'create')).toMatchObject({ sequence: 1 });
  expect(holders.length).toBe(a.requests.length);
  expect(holders.filter((h) => h === 'history')).toEqual([]);
  erased(a);
});

it('two history commands at once, manual or automatic, run one after the other: no step of the second starts before the first ends (finding 2)', async () => {
  const a = await account(3),
    s = besideSync(a);
  const log: string[] = [];
  const tagged = (tag: string): HistoryCommandStorage<Task> => ({
    open: (t) => (log.push(tag + ':open'), a.storage.open(t)),
    custody: (t, agree) => (log.push(tag + ':custody'), a.storage.custody(t, agree)),
    load: (t, agree) => (log.push(tag + ':load'), a.storage.load(t, agree)),
    replace: (t, agree, before, next) => (
      log.push(tag + ':replace'),
      a.storage.replace(t, agree, before, next)
    ),
  });
  const held = a.holdRead();
  const manual = s.run('create', tagged('manual'));
  await within(held.reached, 20000, 'the replay never read');
  const automatic = s.run('inspect', tagged('automatic'));
  await new Promise((r) => setTimeout(r, 100));
  expect(log.filter((l) => l.startsWith('automatic'))).toEqual([]);
  held.release();
  expect(await within(manual, 20000, 'manual create')).toMatchObject({ sequence: 1 });
  expect(await within(automatic, 20000, 'automatic inspect')).toMatchObject({ sequence: 1 });
  const first = log.findIndex((l) => l.startsWith('automatic'));
  expect(log.slice(0, first).every((l) => l.startsWith('manual'))).toBe(true);
  expect(log.slice(first).every((l) => l.startsWith('automatic'))).toBe(true);
  erased(a);
});

it('a local baseline change waits for a running command, and a command waits for a running baseline change (finding 2)', async () => {
  const a = await account(3),
    s = besideSync(a);
  const held = a.holdRead();
  const run = s.run('create');
  await within(held.reached, 20000, 'the replay never read');
  let began: { sequence: number; attempt: unknown } | undefined;
  const baseline = s.coordination.exclusive(new AbortController().signal, async () => {
    began = { sequence: a.service.sequence, attempt: a.saved()?.attempt };
  });
  await new Promise((r) => setTimeout(r, 100));
  expect(began).toBeUndefined();
  expect(s.coordination.busy).toBe(true);
  held.release();
  await within(Promise.all([run, baseline]), 20000, 'command and baseline');
  // The baseline change began only once the command had admitted and saved its last progress.
  expect(began).toEqual({ sequence: 1, attempt: null });
  // The other way round.
  let finish!: () => void;
  const gate = new Promise<void>((r) => (finish = r));
  const change = s.coordination.exclusive(new AbortController().signal, () => gate);
  const opens = a.ops.filter((op) => op === 'open').length;
  const inspect = s.run('inspect');
  await new Promise((r) => setTimeout(r, 100));
  expect(a.ops.filter((op) => op === 'open').length).toBe(opens);
  // A caller that cannot wait (it holds an admission fence) is refused the turn meanwhile.
  expect(s.coordination.tryExclusive()).toBeUndefined();
  finish();
  await within(change, 20000, 'baseline change');
  expect(await within(inspect, 20000, 'inspect')).toMatchObject({ sequence: 1 });
  const release = s.coordination.tryExclusive();
  expect(release).toBeTypeOf('function');
  release!();
  erased(a);
});

it('local reduction retiring the read era mid-command ends the command as an account move: no request, step or save after it, keys erased (finding 2)', async () => {
  const a = await account(3),
    s = besideSync(a);
  const held = a.holdRead();
  const run = settled(s.run('create'));
  await within(held.reached, 20000, 'the replay never read');
  const requests = a.requests.length,
    steps = s.tasks.length,
    saved = structuredClone(a.saved());
  // What accountReceive.ts does just before `retentionReads.begin()`.
  s.coordination.retire();
  const outcome = await within(run, 2000, 'the retired command went on');
  expect('error' in outcome && outcome.error).toBeInstanceOf(HistoryAccountMoved);
  expect('error' in outcome && outcome.error).toMatchObject({ code: 'history-authority-changed' });
  held.release();
  await new Promise((r) => setTimeout(r, 50));
  expect(a.requests.length).toBe(requests);
  expect(s.tasks.length).toBe(steps);
  expect(a.saved()).toEqual(saved);
  erased(a);
});

it('membership installation writing its marker before it replaces the base: the command stops when it begins, before any request or step in that window (finding 2)', async () => {
  const a = await account(3),
    s = besideSync(a);
  const held = a.holdRead();
  const run = settled(s.run('create'));
  await within(held.reached, 20000, 'the replay never read');
  const requests = a.requests.length,
    steps = s.tasks.length;
  let writeMarker!: () => void;
  const marker = new Promise<void>((r) => (writeMarker = r));
  // As installMembership: retire, then (in its storage task) the marker write's awaits, and only
  // then the new base and expected custody.
  const install = s.queue.run('membership', async () => {
    s.coordination.retire();
    await marker;
    s.replaceCustody();
  });
  held.release();
  await new Promise((r) => setTimeout(r, 100));
  expect(a.requests.length).toBe(requests);
  writeMarker();
  await within(install, 2000, 'installation');
  const outcome = await within(run, 2000, 'the command went on');
  expect('error' in outcome && outcome.error).toBeInstanceOf(HistoryAccountMoved);
  expect(a.requests.length).toBe(requests);
  expect(s.tasks.length).toBe(steps);
  erased(a);
});

it('a write queued behind a transition that retires the command does not save (finding 2)', async () => {
  const a = await account(3),
    s = besideSync(a);
  let armed = true;
  // When the publish reaches the service, a transition is queued; the write after the reply queues
  // behind it, and the transition retires the command before that write starts.
  a.onRequest((label) => {
    if (label !== 'publish' || !armed) return;
    armed = false;
    let behind!: () => void;
    const queuedBehind = new Promise<void>((r) => (behind = r));
    s.queue.onQueued((l) => {
      if (l === 'history') behind();
    });
    void s.queue.run('transition', async () => {
      await within(queuedBehind, 20000, 'no write was queued behind the transition');
      s.coordination.retire();
    });
  });
  const saves = () => a.ops.filter((op) => op === 'replace').length;
  let before = -1;
  a.afterExchange((action) => {
    if (action === 'publish') before = saves();
  });
  const outcome = await within(settled(s.run('create')), 20000, 'create');
  expect('error' in outcome && outcome.error).toBeInstanceOf(HistoryAccountMoved);
  expect(before).toBeGreaterThan(0);
  expect(saves()).toBe(before);
  expect(a.saved()?.attempt?.admission).toBeNull();
  erased(a);
});

it('a command retired by an authority change ends with the outcome that makes automatic maintenance look again later, not halt (finding 3)', async () => {
  const a = await account(3),
    s = besideSync(a);
  const held = a.holdRead();
  const run = settled(s.run('create'));
  await within(held.reached, 20000, 'the replay never read');
  s.coordination.retire();
  const outcome = await within(run, 2000, 'create');
  expect('error' in outcome).toBe(true);
  const error = (outcome as { error: unknown }).error;
  erased(a);
  // The scheduler as accountReceive.ts wires it, answered with that very error.
  vi.useFakeTimers();
  try {
    const controller = new AbortController();
    const scheduler = createAutomaticServiceHistory({
      signal: controller.signal,
      observe: () => ({ unmet: [], hint: undefined }),
      run: async () => {
        throw error;
      },
      retryable: (cause) => cause instanceof HistoryTransportUnavailable,
      raced: (cause) => cause instanceof HistoryAccountMoved,
      refused: (cause) =>
        cause instanceof HistoryRefusal && cause.code === 'history-unaccepted-writing',
    });
    scheduler.refresh();
    await vi.advanceTimersByTimeAsync(11000);
    expect(scheduler.status.phase).not.toBe('halted');
    expect(scheduler.status.reason).toBe('raced');
    scheduler.dispose();
  } finally {
    vi.useRealTimers();
  }
});

it('a command retired while a history exchange is in flight ends as an account move, not as a stopped connection (finding 3)', async () => {
  const a = await account(3),
    s = besideSync(a);
  const held = a.holdExchange('publish');
  const run = settled(s.run('create'));
  await within(held.reached, 20000, 'the publish was never sent');
  s.coordination.retire();
  const outcome = await within(run, 2000, 'create');
  expect('error' in outcome && outcome.error).toBeInstanceOf(HistoryAccountMoved);
  expect('error' in outcome && outcome.error).toMatchObject({ code: 'history-authority-changed' });
  // The attempt saved before the publish stays for Resume to reconcile.
  expect(a.saved()?.attempt?.admission).toBeNull();
  held.release();
  erased(a);
});

it('captures the staged join handoff, releases at its apply and refuses an unacknowledged close', async () => {
  const s = besideSync(await account(1));
  s.stage();
  let published = false;
  const target = s.coordination.whenHandoffsSettled(s.session.signal).then(() => {
    published = true;
  });
  await Promise.resolve();
  expect(published).toBe(false);
  s.apply();
  // A later handoff can already be in progress when the progress read resumes.
  s.stage();
  await within(target, 500, 'the completed join waited for a later handoff');
  expect(published).toBe(true);
  const unfinished = s.coordination.whenHandoffsSettled(s.session.signal);
  s.session.abort(Error('Join owner closed'));
  await expect(unfinished).rejects.toThrow('Join owner closed');
});

it('stopping reaches a wait for the turn: behind a command, behind a staged handoff, and after a retirement, each promptly, with keys erased (finding 4)', async () => {
  // A baseline change waiting for the turn while a command runs.
  const a = await account(3),
    s = besideSync(a);
  const held = a.holdRead();
  const run = s.run('create');
  await within(held.reached, 20000, 'the replay never read');
  const stop = new AbortController();
  const waiting = settled(s.coordination.exclusive(stop.signal, async () => 'ran'));
  stop.abort(Error('Stopped waiting'));
  const out = await within(waiting, 500, 'the turn wait ignored its signal');
  expect('error' in out && (out.error as Error).message).toBe('Stopped waiting');
  held.release();
  await within(run, 20000, 'create');
  erased(a);

  // A write waiting for a staged handoff when the owner closes.
  const b = await account(3),
    t = besideSync(b);
  t.stage();
  const create = settled(t.run('create'));
  await until(() => b.requests.includes('read:latest'), 20000, 'never started');
  await new Promise((r) => setTimeout(r, 50));
  expect(b.ops).not.toContain('replace');
  t.session.abort(inactive());
  const closed = await within(create, 500, 'the write wait ignored the closing owner');
  expect('error' in closed).toBe(true);
  expect(b.ops).not.toContain('replace');
  erased(b);

  // The same wait when a transition retires the command.
  const c = await account(3),
    u = besideSync(c);
  u.stage();
  const retired = settled(u.run('create'));
  await until(() => c.requests.includes('read:latest'), 20000, 'never started');
  await new Promise((r) => setTimeout(r, 50));
  u.coordination.retire();
  const moved = await within(retired, 500, 'the write wait ignored the retirement');
  expect('error' in moved && moved.error).toBeInstanceOf(HistoryAccountMoved);
  expect(c.ops).not.toContain('replace');
  erased(c);
});

it('stopping reaches a request in flight that would never answer: the command ends at once (finding 4)', async () => {
  const a = await account(3),
    s = besideSync(a);
  const held = a.holdRead();
  const run = settled(s.run('create'));
  await within(held.reached, 20000, 'the replay never read');
  // The held read is never released: only the retirement can end it.
  s.coordination.retire();
  const outcome = await within(run, 1000, 'the request outlived the retirement');
  expect('error' in outcome && outcome.error).toBeInstanceOf(HistoryAccountMoved);
  erased(a);
});

it('progress loads are answered from what the command last read or wrote while custody is unchanged; once custody changes the next load is read and a changed progress refuses before any request (phase 575)', async () => {
  const a = await account(3),
    s = besideSync(a);
  expect(await within(s.run('create'), 20000, 'create')).toMatchObject({ sequence: 1 });
  expect(s.tasks.filter((t) => t.ops[0] === 'load')).toHaveLength(1);

  // Once the first save's step has ended, progress changes behind the command, and custody with
  // it, as another storage task that changed custody would leave it.
  const b = await account(3),
    t = besideSync(b);
  let armed = true;
  t.afterTask((task) => {
    if (!armed || !task.ops.includes('replace')) return;
    armed = false;
    b.overwriteSaved({ ...b.saved()!, catalog: null });
    t.replaceCustody();
  });
  const outcome = await within(settled(t.run('create')), 20000, 'create');
  // The save's own cold read is read again in a step, finds the change and refuses.
  expect('error' in outcome && outcome.error).toMatchObject({
    code: 'history-local-progress',
    message: 'History progress did not persist',
  });
  // The first save followed `read:latest`; nothing was sent after the change.
  expect(b.requests).toEqual(['read:latest']);
  expect(t.tasks.map((x) => x.ops[0])).toEqual(['open', 'custody', 'load', 'replace', 'load']);
  erased(b);
});

it('a write step refreshes custody even when its save fails, and no read step refreshes (phase 575)', async () => {
  const a = await account(3),
    s = besideSync(a);
  const replace = a.storage.replace;
  let fail = true;
  a.storage.replace = async (task, agree, before, next) => {
    if (fail) {
      fail = false;
      task.ops.push('replace');
      throw Error('Seal reserved, then the save failed');
    }
    return replace(task, agree, before, next);
  };
  const outcome = await within(settled(s.run('create')), 20000, 'create');
  expect('error' in outcome && (outcome.error as Error).message).toBe(
    'Seal reserved, then the save failed',
  );
  expect(s.refreshes).toHaveLength(1);
  expect(s.refreshes[0]!.ops).toEqual(['replace']);
  expect(s.tasks.filter((t) => t.ops[0] !== 'replace').every((t) => !s.refreshes.includes(t))).toBe(
    true,
  );
  erased(a);
});

// ---------------------------------------------------------------------------------------------
// Phase 575, at review (the coordinating session). Each case below was added because a wrong
// variant of the coordination passed every case above; the record's "At review" names them.

it("the owner's turn is given up by a waiter that stops, by a baseline change that throws, and is held by the install that takes it without waiting (phase 575, at review)", async () => {
  const a = await account(3),
    s = besideSync(a);
  const held = a.holdRead();
  const run = s.run('create');
  await within(held.reached, 20000, 'the replay never read');
  // Two baseline changes wait behind the command; the first one's signal stops.
  const stop = new AbortController();
  const stopped = settled(s.coordination.exclusive(stop.signal, async () => 'ran'));
  const next = s.coordination.exclusive(new AbortController().signal, async () => 'next ran');
  stop.abort(Error('Stopped waiting'));
  expect('error' in (await within(stopped, 500, 'the turn wait ignored its signal'))).toBe(true);
  held.release();
  await within(run, 20000, 'create');
  // The turn passes over the waiter that left the line, to the one behind it.
  expect(await within(next, 2000, 'the turn went to the waiter that had stopped')).toBe('next ran');
  expect(s.coordination.busy).toBe(false);
  // A baseline change that throws gives the turn up.
  const thrown = await within(
    settled(
      s.coordination.exclusive(new AbortController().signal, async () => {
        throw Error('Baseline change failed');
      }),
    ),
    2000,
    'the baseline change',
  );
  expect('error' in thrown && (thrown.error as Error).message).toBe('Baseline change failed');
  expect(s.coordination.busy).toBe(false);
  // The install that takes the turn without waiting (the Worker's route) holds it: a command
  // started meanwhile opens nothing until it is released.
  const release = s.coordination.tryExclusive();
  expect(release).toBeTypeOf('function');
  expect(s.coordination.busy).toBe(true);
  const opens = a.ops.filter((op) => op === 'open').length;
  const inspect = s.run('inspect');
  await new Promise((r) => setTimeout(r, 100));
  expect(a.ops.filter((op) => op === 'open').length).toBe(opens);
  release!();
  expect(await within(inspect, 20000, 'inspect')).toMatchObject({ sequence: 1 });
  expect(s.coordination.busy).toBe(false);
  erased(a);
});

it("every storage step starts with the owner's own authority check: once that fails the step does no storage work and the command ends with that failure (phase 575, at review)", async () => {
  const a = await account(3),
    s = besideSync(a);
  const held = a.holdRead();
  const run = settled(s.run('create'));
  await within(held.reached, 20000, 'the replay never read');
  const ops = a.ops.length,
    saved = structuredClone(a.saved());
  // What `assertCurrent` throws when stored custody no longer matches what the owner expects.
  s.failEnter(Error('Inbound authority changed before commit'));
  held.release();
  const outcome = await within(run, 20000, 'create');
  expect('error' in outcome && (outcome.error as Error).message).toBe(
    'Inbound authority changed before commit',
  );
  // The step that met the failed check read and wrote nothing, and no step ran after it.
  expect(a.ops.length).toBe(ops);
  expect(a.saved()).toEqual(saved);
  expect(s.refreshes.every((t) => t.ops.includes('replace'))).toBe(true);
  erased(a);
});

it('a save that did not persist is refused by what its own step read back, before any further request or step (phase 575, at review)', async () => {
  const a = await account(3),
    s = besideSync(a);
  const replace = a.storage.replace;
  let lost = true;
  a.storage.replace = async (task, agree, before, next) => {
    const readBack = await replace(task, agree, before, next);
    if (!lost) return readBack;
    lost = false;
    // The save reported nothing wrong, but custody kept what it had; the step reads that back.
    a.overwriteSaved(before);
    return structuredClone(before);
  };
  const outcome = await within(settled(s.run('create')), 20000, 'create');
  expect('error' in outcome && outcome.error).toMatchObject({
    code: 'history-local-progress',
    message: 'History progress did not persist',
  });
  // The first save followed `read:latest`. Its check was answered by what the save's step read
  // back, so nothing was sent and no storage step ran after it.
  expect(a.requests).toEqual(['read:latest']);
  expect(s.tasks.map((x) => x.ops[0])).toEqual(['open', 'custody', 'load', 'replace']);
  erased(a);
});

// Phase 578: history reads are paced. These cases give the command background access (an `admit`
// before each request); test/historyReadPacing.test.ts drives the real allowance and transport.

/** Background access over the fixture's access: each admission waits 2 ms, so a request built
 * before its admission is told apart by its signed expiry, and is logged with its release. */
function pacedAccess(a: Account) {
  const log: { granted: number; released?: number }[] = [];
  const access: BackgroundAccess = {
    ...a.access,
    async admit(signal) {
      signal.throwIfAborted();
      await new Promise((r) => setTimeout(r, 2));
      signal.throwIfAborted();
      const entry: { granted: number; released?: number } = { granted: Date.now() };
      log.push(entry);
      return () => {
        entry.released ??= Date.now();
      };
    },
  };
  return { access, log };
}
const requestsOfCreate = (positions: number) => 7 + 2 * Math.ceil(positions / 8);

it('a paced command builds and signs every request after its own admission, one at a time, and sends it at once: every exchange and every replay read (2,207 positions; phase 578)', async () => {
  const a = await account(2207);
  const { access, log } = pacedAccess(a);
  const sent: { label: string; expires: number; at: number }[] = [];
  a.onSent((label, signed) => sent.push({ label, expires: signed.expires, at: Date.now() }));
  expect(await within(a.run('create', a.direct, access), 120000, 'create')).toMatchObject({
    sequence: 1,
    pending: 'none',
  });
  expect(sent).toHaveLength(requestsOfCreate(2207));
  expect(log).toHaveLength(sent.length);
  for (const [i, request] of sent.entries()) {
    // Signed with its 30 s lifetime after its admission was granted, so no wait came between.
    expect(request.expires).toBeGreaterThanOrEqual(log[i]!.granted + 30000);
    // The admission is held until the request has been answered, and the next waits for it.
    expect(log[i]!.released).toBeGreaterThanOrEqual(request.at);
    if (i) expect(log[i]!.granted).toBeGreaterThanOrEqual(log[i - 1]!.released!);
  }
  expect(new Set(sent.map((r) => r.label))).toEqual(
    new Set(['read:latest', 'read:pending', 'publish', 'admit', 'read-v2']),
  );
  erased(a);
}, 180000);

it.each(['read-v2', 'previous checkpoint'] as const)(
  'rebuilds a stale %s request inside its pacing admission before dispatch',
  async (kind) => {
    const a = await account(3);
    const { access, log } = pacedAccess(a);
    let now = Date.now();
    vi.spyOn(Date, 'now').mockImplementation(() => now);
    const messages: Buffer[] = [];
    let dispatched: { nonce: string; expires: number } | undefined;
    const realSign = crypto.subtle.sign.bind(crypto.subtle);
    vi.spyOn(crypto.subtle, 'sign').mockImplementation(async (...args) => {
      const signature = await realSign(...args);
      const message = Buffer.from(args[2] as Uint8Array);
      // The previous-checkpoint fetch follows the initial latest and pending catalog reads.
      const selected =
        kind === 'read-v2'
          ? message.toString().startsWith('["done/private-read/v2"')
          : a.requests.length === 2;
      if (selected && !dispatched) {
        messages.push(message);
        if (messages.length === 1) now += 31_000;
      }
      return signature;
    });
    a.onSent((label, signed) => {
      if (
        !dispatched &&
        (kind === 'read-v2' ? label === kind : label === 'read:latest' && a.requests.length === 3)
      )
        dispatched = signed;
    });
    expect(await a.run('create', a.direct, access)).toMatchObject({ sequence: 1, pending: 'none' });
    expect(messages).toHaveLength(2);
    expect(messages[0]).not.toEqual(messages[1]);
    expect(dispatched?.expires).toBe(now + 30_000);
    if (kind === 'read-v2') {
      const [stale, fresh] = messages.map((message) => JSON.parse(message.toString()));
      expect(fresh.slice(0, 12)).toEqual(stale.slice(0, 12));
      expect(fresh[12]).not.toBe(stale[12]);
      expect(dispatched?.nonce).toBe(fresh[12]);
    }
    expect(a.requests).toHaveLength(requestsOfCreate(3));
    expect(log).toHaveLength(a.requests.length);
    expect(log.every((entry) => entry.released !== undefined)).toBe(true);
    erased(a);
  },
);

it('a refusal for capacity is waited out and signed afresh however many come in a row, for a replay read and for an exchange; any other failure still ends the command at once (phase 578)', async () => {
  // Five refusals in a row on one replay read and four on the publish: today the transport retries
  // twice and the third ends the command.
  const pick = () => {
    let reads = 0,
      publishes = 0;
    return (label: string) =>
      (label === 'read-v2' && ++reads >= 3 && reads <= 7) ||
      (label === 'publish' && ++publishes <= 4);
  };
  const a = await account(100);
  const { access, log } = pacedAccess(a);
  const sent: { label: string; nonce: string; expires: number }[] = [];
  a.onSent((label, signed) => sent.push({ label, ...signed }));
  a.throttle(pick());
  expect(await within(a.run('create', a.direct, access), 20000, 'create')).toMatchObject({
    sequence: 1,
    pending: 'none',
  });
  expect(sent).toHaveLength(requestsOfCreate(100) + 5 + 4);
  expect(log).toHaveLength(sent.length);
  // The refused read went out six times, each a fresh request signed after its own admission.
  const retried = sent.slice(
    sent.findIndex((r) => r.label === 'read-v2') + 2,
    sent.findIndex((r) => r.label === 'read-v2') + 8,
  );
  expect(retried.every((r) => r.label === 'read-v2')).toBe(true);
  expect(new Set(retried.map((r) => r.nonce)).size).toBe(6);
  expect(sent.filter((r) => r.label === 'publish')).toHaveLength(5);
  for (const [i, r] of sent.entries())
    expect(r.expires).toBeGreaterThanOrEqual(log[i]!.granted + 30000);
  erased(a);

  // Today's composition: the first refusal the transport gives up on ends the command.
  const today = await account(100);
  today.throttle(pick());
  const outcome = await within(settled(today.run('create')), 20000, 'create');
  expect('error' in outcome && namedHistoryFailure(outcome.error)).toBe('history-capacity');
  erased(today);

  // Any other failure is not waited out: the read is sent once and the command ends.
  const failing = await account(100);
  const paced = pacedAccess(failing);
  failing.failReads();
  const failed = await within(
    settled(failing.run('create', failing.direct, paced.access)),
    20000,
    'create',
  );
  expect('error' in failed && failed.error).toMatchObject({ code: 'history-unreachable' });
  expect(failing.requests.filter((r) => r === 'read-v2')).toHaveLength(1);
  erased(failing);
});

it('stopping reaches a paced wait: a retirement and the owner closing each end it at once, nothing sent, keys erased (phase 578)', async () => {
  // The real allowance, with four requests on the wire: it can admit nothing until one ends.
  const blocked = (a: Account) => {
    const allowance = new RequestAllowance(),
      reached = deferred();
    for (let i = 0; i < 4; i++) allowance.sent(1, 1);
    const access: BackgroundAccess = {
      ...a.access,
      admit(signal) {
        reached.resolve();
        return allowance.admit(signal);
      },
    };
    return { access, reached: reached.promise };
  };
  const retired = await account(3),
    s = besideSync(retired),
    b = blocked(retired);
  const run = settled(s.run('create', retired.storage, b.access));
  await within(b.reached, 20000, 'the command never waited for the allowance');
  s.coordination.retire();
  const outcome = await within(run, 500, 'a retired command still waiting for the allowance');
  expect('error' in outcome && outcome.error).toBeInstanceOf(HistoryAccountMoved);
  expect('error' in outcome && outcome.error).toMatchObject({ code: 'history-authority-changed' });
  expect(retired.requests).toEqual([]);
  erased(retired);

  const closed = await account(3),
    c = besideSync(closed),
    d = blocked(closed);
  const pending = settled(c.run('create', closed.storage, d.access));
  await within(d.reached, 20000, 'the command never waited for the allowance');
  c.session.abort(Error('owner closed'));
  const stopped = await within(pending, 500, 'a closed owner still waiting for the allowance');
  expect('error' in stopped).toBe(true);
  expect(closed.requests).toEqual([]);
  erased(closed);
});

it('the live owner sends every history request through background access on its own transport (source text; phase 578)', () => {
  const owner = readFileSync(new URL('../src/crdt/accountReceive.ts', import.meta.url), 'utf8');
  const native = readFileSync(new URL('../src/crdt/historyOwner.ts', import.meta.url), 'utf8');
  // One background binding, of the owner's own transport and workspace scope.
  expect(owner.match(/scopedOwner\?\.background\(/g)).toHaveLength(1);
  expect(owner).toMatch(
    /const historyAccess = scopedOwner\?\.background\(\{\s+login: options\.networkLogin!,\s+scope: \{\s+kind: 'workspace',/,
  );
  // Both entry points use the scoped background transport. Only a manual command asks for its manual allowance.
  const start = owner.indexOf(
      "history: (command: import('../account/historyMaintenance').HistoryOwnerCommand) =>",
    ),
    end = owner.indexOf('remove: (target: string) =>', start);
  expect(owner.slice(start, end)).toMatch(
    /command,\s+typeof command === 'string' \? historyAccess\.forManualCommand\(\) : historyAccess,\s+\);/,
  );
  expect(owner).toMatch(/historyAvailability: historyAccess\.availability,/);
  expect(owner.match(/historyAccess\b/g)).toHaveLength(5);
  expect(native).toMatch(/access: BackgroundAccess,\s+\) \{\s+return runHistoryCommand\(/);
});

// Added at review (phase 578): the coordinating session's own wrong variants that the delivered
// cases did not catch.

it('a reply that was lost is not a refusal for capacity: a paced command ends on it, the publish is sent once, and every admission is given back (phase 578, at review)', async () => {
  const a = await account(100);
  const { access, log } = pacedAccess(a);
  a.loseReplyTo('publish');
  const lost = await within(settled(a.run('create', a.direct, access)), 20000, 'create');
  // The service applied the publish. Sending it again is Resume's business, with the saved bytes.
  expect('error' in lost && lost.error).toBeInstanceOf(HistoryTransportUnavailable);
  expect('error' in lost && namedHistoryFailure(lost.error)).toBe('history-unreachable');
  expect(a.requests.filter((r) => r === 'publish')).toHaveLength(1);
  expect(a.service.pending).toBe(await historyCheckpointHash(a.saved()!.attempt!.checkpoint));
  expect(log.length).toBeGreaterThan(0);
  for (const entry of log) expect(entry.released).toBeDefined();
  erased(a);

  // The same for a read that fails for another reason: its admission is given back too.
  const failing = await account(100);
  const paced = pacedAccess(failing);
  failing.failReads();
  await within(settled(failing.run('create', failing.direct, paced.access)), 20000, 'create');
  expect(paced.log.length).toBeGreaterThan(0);
  for (const entry of paced.log) expect(entry.released).toBeDefined();
  erased(failing);
});

it('the request bytes of a replay read refused for capacity are erased before the next is signed (phase 578, at review)', async () => {
  const a = await account(100);
  const { access } = pacedAccess(a);
  let reads = 0;
  a.throttle((label) => label === 'read-v2' && ++reads >= 2 && reads <= 4);
  // Looked at when the next request goes out, not after the command: by then every array is erased.
  const erasedByNext: boolean[] = [];
  a.onSent(() => {
    for (const bytes of a.refusedReads.slice(erasedByNext.length))
      erasedByNext.push(bytes.length > 0 && bytes.every((byte) => byte === 0));
  });
  expect(await within(a.run('create', a.direct, access), 20000, 'create')).toMatchObject({
    sequence: 1,
    pending: 'none',
  });
  expect(a.refusedReads).toHaveLength(3);
  expect(erasedByNext).toEqual([true, true, true]);
  erased(a);
});

it('round 2, C: an exchange checks progress before it creates its expiry, so a progress read that goes through the storage queue and takes 31 s cannot leave a signed request to expire unsent (Codex finding 3)', async () => {
  // Codex's control: custody is replaced at the first admission, so the next progress check is a
  // storage read, and that read takes 31 s.
  const a = await account(3),
    s = besideSync(a);
  const actualNow = Date.now.bind(Date);
  let offset = 0,
    loads = 0,
    admissions = 0;
  vi.spyOn(Date, 'now').mockImplementation(() => actualNow() + offset);
  const storage = {
    ...a.storage,
    load: async (...args: Parameters<typeof a.storage.load>) => {
      const value = await a.storage.load(...args);
      if (++loads === 2) offset += 31_000;
      return value;
    },
  };
  const background: BackgroundAccess = {
    ...a.access,
    async admit() {
      admissions++;
      if (admissions === 1) s.replaceCustody();
      return () => {};
    },
  };
  const left: number[] = [];
  a.onSent((_label, signed) => left.push(signed.expires - Date.now()));
  // Every request signed is sent: the slow read came before the expiry, so none was built afresh.
  const real = crypto.subtle.sign.bind(crypto.subtle);
  let signs = 0;
  vi.spyOn(crypto.subtle, 'sign').mockImplementation(
    async (...args: Parameters<SubtleCrypto['sign']>) => {
      signs++;
      return real(...args);
    },
  );
  const result = await within(settled(s.run('inspect', storage, background)), 20000, 'inspect');
  expect('error' in result ? String(result.error) : 'none').toBe('none');
  expect(loads).toBeGreaterThanOrEqual(2);
  // Every request went out with all but the moment of signing of its 30 s still ahead.
  expect(left.length).toBeGreaterThan(0);
  for (const ms of left) expect(ms).toBeGreaterThan(29_000);
  expect(signs).toBe(left.length);
  erased(a);
});

it('round 2, C: custody that changes while an exchange is signed makes the check after signing a storage read; when that read takes 31 s the request is not sent but built and signed afresh, and goes out with its whole 30 s ahead', async () => {
  const a = await account(3),
    s = besideSync(a);
  const actualNow = Date.now.bind(Date);
  let offset = 0,
    loads = 0,
    admissions = 0,
    armed = false,
    signs = 0;
  vi.spyOn(Date, 'now').mockImplementation(() => actualNow() + offset);
  const real = crypto.subtle.sign.bind(crypto.subtle);
  vi.spyOn(crypto.subtle, 'sign').mockImplementation(
    async (...args: Parameters<SubtleCrypto['sign']>) => {
      signs++;
      // The first exchange's signing: custody changes meanwhile (another storage task saved).
      if (armed) {
        armed = false;
        s.replaceCustody();
      }
      return real(...args);
    },
  );
  const storage = {
    ...a.storage,
    load: async (...args: Parameters<typeof a.storage.load>) => {
      const value = await a.storage.load(...args);
      // The read after the opening one is the check after that signing, and it takes 31 s.
      if (++loads === 2) offset += 31_000;
      return value;
    },
  };
  const background: BackgroundAccess = {
    ...a.access,
    async admit() {
      if (++admissions === 1) armed = true;
      return () => {};
    },
  };
  const left: number[] = [];
  a.onSent((_label, signed) => left.push(signed.expires - Date.now()));
  const result = await within(settled(s.run('inspect', storage, background)), 20000, 'inspect');
  expect('error' in result ? String(result.error) : 'none').toBe('none');
  expect(loads).toBeGreaterThanOrEqual(2);
  expect(left.length).toBeGreaterThan(0);
  for (const ms of left) expect(ms).toBeGreaterThan(29_000);
  // The request signed before the slow read was never sent.
  expect(signs).toBe(left.length + 1);
  erased(a);
});

it('round 2, C: progress saved behind the command while an exchange is signed is still refused before the request is sent: the check after signing stays (phase 578)', async () => {
  const a = await account(3),
    s = besideSync(a);
  expect(await settled(s.run('create'))).not.toHaveProperty('error');
  expect(a.saved()).not.toBeNull();
  let admissions = 0,
    armed = false;
  const real = crypto.subtle.sign.bind(crypto.subtle);
  vi.spyOn(crypto.subtle, 'sign').mockImplementation(
    async (...args: Parameters<SubtleCrypto['sign']>) => {
      if (armed) {
        armed = false;
        a.overwriteSaved(null);
        s.replaceCustody();
      }
      return real(...args);
    },
  );
  const background: BackgroundAccess = {
    ...a.access,
    async admit() {
      if (++admissions === 1) armed = true;
      return () => {};
    },
  };
  let sent = 0;
  a.onSent(() => sent++);
  const result = await within(settled(s.run('inspect', a.storage, background)), 20000, 'inspect');
  expect('error' in result ? String(result.error) : 'none').toMatch(/History progress changed/);
  expect(sent).toBe(0);
  erased(a);
});

// At the review of the second round (phase 578), by the coordinating session.

it('a request the transport held back at dispatch is waited out by the real command and built afresh, for a replay read and for an exchange: nothing held back reaches the service, the command finishes, and each new wait keeps the time the request first began waiting (phase 578, at review, second round)', async () => {
  const a = await account(100);
  const paced = pacedAccess(a);
  // What the scoped transport does at dispatch, in front of the fixture's service: three replay
  // reads in a row and the first two publishes are held back before they are sent.
  let reads = 0,
    publishes = 0;
  const sinces: (number | undefined)[] = [],
    heldAt: number[] = [];
  const access: BackgroundAccess = {
    ...paced.access,
    admit(signal, since) {
      sinces.push(since);
      return paced.access.admit(signal, since);
    },
    fetch: async (path: string, init: RequestInit) => {
      const label =
        path === '/account/history/v1/checkpoint'
          ? (JSON.parse(String(init.body)) as { action: string }).action
          : 'read-v2';
      if (
        (label === 'read-v2' && ++reads >= 3 && reads <= 5) ||
        (label === 'publish' && ++publishes <= 2)
      ) {
        heldAt.push(sinces.length - 1);
        throw new BackgroundHeldBack();
      }
      return a.access.fetch(path, init);
    },
  };
  const sent: { label: string; nonce: string }[] = [];
  a.onSent((label, signed) => sent.push({ label, nonce: signed.nonce }));
  expect(await within(a.run('create', a.direct, access), 20000, 'create')).toMatchObject({
    sequence: 1,
    pending: 'none',
  });
  expect(heldAt).toHaveLength(5);
  // The service saw exactly a Create's requests, the publish once, each with its own nonce.
  expect(sent).toHaveLength(requestsOfCreate(100));
  expect(sent.filter((r) => r.label === 'publish')).toHaveLength(1);
  expect(new Set(sent.map((r) => r.nonce)).size).toBe(sent.length);
  // One admission for each attempt, every one given back.
  expect(paced.log).toHaveLength(sent.length + 5);
  expect(paced.log.every((entry) => entry.released !== undefined)).toBe(true);
  // The wait after a hold-back carries the time of the wait before it; a new request does not.
  for (const at of heldAt) {
    expect(sinces[at]).toBeTypeOf('number');
    expect(sinces[at + 1]).toBe(sinces[at]);
  }
  expect(new Set(sinces).size).toBe(sent.length);
  erased(a);
});

it('the bound on the check after signing, from both sides: one that took 12 s, well inside the 30 s lifetime, still means the exchange is built afresh, and one that took 9 s does not (phase 578, at review, second round)', async () => {
  for (const [slowMs, rebuilt] of [
    [12_000, 1],
    [9_000, 0],
  ] as const) {
    const a = await account(3),
      s = besideSync(a);
    const actualNow = Date.now.bind(Date);
    let offset = 0,
      loads = 0,
      admissions = 0,
      armed = false,
      signs = 0;
    vi.spyOn(Date, 'now').mockImplementation(() => actualNow() + offset);
    const real = crypto.subtle.sign.bind(crypto.subtle);
    vi.spyOn(crypto.subtle, 'sign').mockImplementation(
      async (...args: Parameters<SubtleCrypto['sign']>) => {
        signs++;
        // The first exchange's signing: custody changes meanwhile, so the check after it is a
        // storage read.
        if (armed) {
          armed = false;
          s.replaceCustody();
        }
        return real(...args);
      },
    );
    const storage = {
      ...a.storage,
      load: async (...args: Parameters<typeof a.storage.load>) => {
        const value = await a.storage.load(...args);
        if (++loads === 2) offset += slowMs;
        return value;
      },
    };
    const background: BackgroundAccess = {
      ...a.access,
      async admit() {
        if (++admissions === 1) armed = true;
        return () => {};
      },
    };
    const left: number[] = [];
    a.onSent((_label, signed) => left.push(signed.expires - Date.now()));
    const result = await within(settled(s.run('inspect', storage, background)), 20000, 'inspect');
    expect('error' in result ? String(result.error) : 'none').toBe('none');
    expect(loads).toBeGreaterThanOrEqual(2);
    expect(left.length).toBeGreaterThan(0);
    expect(signs).toBe(left.length + rebuilt);
    // Built afresh, every request goes out with its whole lifetime ahead; sent after a 9 s check,
    // the first goes out with what is left of it, inside the bound.
    if (rebuilt) for (const ms of left) expect(ms).toBeGreaterThan(29_000);
    else {
      expect(left[0]!).toBeLessThanOrEqual(30_000 - slowMs);
      expect(left[0]!).toBeGreaterThan(30_000 - slowMs - 1_000);
      for (const ms of left.slice(1)) expect(ms).toBeGreaterThan(29_000);
    }
    erased(a);
    vi.restoreAllMocks();
  }
});

// Phase 579: a command tells its observer what it does, for the progress text only. These cases
// drive the real runner with an observer on its steps, as the owner's entry hands it one, and
// compare it with the same command run without one.

/** Each event the command told, with when, beside each request as it was sent. */
function watched(a: Account) {
  const log: { at: number; event?: HistoryCommandEvent; sent?: string }[] = [];
  a.onSent((label) => log.push({ at: Date.now(), sent: label }));
  return {
    log,
    observe: (event: HistoryCommandEvent) => {
      log.push({ at: Date.now(), event });
    },
  };
}
/** What a command did, apart from nonces, signatures and times: what it sent in order, what it
 * did in storage in order, and what it returned. */
async function outcome(a: Account, run: Promise<unknown>, ms = 120000) {
  const result = await within(settled(run), ms, 'command');
  return {
    result: 'error' in result ? { error: String(result.error) } : result.value,
    requests: [...a.requests],
    ops: [...a.ops],
    steps: a.steps.map((s) => s.kind + ':' + s.ops.join(',')),
    saved:
      a.saved() === null
        ? null
        : { attempt: a.saved()!.attempt === null, discard: a.saved()!.discard },
  };
}

it('phase 579: a Create at 2,207 positions tells its observer each of its five steps in order, every reply and both replays’ counts up to the total, its last reply after its last request, and sends exactly what it sends without one', async () => {
  const a = await account(2207);
  const { access } = pacedAccess(a);
  const w = watched(a);
  const seen = await outcome(a, a.run('create', { ...a.direct, observe: w.observe }, access));
  expect(seen.result).toMatchObject({ sequence: 1, pending: 'none' });
  const events = w.log.filter((x) => x.event).map((x) => x.event!);
  // Folded as the owner folds them: the plan's five steps, each entered once, in order.
  const tracker = trackHistoryCommand('create', 1, 0);
  const steps: string[] = [];
  for (const [i, e] of events.entries()) {
    if (e.kind === 'begin') {
      expect(i).toBe(0);
      expect(e).toEqual({ kind: 'begin', devices: 1 });
      continue;
    }
    tracker.record(e, i);
    const f = tracker.facts();
    const s = `${f.step} of ${f.steps}: ${f.activity}`;
    if (steps.at(-1) !== s) steps.push(s);
  }
  expect(steps).toEqual([
    '1 of 5: check',
    '2 of 5: prepare',
    '3 of 5: send',
    '4 of 5: verify',
    '5 of 5: record',
  ]);
  // Every request the command sent has its reply told once, and nothing else is told as one.
  const sent = w.log.filter((x) => x.sent).length;
  expect(sent).toBe(requestsOfCreate(2207));
  expect(events.filter((e) => e.kind === 'answered')).toHaveLength(sent);
  // Each request waited for its admission (told before), then started (told after).
  expect(events.filter((e) => e.kind === 'waiting')).toHaveLength(sent);
  expect(events.filter((e) => e.kind === 'sending')).toHaveLength(sent);
  // Two replays, each counting up from 0 to all 2,207 uploads, by pages of 8.
  const counts = events.flatMap((e) =>
    e.kind === 'replay' && e.progress.stage === 'history' ? [e.progress.completed] : [],
  );
  const starts = counts.flatMap((c, i) => (c === 0 ? [i] : []));
  expect(starts).toHaveLength(2);
  for (const [r, from] of starts.entries()) {
    const run = counts.slice(from, starts[r + 1]);
    expect(run[0]).toBe(0);
    expect(run.at(-1)).toBe(2207);
    expect(run).toHaveLength(Math.ceil(2207 / 8) + 1);
    for (let i = 1; i < run.length; i++) expect(run[i]!).toBeGreaterThan(run[i - 1]!);
  }
  expect(tracker.facts()).toMatchObject({
    answered: sent,
    replayTotal: 2207,
    pages: 2 * Math.ceil(2207 / 8),
  });
  // The last reply is told after the last request went out; the command's end is told last.
  const lastIndex = (match: (x: (typeof w.log)[number]) => boolean) => {
    for (let i = w.log.length - 1; i >= 0; i--) if (match(w.log[i]!)) return i;
    return -1;
  };
  const lastSent = lastIndex((x) => !!x.sent);
  const lastAnswer = lastIndex((x) => x.event?.kind === 'answered');
  expect(lastAnswer).toBeGreaterThan(lastSent);
  expect(w.log.at(-1)!.event).toEqual({ kind: 'end' });
  erased(a);

  // The same command with no observer: the same requests in the same order, the same storage
  // work in the same steps, the same result.
  const b = await account(2207);
  const plain = await outcome(b, b.run('create', b.direct, pacedAccess(b).access));
  expect(plain).toEqual(seen);
  erased(b);
}, 300000);

it('phase 579: an observer that throws, one whose promise never settles and one whose promise rejects change nothing the command sends, saves or returns, and hold up nothing', async () => {
  const run = async (observe?: (e: HistoryCommandEvent) => unknown) => {
    const a = await account(100);
    const { access } = pacedAccess(a);
    const steps = observe
      ? { ...a.direct, observe: observe as (e: HistoryCommandEvent) => void }
      : a.direct;
    const started = Date.now();
    const seen = await outcome(a, a.run('create', steps, access), 20000);
    erased(a);
    return { seen, ms: Date.now() - started };
  };
  const unhandled: unknown[] = [];
  const onUnhandled = (reason: unknown) => unhandled.push(reason);
  process.on('unhandledRejection', onUnhandled);
  try {
    const plain = await run();
    expect(plain.seen.result).toMatchObject({ sequence: 1, pending: 'none' });
    let thrown = 0,
      pending = 0,
      rejected = 0;
    const throwing = await run(() => {
      thrown++;
      throw Error('the progress text failed');
    });
    const never = await run(() => {
      pending++;
      return new Promise(() => {});
    });
    const rejecting = await run(() => {
      rejected++;
      return Promise.reject(Error('the progress text failed later'));
    });
    for (const other of [throwing, never, rejecting]) expect(other.seen).toEqual(plain.seen);
    // Each was told every event, and none held the command up past the plain run's own time.
    for (const n of [thrown, pending, rejected]) expect(n).toBeGreaterThan(50);
    for (const other of [throwing, never, rejecting])
      expect(other.ms).toBeLessThan(plain.ms + 5000);
    // A rejected promise is not left unhandled.
    await new Promise((r) => setTimeout(r, 50));
    expect(unhandled).toEqual([]);
    // A command that fails tells its observer it ended, after the failure, as one that succeeds.
    const failing = await account(100);
    const w = watched(failing);
    failing.failReads();
    const failed = await outcome(
      failing,
      failing.run('create', { ...failing.direct, observe: w.observe }, pacedAccess(failing).access),
      20000,
    );
    expect(failed.result).toMatchObject({
      error: expect.stringContaining('Accepted writing is unavailable'),
    });
    expect(w.log.at(-1)!.event).toEqual({ kind: 'end' });
    expect(w.log.filter((x) => x.event?.kind === 'end')).toHaveLength(1);
    erased(failing);
  } finally {
    process.off('unhandledRejection', onUnhandled);
  }
}, 120000);

it('phase 579: the owner hands every history command, the page’s and the automatic scheduler’s, an observer on its steps, and shows one progress view (source text)', () => {
  const owner = readFileSync(new URL('../src/crdt/accountReceive.ts', import.meta.url), 'utf8');
  const bridge = readFileSync(
    new URL('../src/crdt/accountSessionBridge.ts', import.meta.url),
    'utf8',
  );
  // One store for the owner, stopped with it.
  expect(owner.match(/createHistoryCommandProgress\(/g)).toHaveLength(1);
  expect(owner).toMatch(/const historyProgress = createHistoryCommandProgress\(carrier\.signal\);/);
  // The one history entry gives the command's steps an observer for that command, then runs it.
  const start = owner.indexOf(
      "history: (command: import('../account/historyMaintenance').HistoryOwnerCommand) =>",
    ),
    end = owner.indexOf('remove: (target: string) =>', start);
  expect(owner.slice(start, end)).toMatch(
    /steps = \{\s+\.\.\.steps,\s+compared: comparedHistory,\s+observe: historyProgress\.observer\(\s*typeof command === 'string' \? command : command\.command,?\s*\),?\s*\};\s+return runNativeHistoryMaintenance\(\s+steps,/,
  );
  // Its view is on the devices the session bridge publishes, and the bridge watches it.
  expect(owner).toMatch(/historyCommand: historyProgress\.view,/);
  expect(bridge).toMatch(
    /if \(source\.devices\.historyCommand\) attach\(source\.devices\.historyCommand\.onStatus\(observe\)\);/,
  );
  expect(bridge).toMatch(/const command = source\.devices\.historyCommand\?\.status;/);
});

it('phase 579, at review: a command with an observer waits on the allowance exactly as one without: one admission for every request, granted before the request is signed and held until it is answered', async () => {
  const run = async (observed: boolean) => {
    const a = await account(100);
    const { access, log } = pacedAccess(a);
    const sent: { expires: number; at: number }[] = [];
    const events: HistoryCommandEvent[] = [];
    a.onSent((_label, signed) => sent.push({ expires: signed.expires, at: Date.now() }));
    const steps = observed
      ? {
          ...a.direct,
          observe: (event: HistoryCommandEvent) => {
            events.push(event);
          },
        }
      : a.direct;
    expect(await within(a.run('create', steps, access), 60000, 'create')).toMatchObject({
      sequence: 1,
      pending: 'none',
    });
    erased(a);
    return { log, sent, events };
  };
  const plain = await run(false);
  const seen = await run(true);
  expect(plain.events).toHaveLength(0);
  expect(seen.events.length).toBeGreaterThan(50);
  for (const r of [plain, seen]) {
    expect(r.sent).toHaveLength(requestsOfCreate(100));
    // One admission for every request, and nothing sent without one.
    expect(r.log).toHaveLength(r.sent.length);
    for (const [i, request] of r.sent.entries()) {
      // Signed with its 30 s lifetime after its admission was granted.
      expect(request.expires).toBeGreaterThanOrEqual(r.log[i]!.granted + 30000);
      // The admission is held until the request has been answered, and the next waits for it.
      expect(r.log[i]!.released).toBeGreaterThanOrEqual(request.at);
      if (i) expect(r.log[i]!.granted).toBeGreaterThanOrEqual(r.log[i - 1]!.released!);
    }
  }
}, 120000);

it('phase 579, at review: a request refused for capacity is not told as a reply: the observer hears one reply for each request the service answered, and a wait and a start for every attempt', async () => {
  // Five refusals in a row on one replay read and four on the publish, as in phase 578's case.
  let reads = 0,
    publishes = 0;
  const a = await account(100);
  const { access } = pacedAccess(a);
  let sent = 0;
  a.onSent(() => sent++);
  a.throttle(
    (label: string) =>
      (label === 'read-v2' && ++reads >= 3 && reads <= 7) ||
      (label === 'publish' && ++publishes <= 4),
  );
  const events: HistoryCommandEvent[] = [];
  const tracker = trackHistoryCommand('create', 1, 0);
  const observe = (event: HistoryCommandEvent) => {
    events.push(event);
    if (event.kind !== 'begin') tracker.record(event, events.length);
  };
  expect(
    await within(a.run('create', { ...a.direct, observe }, access), 20000, 'create'),
  ).toMatchObject({ sequence: 1, pending: 'none' });
  // Nine attempts were refused and sent again.
  expect(sent).toBe(requestsOfCreate(100) + 9);
  // A reply is told once for each request the service answered, never for a refusal.
  expect(events.filter((e) => e.kind === 'answered')).toHaveLength(requestsOfCreate(100));
  expect(tracker.facts().answered).toBe(requestsOfCreate(100));
  // Every attempt started after a wait: a refusal puts its request back to waiting.
  expect(events.filter((e) => e.kind === 'sending')).toHaveLength(sent);
  expect(events.filter((e) => e.kind === 'waiting')).toHaveLength(sent);
  erased(a);
}, 60000);
