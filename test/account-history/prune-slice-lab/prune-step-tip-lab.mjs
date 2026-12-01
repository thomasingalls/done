import test from 'node:test';
import assert from 'node:assert/strict';
import { DatabaseSync } from 'node:sqlite';
import { setTimeout as delay } from 'node:timers/promises';
import { setup } from './service-fixture.mjs';
import { enableMembershipStore } from '../../account-service/membershipStore.ts';
import { createDeliveryVerification } from '../../account-service/deliveryVerification.ts';
import { exchangeHistoryCheckpoint } from '../../account-service/historyCheckpoint.ts';
import { decideSubmission } from '../../account-service/delivery.ts';
import { historyCheckpointHash } from '../../account-protocol/historyCheckpoint.ts';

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
