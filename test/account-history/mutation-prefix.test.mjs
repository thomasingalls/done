import test from 'node:test';
import assert from 'node:assert/strict';
import { DatabaseSync } from 'node:sqlite';
import { decodeSubmission } from '../../account-protocol/submission.ts';
import { createDeliveryVerification } from '../../account-service/deliveryVerification.ts';
import { enableMembershipStore } from '../../account-service/membershipStore.ts';
import { exchangeHistoryCheckpoint } from '../../account-service/historyCheckpoint.ts';
import { setup } from './service-fixture.mjs';

test('a repeated mutation verifies unchanged rows once per owner, authenticates new rows, and observes an altered old row', async (t) => {
  const f = await setup(t);
  let head;
  for (let i = 1; i <= 80; i++) head = await f.upload(i, 'seed');
  const checkpoint = await f.create(null, [head]);
  const request = await f.makeRequest('publish', checkpoint);
  const original = crypto.subtle.verify.bind(crypto.subtle);
  let calls = 0;
  t.mock.method(crypto.subtle, 'verify', (...args) => {
    calls++;
    return original(...args);
  });
  const signatures = async () => {
    calls = 0;
    assert.equal((await f.exchange(request)).ok, true);
    return calls;
  };
  const cold = await signatures(),
    warm = await signatures();
  assert.ok(cold >= 80 * 3);
  assert.ok(warm < cold / 3, 'a repeated mutation reuses complete prefix verification');
  await f.upload(81, 'suffix');
  const extended = await signatures();
  assert.ok(extended >= warm + 3 && extended < cold / 3, 'verify the appended row independently');
  t.diagnostic(JSON.stringify({ cold, warm, extended }));
  f.f.restart();
  assert.ok((await signatures()) >= cold, 'a new core checks the complete ledger again');
  const db = new DatabaseSync(f.f.path);
  try {
    db.exec("UPDATE delivery_decisions SET response=X'00' WHERE ordinal=30");
  } finally {
    db.close();
  }
  assert.deepEqual(await f.exchange(request), { ok: false, refusal: 'ledger-integrity' });
});

test('a change in verified membership requires a fresh census of the old rows', async (t) => {
  const f = await setup(t);
  let head;
  for (let i = 1; i <= 40; i++) head = await f.upload(i, 'first epoch');
  const checkpoint = await f.create(null, [head]);
  const publish = () => f.makeRequest('publish', checkpoint).then((r) => f.exchange(r));
  assert.equal((await publish()).ok, true);
  await f.advance();
  const original = crypto.subtle.verify.bind(crypto.subtle);
  let calls = 0;
  t.mock.method(crypto.subtle, 'verify', (...args) => {
    calls++;
    return original(...args);
  });
  assert.equal((await publish()).ok, true);
  assert.ok(calls >= 40 * 3, 'old signature decisions do not cross the authority change');
  calls = 0;
  assert.equal((await publish()).ok, true);
  assert.ok(calls < 40 * 3, 'the new verified context can be reused');
});

test(
  'a failed cold group drains every started row check before refusing the read',
  { timeout: 10000 },
  async (t) => {
    const f = await setup(t);
    for (let i = 1; i <= 40; i++) await f.upload(i, 'group');
    const r = await f.makeRequest('read', 'catalog');
    const db = new DatabaseSync(f.f.path);
    enableMembershipStore(db);
    const owner = createDeliveryVerification({ db, path: f.f.path, signal() {} });
    const base = f.authority.owner.exchangeHistoryCheckpoint({
      exchangeHistoryCheckpoint: (_r, i) => i,
    });
    let pages = 0;
    const issuer = {
      ...base,
      historyPage(value) {
        pages++;
        return base.historyPage(value);
      },
    };
    const rows = db.prepare('SELECT * FROM delivery_decisions ORDER BY ordinal').all();
    const signatures = rows
      .slice(0, 2)
      .map((row) => Buffer.from(decodeSubmission(row.submission).signature));
    const held = Promise.withResolvers(),
      failed = Promise.withResolvers(),
      release = Promise.withResolvers();
    const real = crypto.subtle.verify.bind(crypto.subtle);
    t.mock.method(crypto.subtle, 'verify', async (...args) => {
      const sig = Buffer.from(args[2]);
      if (sig.equals(signatures[1])) {
        held.resolve();
        await release.promise;
      } else if (sig.equals(signatures[0])) {
        await held.promise;
        failed.resolve();
        return false;
      }
      return real(...args);
    });
    let settled = false;
    const read = exchangeHistoryCheckpoint(
      db,
      r,
      issuer,
      () => 1000,
      () => {},
      owner,
    ).finally(() => {
      settled = true;
    });
    try {
      await Promise.race([
        failed.promise,
        read.then((result) => {
          throw Error('Read settled before its grouped checks: ' + JSON.stringify(result));
        }),
      ]);
      // Let the rejected row and route propagate. The independently held signature is still pending.
      await new Promise((resolve) => setImmediate(resolve));
      assert.equal(settled, false, 'a refusal escaped with a signature check still running');
      release.resolve();
      assert.deepEqual(await read, { ok: false, refusal: 'ledger-integrity' });
      assert.equal(pages, 0);
      assert.equal(owner.tips.status().fullCensuses, 0);
      assert.deepEqual(db.prepare('SELECT * FROM delivery_decisions ORDER BY ordinal').all(), rows);
    } finally {
      release.resolve();
      await read;
      owner.close();
      db.close();
    }
  },
);

test('cold history slots admit one request per role and discard queued work on expiry or close', async (t) => {
  const { createHistoryLedgerSharing } =
    await import('../../account-service/historyLedgerSharing.ts');
  const owner = createHistoryLedgerSharing();
  assert.ok(await owner.enter('A', 'prune-step', 1000));
  assert.ok(await owner.enter('A', 'latest', 1000));
  assert.ok(await owner.enter('B', 'latest', 1000));
  t.mock.timers.enable({ apis: ['setTimeout'] });
  const expired = owner.enter('A', 'latest', 5);
  t.mock.timers.tick(6);
  assert.equal(await expired, false);
  const queued = Array.from({ length: 8 }, () => owner.enter('A', 'latest', 1000));
  assert.equal(await owner.enter('A', 'latest', 1000), false);
  owner.leave('A', 'latest');
  assert.equal(await queued[0], true);
  owner.close();
  assert.deepEqual(await Promise.all(queued.slice(1)), Array(7).fill(false));
  assert.equal(await owner.enter('C', 'latest', 1000), false);
  owner.leave('A', 'latest');
  owner.leave('A', 'prune-step');
  owner.leave('B', 'latest');
});

test('a verification waiter releases on expiry or reset and an old proof cannot replace a new flight', async (t) => {
  const { createHistoryLedgerSharing } =
    await import('../../account-service/historyLedgerSharing.ts');
  const owner = createHistoryLedgerSharing(),
    stamp = {},
    identity = () => 'same';
  t.mock.timers.enable({ apis: ['setTimeout'] });
  const gate = Promise.withResolvers();
  const result = { complete: {}, count: 40, through: 38, commitment: 'first', previous: 'last' };
  const full = () => gate.promise;
  const unexpected = () => assert.fail('unexpected reuse');
  const lead = owner.verify(stamp, 'latest', identity, 40, () => 100, full, unexpected);
  const expiry = owner.verify(stamp, 'prune-step', identity, 40, () => 5, unexpected, unexpected);
  t.mock.timers.tick(6);
  await assert.rejects(expiry, /expired/);
  const reset = owner.verify(
    stamp,
    'prune-step',
    identity,
    40,
    () => 100,
    () => result,
    unexpected,
  );
  owner.clear();
  assert.equal(await reset, result);
  const next = Promise.withResolvers();
  const lead2 = owner.verify(
    stamp,
    'latest',
    identity,
    40,
    () => 100,
    () => next.promise,
    unexpected,
  );
  gate.resolve(result);
  await lead;
  const shared = owner.verify(
    stamp,
    'prune-step',
    identity,
    40,
    () => 100,
    unexpected,
    (p) => {
      assert.deepEqual(p, { count: 40, through: 38, commitment: 'second', previous: 'last' });
      return result;
    },
  );
  next.resolve({ ...result, commitment: 'second' });
  await Promise.all([lead2, shared]);
  owner.close();
});
