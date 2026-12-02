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
  const unrelated = owner.enter('B', 'latest', 1000);
  t.mock.timers.enable({ apis: ['setTimeout'] });
  const expired = owner.enter('A', 'latest', 5);
  t.mock.timers.tick(6);
  assert.equal(await expired, false);
  owner.leave('A', 'prune-step');
  assert.ok(await unrelated);
  const queued = Array.from({ length: 8 }, () => owner.enter('A', 'latest', 1000));
  assert.equal(await owner.enter('A', 'latest', 1000), false);
  owner.leave('A', 'latest');
  assert.equal(await queued[0], true);
  owner.close();
  assert.deepEqual(await Promise.all(queued.slice(1)), Array(7).fill(false));
  assert.equal(await owner.enter('C', 'latest', 1000), false);
  owner.leave('A', 'latest');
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

test(
  'overlapping cold History requests keep independent refusals, cuts and commit checks',
  { timeout: 30000 },
  async (t) => {
    const f = await setup(t);
    let head;
    for (let i = 1; i <= 39; i++) head = await f.upload(i, 'earlier');
    const first = await f.create(null, [head]);
    const second = await f.create(first, [await f.upload(40, 'later')]);
    const { historyCheckpointHash } = await import('../../account-protocol/historyCheckpoint.ts');
    const hashes = await Promise.all([first, second].map(historyCheckpointHash)),
      pair = { previous: hashes[0], latest: hashes[1] };
    await f.legacy(
      await Promise.all(
        [first, second].map(async (cp, i) => ({
          cp,
          admission: await f.admit(cp),
          hash: hashes[i],
          admitted: true,
        })),
      ),
      { sequence: 2, ...pair },
    );
    const read = await f.makeRequest('read', 'latest'),
      prune = await f.makeRequest('prune-step', pair);
    const seed = new DatabaseSync(f.f.path),
      basePath = f.authority.dir + '/cold-seed.sqlite';
    seed.prepare('VACUUM INTO ?').run(basePath);
    const base = new DatabaseSync(basePath);
    t.after(() => {
      base.close();
      seed.close();
    });
    await f.upload(41, 'during proof');
    const appended = seed.prepare('SELECT * FROM delivery_decisions WHERE ordinal=41').get();
    const witness = seed.prepare('SELECT delivery_witness FROM promotions').get().delivery_witness;
    const issuer = f.authority.owner.exchangeHistoryCheckpoint({
      exchangeHistoryCheckpoint: (_r, i) => i,
    });
    const { AuthorizationRefused } = await import('../../account-service/authorization.ts');
    for (const fault of [
      'denied-read',
      'expired-prune',
      'bad-row',
      'changed-row',
      'same-connection-row',
      'missing-witness',
      'append',
    ]) {
      const path = f.authority.dir + '/shared-' + fault + '.sqlite';
      base.prepare('VACUUM INTO ?').run(path);
      const db = new DatabaseSync(path),
        other = new DatabaseSync(path);
      enableMembershipStore(db);
      const owner = createDeliveryVerification({ db, path, signal() {} });
      const damage = (connection = other) =>
        connection
          .prepare(
            'UPDATE delivery_decisions SET submission=zeroblob(length(submission)) WHERE ordinal=7',
          )
          .run();
      if (fault === 'bad-row') damage();
      const reached = Promise.withResolvers(),
        release = Promise.withResolvers(),
        matched = Promise.withResolvers();
      const original = owner.historySharing.verify.bind(owner.historySharing);
      let waited = false,
        consumed = 0,
        grew = false;
      owner.historySharing.verify = (stamp, role, identity, n, remaining, full, resume) =>
        original(
          stamp,
          role,
          () => {
            const id = identity();
            if (role === 'latest') matched.resolve();
            return id;
          },
          n,
          remaining,
          async () => {
            if (role === 'prune-step' && !waited) {
              waited = true;
              reached.resolve();
              await release.promise;
            }
            return full();
          },
          (prefix) => {
            consumed++;
            return resume(prefix);
          },
        );
      const run = (r) => {
        let now = 1000;
        return exchangeHistoryCheckpoint(
          db,
          r,
          {
            ...issuer,
            authorize(connection) {
              assert.ok(connection.isTransaction);
              return () => {
                if (fault === 'denied-read' && r === read)
                  throw new AuthorizationRefused('grant-required');
              };
            },
          },
          () => now,
          (point) => {
            if (point === 'before-commit' && fault === 'expired-prune' && r === prune)
              now = r.expiresAt;
            if (point === 'after-verify' && fault === 'append' && !grew) {
              grew = true;
              other.exec('BEGIN IMMEDIATE');
              other
                .prepare('INSERT INTO delivery_decisions VALUES (?,?,?,?,?,?,?,?)')
                .run(...Object.values(appended));
              other.prepare('UPDATE promotions SET delivery_witness=?').run(witness);
              other.exec('COMMIT');
            }
          },
          owner,
        ).catch((err) => {
          if (err instanceof AuthorizationRefused) return { ok: false, refusal: err.refusal };
          throw err;
        });
      };
      let a, b;
      try {
        a = run(prune);
        await Promise.race([reached.promise, a.then((v) => assert.fail(JSON.stringify(v)))]);
        if (fault === 'changed-row') damage();
        if (fault === 'same-connection-row') damage(db);
        if (fault === 'missing-witness') other.exec('UPDATE promotions SET delivery_witness=NULL');
        b = run(read);
        await Promise.race([matched.promise, b]);
        release.resolve();
        const [p, r] = await Promise.all([a, b]);
        if (['changed-row', 'same-connection-row', 'missing-witness', 'bad-row'].includes(fault)) {
          assert.equal(consumed, 0, fault);
          assert.equal(p.refusal, 'ledger-integrity', fault);
          assert.equal(r.refusal, 'ledger-integrity', fault);
        } else {
          assert.equal(consumed, 1, fault);
          if (fault === 'expired-prune') assert.equal(p.refusal, 'unavailable');
          else assert.equal((await f.check(prune, p)).remaining, 0);
          if (fault === 'denied-read') assert.equal(r.refusal, 'grant-required');
          else {
            const checked = await f.check(read, r);
            assert.equal(checked.heads[0].position, grew ? 41 : 40);
          }
        }
        assert.equal(
          db
            .prepare("SELECT count(*) n FROM delivery_decisions WHERE substr(submission,1,1)=X'7B'")
            .get().n,
          p.ok ? 39 : 0,
          fault,
        );
      } finally {
        release.resolve();
        await Promise.allSettled([a, b]);
        owner.close();
        other.close();
        db.close();
      }
    }
  },
);

test('a completed latest read supplies the next prune only with byte-matched ledger evidence', async (t) => {
  const f = await setup(t);
  let oldest, newest;
  for (let position = 1; position <= 40; position++) {
    newest = await f.upload(position, 'seed');
    if (position === 7) oldest = await f.create(null, [newest]);
  }
  const latest = await f.create(oldest, [newest]);
  const { historyCheckpointHash } = await import('../../account-protocol/historyCheckpoint.ts');
  const records = [];
  for (const cp of [oldest, latest]) {
    records.push({
      cp,
      hash: await historyCheckpointHash(cp),
      admission: await f.admit(cp),
      admitted: true,
    });
  }
  const pair = { previous: records[0].hash, latest: records[1].hash };
  await f.legacy(records, { sequence: 2, ...pair });
  const read = await f.makeRequest('read', 'latest'),
    prune = await f.makeRequest('prune-step', pair);
  const seed = new DatabaseSync(f.f.path);
  t.after(() => seed.close());
  // This row is neither snapshot cut and will not be retired. Only the ledger census checks it.
  const signature = Buffer.from(
    decodeSubmission(
      seed.prepare('SELECT submission FROM delivery_decisions WHERE ordinal=20').get().submission,
    ).signature,
  );
  const real = crypto.subtle.verify.bind(crypto.subtle);
  let checks = 0;
  t.mock.method(crypto.subtle, 'verify', (...args) => {
    if (Buffer.from(args[2]).equals(signature)) checks++;
    return real(...args);
  });
  const issuer = f.authority.owner.exchangeHistoryCheckpoint({
    exchangeHistoryCheckpoint: (_r, i) => i,
  });
  for (const fault of ['intact', 'changed-row', 'missing-witness']) {
    let reference;
    for (const fresh of [true, false]) {
      const path = f.authority.dir + '/serial-' + fault + '-' + fresh + '.sqlite';
      seed.prepare('VACUUM INTO ?').run(path);
      const db = new DatabaseSync(path);
      enableMembershipStore(db);
      const owner = createDeliveryVerification({ db, path, signal() {} });
      try {
        const run = (r) =>
          exchangeHistoryCheckpoint(
            db,
            r,
            issuer,
            () => 1000,
            () => {},
            owner,
          );
        checks = 0;
        await f.check(read, await run(read));
        assert.equal(checks, 1, 'cold latest authenticated the unserved row');
        if (fresh) owner.clear();
        // Keep the connection, row count, keys and byte lengths unchanged.
        if (fault === 'changed-row')
          db.exec(
            'UPDATE delivery_decisions SET submission=zeroblob(length(submission)) WHERE ordinal=20',
          );
        if (fault === 'missing-witness') db.exec('UPDATE promotions SET delivery_witness=NULL');
        checks = 0;
        const reply = await run(prune);
        const rowChecks = checks;
        const retired = db
          .prepare(
            "SELECT ordinal, submission FROM delivery_decisions WHERE substr(submission,1,1)=X'7B' ORDER BY ordinal",
          )
          .all();
        if (fault === 'intact') {
          assert.equal((await f.check(prune, reply)).remaining, 0);
          assert.equal(retired.length, 7);
          assert.equal(
            rowChecks,
            fresh ? 1 : 0,
            'only a current matched proof can skip authenticating the unserved row',
          );
        } else {
          assert.deepEqual(reply, { ok: false, refusal: 'ledger-integrity' });
          assert.equal(retired.length, 0);
        }
        if (fresh) reference = { reply, retired };
        else assert.deepEqual({ reply, retired }, reference, fault);
      } finally {
        owner.close();
        db.close();
      }
    }
  }
});
