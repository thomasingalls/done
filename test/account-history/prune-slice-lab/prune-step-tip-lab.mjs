import test from 'node:test';
import assert from 'node:assert/strict';
import { DatabaseSync } from 'node:sqlite';
import { setTimeout as delay } from 'node:timers/promises';
import { setup } from '../service-fixture.mjs';
import { enableMembershipStore } from '../../../account-service/membershipStore.ts';
import { createDeliveryVerification } from '../../../account-service/deliveryVerification.ts';
import { exchangeHistoryCheckpoint } from '../../../account-service/historyCheckpoint.ts';
import { isPrunedDecision } from '../../../account-service/prunedDecision.ts';
import { decideSubmission } from '../../../account-service/delivery.ts';
import { historyCheckpointHash } from '../../../account-protocol/historyCheckpoint.ts';

async function fixture(t) {
  const f = await setup(t);
  let previous, tip;
  for (let i = 1; i <= 42; i++) {
    previous = tip;
    tip = await f.upload(i, 'seed');
  }
  const one = await f.create(null, [previous]),
    two = await f.create(one, [tip]);
  const pair = {
    previous: await historyCheckpointHash(one),
    latest: await historyCheckpointHash(two),
  };
  await f.legacy(
    [
      { cp: one, admission: await f.admit(one), hash: pair.previous, admitted: true },
      { cp: two, admission: await f.admit(two), hash: pair.latest, admitted: true },
    ],
    { sequence: 2, ...pair },
  );
  const db = new DatabaseSync(f.f.path);
  enableMembershipStore(db);
  const owner = createDeliveryVerification({ db, path: f.f.path, signal() {} });
  t.after(() => {
    owner.close();
    db.close();
  });
  const issuer = f.authority.owner.exchangeHistoryCheckpoint({
    exchangeHistoryCheckpoint: (_r, i) => i,
  });
  const deliveryIssuer = f.authority.owner.decideSubmission({ decideSubmission: (_r, i) => i }, {});
  const submit = (pos) =>
    decideSubmission(
      db,
      { workspaceId: f.workspace, bytes: f.make(pos, 'arrival').bytes },
      deliveryIssuer,
      () => {},
      owner,
    );
  const step = async (duringWrite = () => {}) => {
    const r = await f.makeRequest('prune-step', pair, { expiresAt: 31000 });
    const result = await exchangeHistoryCheckpoint(
      db,
      r,
      issuer,
      () => 1000,
      (stage) => {
        if (stage === 'before-commit') duringWrite();
      },
      owner,
    );
    if (result.ok) await f.check(r, result);
    return result;
  };
  const read = (fn) => {
    db.exec('BEGIN');
    try {
      return fn();
    } finally {
      db.exec('ROLLBACK');
    }
  };
  return {
    f,
    pair,
    issuer,
    path: f.f.path,
    db,
    owner,
    submit,
    step,
    capture: () => read(() => owner.tips.capture(f.workspace)),
    guard: (s) => read(() => owner.tips.guard(s)),
  };
}
test('a committed rewrite retires old guards and late verifications, then verifies just the suffix', async (t) => {
  const { path, owner, submit, step, capture, guard } = await fixture(t);
  assert.equal((await submit(43)).kind, 'decision');
  const old = capture();
  assert.equal(guard(old), true);
  owner.tips.audit();
  const auditStarted = owner.tips.status().auditsStarted;
  assert.ok((await step()).page.remaining > 0);
  assert.equal(guard(old), false);
  // A stale completion is ignored before even inspecting its purported census.
  owner.tips.remember(old, null, null);
  const fresh = capture();
  assert.equal(owner.tips.prefix(fresh)?.count, 43);
  assert.equal(fresh.rows.length, 0);
  const before = owner.tips.status();
  assert.equal((await submit(44)).kind, 'decision');
  assert.equal(owner.tips.status().fullCensuses, before.fullCensuses);
  for (let i = 0; i < 200 && owner.tips.status().auditActive; i++) await delay(20);
  assert.equal(owner.tips.status().auditActive, false);
  assert.ok(owner.tips.status().auditsCompleted > 0);
  assert.ok(owner.tips.status().auditsStarted >= auditStarted);
  const external = new DatabaseSync(path);
  try {
    external.exec("UPDATE delivery_decisions SET response=X'00' WHERE ordinal=1");
  } finally {
    external.close();
  }
  assert.deepEqual(await submit(45), { kind: 'unknown', reason: 'ledger-integrity' });
});
for (const [label, sql] of [
  ['row that was just replaced', "UPDATE delivery_decisions SET submission=X'00' WHERE ordinal=1"],
  ['untouched suffix row', "UPDATE delivery_decisions SET response=X'00' WHERE ordinal=42"],
  ['witness', 'UPDATE promotions SET delivery_witness=NULL'],
])
  test(
    'post-write disagreement rolls back the slice and publishes no tip or page: ' + label,
    async (t) => {
      const { db, owner, step, capture } = await fixture(t);
      const before = db.prepare('SELECT * FROM delivery_decisions ORDER BY ordinal').all();
      const result = await step(() => db.exec(sql));
      assert.deepEqual(result, { ok: false, refusal: 'ledger-integrity' });
      assert.deepEqual(
        db.prepare('SELECT * FROM delivery_decisions ORDER BY ordinal').all(),
        before,
      );
      assert.equal(owner.tips.prefix(capture()), undefined);
      assert.ok((await step()).page.remaining > 0);
    },
  );

test('both publisher histories preserve their authenticated appends across one slice', async (t) => {
  const { devices } = await import('../devices-fixture.mjs');
  const f = await devices(t, 2);
  const [a, b] = f.devices;
  for (let generation = 1; generation <= 2; generation++) {
    for (const role of f.roles) await f.upload(3, role);
    assert.equal((await a.run('create')).pending, 'waiting');
    assert.equal((await b.run('verify')).sequence, generation);
    assert.equal((await a.run('resume')).pending, 'none');
  }
  const { latest, previous } = f.catalog();
  const core = f.x.f.core,
    original = core.exchangeHistoryCheckpoint;
  let prepared = 0;
  core.exchangeHistoryCheckpoint = function (input, issuer) {
    return original.call(this, input, {
      ...issuer,
      async historyPage(value) {
        const signed = await issuer.historyPage(value);
        if (++prepared === 1) for (const role of f.roles) await f.upload(1, role);
        return signed;
      },
    });
  };
  try {
    const result = await a.request('prune-step', { latest, previous });
    assert.equal(result.ok, true, JSON.stringify(result));
    assert.equal(result.page.remaining, 0);
    assert.equal(prepared, 1, 'append proof kept the original prune attempt');
  } finally {
    delete core.exchangeHistoryCheckpoint;
  }
  for (const role of f.roles) await f.upload(1, role);
  for (const table of ['delivery_decisions', 'publisher_decisions']) {
    const rows = f.x.f.rows(table).sort((a, b) => a.ordinal - b.ordinal);
    assert.deepEqual(
      rows.map((r) => [r.position, r.kind, isPrunedDecision(r.submission)]),
      Array.from({ length: 8 }, (_, i) => [i + 1, 'accepted', i < 3]),
    );
  }
});

test('a progress reply is signed, bound to this request and absent from the legacy reply', async (t) => {
  const { f, pair, issuer, db, owner } = await fixture(t);
  const request = await f.makeRequest('prune-step', pair, { expiresAt: 31000 });
  const result = await exchangeHistoryCheckpoint(
    db,
    request,
    issuer,
    () => 1000,
    () => {},
    owner,
  );
  const page = await f.check(request, result);
  assert.ok(page.remaining > 0);
  await assert.rejects(() => f.check(request, { ok: true, page: { ...page, remaining: 0 } }));
  const { remaining, ...body } = page;
  const unsignedShape = await issuer.historyPage(body);
  await assert.rejects(() => f.check(request, { ok: true, page: unsignedShape }), /progress/i);
  const next = await f.makeRequest('prune-step', pair, { expiresAt: 31000 });
  await assert.rejects(() => f.check(next, result), /request changed/);
  const legacy = await f.makeRequest('prune', pair, { expiresAt: 31000 });
  const done = await exchangeHistoryCheckpoint(
    db,
    legacy,
    issuer,
    () => 1000,
    () => {},
    owner,
  );
  assert.equal('remaining' in (await f.check(legacy, done)), false);
  const extra = await issuer.historyPage({ ...done.page, remaining: 0 });
  await assert.rejects(() => f.check(legacy, { ok: true, page: extra }), /progress/i);
});

test('signed remaining includes an older snapshot and the decisions retired alongside it', async (t) => {
  const f = await setup(t);
  const write = async (action, payload) => {
    const r = await f.makeRequest(action, payload);
    return f.check(r, await f.exchange(r));
  };
  let parent = null,
    head,
    pair;
  for (let i = 1; i <= 24; i++) {
    head = await f.upload(i, 'mixed');
    if (![1, 23, 24].includes(i)) continue;
    const checkpoint = await f.create(parent, [head]);
    await write('publish', checkpoint);
    const { catalog } = await write('admit', await f.admit(checkpoint));
    pair = { latest: catalog.latest, previous: catalog.previous };
    parent = checkpoint;
  }
  for (const [remaining, retired] of [
    [4, 19],
    [0, 23],
    [0, 23],
  ]) {
    assert.equal((await write('prune-step', pair)).remaining, remaining);
    const snapshots = f.f
      .rows('history_checkpoint_records')
      .sort((a, b) => a.sequence - b.sequence);
    assert.deepEqual(
      snapshots.map((row) => JSON.parse(row.checkpoint).kind),
      ['pruned-history-checkpoint', parent.kind, parent.kind],
    );
    const rows = f.f.rows('delivery_decisions').sort((a, b) => a.ordinal - b.ordinal);
    assert.equal(rows.length, 24);
    assert.deepEqual(
      rows.filter((row) => isPrunedDecision(row.submission)).map((row) => row.position),
      Array.from({ length: retired }, (_, i) => i + 1),
    );
  }
});
