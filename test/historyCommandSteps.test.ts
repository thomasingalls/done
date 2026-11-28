// @vitest-environment node
// Phase 569: the history command's storage work is a few short, self-contained steps around work
// that needs no storage. These cases drive the real orchestrator (`runHistoryCommand`, as the
// native owner drives it) with its real timeline check, transports, cold replay, checkpoint work
// and `runHistoryMaintenance`, on a real single-device account with signed service pages. Only
// the storage operations are fakes, and each refuses to run outside a step of its own.
// Phase 571: Create no longer reads this device's own writing. The fake storage still offers that
// read (`local`, as the storage of 0976dd619 did), holding an edit the service never accepted, so
// that a command which still read it would show it.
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
import { HistoryRefusal } from '../src/account/historyFailure';
import type { ScopedAccess } from '../src/account/scopedTransport';
// @ts-expect-error Shared real-protocol JavaScript fixture.
import { sourceFixture } from './account-membership/replacement-source-fixture.mjs';
// @ts-expect-error Shared real-protocol JavaScript fixture.
import { signed, hash } from './account-membership/fixtures.mjs';

const ZERO = '00'.repeat(32);
const clean: (() => void)[] = [];
afterEach(() => {
  clean.splice(0).forEach((f) => f());
  vi.restoreAllMocks();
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
  return {
    order,
    run<T>(label: string, operation: () => Promise<T>): Promise<T> {
      const previous = tail;
      const result = (async () => {
        await previous;
        order.push(label);
        return operation();
      })();
      tail = result.then(
        () => {},
        () => {},
      );
      return result;
    },
  };
}

type Task = { live: boolean; kind: 'read' | 'write'; ops: string[] };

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
      service.pending = h;
      service.records.set(h, { checkpoint: cp, admission: null });
      return page(r, cp, null);
    }
    if (r.action === 'admit') {
      const a = r.payload as HistoryCheckpointAdmission,
        held = service.records.get(a.checkpointHash)!;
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
        const body = JSON.stringify({ ok: true, page: await exchange(r) });
        return new Response(body, {
          status: 200,
          headers: { 'content-type': 'application/json' },
        });
      }
      expect(path).toBe('/account/delivery/read-v2');
      const request = init.body as Uint8Array,
        r = JSON.parse(Buffer.from(request).toString());
      requests.push('read-v2');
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
    if (task.kind !== kind) throw Error(`${op} in a ${task.kind} step`);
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
    run: (command: HistoryMaintenanceCommand, steps = direct) =>
      runHistoryCommand(steps, storage, command, access),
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
    // The read of own writing was one step of its own at 0976dd619: 27 steps then, 26 now.
    expect(a.ops).not.toContain('local');
    expect(a.docs).toEqual([]);
    expect(a.steps).toHaveLength(26);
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
  expect(a.ops).toEqual(['open', 'custody', 'load']);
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

it('queue arm B (production in phase 569): with the whole command one queued task, a send and a receive wait for it to end', async () => {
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

it('the live owner runs every history step on the one task it holds: arm B (source text)', () => {
  // The native wiring runs only inside the Account Worker, which no unit or node test drives.
  const owner = readFileSync(new URL('../src/crdt/accountReceive.ts', import.meta.url), 'utf8');
  const start = owner.indexOf(
      "history: (command: import('../account/historyMaintenance').HistoryMaintenanceCommand) =>",
    ),
    end = owner.indexOf('remove: (target: string) =>', start);
  expect(start).toBeGreaterThan(0);
  const block = owner.slice(start, end);
  expect(block).toMatch(/=>\s+runCaptureTask\(async \(task\) => \{\s+await assertCurrent\(task\);/);
  expect(block).not.toContain('runNetworkTask');
  expect(
    block.match(/if \(pendingPromotions\) throw new HistoryReceivePending\(\);/g),
  ).toHaveLength(1);
  expect(block).toContain("await import('./historyOwner')");
  expect(block).toMatch(
    /signal: task\.signal,\s+guard: \(\) => task\.step\(\(\) => \{\}\),\s+read: \(work\) => work\(task\),\s+write: \(work\) => work\(task\),/,
  );
  expect(block.match(/await refreshCustody\(\);/g)).toHaveLength(1);
  expect(block).toMatch(/\} finally \{\s+await refreshCustody\(\);\s+\}\s+\}\),\s+$/);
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
