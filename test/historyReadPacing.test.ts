// @vitest-environment node
// Phase 578: history reads are paced so sync keeps its share of the service's request allowance.
// These cases drive the real scoped transport (with its mirror of the allowance), the real pacing
// of history requests and the real request-budget code of the account service
// (account-service/requestBudget.ts), on a fake clock. Only the network and the service's answers
// are fakes: each request is admitted or refused by the service's own budget, as scoped-http.ts
// does, and held for a service time before it answers.
//
// The history command here is its request pattern, not its cryptography: a single-device Create
// sends seven exchanges and replays the accepted uploads twice, a page of 8 positions a request
// (test/historyCommandSteps.test.ts counts the same). The real command's wiring of the same pacing
// (every request built and signed after its own admission) is in test/historyCommandSteps.test.ts.
import { afterEach, beforeEach, expect, it, vi } from 'vitest';
import {
  BackgroundHeldBack,
  NetworkLoginUnavailable,
  NetworkThrottled,
  ScopedTransport,
  type BackgroundAccess,
  type GrantBinding,
  type ScopedAccess,
} from '../src/account/scopedTransport';
import {
  BACKGROUND_PACING,
  RequestAllowance,
  SESSION_ALLOWANCE,
} from '../src/account/requestPacing';
import {
  heldBackAtDispatch,
  pacedHistoryRequests,
  refusedForCapacity,
} from '../src/account/historyPacing';
import { namedHistoryFailure } from '../src/account/historyFailure';
import { HistoryTransportUnavailable } from '../src/account/historyHttp';
import { privateDeliveryPost } from '../src/account/privateDeliveryHttp';
import { grantActions, GRANT_LIFETIME_MS } from '../account-protocol/scopedGrant';
import type { AuthorityPin } from '../account-protocol/authority';

// The account service's own request budget, not a re-implementation of it. Loaded at run time: the
// app's TypeScript project cannot list a service file (TS6307), and product code does not import
// the service. The shape below is what scoped-http.ts uses of it.
type Reservation = (() => void) & {
  reserveWork(total: number): boolean;
  settleWork(started: number): void;
};
const { REQUEST_LIMITS, ScopedRequestBudget } = (await import(
  /* @vite-ignore */ new URL('../account-service/requestBudget.ts', import.meta.url).href
)) as {
  REQUEST_LIMITS: { sessionBurst: number; sessionPerSecond: number; sessionActive: number };
  ScopedRequestBudget: new (now?: () => number) => {
    acquire(key: string): Reservation | undefined;
  };
};

const pin: AuthorityPin = {
  v: 1,
  serviceId: '11'.repeat(16),
  origin: 'http://localhost:53221',
  rpId: 'localhost',
  authRoot: '22'.repeat(32),
};
// Identifiers in the service's format (43 base64url characters).
const SESSION = 'S'.repeat(42) + 'A',
  ACCOUNT = 'C'.repeat(42) + 'A',
  scope = {
    kind: 'workspace' as const,
    workspaceId: '33'.repeat(16),
    credentialId: '44'.repeat(16),
  };
const GRANT_TOKEN = 'A'.repeat(43);

beforeEach(() => {
  vi.useFakeTimers({
    toFake: ['setTimeout', 'clearTimeout', 'setInterval', 'clearInterval', 'Date', 'performance'],
    now: 1_900_000_000_000,
  });
  vi.stubGlobal('location', { origin: pin.origin });
});
afterEach(() => {
  vi.useRealTimers();
  vi.unstubAllGlobals();
  vi.restoreAllMocks();
});

const sleep = (ms: number, signal?: AbortSignal) =>
  new Promise<void>((resolve, reject) => {
    if (signal?.aborted) return reject(signal.reason);
    const timer = setTimeout(() => {
      signal?.removeEventListener('abort', stop);
      resolve();
    }, ms);
    const stop = () => {
      clearTimeout(timer);
      reject(signal!.reason);
    };
    signal?.addEventListener('abort', stop, { once: true });
  });
/** A real fetch rejects the moment its signal stops, whatever the service is still doing with the
 * request (added at review: without it a request the device abandoned stayed pending on the device
 * until the service had finished, so the transport never saw it stopped). */
const stoppable = <T>(work: Promise<T>, signal?: AbortSignal) =>
  !signal
    ? work
    : new Promise<T>((resolve, reject) => {
        if (signal.aborted) return reject(signal.reason);
        const stop = () => reject(signal.reason);
        signal.addEventListener('abort', stop, { once: true });
        const settle = () => signal.removeEventListener('abort', stop);
        work.then(
          (value) => (settle(), resolve(value)),
          (cause: unknown) => (settle(), reject(cause)),
        );
      });
const text = (body: unknown) =>
  typeof body === 'string' ? body : new TextDecoder().decode(body as Uint8Array);
const binary = (value: unknown) => new TextEncoder().encode(JSON.stringify(value));

type Kind = 'history' | 'sync' | 'grant' | 'other';
type Entry = {
  t: number;
  path: string;
  kind: Kind;
  status: number;
  id?: number;
  expired?: boolean;
  /** When the service released its place (round 2: to measure occupancy). */
  end?: number;
};

/** The account service as the device meets it: its real per-session request budget, a service time
 * per admitted request, and answers the device accepts. A history request whose signed expiry has
 * passed is refused, as the service refuses an expired signed request. */
function service(serviceMs: number, syncMs = serviceMs) {
  const budget = new ScopedRequestBudget();
  const log: Entry[] = [];
  return {
    budget,
    log,
    async handle(path: string, body: unknown, signal?: AbortSignal): Promise<Response> {
      const value = path.startsWith('/account/grant/') ? null : JSON.parse(text(body));
      const kind: Kind = path.startsWith('/account/grant/')
        ? 'grant'
        : (value as { kind: Kind }).kind;
      const id = (value as { id?: number } | null)?.id;
      // A grant the service no longer knows (round 2): refused before any budget is taken, as
      // scoped-http.ts refuses an unknown grant token.
      if ((value as { refuse?: string } | null)?.refuse === 'grant-required') {
        log.push({
          t: performance.now(),
          path,
          kind,
          status: 401,
          ...(id !== undefined ? { id } : {}),
        });
        return Response.json(
          { v: 1, kind: 'authorization-refused', refusal: 'grant-required' },
          { status: 401 },
        );
      }
      const reservation = budget.acquire(SESSION);
      const t = performance.now();
      // A batch reserves one unit for each inner read before any runs (scoped-http.ts).
      const inner = (value as { reads?: number } | null)?.reads ?? 1;
      if (reservation && inner > 1 && !reservation.reserveWork(inner)) {
        reservation.settleWork(0);
        reservation();
        log.push({ t, path, kind, status: 429, ...(id !== undefined ? { id } : {}) });
        return Response.json(
          { v: 1, kind: 'authorization-refused', refusal: 'capacity' },
          { status: 429 },
        );
      }
      if (!reservation) {
        log.push({ t, path, kind, status: 429, ...(id !== undefined ? { id } : {}) });
        return Response.json(
          { v: 1, kind: 'authorization-refused', refusal: 'capacity' },
          { status: 429 },
        );
      }
      try {
        // A request the device has abandoned that the service goes on working on, as it does.
        const hold = (value as { hold?: number } | null)?.hold;
        if (hold !== undefined) {
          log.push({ t, path, kind, status: 200, ...(id !== undefined ? { id } : {}) });
          await sleep(hold);
          return Response.json({ ok: true });
        }
        const expires = (value as { expires?: number } | null)?.expires;
        if (expires !== undefined && expires < Date.now()) {
          log.push({
            t,
            path,
            kind,
            status: 409,
            expired: true,
            ...(id !== undefined ? { id } : {}),
          });
          return Response.json({ v: 1, kind: 'unknown', reason: 'expired' }, { status: 409 });
        }
        const entry: Entry = { t, path, kind, status: 200, ...(id !== undefined ? { id } : {}) };
        log.push(entry);
        try {
          await sleep(kind === 'sync' ? syncMs : serviceMs, signal);
        } finally {
          entry.end = performance.now();
        }
        if (path === '/account/grant/v1/begin')
          return Response.json({
            ok: true,
            stage: 'challenge',
            challenge: {
              v: 1,
              pin,
              accountId: ACCOUNT,
              sessionId: SESSION,
              scope,
              head: '00'.repeat(32),
              actions: grantActions(scope),
              challengeId: 'H'.repeat(42) + 'A',
              expiresAt: Date.now() + 60000,
            },
          });
        if (path === '/account/grant/v1/finish')
          return Response.json({
            ok: true,
            stage: 'granted',
            grantToken: GRANT_TOKEN,
            expiresAt: Date.now() + GRANT_LIFETIME_MS,
            scope,
          });
        if (path === '/account/history/v1/checkpoint') return Response.json({ ok: true });
        return new Response(new Uint8Array([1, 2, 3]), {
          headers: { 'content-type': 'application/octet-stream' },
        });
      } finally {
        reservation.settleWork(inner);
        reservation();
      }
    },
  };
}

/** One device's owner: its scoped transport, sync access and background (history) access, on a
 * network with `rttMs` of delay (at least 2 ms, so that no request takes no time). */
function device(svc: ReturnType<typeof service>, rttMs = 2) {
  const stop = new AbortController(),
    loginStop = new AbortController();
  const dispatched = new Map<number, number>();
  const network = async (url: URL | RequestInfo, init?: RequestInit) => {
    const path = new URL(String(url)).pathname;
    const id = path.startsWith('/account/grant/')
      ? undefined
      : (JSON.parse(text(init!.body)) as { id?: number }).id;
    if (id !== undefined && !dispatched.has(id)) dispatched.set(id, performance.now());
    // A connection that fails on its own, before the service, as a request a proxy drops does.
    if (
      (
        JSON.parse(path.startsWith('/account/grant/') ? '{}' : text(init!.body)) as {
          fail?: boolean;
        }
      ).fail
    )
      throw new TypeError('Failed to fetch');
    await sleep(rttMs / 2, init?.signal ?? undefined);
    const response = await stoppable(
      svc.handle(path, init!.body, init?.signal ?? undefined),
      init?.signal ?? undefined,
    );
    await sleep(rttMs / 2, init?.signal ?? undefined);
    return response;
  };
  const transport = new ScopedTransport(pin, stop.signal, network as typeof fetch);
  const binding: GrantBinding = {
    login: {
      networkSignal: loginStop.signal,
      getSnapshot: () => 'remembered',
      authorization: async () => ({
        token: 'B'.repeat(43),
        accountId: ACCOUNT,
        sessionId: SESSION,
      }),
      rejectAccess() {},
    } as unknown as GrantBinding['login'],
    scope,
    sign: async () => 'signature',
  };
  return {
    transport,
    sync: transport.bind(binding),
    history: transport.background(binding),
    dispatched,
    close() {
      stop.abort();
      loginStop.abort();
    },
    stopTransport: () => stop.abort(Error('the transport closed')),
    stopLogin: () => loginStop.abort(Error('the login ended')),
  };
}

let ids = 0;
/** A single-device Create's requests, in its order: three catalog reads, the first replay, a catalog
 * read and the publish, the second replay (admitting its own snapshot), a catalog read and the
 * admission. Each attempt builds and "signs" a fresh request with a 30 s expiry, as the real
 * command does, then sends it at once. With background access every request is paced; with sync
 * access it is sent as the command did before phase 578. */
async function create(
  access: BackgroundAccess | ScopedAccess,
  positions: number,
  signal: AbortSignal,
  record: { admitted: number[]; signed: { id: number; t: number; admitted: number }[] },
  send = 'admit' in access
    ? pacedHistoryRequests(
        {
          admit: (s) =>
            access.admit(s).then((release) => {
              record.admitted.push(performance.now());
              return release;
            }),
        },
        signal,
      )
    : <T>(attempt: () => Promise<T>) => attempt(),
) {
  const sign = () => {
    const id = ++ids;
    record.signed.push({ id, t: performance.now(), admitted: record.admitted.at(-1) ?? -1 });
    return { kind: 'history', id, expires: Date.now() + 30000 };
  };
  const exchange = () =>
    send(async () => {
      const response = await access.fetch('/account/history/v1/checkpoint', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(sign()),
        signal,
      });
      if (response.status !== 200) throw Error('History exchange refused: ' + response.status);
    });
  const read = () =>
    send(async () => {
      const page = await privateDeliveryPost(
        pin,
        access,
        'read-v2',
        binary(sign()),
        1 << 20,
        signal,
        () => {},
        true,
      );
      if (!page) throw Error('History read refused');
    });
  const replay = async () => {
    for (let after = 0; after < positions; after += 8) await read();
  };
  for (let i = 0; i < 3; i++) await exchange();
  await replay();
  await exchange();
  await exchange();
  await replay();
  await exchange();
  await exchange();
}
const requestsOf = (positions: number) => 7 + 2 * Math.ceil(positions / 8);

/** Round 2: the most and the fewest requests of `kind` the service held at once between `from` and
 * `to`, from when it admitted each to when it released its place. */
function occupancy(log: Entry[], kind: Kind, from: number, to: number) {
  const spans = log.filter((e) => e.kind === kind && e.status === 200 && e.end !== undefined);
  const times = [...new Set(spans.flatMap((e) => [e.t, e.end!]))]
    .filter((t) => t >= from && t <= to)
    .sort((x, y) => x - y);
  let most = 0,
    fewest = Infinity;
  for (const t of times) {
    const n = spans.filter((e) => e.t <= t && e.end! > t).length;
    most = Math.max(most, n);
    fewest = Math.min(fewest, n);
  }
  return { most, fewest };
}

/** Steady sync, as lanes: each lane has one request at a time, as the owner's send and receive
 * lanes do, and wants one every `every` ms, moved by up to `jitter` ms either way (a fixed
 * pseudo-random sequence). A tick that finds the lane's request still out (being retried after a
 * refusal, say) is folded into the next, as a later send or read carries what an earlier one would
 * have. */
type Sync = {
  every: number;
  path: SyncPath;
  jitter?: number;
  /** Round 2: every tick sends, whether or not the last request is still out (independently
   * overlapping requests, not a lane). */
  overlap?: boolean;
  /** Round 2: inner reads of a batch read (four when not given). */
  reads?: number;
  /** Round 2: no request after this many ms from when the device opened. */
  until?: number;
}[];
/** A batch read carries four inner reads, the most one can (INBOUND_BATCH_COUNT). */
type SyncPath = 'submit' | 'read-v2' | 'read-v2-batch';
/** Light sync, as the lab's busy device sees it: a card sent every 1.5 s, a card received every
 * 1.5 s, and receive's catalog read every 5 s. */
const LIGHT: Sync = [
  { every: 1500, path: 'submit' },
  { every: 1500, path: 'read-v2' },
  { every: 5000, path: 'read-v2' },
];

/** Runs `history` beside `sync` traffic on a fresh service and device, on the fake clock, and
 * reports what the service saw. The device runs sync alone for `warmMs` first. */
async function scenario(options: {
  history: 'paced' | 'unpaced' | 'none';
  positions?: number;
  sync?: Sync;
  warmMs?: number;
  rttMs?: number;
  serviceMs?: number;
  limitMs?: number;
  /** With no history command: how long to watch sync alone. */
  observeMs?: number;
  /** Service time of a sync request, when it differs from history's. */
  syncMs?: number;
  /** `count` sync requests at once, `at` ms after the device opened. */
  burst?: { at: number; count: number };
  /** `count` sync requests one after another, each once the one before has answered, `at` ms after
   * the device opened: one receive lane catching up. */
  lane?: { at: number; count: number };
  /** Another client of the same login session (another tab, an earlier owner) that the device's
   * mirror cannot see: `rate` requests a second from `from` to `to` ms after history starts. */
  stranger?: { from: number; to: number; rate: number };
  /** Requests the session spent just before this device's transport existed. */
  spentBefore?: number;
  /** `count` sync requests `at` ms after history starts that the device abandons after `after` ms,
   * while the service goes on working on each for `hold` ms. */
  abandoned?: { at: number; count: number; after: number; hold: number };
  /** Single sync requests at these times after history starts. */
  probes?: number[];
  /** A sync request every this many ms whose connection fails before it reaches the service. */
  failing?: number;
}) {
  const rtt = Math.max(2, options.rttMs ?? 2);
  const svc = service(options.serviceMs ?? 12, options.syncMs);
  for (let i = 0; i < (options.spentBefore ?? 0); i++) svc.budget.acquire(SESSION)?.();
  const d = device(svc, rtt);
  const stopSync = new AbortController(),
    stopHistory = new AbortController();
  const issued = new Map<number, number>();
  let syncFailures = 0,
    syncDone = 0;
  const syncRequest = (path: SyncPath, reads = 4) => {
    const id = ++ids;
    issued.set(id, performance.now());
    return privateDeliveryPost(
      pin,
      d.sync,
      path,
      binary({ kind: 'sync', id, ...(path === 'read-v2-batch' ? { reads } : {}) }),
      1 << 20,
      stopSync.signal,
      () => {},
      true,
    ).then(
      (page) => (page ? syncDone++ : stopSync.signal.aborted || syncFailures++),
      () => stopSync.signal.aborted || syncFailures++,
    );
  };
  // Each schedule sends at multiples of its interval from the moment the device opened, without
  // drift, each moved by its jitter.
  const opened = performance.now();
  let seed = 578;
  const random = () => ((seed = (seed * 1103515245 + 12345) % 2147483648) / 2147483648) * 2 - 1;
  let folded = 0;
  for (const s of options.sync ?? []) {
    let out = false;
    const tick = (n: number) =>
      setTimeout(
        () => {
          if (stopSync.signal.aborted) return;
          if (s.until !== undefined && performance.now() - opened >= s.until) return;
          if (s.overlap) void syncRequest(s.path, s.reads);
          else if (out) folded++;
          else {
            out = true;
            void syncRequest(s.path, s.reads).finally(() => (out = false));
          }
          tick(n + 1);
        },
        Math.max(0, opened + n * s.every + (s.jitter ?? 0) * random() - performance.now()),
      );
    tick(1);
  }
  if (options.burst) {
    const { at, count } = options.burst;
    setTimeout(() => {
      for (let i = 0; i < count; i++) void syncRequest('read-v2');
    }, at);
  }
  if (options.lane) {
    const { at, count } = options.lane;
    setTimeout(async () => {
      for (let i = 0; i < count && !stopSync.signal.aborted; i++) await syncRequest('read-v2');
    }, at);
  }
  await vi.advanceTimersByTimeAsync(options.warmMs ?? 10000);
  const started = performance.now();
  if (options.stranger) {
    const { from, to, rate } = options.stranger;
    const each = (t: number) =>
      setTimeout(() => {
        if (performance.now() - started >= to) return;
        void svc.handle('/account/delivery/read-v2', binary({ kind: 'other' }));
        each(1000 / rate);
      }, t);
    each(from);
  }
  if (options.abandoned) {
    const { at, count, after, hold } = options.abandoned;
    setTimeout(() => {
      for (let i = 0; i < count; i++) {
        const id = ++ids;
        const abandon = new AbortController();
        setTimeout(() => abandon.abort(Error('abandoned')), after);
        void privateDeliveryPost(
          pin,
          d.sync,
          'read-v2',
          binary({ kind: 'sync', id, hold }),
          1 << 20,
          AbortSignal.any([stopSync.signal, abandon.signal]),
          () => {},
          true,
        ).catch(() => {});
      }
    }, at);
  }
  for (const at of options.probes ?? []) setTimeout(() => void syncRequest('read-v2'), at);
  if (options.failing) {
    const every = options.failing;
    const fail = () =>
      setTimeout(() => {
        if (stopSync.signal.aborted) return;
        void privateDeliveryPost(
          pin,
          d.sync,
          'read-v2',
          binary({ kind: 'sync', id: ++ids, fail: true }),
          1 << 20,
          stopSync.signal,
          () => {},
          true,
        ).catch(() => {});
        fail();
      }, every);
    fail();
  }
  const record = {
    admitted: [] as number[],
    signed: [] as { id: number; t: number; admitted: number }[],
  };
  let finished: number | undefined, failure: unknown;
  const run =
    options.history === 'none'
      ? sleep(options.observeMs ?? 0)
      : create(
          options.history === 'paced' ? d.history : d.sync,
          options.positions ?? 2207,
          stopHistory.signal,
          record,
        );
  void run.then(
    () => (finished = performance.now()),
    (cause: unknown) => {
      failure = cause;
      finished = performance.now();
    },
  );
  const limit = started + (options.limitMs ?? 30 * 60 * 1000);
  while (finished === undefined && performance.now() < limit)
    await vi.advanceTimersToNextTimerAsync();
  // A few seconds of sync after the command, to see what it left.
  await vi.advanceTimersByTimeAsync(3000);
  stopHistory.abort();
  stopSync.abort();
  await vi.advanceTimersByTimeAsync(100);
  d.close();
  vi.clearAllTimers();
  const during = svc.log.filter((e) => e.t >= started);
  const at = new Map(svc.log.filter((e) => e.kind === 'history').map((e) => [e.id, e] as const));
  return {
    finished: finished === undefined ? undefined : finished - started,
    failure,
    log: svc.log,
    record,
    syncRefused: during.filter((e) => e.kind === 'sync' && e.status === 429).length,
    syncRefusedTotal: svc.log.filter((e) => e.kind === 'sync' && e.status === 429).length,
    syncSent: during.filter((e) => e.kind === 'sync').length,
    syncDone,
    syncFailures,
    /** Lane ticks folded into a later request because the lane's request was still out. */
    folded,
    historyRefused: during.filter((e) => e.kind === 'history' && e.status === 429).length,
    historyAnswered: during.filter((e) => e.kind === 'history' && e.status === 200).length,
    expiredAtService: during.filter((e) => e.expired).length,
    /** The longest any sync request waited on the device before it first went to the service. */
    syncHeld: Math.max(
      0,
      ...[...issued]
        .filter(([, t]) => t >= started)
        .map(([id, t]) => (d.dispatched.get(id) ?? Infinity) - t),
    ),
    /** The longest a history request waited between being signed and reaching the service. */
    signedToService: Math.max(
      0,
      ...record.signed.map((s) => (at.get(s.id)?.t ?? Infinity) - rtt / 2 - s.t),
    ),
    started,
  };
}

it('the device mirrors the service allowance numbers exactly (requirement 5)', () => {
  // A copy, not an import: product code does not import the service. This fails when they differ.
  expect(SESSION_ALLOWANCE).toEqual({
    burst: REQUEST_LIMITS.sessionBurst,
    perSecond: REQUEST_LIMITS.sessionPerSecond,
    active: REQUEST_LIMITS.sessionActive,
  });
  // The pacing's own numbers leave sync a real share of each.
  expect(BACKGROUND_PACING.reserve).toBeLessThan(SESSION_ALLOWANCE.burst);
  expect(BACKGROUND_PACING.active + BACKGROUND_PACING.startActive).toBeLessThan(
    SESSION_ALLOWANCE.active,
  );
});

it('at 2,207 positions with sync throughout, a paced history command costs sync no refusal, and the unpaced command of today does (real service budget)', async () => {
  const none = await scenario({ history: 'none', sync: LIGHT, limitMs: 20000 });
  const paced = await scenario({ history: 'paced', sync: LIGHT });
  const unpaced = await scenario({ history: 'unpaced', sync: LIGHT });
  console.log(
    'phase 578, 2,207 positions, light sync:',
    JSON.stringify({
      none: { syncSent: none.syncSent, syncRefused: none.syncRefused },
      paced: {
        ms: paced.finished,
        historyAnswered: paced.historyAnswered,
        historyRefused: paced.historyRefused,
        syncSent: paced.syncSent,
        syncRefused: paced.syncRefused,
      },
      unpaced: {
        ms: unpaced.finished,
        failure: String(unpaced.failure ?? ''),
        historyRefused: unpaced.historyRefused,
        syncSent: unpaced.syncSent,
        syncRefused: unpaced.syncRefused,
      },
    }),
  );
  // Without history this sync is never refused, so any refusal beside history is history's.
  expect(none.syncRefused).toBe(0);
  expect(paced.failure).toBeUndefined();
  expect(paced.historyAnswered).toBe(requestsOf(2207));
  expect(paced.syncRefused).toBe(0);
  expect(paced.syncFailures).toBe(0);
  // Every history request was admitted before it was signed, and sent the moment it was signed.
  expect(paced.record.signed).toHaveLength(paced.record.admitted.length);
  for (const s of paced.record.signed) expect(s.admitted).toBeLessThanOrEqual(s.t);
  expect(paced.signedToService).toBe(0);
  // Today: the replay drains the allowance and sync requests sent meanwhile are refused.
  expect(unpaced.syncRefused).toBeGreaterThan(0);
}, 120000);

it('sync waits for nothing on the device, with or without a history command, even in a burst far past the allowance (requirement 6)', async () => {
  // 300 sync requests at once and steady sync on top: every one goes to the service the moment it
  // is made. The service refuses what is past its allowance; that is sync's own demand.
  const alone = await scenario({
    history: 'none',
    sync: LIGHT,
    burst: { at: 10500, count: 300 },
    limitMs: 20000,
  });
  expect(alone.syncSent).toBeGreaterThan(300);
  expect(alone.syncHeld).toBe(0);
  const beside = await scenario({ history: 'paced', sync: LIGHT });
  expect(beside.syncHeld).toBe(0);
}, 120000);

it('a history command whose replay fits inside what sync does not need is not slowed at all (requirement 6)', async () => {
  // 200 positions: 57 requests, inside the burst less the reserve sync keeps.
  const paced = await scenario({ history: 'paced', positions: 200, sync: LIGHT });
  const unpaced = await scenario({ history: 'unpaced', positions: 200, sync: LIGHT });
  expect(paced.historyAnswered).toBe(requestsOf(200));
  expect(unpaced.historyRefused).toBe(0);
  expect(paced.finished).toBe(unpaced.finished);
  // Where pacing starts to cost, for the record: positions at which a paced single-device Create
  // first takes longer than today's, at 0 ms, and what it costs at 1,107 and 2,207 positions.
  const cost: Record<number, { paced: number; unpaced: number }> = {};
  for (const positions of [240, 280, 1107, 2207]) {
    const p = await scenario({ history: 'paced', positions, sync: LIGHT });
    const u = await scenario({ history: 'unpaced', positions, sync: LIGHT });
    cost[positions] = { paced: p.finished!, unpaced: u.finished! };
  }
  console.log('phase 578, command time (fake clock, ms), paced vs today:', JSON.stringify(cost));
}, 120000);

it('a refusal for capacity is waited out and signed afresh however long it lasts; no count ends the command, and nothing signed waits to be sent (requirements 2 and 4)', async () => {
  // Another client of the same session, which the device cannot see, uses the whole allowance for
  // 45 s from 2 s into the command: every history request meets a refusal for that long.
  const stranger = { from: 2000, to: 47000, rate: 20 };
  const paced = await scenario({ history: 'paced', sync: LIGHT, stranger });
  console.log(
    'phase 578, 45 s of refusals:',
    JSON.stringify({
      ms: paced.finished,
      historyRefused: paced.historyRefused,
      expired: paced.expiredAtService,
      failure: String(paced.failure ?? ''),
    }),
  );
  expect(paced.failure).toBeUndefined();
  expect(paced.historyAnswered).toBe(requestsOf(2207));
  // Well past the three refusals that end today's command, and past the 30 s a request is valid,
  // yet no faster than the floor's one a second: a refusal empties the mirror, so nothing is resent
  // at once.
  expect(paced.historyRefused).toBeGreaterThan(30);
  expect(paced.historyRefused).toBeLessThanOrEqual(45 + 2);
  expect(paced.finished!).toBeGreaterThan(47000);
  // Every request that reached the service was signed the moment before it was sent.
  expect(paced.expiredAtService).toBe(0);
  expect(paced.signedToService).toBe(0);
  for (const s of paced.record.signed) expect(s.admitted).toBeLessThanOrEqual(s.t);
  // Today: three refusals in a row and the command fails.
  const unpaced = await scenario({ history: 'unpaced', sync: LIGHT, stranger });
  expect(String(unpaced.failure)).toMatch(/The account service is busy/);
}, 120000);

it('steady sync at the full rate of the allowance cannot stop the replay from finishing, and a replay cannot starve sync just below it (starvation both ways)', async () => {
  // Sync at the service's whole refill rate for the whole command: two lanes of 8 requests a
  // second, either exactly so (in step with the refill, the hardest case for history) or each moved
  // by up to 30 ms.
  const full = (jitter: number): Sync => [
    { every: 125, path: 'submit', jitter },
    { every: 125, path: 'read-v2', jitter },
  ];
  const run = (history: 'paced' | 'none', sync: Sync, observeMs = 0) =>
    scenario({ history, sync, limitMs: 40 * 60 * 1000, observeMs });
  const exact = await run('paced', full(0)),
    exactAlone = await run('none', full(0), exact.finished!);
  const jittered = await run('paced', full(30)),
    jitteredAlone = await run('none', full(30), jittered.finished!);
  // Just below it: 15 a second leaves history one a second without taking from sync.
  const nearSync: Sync = [{ every: 1000 / 15, path: 'read-v2', jitter: 30 }];
  const near = await run('paced', nearSync),
    nearUnpaced = await scenario({ history: 'unpaced', sync: nearSync });
  const report = (r: Awaited<ReturnType<typeof scenario>>) => ({
    ms: r.finished,
    historyPerSecond: Math.round((r.historyAnswered / (r.finished! / 1000)) * 100) / 100,
    historyRefused: r.historyRefused,
    syncSent: r.syncSent,
    syncPerSecond: Math.round((r.syncDone / ((r.finished! + 3000) / 1000)) * 100) / 100,
    syncRefused: r.syncRefused,
    syncFailures: r.syncFailures,
    folded: r.folded,
  });
  console.log(
    'phase 578, starvation:',
    JSON.stringify({
      exact: report(exact),
      exactAlone: report(exactAlone),
      jittered: report(jittered),
      jitteredAlone: report(jitteredAlone),
      near: report(near),
      nearUnpaced: { syncRefused: nearUnpaced.syncRefused },
    }),
  );
  // Alone, this sync is never refused: every refusal beside the command is the command's.
  expect(exactAlone.syncRefused).toBe(0);
  expect(jitteredAlone.syncRefused).toBe(0);
  // The replay finishes under both, at no less than half the floor's one request a second.
  for (const r of [exact, jittered]) {
    expect(r.failure).toBeUndefined();
    expect(r.historyAnswered).toBe(requestsOf(2207));
    expect(r.finished!).toBeLessThan(requestsOf(2207) * BACKGROUND_PACING.floorMs * 2);
    // Sync is slowed, not stopped: no sync request fails, and sync keeps nearly all its rate.
    expect(r.syncFailures).toBe(0);
    expect(r.syncDone / ((r.finished! + 3000) / 1000)).toBeGreaterThan(15);
  }
  // Just below the full rate, sync is never refused beside it, and today's command does refuse it.
  expect(near.failure).toBeUndefined();
  expect(near.historyAnswered).toBe(requestsOf(2207));
  expect(near.syncRefused).toBe(0);
  expect(near.syncFailures).toBe(0);
  expect(nearUnpaced.syncRefused).toBeGreaterThan(0);
}, 300000);

it('the mirror starts empty: an owner opened on a session an earlier owner had half used costs sync no refusal (requirement 1)', async () => {
  // The earlier owner left 60 units. A receive lane catches up with 50 requests, one after another,
  // half a second after opening, which fits what is left; a history command starts the moment the
  // owner opens.
  const options = { spentBefore: 60, warmMs: 0, lane: { at: 500, count: 50 }, limitMs: 60000 };
  const alone = await scenario({ history: 'none', ...options, observeMs: 5000 });
  const paced = await scenario({ history: 'paced', positions: 400, ...options });
  expect(alone.syncRefusedTotal).toBe(0);
  expect(paced.failure).toBeUndefined();
  expect(paced.syncRefusedTotal).toBe(0);
}, 120000);

it('history holds at most one of the four places at once and starts only while sync has room for two more, so sync with two or three overlapping requests in flight is not refused for want of a place (requirement 1; rewritten in round 2)', async () => {
  // Independent sync requests, each 250 ms at the service, one every 100 ms: two or three in flight
  // at every moment (asserted below, against the same sync alone).
  const options = {
    sync: [{ every: 100, path: 'read-v2' as const, overlap: true }],
    syncMs: 250,
  };
  const alone = await scenario({ history: 'none', ...options, observeMs: 20000 });
  const paced = await scenario({ history: 'paced', ...options });
  const unpaced = await scenario({ history: 'unpaced', ...options });
  const window = (r: typeof alone) =>
    occupancy(r.log, 'sync', r.started + 1000, r.started + (r.finished ?? 20000) - 500);
  console.log(
    'phase 578, places:',
    JSON.stringify({
      alone: { syncRefused: alone.syncRefused, occupancy: window(alone) },
      paced: { ms: paced.finished, syncRefused: paced.syncRefused, occupancy: window(paced) },
      unpaced: unpaced.syncRefused,
    }),
  );
  expect(window(alone)).toEqual({ most: 3, fewest: 2 });
  expect(alone.syncRefused).toBe(0);
  expect(paced.failure).toBeUndefined();
  expect(paced.historyAnswered).toBe(requestsOf(2207));
  expect(window(paced)).toEqual({ most: 3, fewest: 2 });
  expect(paced.syncRefused).toBe(0);
  expect(paced.historyRefused).toBe(0);
  expect(unpaced.syncRefused).toBeGreaterThan(0);
}, 120000);

it('a paced wait ends the moment its signal stops, and grants nothing after (requirement 3)', async () => {
  const allowance = new RequestAllowance();
  // Four requests on the wire: no rule can admit a background request until one ends.
  const ends = [1, 2, 3, 4].map(() => allowance.sent(1, 1));
  await vi.advanceTimersByTimeAsync(10000);
  const stop = new AbortController();
  let outcome: unknown;
  void allowance.admit(stop.signal).then(
    () => (outcome = 'granted'),
    (cause: unknown) => (outcome = cause),
  );
  await vi.advanceTimersByTimeAsync(5000);
  expect(outcome).toBeUndefined();
  const reason = Error('stopped');
  stop.abort(reason);
  await vi.advanceTimersByTimeAsync(0);
  expect(outcome).toBe(reason);
  // Once places free up, the stopped wait is not granted; a new one is.
  for (const end of ends) end('answered');
  await vi.advanceTimersByTimeAsync(5000);
  expect(outcome).toBe(reason);
  const next = await allowance.admit(new AbortController().signal);
  expect(next).toBeTypeOf('function');
});

it('a batch read is counted as the service charges it, one unit for each inner read, so batches beside a paced command cost sync no refusal (requirement 1)', async () => {
  // Receive as the released build does it, in batches of four reads, one every 1.5 s, and sends.
  const batches: Sync = [
    { every: 1500, path: 'submit' },
    { every: 1500, path: 'read-v2-batch' },
    { every: 750, path: 'read-v2-batch' },
  ];
  const alone = await scenario({ history: 'none', sync: batches, observeMs: 40000 });
  const paced = await scenario({ history: 'paced', sync: batches });
  const unpaced = await scenario({ history: 'unpaced', sync: batches });
  console.log(
    'phase 578, batches:',
    JSON.stringify({
      alone: alone.syncRefused,
      paced: { ms: paced.finished, syncRefused: paced.syncRefused },
      unpaced: unpaced.syncRefused,
    }),
  );
  expect(alone.syncRefused).toBe(0);
  expect(paced.failure).toBeUndefined();
  expect(paced.historyAnswered).toBe(requestsOf(2207));
  expect(paced.syncRefused).toBe(0);
  expect(unpaced.syncRefused).toBeGreaterThan(0);
}, 120000);

it('a request that ended on the device without a response keeps its place in the mirror for as long as the service may still be working on it (requirement 1)', async () => {
  // Three sync requests the device gives up on after 50 ms, which the service works on for 3 s;
  // then sync requests at 0.2 s and 0.6 s. History must not take the fourth place meanwhile.
  const options = {
    abandoned: { at: 0, count: 3, after: 50, hold: 3000 },
    probes: [200, 600],
  };
  const alone = await scenario({ history: 'none', ...options, observeMs: 5000 });
  const paced = await scenario({ history: 'paced', positions: 400, ...options });
  expect(alone.syncRefused).toBe(0);
  expect(paced.failure).toBeUndefined();
  expect(paced.syncRefused).toBe(0);
}, 120000);

it('the allowance itself: empty at first, one background request at a time, none while sync holds three places, a request the device stopped holds its place for 10 s and one whose connection failed does not (requirements 1 and 3)', async () => {
  const granted = (allowance: RequestAllowance) => {
    let release: (() => void) | undefined;
    void allowance.admit(new AbortController().signal).then((r) => (release = r));
    return () => release;
  };
  // Empty at first: nothing is granted at once; the floor grants the first after a second.
  const fresh = new RequestAllowance();
  const first = granted(fresh);
  await vi.advanceTimersByTimeAsync(0);
  expect(first()).toBeUndefined();
  await vi.advanceTimersByTimeAsync(BACKGROUND_PACING.floorMs);
  expect(first()).toBeTypeOf('function');
  // One at a time: with the allowance full, a second waits until the first is released.
  await vi.advanceTimersByTimeAsync(10000);
  const second = granted(fresh);
  await vi.advanceTimersByTimeAsync(5000);
  expect(second()).toBeUndefined();
  first()!();
  await vi.advanceTimersByTimeAsync(0);
  expect(second()).toBeTypeOf('function');
  second()!();
  // Three requests in flight: nothing starts, by either rule, until one ends.
  const busy = new RequestAllowance();
  await vi.advanceTimersByTimeAsync(10000);
  const ends = [1, 2, 3].map(() => busy.sent(1, 1));
  const third = granted(busy);
  await vi.advanceTimersByTimeAsync(5000);
  expect(third()).toBeUndefined();
  ends[0]!('answered');
  await vi.advanceTimersByTimeAsync(0);
  expect(third()).toBeTypeOf('function');
  third()!();
  // Three that ended without a response hold their places for the service's 10 s.
  ends[1]!('stopped');
  ends[2]!('stopped');
  busy.sent(1, 1)('stopped');
  const fourth = granted(busy);
  await vi.advanceTimersByTimeAsync(BACKGROUND_PACING.lingerMs - 100);
  expect(fourth()).toBeUndefined();
  await vi.advanceTimersByTimeAsync(200);
  expect(fourth()).toBeTypeOf('function');
  fourth()!();
  // Three whose connection failed on its own (no stop) most likely never reached the service: they
  // keep their charge but free their places at once.
  await vi.advanceTimersByTimeAsync(10000);
  for (let i = 0; i < 3; i++) busy.sent(1, 1)('failed');
  const fifth = granted(busy);
  await vi.advanceTimersByTimeAsync(0);
  expect(fifth()).toBeTypeOf('function');
});

it('a request whose connection fails on its own does not hold a place, so failing sync requests do not hold up a command (requirement 6; the packaged case history.spec.ts:203)', async () => {
  // Receive's catalog read failing at the network every half second, as when a proxy drops it.
  const failing = await scenario({ history: 'paced', positions: 400, sync: LIGHT, failing: 500 });
  const clear = await scenario({ history: 'paced', positions: 400, sync: LIGHT });
  console.log(
    'phase 578, failing connections:',
    JSON.stringify({ failing: failing.finished, clear: clear.finished }),
  );
  expect(failing.failure).toBeUndefined();
  expect(failing.historyAnswered).toBe(requestsOf(400));
  expect(failing.finished!).toBeLessThan(clear.finished! * 1.5 + 1000);
}, 120000);

// Added at review (phase 578): the coordinating session's own wrong variants that the delivered
// cases did not catch, each with the case that now catches it.

it('every attempt gives its admission back, however it ends: after a request that failed for another reason and after one stopped in flight, the allowance admits the next at once (phase 578, at review)', async () => {
  const allowance = new RequestAllowance();
  await vi.advanceTimersByTimeAsync(10000);
  const access = { admit: (signal: AbortSignal) => allowance.admit(signal) };
  // Another failure, not a refusal for capacity: it ends the request, and the place it held is free.
  const failure = Error('History service is unavailable');
  await expect(
    pacedHistoryRequests(
      access,
      new AbortController().signal,
    )(async () => {
      throw failure;
    }),
  ).rejects.toBe(failure);
  // Stopped while its request is out.
  const stop = new AbortController(),
    reason = Error('stopped');
  const stopped = pacedHistoryRequests(
    access,
    stop.signal,
  )(
    () =>
      new Promise<never>((_, reject) =>
        stop.signal.addEventListener('abort', () => reject(stop.signal.reason), { once: true }),
      ),
  );
  const outcome = stopped.then(
    () => 'answered',
    (cause: unknown) => cause,
  );
  await vi.advanceTimersByTimeAsync(0);
  stop.abort(reason);
  expect(await outcome).toBe(reason);
  // One background request at a time: were either admission still held, this would never start.
  let sent = false;
  void pacedHistoryRequests(
    access,
    new AbortController().signal,
  )(async () => {
    sent = true;
  });
  await vi.advanceTimersByTimeAsync(0);
  expect(sent).toBe(true);
});

it('a request the device stopped while the service still works on it keeps its place, through the real transport: history takes no fourth place and sync requests meanwhile are admitted (phase 578, at review)', async () => {
  // Three sync requests the device gives up on after 50 ms; the service works on each for 3 s. Then
  // a sync request every 100 ms. With three places taken at the service, any history request out
  // at that moment makes a sync request the fifth.
  const options = {
    abandoned: { at: 0, count: 3, after: 50, hold: 3000 },
    probes: Array.from({ length: 27 }, (_, i) => 200 + i * 100),
  };
  const alone = await scenario({ history: 'none', ...options, observeMs: 5000 });
  const paced = await scenario({ history: 'paced', positions: 400, ...options });
  expect(alone.syncRefused).toBe(0);
  expect(paced.failure).toBeUndefined();
  expect(paced.historyAnswered).toBe(requestsOf(400));
  expect(paced.syncRefused).toBe(0);
  // The command's first request went out beside the three (four places in all). After that no
  // history request reached the service until the stopped requests' 10 s were over.
  const history = paced.log
    .filter((e) => e.kind === 'history' && e.t >= paced.started)
    .map((e) => e.t - paced.started);
  expect(history.filter((t) => t > 100 && t < BACKGROUND_PACING.lingerMs)).toEqual([]);
  expect(history.filter((t) => t >= BACKGROUND_PACING.lingerMs).length).toBeGreaterThan(100);
}, 120000);

it('the mirror never holds more than the burst: after ten idle minutes a paced command still leaves sync its reserve and is never refused itself (phase 578, at review)', async () => {
  // Ten minutes of light sync, then the command, and 3 s into it one receive lane catching up with
  // 50 requests one after another: inside the 60 units the pacing keeps for sync.
  const warmMs = 10 * 60 * 1000;
  const lane = { at: warmMs + 3000, count: 50 };
  const alone = await scenario({ history: 'none', sync: LIGHT, warmMs, lane, observeMs: 8000 });
  const paced = await scenario({ history: 'paced', sync: LIGHT, warmMs, lane });
  expect(alone.syncRefused).toBe(0);
  expect(paced.failure).toBeUndefined();
  expect(paced.historyAnswered).toBe(requestsOf(2207));
  expect(paced.syncRefused).toBe(0);
  expect(paced.historyRefused).toBe(0);
}, 120000);

it('past the burst a paced command goes at the rate the allowance refills, not at the floor: 2,207 positions beside light sync within 1.3 times the time of today (phase 578, at review)', async () => {
  const paced = await scenario({ history: 'paced', sync: LIGHT });
  const unpaced = await scenario({ history: 'unpaced', sync: LIGHT });
  expect(paced.failure).toBeUndefined();
  expect(paced.historyAnswered).toBe(requestsOf(2207));
  expect(paced.finished!).toBeLessThan(unpaced.finished! * 1.3);
}, 120000);

it('a wait asked for after its signal stopped is refused at once and takes no place in the line; the transport closing and the login ending each end a wait at once (phase 578, at review)', async () => {
  const allowance = new RequestAllowance();
  const ends = [1, 2, 3, 4].map(() => allowance.sent(1, 1));
  const reason = Error('already stopped');
  let early: unknown;
  void allowance.admit(AbortSignal.abort(reason)).then(
    () => (early = 'granted'),
    (cause: unknown) => (early = cause),
  );
  await vi.advanceTimersByTimeAsync(0);
  expect(early).toBe(reason);
  for (const end of ends) end('answered');
  await vi.advanceTimersByTimeAsync(10000);
  expect(early).toBe(reason);
  let next: unknown;
  void allowance.admit(new AbortController().signal).then((release) => (next = release));
  await vi.advanceTimersByTimeAsync(0);
  expect(next).toBeTypeOf('function');
  // Through the real transport: its mirror starts empty, so a first admission is waiting.
  for (const how of ['stopTransport', 'stopLogin'] as const) {
    const d = device(service(12));
    let outcome: unknown;
    void d.history.admit(new AbortController().signal).then(
      () => (outcome = 'granted'),
      (cause: unknown) => (outcome = cause ?? 'stopped'),
    );
    await vi.advanceTimersByTimeAsync(100);
    expect(outcome).toBeUndefined();
    d[how]();
    await vi.advanceTimersByTimeAsync(0);
    expect(outcome).toBeDefined();
    expect(outcome).not.toBe('granted');
    d.close();
  }
});

it("only a refusal for capacity is waited out: the transport's own, or the history transport's wrapping of it; no other failure of either, and not a busy login (phase 578, at review)", () => {
  expect(refusedForCapacity(new NetworkThrottled())).toBe(true);
  expect(
    refusedForCapacity(
      new HistoryTransportUnavailable('History service is unavailable', {
        cause: new NetworkThrottled(),
        code: 'history-capacity',
      }),
    ),
  ).toBe(true);
  // A reply that never came: the service may have applied the request. Sending it again is the
  // saved progress's business (Resume), never the pacing's.
  for (const cause of [
    new HistoryTransportUnavailable('History service is unavailable', {
      cause: new TypeError('Failed to fetch'),
      code: 'history-unreachable',
    }),
    new HistoryTransportUnavailable('History service request stopped', { code: 'history-timeout' }),
    new HistoryTransportUnavailable('History service refused the request (history-refused).'),
    new NetworkLoginUnavailable('busy'),
    new TypeError('Failed to fetch'),
    Error('The account service is busy'),
  ])
    expect(refusedForCapacity(cause)).toBe(false);
});

// Round 2 (phase 578): what two reviews found (Codex's correctness review, filed in the record as
// correctness-review-codex.md, and the coordinating session's own), each with the case that trips it.

it('round 2, A: an admission is checked again when the request goes on the wire; if sync took the places meanwhile it is held back, not sent or charged, and sent afresh later, and the next sync request is admitted as alone (Codex finding 2)', async () => {
  // Codex's control: an idle transport admits history; while the request is being signed, sync
  // takes three places; then a fourth sync request.
  const outcomes: Record<string, unknown> = {};
  for (const withHistory of [false, true]) {
    const svc = service(10, 250),
      d = device(svc, 2),
      stop = new AbortController();
    const send = (access: ScopedAccess, kind: string, id: number, hold?: number) =>
      access.fetch(
        kind === 'sync' ? '/account/delivery/read-v2' : '/account/history/v1/checkpoint',
        {
          method: 'POST',
          headers: {
            'Content-Type': kind === 'sync' ? 'application/octet-stream' : 'application/json',
          },
          body: kind === 'sync' ? binary({ kind, id }) : JSON.stringify({ kind, id, hold }),
          signal: stop.signal,
        },
      );
    const warm = send(d.sync, 'sync', 401);
    await vi.advanceTimersByTimeAsync(8000);
    await warm;
    let releaseSign!: () => void;
    const sign = new Promise<void>((r) => (releaseSign = r));
    const attempts: number[] = [];
    const history = withHistory
      ? pacedHistoryRequests(
          d.history,
          stop.signal,
        )(async () => {
          // A fresh request each attempt: built after its admission, as the real command does.
          const id = 410 + attempts.length;
          attempts.push(id);
          if (attempts.length === 1) await sign;
          return send(d.history, 'history', id);
        })
      : Promise.resolve();
    await vi.advanceTimersByTimeAsync(1);
    const three = [420, 421, 422].map((id) => send(d.sync, 'sync', id));
    await vi.advanceTimersByTimeAsync(5);
    releaseSign();
    await vi.advanceTimersByTimeAsync(5);
    const fourth = send(d.sync, 'sync', 424);
    await vi.advanceTimersByTimeAsync(2000);
    await Promise.all([...three, fourth, history]);
    outcomes[String(withHistory)] = {
      fourth: svc.log.filter((e) => e.id === 424).map((e) => e.status),
      attempts,
      reached: attempts.filter((id) => d.dispatched.has(id)),
      answered: svc.log.filter((e) => e.kind === 'history').map((e) => [e.id, e.status]),
    };
    stop.abort();
    d.close();
  }
  console.log('phase 578, round 2, dispatch:', JSON.stringify(outcomes));
  expect(outcomes['false']).toMatchObject({ fourth: [200] });
  // The first history request was signed, then held back: it never reached the network, so the
  // service never charged it. The second, built afresh once a place was free, was answered.
  expect(outcomes['true']).toEqual({
    fourth: [200],
    attempts: [410, 411],
    reached: [411],
    answered: [[411, 200]],
  });
});

it('round 2, A and B: the rule that admitted a request is the one checked when it is sent, and a request held back keeps its place in time: the admission it gave back is not a start for either floor (allowance)', async () => {
  const granted = (allowance: RequestAllowance, since?: number) => {
    let release: (() => void) | undefined;
    void allowance.admit(new AbortController().signal, since).then((r) => (release = r));
    return () => release;
  };
  // The normal rule and the floor admit with at most two in flight, and dispatch checks two.
  const a = new RequestAllowance();
  await vi.advanceTimersByTimeAsync(10000);
  const first = granted(a);
  await vi.advanceTimersByTimeAsync(0);
  expect(first()).toBeTypeOf('function');
  const two = [1, 2].map(() => a.sent(1, 1));
  expect(a.dispatch()).toBe(true);
  const third = a.sent(1, 1);
  expect(a.dispatch()).toBe(false);
  first()!();
  for (const end of [...two, third]) end('answered');
  // The floor, on an empty estimate: granted after a second; held back at dispatch; once places are
  // free again it is granted at once, since the grant it gave back was not a start.
  const b = new RequestAllowance();
  const since = performance.now();
  const floor = granted(b, since);
  await vi.advanceTimersByTimeAsync(BACKGROUND_PACING.floorMs);
  expect(floor()).toBeTypeOf('function');
  const busy = [1, 2, 3].map(() => b.sent(1, 1));
  expect(b.dispatch()).toBe(false);
  floor()!();
  const again = granted(b, since);
  await vi.advanceTimersByTimeAsync(200);
  expect(again()).toBeUndefined();
  busy[0]!('answered');
  await vi.advanceTimersByTimeAsync(0);
  expect(again()).toBeTypeOf('function');
  again()!();
  for (const end of busy.slice(1)) end('answered');
  // The last place: with three in flight, granted once the request has waited lastPlaceMs. Held
  // back when a fourth starts before it is sent; with its place in time kept it is granted again
  // the moment one ends, and its dispatch checks three in flight, not two.
  const c = new RequestAllowance();
  await vi.advanceTimersByTimeAsync(10000);
  const held = [1, 2, 3].map(() => c.sent(1, 1));
  const from = performance.now();
  const last = granted(c, from);
  await vi.advanceTimersByTimeAsync(BACKGROUND_PACING.lastPlaceMs - 100);
  expect(last()).toBeUndefined();
  await vi.advanceTimersByTimeAsync(200);
  expect(last()).toBeTypeOf('function');
  const fourth = c.sent(1, 1);
  expect(c.dispatch()).toBe(false);
  last()!();
  const later = granted(c, from);
  await vi.advanceTimersByTimeAsync(0);
  expect(later()).toBeUndefined();
  fourth('answered');
  await vi.advanceTimersByTimeAsync(0);
  expect(later()).toBeTypeOf('function');
  expect(c.dispatch()).toBe(true);
  later()!();
  for (const end of held) end('answered');
});

it('round 2, A: a held-back request is never a refusal: nothing calls it the service being busy, and the paced loop waits it out like a refusal for capacity', async () => {
  const held = new BackgroundHeldBack();
  expect(held).not.toBeInstanceOf(NetworkThrottled);
  expect(namedHistoryFailure(held)).not.toBe('history-capacity');
  expect(refusedForCapacity(held)).toBe(false);
  expect(heldBackAtDispatch(held)).toBe(true);
  expect(
    heldBackAtDispatch(
      new HistoryTransportUnavailable('History service is unavailable', { cause: held }),
    ),
  ).toBe(true);
  // A replay read held back is passed up by the delivery post, not turned into "unavailable".
  const access = {
    kind: 'scoped-account' as const,
    pin,
    fetch: async () => {
      throw held;
    },
  };
  await expect(
    privateDeliveryPost(
      pin,
      access,
      'read-v2',
      new Uint8Array([1]),
      1 << 20,
      new AbortController().signal,
      () => {},
      true,
    ),
  ).rejects.toBe(held);
  // The paced loop: held back twice, then sent.
  const allowance = new RequestAllowance();
  await vi.advanceTimersByTimeAsync(10000);
  let tries = 0;
  const done = pacedHistoryRequests(
    { admit: (signal, since) => allowance.admit(signal, since) },
    new AbortController().signal,
  )(async () => {
    if (++tries <= 2) throw held;
    return 'sent';
  });
  await vi.advanceTimersByTimeAsync(0);
  expect(await done).toBe('sent');
  expect(tries).toBe(3);
});

it('round 2, B: sync that keeps three or four places busy without a gap slows history to the last-place floor and cannot stop it; history takes a place once in ten seconds, within ten seconds and the moment a place is free, never the fourth, and sync is never refused beside it (Codex finding 1, its schedule)', async () => {
  // Codex's schedule: one sync request a second, each lasting 3.25 s at the service.
  const options = {
    sync: [{ every: 1000, path: 'read-v2' as const, overlap: true }],
    syncMs: 3250,
  };
  const alone = await scenario({ history: 'none', ...options, observeMs: 300000 });
  const paced = await scenario({
    history: 'paced',
    positions: 50,
    ...options,
    limitMs: 30 * 60 * 1000,
  });
  const starts = paced.log
    .filter((e) => e.kind === 'history' && e.t >= paced.started)
    .map((e) => e.t - paced.started);
  const gaps = starts.slice(1).map((t, i) => t - starts[i]!);
  const report = {
    alone: {
      syncRefused: alone.syncRefused,
      occupancy: occupancy(alone.log, 'sync', alone.started, alone.started + 300000),
    },
    paced: {
      ms: paced.finished,
      historyPerSecond:
        Math.round((paced.historyAnswered / (paced.finished! / 1000)) * 1000) / 1000,
      first: Math.round(starts[0] ?? -1),
      shortestGap: Math.round(Math.min(...gaps)),
      longestGap: Math.round(Math.max(...gaps)),
      historyRefused: paced.historyRefused,
      syncSent: paced.syncSent,
      syncRefused: paced.syncRefused,
      occupancy: occupancy(paced.log, 'sync', paced.started, paced.started + paced.finished!),
    },
  };
  console.log('phase 578, round 2, last place:', JSON.stringify(report));
  expect(report.alone).toEqual({ syncRefused: 0, occupancy: { most: 4, fewest: 3 } });
  expect(paced.failure).toBeUndefined();
  expect(paced.historyAnswered).toBe(requestsOf(50));
  // The first after ten seconds of waiting; then once in ten seconds, within the next free place
  // (here at most 0.75 s after the ten seconds).
  expect(starts[0]!).toBeGreaterThanOrEqual(BACKGROUND_PACING.lastPlaceMs);
  expect(starts[0]!).toBeLessThan(BACKGROUND_PACING.lastPlaceMs + 1000);
  expect(Math.min(...gaps)).toBeGreaterThanOrEqual(BACKGROUND_PACING.lastPlaceMs);
  expect(Math.max(...gaps)).toBeLessThan(BACKGROUND_PACING.lastPlaceMs + 1000);
  // Never the fourth place: history is never refused, and sync no more than alone.
  expect(paced.historyRefused).toBe(0);
  expect(paced.syncRefused).toBe(alone.syncRefused);
}, 300000);

it('round 2, A and B: a request held back at dispatch keeps its place in time: under the same busy sync it is sent the moment a place is free again, not ten seconds later', async () => {
  const svc = service(10, 3250),
    d = device(svc, 2),
    stop = new AbortController();
  let id = 1000;
  const sync = () =>
    void d.sync
      .fetch('/account/delivery/read-v2', {
        method: 'POST',
        headers: { 'Content-Type': 'application/octet-stream' },
        body: binary({ kind: 'sync', id: ++id }),
        signal: stop.signal,
      })
      .catch(() => {});
  // Warm the estimate, then Codex's schedule: a sync request every second, each 3.25 s.
  await vi.advanceTimersByTimeAsync(10000);
  const timer = setInterval(sync, 1000);
  await vi.advanceTimersByTimeAsync(5000);
  const sent: { id: number; at: number }[] = [];
  const heldAt: number[] = [];
  let attempt = 0;
  const begun = performance.now();
  const history = pacedHistoryRequests(
    d.history,
    stop.signal,
  )(async () => {
    const mine = 5000 + ++attempt;
    // The first attempt takes long enough to sign that sync starts its fourth meanwhile.
    if (attempt === 1) await sleep(900);
    try {
      return await d.history.fetch('/account/history/v1/checkpoint', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ kind: 'history', id: mine }),
        signal: stop.signal,
      });
    } catch (cause) {
      if (cause instanceof BackgroundHeldBack) heldAt.push(performance.now() - begun);
      throw cause;
    } finally {
      if (d.dispatched.has(mine)) sent.push({ id: mine, at: performance.now() - begun });
    }
  });
  for (let i = 0; i < 40 && !sent.length; i++) await vi.advanceTimersByTimeAsync(500);
  clearInterval(timer);
  // Bounded: a request still unsent after 20 s ends with the case, not at the runner's timeout.
  stop.abort();
  await history.catch(() => {});
  console.log('phase 578, round 2, seniority:', JSON.stringify({ heldAt, sent }));
  expect(heldAt).toHaveLength(1);
  expect(sent).toHaveLength(1);
  expect(sent[0]!.at - heldAt[0]!).toBeLessThan(1000);
  d.close();
}, 120000);

it('round 2, D: what is kept of stopped requests stays bounded with no history command: each stop prunes the stops whose time is over (Codex finding 4)', async () => {
  // No test hook in the product: the case watches what each stop pushes onto, through the array
  // prototype, for the length of that call only.
  const allowance = new RequestAllowance();
  const lengths: number[] = [];
  const push = Array.prototype.push;
  for (let i = 0; i < 240; i++) {
    const end = allowance.sent(1, 1);
    await vi.advanceTimersByTimeAsync(60_000);
    Array.prototype.push = function (this: unknown[], ...items: unknown[]) {
      if (items.some((item) => item && typeof item === 'object' && 'until' in item))
        lengths.push(this.length);
      return push.apply(this, items);
    };
    try {
      end('stopped');
    } finally {
      Array.prototype.push = push;
    }
  }
  expect(lengths).toHaveLength(240);
  expect(Math.max(...lengths)).toBe(0);
});

it("round 2, E: the estimate never sinks below what its own requests could take: a minute of batch reads of one read each, more than four a second, which the service never refuses, leaves history able to use its normal rule again within seconds (the coordinating session's review)", async () => {
  // Batch reads carrying one read each, charged four by the estimate, one by the service: about
  // 27 units a second charged for 7 spent, for 60 s from when history starts.
  const sync: Sync = [{ every: 150, path: 'read-v2-batch', reads: 1, until: 10000 + 60000 }];
  const paced = await scenario({ history: 'paced', sync });
  const after = paced.log
    .filter((e) => e.kind === 'history' && e.status === 200)
    .map((e) => e.t - paced.started - 60000)
    .filter((t) => t >= 0);
  // The normal rule is back once history requests come faster than the floor's one a second.
  const resumed = after.find((t, i) => after[i + 5] !== undefined && after[i + 5]! - t < 500);
  console.log(
    'phase 578, round 2, unfloored:',
    JSON.stringify({ syncRefused: paced.syncRefused, resumedAfterMs: resumed }),
  );
  expect(paced.failure).toBeUndefined();
  expect(paced.syncRefused).toBe(0);
  expect(resumed).toBeDefined();
  expect(resumed!).toBeLessThan(4000);
}, 120000);

it("round 2, A: a grant that has already sent once is not given back when the transport's second send is held back, so the floors still count that send as a start (found while writing the record)", async () => {
  // An empty estimate, so history starts by the floor. Its first send is refused because the
  // service no longer knows the grant; the transport acquires a new one and sends again, by which
  // time sync holds three places, so that second send is held back.
  const svc = service(10, 300),
    d = device(svc, 2),
    stop = new AbortController();
  const begun = performance.now();
  let attempt = 0,
    held = 0;
  const history = pacedHistoryRequests(
    d.history,
    stop.signal,
  )(async () => {
    const id = 7000 + ++attempt;
    try {
      return await d.history.fetch('/account/history/v1/checkpoint', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          kind: 'history',
          id,
          ...(attempt === 1 ? { refuse: 'grant-required' } : {}),
        }),
        signal: stop.signal,
      });
    } catch (cause) {
      if (cause instanceof BackgroundHeldBack) held++;
      throw cause;
    }
  });
  for (let i = 0; i < 5000 && !d.dispatched.has(7001); i++) await vi.advanceTimersByTimeAsync(1);
  // The moment history's first send reaches the network, sync starts three requests of 300 ms.
  const sync = [7101, 7102, 7103].map((id) =>
    d.sync.fetch('/account/delivery/read-v2', {
      method: 'POST',
      headers: { 'Content-Type': 'application/octet-stream' },
      body: binary({ kind: 'sync', id }),
      signal: stop.signal,
    }),
  );
  await vi.advanceTimersByTimeAsync(5000);
  await history;
  await Promise.all(sync);
  const first = d.dispatched.get(7001)! - begun,
    second = d.dispatched.get(7002)! - begun,
    answered = svc.log.filter((e) => e.kind === 'history').map((e) => [e.id, e.status]);
  console.log(
    'phase 578, round 2, sent twice:',
    JSON.stringify({ held, first: Math.round(first), second: Math.round(second), answered }),
  );
  expect(held).toBe(1);
  expect(answered).toEqual([
    [7001, 401],
    [7002, 200],
  ]);
  // Started by the floor a second after it began waiting; the next start a second after that
  // one, not the moment sync's requests end (about 1.3 s).
  expect(first).toBeGreaterThanOrEqual(BACKGROUND_PACING.floorMs);
  expect(second).toBeGreaterThanOrEqual(2 * BACKGROUND_PACING.floorMs);
  stop.abort();
  d.close();
});

it("round 2, E: the floor ignores units, so full-rate sync with two requests always out, which holds the estimate below one unit, still leaves history the floor's pace, not just the last-place floor's", async () => {
  // Two sources of 8 a second, each request 125 ms at the service: two in flight throughout and 16
  // a second in all, so the estimate charges what it refills and stays at its floor on units.
  const sync: Sync = [
    { every: 125, path: 'read-v2', overlap: true },
    { every: 125, path: 'read-v2', overlap: true },
  ];
  const paced = await scenario({
    history: 'paced',
    positions: 400,
    sync,
    syncMs: 125,
    limitMs: 300000,
  });
  const alone = await scenario({
    history: 'none',
    sync,
    syncMs: 125,
    observeMs: paced.finished ?? 300000,
  });
  const report = {
    ms: paced.finished,
    historyPerSecond:
      paced.finished === undefined
        ? 0
        : Math.round((paced.historyAnswered / (paced.finished / 1000)) * 100) / 100,
    syncRefused: paced.syncRefused,
    syncFailures: paced.syncFailures,
    alone: {
      syncRefused: alone.syncRefused,
      occupancy: occupancy(alone.log, 'sync', alone.started + 1000, alone.started + 20000),
    },
  };
  console.log('phase 578, round 2, floor below one unit:', JSON.stringify(report));
  expect(report.alone.occupancy.fewest).toBe(2);
  expect(alone.syncRefused).toBe(0);
  expect(paced.failure).toBeUndefined();
  expect(paced.historyAnswered).toBe(requestsOf(400));
  // The floor's one a second, at no less than half; the last-place floor alone would give 0.1.
  expect(report.historyPerSecond).toBeGreaterThan(0.5);
}, 120000);

// At the review of the second round (phase 578), by the coordinating session.

it('a request held back at dispatch costs the estimate nothing: after seventy of them, none of which reached the network, a request that begins waiting is admitted at once by the normal rule (phase 578, at review, second round)', async () => {
  const svc = service(10, 400),
    d = device(svc, 2),
    stop = new AbortController();
  const sync = (id: number) =>
    d.sync.fetch('/account/delivery/read-v2', {
      method: 'POST',
      headers: { 'Content-Type': 'application/octet-stream' },
      body: binary({ kind: 'sync', id }),
      signal: stop.signal,
    });
  // A full estimate, then three sync requests on the wire for 400 ms.
  const warm = sync(8001);
  await vi.advanceTimersByTimeAsync(10000);
  await warm;
  const three = [8002, 8003, 8004].map(sync);
  await vi.advanceTimersByTimeAsync(5);
  // Seventy background requests meanwhile: each is held back, since three are in flight.
  const tries = Array.from({ length: 70 }, (_, i) =>
    d.history
      .fetch('/account/history/v1/checkpoint', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ kind: 'history', id: 8100 + i }),
        signal: stop.signal,
      })
      .then(
        () => 'sent',
        (cause: unknown) => (cause instanceof BackgroundHeldBack ? 'held' : String(cause)),
      ),
  );
  await vi.advanceTimersByTimeAsync(5);
  expect(await Promise.all(tries)).toEqual(Array(70).fill('held'));
  expect(Array.from({ length: 70 }, (_, i) => d.dispatched.has(8100 + i))).not.toContain(true);
  expect(svc.log.filter((e) => e.kind === 'history')).toHaveLength(0);
  await vi.advanceTimersByTimeAsync(500);
  await Promise.all(three);
  // Had each hold-back been charged a unit, the estimate would show 55 of the 61 the normal rule
  // needs, and this wait would be left to the floor a second later. Had each kept a place, it would
  // never be granted.
  let release: (() => void) | undefined;
  void d.history.admit(stop.signal).then((r) => (release = r));
  await vi.advanceTimersByTimeAsync(0);
  expect(release).toBeTypeOf('function');
  release!();
  stop.abort();
  d.close();
});

it('four requests the device stopped at once, with nothing else happening: a wait is granted by itself the moment their ten seconds are over, not earlier and not only when some other request ends (phase 578, at review, second round)', async () => {
  // With four kept as in flight neither floor can pass (the last-place floor needs at most three),
  // and no request is out whose ending would look at the line again: only the timer for the end of
  // a kept stop can wake this wait.
  const allowance = new RequestAllowance();
  await vi.advanceTimersByTimeAsync(10000);
  for (const end of [1, 2, 3, 4].map(() => allowance.sent(1, 1))) end('stopped');
  let release: (() => void) | undefined;
  void allowance.admit(new AbortController().signal).then((r) => (release = r));
  await vi.advanceTimersByTimeAsync(BACKGROUND_PACING.lingerMs - 100);
  expect(release).toBeUndefined();
  await vi.advanceTimersByTimeAsync(200);
  expect(release).toBeTypeOf('function');
  release!();
});

it('observes an immediate manual turn without reserving a place or bypassing the four-place limit', async () => {
  const a = new RequestAllowance(),
    changes: boolean[] = [];
  const off = a.manual.subscribe(() => changes.push(a.manual.ready()));
  expect(a.manual.ready()).toBe(false);
  await vi.advanceTimersByTimeAsync(999);
  expect(a.manual.ready()).toBe(false);
  await vi.advanceTimersByTimeAsync(1);
  expect(changes).toEqual([true]);
  const stop = Array.from({ length: 4 }, () => a.sent(1, 0));
  expect(a.manual.ready()).toBe(false);
  await vi.advanceTimersByTimeAsync(10000);
  expect(a.manual.ready()).toBe(false);
  stop.pop()!('answered');
  expect(a.manual.ready()).toBe(true);
  const acquired = await a.admit(new AbortController().signal, a.takeManualStart());
  expect(a.manual.ready()).toBe(false);
  acquired();
  expect(a.manual.ready()).toBe(false);
  off();
  stop.forEach((done) => done('answered'));
});

it('keeps pacing if a manual availability observer fails', async () => {
  const a = new RequestAllowance(),
    signal = new AbortController().signal;
  const off = a.manual.subscribe(() => {
    throw Error('view closed');
  });
  try {
    await vi.advanceTimersByTimeAsync(1000);
    const release = await a.admit(signal, a.takeManualStart());
    const done = a.sent(1, 0);
    done('answered');
    release();
    await vi.advanceTimersByTimeAsync(1000);
    expect(a.manual.ready()).toBe(true);
  } finally {
    off();
  }
});
