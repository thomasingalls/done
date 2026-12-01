// Phase 568: the automatic scheduler itself drives each device's real history owner against the real
// in-process service, with a real credential per device (the fixtures of race.test.mjs). Three ways
// automation stopped or repeated itself at e74b9ce2f: a race with another device halted it for the
// session, its own waiting proposal was sent again on every account notification, and a Create
// refused past the replay bound was started again every hour. A lost publish must still recover.
//
// The scheduler's clock is real time plus a skew this file moves past the quiet window, the backoff
// and the hour; its timers are real. An account notification is the scheduler's `hint()`, which is
// what the notification stream calls. Runs by hand: node --test test/account-history/automation.test.mjs
//
// Phase 584: a Create is due from the uploads the service accepted since the latest verified
// snapshot (1,024), so the cases where the scheduler creates upload that many for real. The local
// record count the owner used to pass is still passed, so that the rule before this phase (the
// control) meets it.
import test from 'node:test';
import assert from 'node:assert/strict';
import { devices } from './devices-fixture.mjs';
import { client as c } from './client.mjs';

const QUIET = c.SERVICE_HISTORY_QUIET_MS,
  RETRY = c.SERVICE_HISTORY_RETRY_MS,
  /** The hour phase 126 kept between Creates in one session (removed in phase 584). */
  HOUR = 60 * 60000,
  /** The local record growth phase 126 counted (removed in phase 584). */
  MIN = 1024,
  /** SERVICE_HISTORY_MIN_UPLOADS, written out so that the control can run against the old rule. */
  UPLOADS = 1024;
const zero = '00'.repeat(32);
const publishes = (d) => d.sent.filter((s) => s.startsWith('publish')).length;
const settled = (s) => ({ phase: s.phase, reason: s.reason });

function clock(t) {
  const real = Date.now.bind(Date);
  let skew = 0;
  t.mock.method(Date, 'now', () => real() + skew);
  return (ms) => {
    skew += ms;
  };
}

/** The scheduler for one device, as accountReceive wires it, with the test's own command log.
 * Phase 590: `after` runs once each command has its answer, before the scheduler sees it.
 * Phase 592: `unmet` names the owner's conditions that do not hold (`['sync']`: busy sync, so
 * every command waits the whole bound, phase 580). */
function automate(t, device, records = MIN, { before, after, unmet = [] } = {}) {
  const commands = [],
    controller = new AbortController();
  let growth = records;
  t.after(() => controller.abort());
  const auto = c.createAutomaticServiceHistory({
    signal: controller.signal,
    observe: () => ({ unmet, hint: { revision: 0, records: growth } }),
    run: async (operation) => {
      const { command } = operation;
      commands.push(command);
      await before?.(command);
      const answer = await device.run(operation);
      await after?.(command);
      return answer;
    },
    // Phase 584: no delay before a Create, so a turn that decides one runs it, as before; the delay
    // is timed in test/automaticServiceHistory.test.ts.
    random: () => 0,
    // In the product: HistoryTransportUnavailable or HistoryReceivePending. The HTTP transport
    // throws HistoryTransportUnavailable for every service refusal; the in-process fixture throws
    // its own Refused (with `refusal`) for them instead.
    retryable: (e) => e instanceof c.HistoryTransportUnavailable || typeof e?.refusal === 'string',
    raced: (e) => e instanceof c.HistoryAccountMoved,
    // Phase 571: as accountReceive wires it.
    refused: (e) => e instanceof c.HistoryRefusal && e.code === 'history-unaccepted-writing',
  });
  /** Start one turn and wait for it to end, at most 30 s. */
  const turn = (start) =>
    new Promise((resolve, reject) => {
      let began = false;
      const timer = setTimeout(() => {
        stop();
        reject(Error('No finished scheduler turn: ' + JSON.stringify(settled(auto.status))));
      }, 30000);
      const stop = auto.onStatus(() => {
        if (auto.status.phase === 'running') began = true;
        else if (began) {
          clearTimeout(timer);
          stop();
          resolve(auto.status);
        }
      });
      start();
    });
  /** Phase 590: wait until `n` commands have run and none is running, at most 20 s (phase 592:
   * or `ms`). */
  const ran = (n, ms = 20000) =>
    new Promise((resolve, reject) => {
      const check = () => {
        if (commands.length < n || auto.status.phase === 'running') return;
        clearTimeout(timer);
        stop();
        resolve(auto.status);
      };
      const timer = setTimeout(() => {
        stop();
        reject(Error(`Not ${n} commands: ${JSON.stringify(commands)}`));
      }, ms);
      const stop = auto.onStatus(check);
      check();
    });
  return {
    auto,
    commands,
    since: (n) => commands.slice(n),
    grow: (n) => {
      growth += n;
    },
    turn,
    ran,
    notified: () => turn(() => auto.hint()),
    dispose: () => controller.abort(),
  };
}

/** A's own proposal is published by the scheduler and waits for B. */
async function waiting(t, f) {
  const [A] = f.devices;
  const advance = clock(t);
  const a = automate(t, A);
  advance(QUIET);
  await a.turn(() => a.auto.refresh());
  assert.deepEqual(a.commands, ['inspect', 'create']);
  assert.deepEqual(settled(a.auto.status), { phase: 'idle', reason: 'peer' });
  assert.equal(publishes(A), 1);
  return { a, advance };
}

test('B verifies between two of A’s reads: A does not halt, and finishes its snapshot on a later event', async (t) => {
  const f = await devices(t, 2);
  await f.upload(UPLOADS);
  const [A, B] = f.devices;
  const { a, advance } = await waiting(t, f);
  // B verifies A's proposal in the moment between A's read of the latest snapshot and of the
  // pending one, on the account notification that starts A's next turn.
  let raced = false;
  A.beforeSend(async (r) => {
    if (r.action !== 'read' || r.payload !== 'pending' || raced) return;
    raced = true;
    assert.equal((await B.run('verify')).sequence, 1);
  });
  await a.notified();
  assert(raced);
  assert.deepEqual(a.since(2), ['inspect']);
  assert.deepEqual(settled(a.auto.status), { phase: 'idle', reason: 'raced' });
  A.beforeSend(null);
  assert(A.saved().attempt, 'nothing was cleared by the race');
  // B's admission notification, after the first backoff step: A resumes and finishes.
  advance(RETRY);
  await a.notified();
  assert.deepEqual(a.since(3), ['inspect', 'resume']);
  assert.deepEqual(settled(a.auto.status), { phase: 'idle', reason: undefined });
  assert.deepEqual(
    { sequence: a.auto.status.history.sequence, pending: a.auto.status.history.pending },
    { sequence: 1, pending: 'none' },
  );
  assert.equal(A.saved().attempt, null);
});

test('an intervening admission stops the admitting device from pruning or retargeting to another device’s pair', async (t) => {
  const f = await devices(t, 3);
  const [A, B, C] = f.devices;
  B.retainAdmissionForPrune();
  for (const sequence of [1, 2]) {
    await f.upload(1);
    assert.equal((await A.run('create')).pending, 'waiting');
    assert.equal((await B.run('verify')).sequence, sequence);
    assert.equal((await A.run('resume')).pending, 'none');
  }
  assert(B.saved().attempt.admission);
  await f.upload(1);
  const advance = clock(t);
  const b = automate(t, B, 0);
  let raced = false;
  B.beforeSend(async (r) => {
    if (r.action !== 'read' || r.payload !== 'previous' || raced) return;
    raced = true;
    assert.equal((await C.run('create')).pending, 'waiting');
    assert.equal((await A.run('verify')).sequence, 3);
  });
  advance(QUIET);
  await b.turn(() => b.auto.refresh());
  assert(raced);
  assert.deepEqual(b.commands, ['inspect', 'prune']);
  // The saved admission still needs a fresh inspection after the bounded retry.
  assert.deepEqual(settled(b.auto.status), { phase: 'waiting', reason: 'raced' });
  B.beforeSend(null);
  advance(RETRY);
  await b.notified();
  assert.deepEqual(b.since(2), ['inspect', 'resume']);
  assert.equal(b.auto.status.history.sequence, 3);
  assert.equal(B.saved().attempt, null);
  assert.equal(B.sent.filter((s) => s === 'prune-step:').length, 0);
});

test('only the admitting device resumes the exact prune across a lost reply, even with a newer proposal pending', async (t) => {
  const f = await devices(t, 3);
  const [A, B, C] = f.devices;
  B.retainAdmissionForPrune();
  for (const sequence of [1, 2]) {
    await f.upload(1);
    await A.run('create');
    assert.equal((await B.run('verify')).sequence, sequence);
    await A.run('resume');
  }
  const target = B.saved().attempt.admission.checkpointHash;
  const advance = clock(t);
  for (const other of [A, C]) {
    const view = automate(t, other, 0);
    advance(QUIET);
    await view.turn(() => view.auto.refresh());
    assert.deepEqual(view.commands, ['inspect']);
    view.dispose();
  }
  await f.upload(1);
  await C.run('create');
  const pairs = [];
  B.afterSend((r, result) => {
    if (r.action !== 'prune-step') return;
    assert.equal(result.ok, true);
    pairs.push(r.payload);
    if (pairs.length === 1) throw new c.HistoryTransportUnavailable('lost prune reply');
  });
  for (const lost of [true, false]) {
    const view = automate(t, B, 0);
    advance(QUIET);
    await view.turn(() => view.auto.refresh());
    if (!lost) await view.ran(5);
    assert.deepEqual(
      view.commands,
      lost ? ['inspect', 'prune'] : ['inspect', 'prune', 'inspect', 'verify', 'prune'],
    );
    assert.equal(view.auto.status.reason, lost ? 'connection' : undefined);
    view.dispose();
    if (lost) assert.equal(B.saved().attempt.admission.checkpointHash, target);
    else assert.equal(B.saved().attempt, null);
  }
  assert.equal(pairs.length, 3);
  assert.equal(pairs[0].latest, target);
  assert.deepEqual(pairs[1], pairs[0]);
  assert.equal(pairs[2].previous, target, 'the newer proposal survived and got its own admission');
  assert.notEqual(pairs[2].latest, target);
  const reopened = automate(t, B, 0);
  advance(QUIET);
  await reopened.turn(() => reopened.auto.refresh());
  assert.deepEqual(reopened.commands, ['inspect']);
});

test('a losing verifier cannot arm a prune with its own valid signature on another actor’s admitted snapshot', async (t) => {
  const f = await devices(t, 3);
  const [A, B, C] = f.devices;
  B.retainAdmissionForPrune();
  await f.upload(1);
  await A.run('create');
  await C.run('verify');
  await A.run('resume');
  await f.upload(1);
  await A.run('create');
  B.beforeSend((r) => {
    if (r.action === 'admit') throw new c.HistoryTransportUnavailable('no commit');
  });
  await assert.rejects(B.run('verify'), c.HistoryTransportUnavailable);
  B.beforeSend(null);
  assert(B.saved().attempt.admission);
  assert.equal((await C.run('verify')).sequence, 2);
  const advance = clock(t);
  const b = automate(t, B, 0);
  advance(QUIET);
  await b.turn(() => b.auto.refresh());
  assert.deepEqual(b.commands, ['inspect', 'resume']);
  assert.equal(B.saved().attempt, null);
  assert.equal(B.sent.filter((r) => r === 'prune-step:').length, 0);
});

test('a page-requested command that meets the same races ends with the same code, sentence and message as before', async (t) => {
  const f = await devices(t, 2);
  await f.upload(2);
  const [A, B] = f.devices;
  const shown = async (promise) => {
    const cause = await promise.then(
      () => assert.fail('refused'),
      (e) => e,
    );
    const page = c.historyCommandFailure(cause);
    return {
      cause,
      code: page.code,
      message: page.message,
      sentence: c.historyFailureMessage(page),
    };
  };
  // Pruning before two snapshots exist is refused as always, and is not a race.
  const early = await shown(A.run('prune'));
  assert(
    early.cause instanceof c.HistoryRefusal && !(early.cause instanceof c.HistoryAccountMoved),
  );
  assert.equal(early.code, 'history-prune-unchanged');
  assert.equal(early.message, 'Pruning requires two unchanged admitted snapshots');
  assert.equal((await A.run('create')).pending, 'waiting');
  A.beforeSend(async (r) => {
    if (r.action !== 'read' || r.payload !== 'pending') return;
    A.beforeSend(null);
    assert.equal((await B.run('verify')).sequence, 1);
  });
  const moved = await shown(A.run('inspect'));
  assert(moved.cause instanceof c.HistoryAccountMoved && moved.cause instanceof c.HistoryRefusal);
  assert.deepEqual(
    { code: moved.code, message: moved.message, sentence: moved.sentence },
    {
      code: 'history-advanced',
      message: 'History advanced while reading; retry against its new baseline',
      sentence: c.HISTORY_FAILURE_MESSAGES['history-advanced'],
    },
  );
  assert.equal((await A.run('resume')).pending, 'none');
});

test('three account notifications while A’s proposal waits for B: A sends nothing again', async (t) => {
  const f = await devices(t, 2);
  await f.upload(UPLOADS);
  const [A, B] = f.devices;
  const { a, advance } = await waiting(t, f);
  for (let i = 0; i < 3; i++) {
    await a.notified();
    assert.deepEqual(settled(a.auto.status), { phase: 'idle', reason: 'peer' });
  }
  assert.deepEqual(a.since(2), ['inspect', 'inspect', 'inspect']);
  assert.equal(publishes(A), 1);
  // Reopened while it waits: the first check cannot tell this account from a single-device one,
  // where resuming admits, so it resumes once; the owner's answer then says it waits. (No new
  // local records here: a reopened scheduler counts the whole local suffix as growth.)
  a.dispose();
  const again = automate(t, A, 0);
  advance(QUIET);
  await again.turn(() => again.auto.refresh());
  assert.deepEqual(again.commands, ['inspect', 'resume']);
  for (let i = 0; i < 3; i++) await again.notified();
  assert.deepEqual(again.since(2), ['inspect', 'inspect', 'inspect']);
  assert.equal(publishes(A), 2);
  // B verifies; on its notification A finishes.
  assert.equal((await B.run('verify')).sequence, 1);
  await again.notified();
  assert.deepEqual(again.since(5), ['inspect', 'resume']);
  assert.equal(A.saved().attempt, null);
  assert.equal(again.auto.status.history.pending, 'none');
});

test('a lost publish: A still gets its proposal to the service, then waits without sending it again', async (t) => {
  for (const lost of ['request', 'reply']) {
    await t.test(`the ${lost} is lost`, async (t) => {
      const f = await devices(t, 2);
      await f.upload(UPLOADS);
      const [A, B] = f.devices;
      const advance = clock(t);
      const a = automate(t, A);
      const drop = (r) => {
        if (r.action !== 'publish') return;
        A.beforeSend(null);
        A.afterSend(null);
        throw new c.HistoryTransportUnavailable('History service is unavailable');
      };
      if (lost === 'request') A.beforeSend(drop);
      else A.afterSend(drop);
      advance(QUIET);
      await a.turn(() => a.auto.refresh());
      assert.deepEqual(a.commands, ['inspect', 'create']);
      assert.deepEqual(settled(a.auto.status), { phase: 'idle', reason: 'connection' });
      const hash = await c.historyCheckpointHash(A.saved().attempt.checkpoint);
      assert.equal(f.catalog()?.pending ?? zero, lost === 'request' ? zero : hash);
      advance(RETRY);
      await a.notified();
      assert.deepEqual(a.since(2), ['inspect', 'resume']);
      assert.equal(f.catalog().pending, hash);
      for (let i = 0; i < 3; i++) await a.notified();
      assert.deepEqual(a.since(4), ['inspect', 'inspect', 'inspect']);
      assert.deepEqual(settled(a.auto.status), { phase: 'idle', reason: 'peer' });
      assert.equal(publishes(A), 2);
      assert.equal((await B.run('verify')).sequence, 1);
      await a.notified();
      // Finished: its snapshot is the latest. Before phase 584 the Create that threw never counted
      // as made, so with the same local growth another was due at once (the phase 568 record). Now
      // the uploads are counted from that snapshot, so none is due.
      assert.deepEqual(a.since(7), ['inspect', 'resume']);
      assert.deepEqual([f.catalog().sequence, f.catalog().latest], [1, hash]);
      assert.equal(a.auto.status.history.pending, 'none');
    });
  }
});

test('a Create refused past the replay bound is not started again until the catalog changes', async (t) => {
  const f = await devices(t, 2);
  await f.upload(UPLOADS);
  const [A, B] = f.devices;
  A.failPrepare(new c.HistoryReplayLimit(4097, 4096));
  A.failAdmit(new c.HistoryReplayLimit(4097, 4096));
  const advance = clock(t);
  const a = automate(t, A);
  const replay = (snapshot) => ({ snapshot, needed: 4097, allowed: 4096 });
  advance(QUIET);
  await a.turn(() => a.auto.refresh());
  assert.deepEqual(a.commands, ['inspect', 'create']);
  assert.deepEqual(a.auto.status.history.replay, replay('new'));
  // Every hour more local records arrive: each would start the same refused Create again.
  for (let i = 0; i < 3; i++) {
    a.grow(MIN);
    advance(HOUR);
    await a.notified();
  }
  assert.deepEqual(a.since(2), ['inspect', 'inspect', 'inspect']);
  assert.deepEqual(a.auto.status.history.replay, replay('new'), 'kept while parked');
  assert.equal(A.stats().prepares, 1);
  assert.equal(A.saved()?.attempt ?? null, null);
  // The catalog changes: B can prepare the checkpoint its own owner verifies. A may
  // act again, and verifying it meets the same bound once.

  assert.equal((await B.run('create')).pending, 'waiting');
  await a.notified();
  assert.deepEqual(a.since(5), ['inspect', 'verify']);
  assert.deepEqual(a.auto.status.history.replay, replay('pending'));
  for (let i = 0; i < 3; i++) {
    a.grow(MIN);
    advance(HOUR);
    await a.notified();
  }
  assert.deepEqual(a.since(7), ['inspect', 'inspect', 'inspect']);
  assert.equal(A.stats().admits, 1);
  // B discards it: the catalog changed again, so A tries Create once more and parks again.
  assert.equal((await B.run('discard')).pending, 'none');
  await a.notified();
  assert.deepEqual(a.since(10), ['inspect', 'create']);
  assert.deepEqual(a.auto.status.history.replay, replay('new'));
  await a.notified();
  assert.deepEqual(a.since(12), ['inspect']);
  assert.equal(A.stats().prepares, 2);
});

test('B refuses A’s snapshot holding writing the service never accepted, then does not check it again on later events; once A discards it and creates again, B verifies that one (phase 571)', async (t) => {
  const f = await devices(t, 2);
  await f.upload(2);
  const [A, B] = f.devices;
  // A is still on the release, with an edit its uploads have not carried yet.
  const local = new c.Y.Doc({ gc: false });
  t.after(() => local.destroy());
  c.Y.applyUpdate(local, c.Y.encodeStateAsUpdate(f.doc));
  local.getText('master').insert(local.getText('master').length, ' unsent on A');
  A.prepareAsReleased(local);
  assert.equal((await A.run('create')).pending, 'waiting');
  const advance = clock(t);
  const b = automate(t, B, 0);
  advance(QUIET);
  await b.turn(() => b.auto.refresh());
  assert.deepEqual(b.commands, ['inspect', 'verify']);
  // At 0976dd619 the refusal halted B's scheduler for the session ('owner-error').
  assert.deepEqual(settled(b.auto.status), { phase: 'idle', reason: 'refused' });
  assert.equal(B.stats().admits, 1);
  // Account notifications, the backoff and the hour: each only looks.
  for (let i = 0; i < 3; i++) {
    advance(HOUR);
    await b.notified();
  }
  assert.deepEqual(b.since(2), ['inspect', 'inspect', 'inspect']);
  assert.equal(B.stats().admits, 1);
  assert.deepEqual(settled(b.auto.status), { phase: 'idle', reason: 'refused' });
  // A discards it (its notification reaches B), its writing reaches the service, and it creates
  // again (the next notification): B checks the new snapshot and admits it.
  assert.equal((await A.run('discard')).pending, 'none');
  await b.notified();
  assert.deepEqual(b.since(5), ['inspect']);
  assert.deepEqual(settled(b.auto.status), { phase: 'idle', reason: undefined });
  c.Y.applyUpdate(f.doc, c.Y.encodeStateAsUpdate(local));
  await f.upload(1);
  assert.equal((await A.run('create')).pending, 'waiting');
  await b.notified();
  assert.deepEqual(b.since(6), ['inspect', 'verify']);
  assert.equal(b.auto.status.history.sequence, 1);
  assert.deepEqual(settled(b.auto.status), { phase: 'idle', reason: undefined });
});

/** A verified snapshot made by A and admitted by B, then `n` more uploads by A. */
async function snapshotThen(f, n) {
  const [A, B] = f.devices;
  await f.upload(2);
  assert.equal((await A.run('create')).pending, 'waiting');
  assert.equal((await B.run('verify')).sequence, 1);
  assert.equal((await A.run('resume')).pending, 'none');
  await f.upload(n);
}

test('phase 584: a reduced device with no local growth creates once the service has accepted 1,100 uploads since the last verified snapshot (control: before, it never did)', async (t) => {
  const f = await devices(t, 2);
  const [, B] = f.devices;
  await snapshotThen(f, 1100);
  // What B's own inspection reads from the service: the count does not depend on B's local rows.
  assert.deepEqual((await B.run('inspect')).positions, { since: 1100 });
  const advance = clock(t);
  // B has reduced its local history and wrote nothing since: its owner reports no local records.
  const b = automate(t, B, 0);
  advance(QUIET);
  await b.turn(() => b.auto.refresh());
  assert.deepEqual(b.commands, ['inspect', 'create']);
  assert.deepEqual(settled(b.auto.status), { phase: 'idle', reason: 'peer' });
  assert.equal(publishes(B), 1);
  assert.equal(B.stats().prepares, 1);
  const hash = await c.historyCheckpointHash(B.saved().attempt.checkpoint);
  assert.deepEqual([f.catalog().sequence, f.catalog().pending], [1, hash]);
  assert.equal(c.SERVICE_HISTORY_MIN_UPLOADS, UPLOADS);
});

test('phase 584: a device with 2,000 local records but 10 uploads since the last verified snapshot does not create, on any later event or after any time (control: before, it created at once)', async (t) => {
  const f = await devices(t, 2);
  const [A] = f.devices;
  await snapshotThen(f, 10);
  assert.deepEqual((await A.run('inspect')).positions, { since: 10 });
  const advance = clock(t);
  const a = automate(t, A, 2000);
  advance(QUIET);
  await a.turn(() => a.auto.refresh());
  assert.deepEqual(a.commands, ['inspect']);
  for (let i = 0; i < 3; i++) {
    a.grow(2000);
    advance(HOUR);
    await a.notified();
  }
  assert.deepEqual(a.commands, ['inspect', 'inspect', 'inspect', 'inspect']);
  assert.deepEqual(settled(a.auto.status), { phase: 'idle', reason: undefined });
  assert.equal(publishes(A), 2, 'the manual snapshot and its resume only');
  assert.equal(A.stats().prepares, 1, 'the manual snapshot only');
  assert.equal(f.catalog().sequence, 1);
});

// Phase 590: the six states of race.test.mjs (phase 547), reached by hand as there, then with each
// device's scheduler driving. Each ends with nothing saved on any device and a Create possible. At
// phase 584 the scheduler never discarded: a device holding a snapshot it could not send resumed it
// on every event under the backoff, and the account stayed stuck until a person pressed Discard.
const discards = (d, from = 0) => d.sent.slice(from).filter((s) => s.startsWith('discard'));
/** Nothing saved on any device, every check says so, and one of them can create again. */
async function settledAll(f, creator) {
  for (const d of f.devices) {
    assert.deepEqual(
      [d.saved()?.attempt ?? null, d.saved()?.discard ?? null],
      [null, null],
      d.name,
    );
    const seen = await d.run('inspect');
    assert.deepEqual([seen.pending, seen.saved], ['none', undefined], d.name);
  }
  await f.upload(1);
  assert.equal((await creator.run('create')).pending, 'waiting');
}
/** B saves its proposal; A publishes in the moment before B sends it (race.test.mjs). */
async function blocked(f) {
  const [A, B] = f.devices;
  B.beforeSend(async (r) => {
    if (r.action !== 'publish') return;
    B.beforeSend(null);
    assert.equal((await A.run('create')).pending, 'waiting');
  });
  await assert.rejects(B.run('create'), (e) => e?.refusal === 'checkpoint-busy');
  return B.saved().attempt.checkpoint;
}

for (const replace of [false, true]) {
  test(`conditional automatic discard preserves a ${replace ? 'healthy replacement' : 'newly sendable original'}`, async (t) => {
    const f = await devices(t, 2);
    await f.upload(2);
    const [A, B] = f.devices;
    const original = await blocked(f);
    let expected = original,
      beforeDiscard,
      intercepted = false;
    const advance = clock(t);
    const b = automate(t, B, 0, {
      async before(command) {
        if (command !== 'discard' || intercepted) return;
        intercepted = true;
        // Other work completes after the scheduler decides and before the owner takes its turn.
        assert.equal((await A.run('discard')).pending, 'none');
        assert.equal((await B.run('inspect')).saved, 'sendable');
        if (replace) {
          await B.run('discard');
          await f.upload(1);
          assert.equal((await B.run('create')).pending, 'waiting');
          expected = B.saved().attempt.checkpoint;
          assert.notDeepEqual(expected, original);
          b.auto.hint();
        }
        beforeDiscard = B.sent.length;
      },
    });
    advance(QUIET);
    await b.turn(() => b.auto.refresh());
    assert.ok(intercepted);
    assert.deepEqual(discards(B, beforeDiscard), []);
    assert.deepEqual(B.saved().attempt?.checkpoint, expected);
    assert.equal(B.saved().discard, null);
    assert.equal((await A.run('inspect')).pending, 'verify');
    assert.equal((await A.run('verify')).sequence, 1);
    assert.equal(f.catalog().latest, await c.historyCheckpointHash(expected));
  });
}

test('a conditional discard naming an older attempt only inspects a different blocked attempt', async (t) => {
  const f = await devices(t, 2);
  const [A, B] = f.devices;
  await f.upload(2);
  const original = await blocked(f);
  await A.run('discard');
  await B.run('discard');
  await f.upload(1);
  const replacement = await blocked(f);
  const target = await c.historyCheckpointHash(original);
  const actual = await c.historyCheckpointHash(replacement);
  assert.notEqual(actual, target);
  const before = B.sent.length;
  let observed;
  const status = await B.run({
    command: 'discard',
    discardTarget: target,
    observedOwn: (hash) => {
      observed = hash;
    },
  });
  assert.equal(status.raced, true);
  assert.equal(status.saved, 'blocked');
  assert.equal(observed, actual);
  assert.deepEqual(discards(B, before), []);
  assert.deepEqual(B.saved().attempt.checkpoint, replacement);
  assert.equal(B.saved().discard, null);
});

test('a stale automatic discard leaves an existing deferred cancellation for Resume', async (t) => {
  const f = await devices(t, 2);
  await f.upload(2);
  const [A, B] = f.devices;
  const target = await c.historyCheckpointHash(await blocked(f));
  await B.run('discard');
  assert.equal(B.saved().discard, target);
  await A.run('discard');
  const before = B.sent.length;
  const status = await B.run({
    command: 'discard',
    discardTarget: target,
    observedOwn: () => assert.fail('the device has no saved proposal'),
  });
  assert.equal(status.raced, true);
  assert.equal(status.saved, 'cancelling');
  assert.deepEqual(discards(B, before), []);
  assert.equal(B.saved().discard, target);
  await B.run('resume');
  assert.deepEqual(discards(B, before), ['discard:']);
  assert.equal(B.saved().discard, null);
});

test('phase 590, race state 1: B’s Create lost the race and saved nothing; its scheduler verifies A’s snapshot and A’s finishes it (control: the same, no discard needed)', async (t) => {
  const f = await devices(t, 2);
  await f.upload(2);
  const [A, B] = f.devices;
  const held = B.hold();
  const second = B.run('create');
  await held.reached;
  assert.equal((await A.run('create')).pending, 'waiting');
  held.release();
  assert.equal((await second).raced, true);
  const advance = clock(t);
  const a = automate(t, A, 0),
    b = automate(t, B, 0);
  advance(QUIET);
  await b.turn(() => b.auto.refresh());
  assert.deepEqual(b.commands, ['inspect', 'verify']);
  await a.turn(() => a.auto.refresh());
  assert.deepEqual(a.commands, ['inspect', 'resume']);
  assert.deepEqual([...discards(A), ...discards(B)], []);
  await settledAll(f, B);
});

test('phase 590, race state 2: the two-device deadlock ends with no one pressing anything: B discards its blocked snapshot keeping no cancellation it needs, verifies A’s, and later creates by the count (control: B resumes it, refused, on every event)', async (t) => {
  const f = await devices(t, 2);
  await f.upload(2);
  const [A, B] = f.devices;
  const stuck = await blocked(f);
  const advance = clock(t);
  const a = automate(t, A, 0),
    b = automate(t, B, 0);
  const n = B.sent.length;
  advance(QUIET);
  await b.turn(() => b.auto.refresh());
  assert.deepEqual(b.commands, ['inspect', 'discard', 'verify']);
  // The cancellation was kept while A's snapshot waited; once that is the latest, B's can never be
  // published, so none is sent (phase 547).
  assert.deepEqual(discards(B, n), []);
  await a.turn(() => a.auto.refresh());
  assert.deepEqual(a.commands, ['inspect', 'resume']);
  assert.equal((await B.request('publish', stuck)).ok, false);
  assert.deepEqual(
    f.rows().map((r) => [r.sequence, r.admission !== null]),
    [[1, true]],
  );
  // The service accepts 1,024 more uploads: B's scheduler creates by the ordinary rule (phase 584).
  await f.upload(UPLOADS);
  await b.notified();
  assert.deepEqual(b.since(3), ['inspect', 'create']);
  assert.equal(f.catalog().pending, await c.historyCheckpointHash(B.saved().attempt.checkpoint));
  assert.deepEqual(discards(A), []);
});

test('phase 590, race state 3: A discards its snapshot by hand after B’s scheduler discarded its blocked one: the notification ends B’s turn, and B’s next Resume sends the kept cancellation, once', async (t) => {
  const f = await devices(t, 2);
  await f.upload(2);
  const [A, B] = f.devices;
  const stuck = await blocked(f);
  const advance = clock(t);
  const b = automate(t, B, 0, {
    after: async (command) => {
      if (command !== 'discard') return;
      assert.equal((await A.run('discard')).pending, 'none');
      b.auto.hint();
    },
  });
  const n = B.sent.length;
  advance(QUIET);
  b.auto.refresh();
  await b.ran(4);
  assert.deepEqual(b.commands, ['inspect', 'discard', 'inspect', 'resume']);
  assert.deepEqual(discards(B, n), ['discard:']);
  assert.equal((await B.request('publish', stuck)).refusal, 'checkpoint-cancelled');
  assert.equal(f.rows().length, 0);
  await settledAll(f, B);
});

test('phase 590, race state 4: three devices; B’s snapshot was superseded by one C verified, and A’s next waits: B’s scheduler discards it, sends no cancellation, verifies A’s, and its third action prunes (control: B resumes it, refused, on every event)', async (t) => {
  const f = await devices(t, 3);
  await f.upload(2);
  const [A, B, C] = f.devices;
  B.beforeSend(async (r) => {
    if (r.action !== 'publish') return;
    B.beforeSend(null);
    assert.equal((await A.run('create')).pending, 'waiting');
    assert.equal((await C.run('verify')).sequence, 1);
  });
  await assert.rejects(B.run('create'), (e) => e?.refusal === 'unavailable');
  const stuck = B.saved().attempt.checkpoint;
  assert.equal((await A.run('resume')).pending, 'none');
  await f.upload(1);
  assert.equal((await A.run('create')).pending, 'waiting');
  assert.equal((await B.run('inspect')).saved, 'superseded');
  const advance = clock(t);
  const b = automate(t, B, 0);
  const n = B.sent.length;
  advance(QUIET);
  await b.turn(() => b.auto.refresh());
  // Two verified snapshots now: the prune that was already due is the third action, and the last.
  assert.deepEqual(b.commands, ['inspect', 'discard', 'verify', 'prune']);
  assert.deepEqual([b.auto.status.history.sequence, b.auto.status.history.pruned], [2, true]);
  assert.deepEqual(discards(B, n), []);
  assert.equal((await B.request('publish', stuck)).ok, false);
  assert.equal((await A.run('resume')).pending, 'none');
  await settledAll(f, B);
});

test('phase 590, race state 5: A’s own snapshot that never reached the service is resumed, and once waiting is never discarded; B verifies it (control: the same)', async (t) => {
  const f = await devices(t, 2);
  await f.upload(2);
  const [A, B] = f.devices;
  A.beforeSend((r) => {
    if (r.action !== 'publish') return;
    A.beforeSend(null);
    throw new c.HistoryTransportUnavailable('History service is unavailable');
  });
  await assert.rejects(A.run('create'));
  assert.equal((await A.run('inspect')).saved, 'sendable');
  const advance = clock(t);
  const a = automate(t, A, 0),
    b = automate(t, B, 0);
  advance(QUIET);
  await a.turn(() => a.auto.refresh());
  assert.deepEqual(a.commands, ['inspect', 'resume']);
  for (let i = 0; i < 3; i++) await a.notified();
  assert.deepEqual(a.since(2), ['inspect', 'inspect', 'inspect']);
  assert.deepEqual(settled(a.auto.status), { phase: 'idle', reason: 'peer' });
  assert(A.saved().attempt, 'the waiting snapshot is kept');
  await b.turn(() => b.auto.refresh());
  assert.deepEqual(b.commands, ['inspect', 'verify']);
  await a.notified();
  assert.deepEqual(a.since(5), ['inspect', 'resume']);
  assert.deepEqual([...discards(A), ...discards(B)], []);
  await settledAll(f, A);
});

test('phase 590, race state 6: another device’s waiting snapshot is verified, not discarded, and admitted snapshots whose replies were lost reconcile (control: the same)', async (t) => {
  const f = await devices(t, 2);
  await f.upload(2);
  const [A, B] = f.devices;
  assert.equal((await A.run('create')).pending, 'waiting');
  B.afterSend((r) => {
    if (r.action !== 'admit') return;
    B.afterSend(null);
    throw new c.HistoryTransportUnavailable('History service is unavailable');
  });
  const advance = clock(t);
  const a = automate(t, A, 0),
    b = automate(t, B, 0);
  advance(QUIET);
  await b.turn(() => b.auto.refresh());
  assert.deepEqual(b.commands, ['inspect', 'verify']);
  assert.deepEqual(settled(b.auto.status), { phase: 'idle', reason: 'connection' });
  assert(B.saved().attempt.admission, 'its admission is kept');
  advance(RETRY);
  await b.notified();
  assert.deepEqual(b.since(2), ['inspect', 'resume']);
  await a.turn(() => a.auto.refresh());
  assert.deepEqual(a.commands, ['inspect', 'resume']);
  assert.deepEqual([...discards(A), ...discards(B)], []);
  assert.deepEqual(
    f.rows().map((r) => [r.sequence, r.admission !== null]),
    [[1, true]],
  );
  await settledAll(f, A);
});

// Phase 592: a hint asks for a recheck before a paused sequence's next command, and ends the
// sequence only when the recheck (the real owner's inspection) shows a different catalog. Busy
// sync, so every command waits the whole bound; the clock is moved past each bound by hand. Before
// this phase every hint ended the sequence: a fresh inspection, then a whole bound more.
const BUSY = c.SERVICE_HISTORY_BUSY_WAIT_MS;
/** One bound later, the scheduler looks at its clock again; `n` commands must have run by 10 s. */
async function bound(advance, d, n) {
  advance(BUSY);
  d.auto.refresh();
  return d.ran(n, 10000);
}

test('phase 592: B’s own admission, notified while its Verify runs, does not restart its sequence: the Prune follows the recheck at once (control: a fresh inspection, then a whole bound more)', async (t) => {
  const f = await devices(t, 2);
  const [A, B] = f.devices;
  await f.upload(2);
  assert.equal((await A.run('create')).pending, 'waiting');
  assert.equal((await B.run('verify')).sequence, 1);
  assert.equal((await A.run('resume')).pending, 'none');
  await f.upload(1);
  assert.equal((await A.run('create')).pending, 'waiting');
  const advance = clock(t);
  const b = automate(t, B, 0, {
    unmet: ['sync'],
    // The service notifies every device of an admission, this one included.
    after: (command) => (command === 'verify' ? b.auto.hint() : undefined),
  });
  b.auto.refresh();
  await bound(advance, b, 1);
  await bound(advance, b, 2);
  assert.deepEqual(b.commands, ['inspect', 'verify']);
  assert.equal(B.stats().admits, 2, 'the Verify by hand and this one');
  await bound(advance, b, 4);
  assert.deepEqual(b.commands, ['inspect', 'verify', 'inspect', 'prune']);
  assert.deepEqual([b.auto.status.history.sequence, b.auto.status.history.pruned], [2, true]);
});

test('phase 592: a hint that changes nothing (a session renewal, a re-subscription) while B’s Verify waits: the Verify follows the recheck at once (control: a whole bound later)', async (t) => {
  const f = await devices(t, 2);
  const [A, B] = f.devices;
  await f.upload(2);
  assert.equal((await A.run('create')).pending, 'waiting');
  const advance = clock(t);
  const b = automate(t, B, 0, { unmet: ['sync'] });
  b.auto.refresh();
  await bound(advance, b, 1);
  advance(10000);
  b.auto.hint();
  advance(10000);
  b.auto.hint();
  await bound(advance, b, 3);
  assert.deepEqual(b.commands, ['inspect', 'inspect', 'verify']);
  assert.equal(b.auto.status.history.sequence, 1);
});

test('phase 592: A discards its snapshot while B’s Verify waits: the recheck ends B’s sequence and nothing is verified; discarded and made again, the two cannot be told apart and B verifies the new one (as a fresh inspection would)', async (t) => {
  for (const again of [false, true]) {
    await t.test(again ? 'discarded and made again' : 'discarded', async (t) => {
      const f = await devices(t, 2);
      const [A, B] = f.devices;
      await f.upload(2);
      assert.equal((await A.run('create')).pending, 'waiting');
      const advance = clock(t);
      const b = automate(t, B, 0, { unmet: ['sync'] });
      b.auto.refresh();
      await bound(advance, b, 1);
      assert.equal((await A.run('discard')).pending, 'none');
      if (again) {
        await f.upload(1);
        assert.equal((await A.run('create')).pending, 'waiting');
      }
      b.auto.hint();
      await bound(advance, b, again ? 3 : 2);
      if (again) {
        assert.deepEqual(b.commands, ['inspect', 'inspect', 'verify']);
        const hash = await c.historyCheckpointHash(A.saved().attempt.checkpoint);
        assert.deepEqual([f.catalog().sequence, f.catalog().latest], [1, hash]);
      } else {
        assert.deepEqual(b.commands, ['inspect', 'inspect']);
        // Nothing is due any more, however long it waits.
        advance(BUSY * 3);
        b.auto.refresh();
        await new Promise((resolve) => setTimeout(resolve, 200));
        assert.deepEqual(b.commands, ['inspect', 'inspect']);
        assert.equal(B.stats().admits, 0);
      }
    });
  }
});
