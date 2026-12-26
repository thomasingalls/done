// Run the real automatic scheduler and checkpoint owner across the scoped client timeout.
import assert from 'node:assert/strict';
import test from 'node:test';
import { setTimeout as wait } from 'node:timers/promises';
import { DatabaseSync } from 'node:sqlite';
import { setup } from '../service-fixture.mjs';
import { historyHttp } from '../http-fixture.mjs';
import { client as c } from '../client.mjs';

const size = Number(process.env.HISTORY_AUTO_PRUNE_ROWS);
test('automatic prune with an uncertain HTTP outcome', { skip: !size }, async (t) => {
  const origin = performance.now(),
    now = () => 1000 + Math.floor(performance.now() - origin);
  const f = await setup(t, undefined, { now });
  const request = (action, payload) => f.makeRequest(action, payload, { expiresAt: now() + 30000 });
  let head;
  for (let i = 1; i < size; i++) head = await f.upload(i, 'generated');
  const old = await f.create(null, [head]);
  const use = async (action, payload) => {
    const r = await request(action, payload);
    return f.check(r, await f.exchange(r));
  };
  await use('publish', old);
  await use('admit', await f.admit(old));
  head = await f.upload(size, 'generated');
  const next = await f.create(old, [head]),
    admission = await f.admit(next);
  await use('publish', next);
  const admitted = await use('admit', admission);
  t.mock.method(Date, 'now', now);
  let routeHints = 0,
    onHistoryHint;
  const network = await historyHttp(t, f, {
      committed(_scope, _checkpoint, content) {
        // Match the worker notification handler. Only control events wake History.
        if (content) return;
        routeHints++;
        onHistoryHint?.();
      },
      reconcile() {},
    }),
    controller = new AbortController();
  t.after(() => controller.abort());
  const remote = network.connect(f.membership, f.credential, f.signer, controller.signal);
  await remote(await request('read', 'catalog'));
  const clock = performance.now(),
    trace = [];
  const mark = (event, detail = {}) =>
    trace.push({ ms: Math.round(performance.now() - clock), event, ...detail });
  let dropped = false;
  let saved = {
    v: 1,
    kind: 'history-maintenance-progress',
    workspaceId: f.p.workspaceId,
    lineageId: f.p.lineageId,
    credentialId: f.credential,
    catalog: admitted.catalog,
    discard: null,
    attempt: { checkpoint: next, admission },
  };
  let signed = 0,
    inflight = 0,
    overlap = 0,
    timeout,
    recognized,
    commit;
  const core = f.f.core,
    original = core.exchangeHistoryCheckpoint;
  core.exchangeHistoryCheckpoint = async function (r, ...rest) {
    if (r.action !== 'prune-step') return original.call(this, r, ...rest);
    inflight++;
    try {
      const result = await original.call(this, r, ...rest);
      if (result.ok && result.page.remaining === 0 && commit === undefined)
        commit = Math.round(performance.now() - clock);
      mark('domain result', { verdict: result.ok ? 'ok' : result.refusal });
      return result;
    } finally {
      inflight--;
    }
  };
  t.after(() => {
    delete core.exchangeHistoryCheckpoint;
  });
  const owner = {
    authority: f.membership,
    credentialId: f.credential,
    sign: f.signer,
    async authorityAt(epoch, head) {
      assert.equal(epoch, f.p.epoch);
      assert.equal(head, f.p.head);
      return f.membership;
    },
    prepare: assert.fail,
    admit: assert.fail,
    beforePrune: async () => 0,
  };
  const io = {
    signal: controller.signal,
    now,
    retainAdmissionForPrune: true,
    committedPruneSteps: true,
    load: async () => structuredClone(saved),
    replace: async (before, next) => {
      assert.deepEqual(before, saved);
      saved = structuredClone(next);
    },
    exchange: async (r) => {
      if (r.action === 'prune-step') {
        signed++;
        if (inflight) overlap++;
        mark('signed prune', { number: signed, inflight });
      }
      try {
        const page = await remote(r);
        if (r.action === 'prune-step') mark('verified progress', { remaining: page.remaining });
        if (!dropped && r.action === 'prune-step' && page.remaining === 0) {
          dropped = true;
          mark('discarded committed final reply');
          throw new c.HistoryTransportUnavailable('Reply lost', { code: 'history-timeout' });
        }
        return page;
      } catch (e) {
        if (e.code === 'history-timeout' && timeout === undefined) timeout = performance.now();
        mark('transport refusal', {
          action: r.action,
          ...(r.action === 'read' ? { selection: r.payload } : {}),
          code: e.code,
        });
        throw e;
      }
    },
  };
  const auto = c.createAutomaticServiceHistory({
    committedPruneSteps: true,
    signal: controller.signal,
    observe: () => ({ unmet: [] }),
    async run(op) {
      mark('command', { command: op.command });
      const answer = await c.runHistoryMaintenance(owner, op, io);
      if (answer.pruned) {
        recognized = Math.round(performance.now() - clock);
        mark('confirmed');
      }
      return answer;
    },
    random: () => 0,
    retryable: (e) => e instanceof c.HistoryTransportUnavailable,
    raced: (e) => e instanceof c.HistoryAccountMoved,
    refused: (e) => e instanceof c.HistoryRefusal && e.code === 'history-unaccepted-writing',
  });
  let last,
    signalled = false;
  auto.onStatus(() => {
    const state = auto.status,
      key = JSON.stringify([state.phase, state.reason]);
    if (key !== last) {
      last = key;
      mark('status', { phase: state.phase, reason: state.reason ?? null });
    }
  });
  onHistoryHint = () => {
    mark('service control hint');
    auto.hint();
  };
  auto.refresh();
  while (recognized === undefined && performance.now() - clock < 210000) {
    await wait(100);
  }
  const idleStart = trace.filter((e) => e.event === 'command').length;
  await wait(2500);
  assert.equal(trace.filter((e) => e.event === 'command').length, idleStart);
  assert.ok(trace.filter((e) => e.event === 'verified progress' && e.remaining > 0).length >= 2);
  assert.ok(dropped);
  assert.equal(routeHints, 0);
  controller.abort();
  const db = new DatabaseSync(f.f.path);
  try {
    const converted = db
      .prepare("SELECT count(*) n FROM delivery_decisions WHERE substr(submission,1,1)=X'7B'")
      .get().n;
    console.log(
      JSON.stringify({
        size,
        signed,
        overlap,
        routeHints,
        commit,
        recognized: recognized ?? null,
        converted,
        retainedAttempt: !!saved.attempt,
        trace,
      }),
    );
    assert.equal(converted, size - 1);
    assert.equal(overlap, 0, 'a second automatic prune must not overlap the original request');
    if (process.env.HISTORY_EXPECT_CONFIRMED === '1') {
      assert.ok(recognized !== undefined, 'the scheduler must establish the outcome');
      assert.equal(saved.attempt, null, 'the exact retained admission must be reconciled');
    }
  } finally {
    db.close();
  }
});
