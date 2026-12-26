import test from 'node:test';
import assert from 'node:assert/strict';
import { DatabaseSync } from 'node:sqlite';
import { setup } from './service-fixture.mjs';
import { historyHttp } from './http-fixture.mjs';
import { client as c } from './client.mjs';

async function pruneFixture(t, fault) {
  t.mock.timers.enable({ apis: ['Date', 'setTimeout'], now: 1000 });
  const f = await setup(t, undefined, { now: Date.now });
  const write = async (action, payload) => {
    const request = await f.makeRequest(action, payload);
    return f.check(request, await f.exchange(request));
  };
  const first = await f.create(null, [await f.upload(1, 'one')]);
  await write('publish', first);
  await write('admit', await f.admit(first));
  const checkpoint = await f.create(first, [await f.upload(2, 'two')]);
  await write('publish', checkpoint);
  const admission = await f.admit(checkpoint);
  const { catalog } = await write('admit', admission);
  if (fault === 'pending-read') {
    // Another proposal is waiting when the service confirms the older pair.
    const proposal = await f.create(checkpoint, [await f.upload(3, 'three')]);
    await write('publish', proposal);
  }
  const original = { checkpoint, admission };
  let saved = {
    v: 1,
    kind: 'history-maintenance-progress',
    workspaceId: f.workspace,
    lineageId: f.p.lineageId,
    credentialId: f.credential,
    catalog,
    discard: null,
    attempt: original,
  };
  const stop = new AbortController();
  t.after(() => stop.abort());
  const network = await historyHttp(t, f, { committed() {}, reconcile() {} });
  const remote = network.connect(f.membership, f.credential, f.signer, stop.signal);
  const db = new DatabaseSync(f.f.path);
  t.after(() => db.close());
  const commands = [],
    replies = [],
    refusals = [];
  let injected = false;
  const auto = c.createAutomaticServiceHistory({
    committedPruneSteps: true,
    signal: stop.signal,
    observe: () => ({ unmet: [] }),
    retryable: (e) => e instanceof c.HistoryTransportUnavailable,
    raced: (e) => e instanceof c.HistoryAccountMoved,
    refused: () => false,
    run(operation) {
      commands.push(operation.command);
      return c.runHistoryMaintenance(
        {
          authority: f.membership,
          credentialId: f.credential,
          sign: f.signer,
          authorityAt: async () => f.membership,
          prepare: assert.fail,
          admit: fault === 'pending-read' ? f.admit : assert.fail,
          beforePrune: async () => {},
        },
        operation,
        {
          signal: stop.signal,
          now: Date.now,
          retainAdmissionForPrune: true,
          committedPruneSteps: true,
          load: async () => structuredClone(saved),
          replace: async (before, next) => {
            assert.deepEqual(before, saved);
            saved = structuredClone(next);
          },
          async exchange(request) {
            if (!injected && request.action === 'prune-step' && fault === 'integrity') {
              assert.equal(
                db.prepare("UPDATE delivery_decisions SET response=X'00' WHERE ordinal=1").run()
                  .changes,
                1,
              );
              injected = true;
            }
            if (
              fault === 'pending-read' &&
              !injected &&
              replies.length &&
              request.action === 'read' &&
              request.payload === 'pending'
            ) {
              injected = true;
              throw new c.HistoryTransportUnavailable('Lost proposal discovery reply', {
                code: 'history-timeout',
              });
            }
            let page;
            try {
              page = await remote(request);
            } catch (e) {
              refusals.push(e.code);
              throw e;
            }
            if (request.action === 'prune-step') {
              replies.push(page.remaining);
              if (!injected && fault === 'lost-reply') {
                injected = true;
                // The service committed and signed zero. Withhold its page from the local history owner.
                throw new c.HistoryTransportUnavailable('Lost final response', {
                  code: 'history-timeout',
                });
              }
            }
            return page;
          },
        },
      );
    },
  });
  async function turn(ms) {
    const done = Promise.withResolvers();
    let started = false;
    const unsubscribe = auto.onStatus(() => {
      if (auto.status.phase === 'running') started = true;
      else if (started) done.resolve();
    });
    try {
      t.mock.timers.tick(ms);
      await done.promise;
    } finally {
      unsubscribe();
    }
  }
  auto.refresh();
  return { auto, commands, replies, refusals, original, attempt: () => saved.attempt, turn };
}

test(
  'ledger integrity refusal parks the exact saved prune until a fresh check',
  { timeout: 15000 },
  async (t) => {
    const x = await pruneFixture(t, 'integrity');
    await x.turn(c.SERVICE_HISTORY_OPENING_MS);
    assert.deepEqual(x.commands, ['inspect', 'prune']);
    assert.deepEqual(x.refusals, ['history-ledger-integrity']);
    assert.equal(x.auto.status.reason, 'ledger-integrity');
    assert.deepEqual(x.attempt(), x.original);
    x.auto.activity();
    x.auto.refresh();
    t.mock.timers.tick(2 * 60 * 60 * 1000);
    assert.deepEqual(x.commands, ['inspect', 'prune']);
    x.auto.hint();
    await x.turn(0);
    assert.deepEqual(x.commands, ['inspect', 'prune', 'inspect']);
    assert.equal(x.auto.status.reason, 'ledger-integrity');
    assert.deepEqual(x.attempt(), x.original);
    t.mock.timers.tick(2 * 60 * 60 * 1000);
    assert.equal(x.commands.length, 3);
  },
);

test(
  'lost signed final prune reply retains the admission until autonomous confirmation',
  { timeout: 15000 },
  async (t) => {
    const x = await pruneFixture(t, 'lost-reply');
    await x.turn(c.SERVICE_HISTORY_OPENING_MS);
    assert.deepEqual(x.replies, [0]);
    assert.equal(x.auto.status.reason, 'connection');
    assert.deepEqual(x.attempt(), x.original);
    await x.turn(c.SERVICE_HISTORY_RETRY_MS);
    assert.deepEqual(x.commands, ['inspect', 'prune', 'inspect', 'prune']);
    assert.deepEqual(x.replies, [0, 0]);
    assert.equal(x.auto.status.history.pruned, true);
    assert.equal(x.attempt(), null);
    t.mock.timers.tick(2 * 60 * 60 * 1000);
    assert.equal(x.commands.length, 4);
  },
);

test(
  'a later failed proposal read preserves confirmed prune and retries discovery alone',
  { timeout: 15000 },
  async (t) => {
    const x = await pruneFixture(t, 'pending-read');
    await x.turn(c.SERVICE_HISTORY_OPENING_MS);
    assert.deepEqual(x.commands, ['inspect', 'prune']);
    assert.deepEqual(x.replies, [0]);
    assert.equal(x.attempt(), null);
    assert.equal(x.auto.status.history.pruned, true);
    await x.turn(0);
    assert.deepEqual(x.commands, ['inspect', 'prune', 'inspect']);
    assert.equal(x.auto.status.reason, 'connection');
    assert.equal(x.auto.status.history.pruned, true);
    await x.turn(c.SERVICE_HISTORY_RETRY_MS);
    assert.deepEqual(x.commands, ['inspect', 'prune', 'inspect', 'inspect', 'verify', 'prune']);
    assert.equal(x.auto.status.history.sequence, 3);
    assert.equal(x.auto.status.history.pruned, true);
    t.mock.timers.tick(2 * 60 * 60 * 1000);
    assert.equal(x.commands.length, 6);
    assert.equal(x.attempt(), null);
  },
);
