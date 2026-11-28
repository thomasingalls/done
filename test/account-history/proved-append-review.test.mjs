// Phase 572: fixes from the security review of phase 570 (security-review-codex.md in the phase 570
// record). Everything runs the real in-process service and the signed protocol.
//
// - Quarantine at commit. The service keeps a quarantine on a publisher's ledger in the
//   verification owner's memory until it restarts, even after the damaged bytes are restored. A
//   publish or prune that verified the ledgers and then meets a quarantine before it commits must
//   refuse `ledger-integrity` and write nothing. Before phase 572 it committed: the comparison at
//   commit reads storage, where the restored bytes look healthy.
// - The continued census. `census(s, auth, reuse, from)` continues only a complete census of the
//   same ledger, under the same authority object.
// - The append view's null case. Why it cannot be reached (see the last test).
//
// "During" means once the service has verified an attempt and signed its reply, and before its
// write transaction, as in proved-append.test.mjs. A quarantine is made the way the service makes
// one: a row of the ledger is damaged, another device's read of it through the service refuses
// `ledger-integrity`, and the row's bytes are then put back.
import test from 'node:test';
import assert from 'node:assert/strict';
import { DatabaseSync } from 'node:sqlite';
import { setup } from './service-fixture.mjs';
import { devices } from './devices-fixture.mjs';
import { mutate } from '../account-successor/service-fixtures.mjs';
import { query, read as readThroughService } from '../account-service-inbound/oracle.mjs';
import { isPrunedDecision } from '../../account-service/prunedDecision.ts';
import { createDeliveryVerification } from '../../account-service/deliveryVerification.ts';
import { exchangeHistoryCheckpoint } from '../../account-service/historyCheckpoint.ts';
import { enableMembershipStore } from '../../account-service/membershipStore.ts';
import {
  read,
  snapshot,
  selectPublisher,
  verifiedCensus,
  verifyCurrentWorkspaceAuthorityWithHistory,
} from '../../account-service/delivery.ts';

/** As in proved-append.test.mjs: awaits `fn(call)` in every attempt of every history exchange
 * through `core`, once the service has signed that attempt's reply and before its write
 * transaction. */
function during(core, fn) {
  const original = core.exchangeHistoryCheckpoint,
    calls = [];
  core.exchangeHistoryCheckpoint = function (input, issuer) {
    const call = { action: input?.action, attempts: 0 };
    calls.push(call);
    return original.call(this, input, {
      ...issuer,
      async historyPage(value) {
        const page = await issuer.historyPage(value);
        call.attempts++;
        await fn(call);
        return page;
      },
    });
  };
  return calls;
}
/** Runs `fn` once, inside the next signature check (as in proved-append.test.mjs). Armed after an
 * upload landed during an attempt, that check is the first of the upload's proof. */
function nextVerify(t) {
  const verify = crypto.subtle.verify.bind(crypto.subtle);
  let pending = null;
  t.mock.method(crypto.subtle, 'verify', async (...args) => {
    if (pending) {
      const fn = pending;
      pending = null;
      await fn();
    }
    return verify(...args);
  });
  return (fn) => {
    pending = fn;
  };
}
const refusedAs = (refusal) => (e) => e?.refusal === refusal;
const continuationRefused = (e) => e?.constructor?.name === 'CensusContinuationError';

/** Everything a history mutation writes or converts, for both ledger tables. */
const stored = (f) =>
  JSON.stringify({
    records: f.x.f.rows('history_checkpoint_records'),
    catalog: f.x.f.rows('history_checkpoint_catalog'),
    discards: f.x.f.rows('history_checkpoint_discards'),
    original: f.x.f
      .rows('delivery_decisions')
      .map((v) => [v.ordinal, Buffer.from(v.submission).toString('hex')]),
    joined: f.x.f
      .rows('publisher_decisions')
      .map((v) => [v.credential_id, v.ordinal, Buffer.from(v.submission).toString('hex')]),
  });
const converted = (f) =>
  [...f.x.f.rows('delivery_decisions'), ...f.x.f.rows('publisher_decisions')].filter((v) =>
    isPrunedDecision(new Uint8Array(v.submission)),
  ).length;
const quarantined = (f) => f.x.f.core.deliveryVerificationStatus.quarantined;

/**
 * Quarantines `role`'s ledger the way the service does, then restores its bytes: row 1 is
 * damaged, the other device reads that ledger through the service and is refused, and row 1 gets
 * its original bytes back. A ledger with no rows gets a stray witness instead, removed afterwards.
 */
async function quarantine(f, role) {
  const x = f.x,
    reader = f.roles.find((r) => r.id !== role.id),
    before = quarantined(f);
  const original = role.id === f.roles[0].id;
  const [table, where, args] = original
    ? ['delivery_decisions', 'ordinal=1', []]
    : ['publisher_decisions', 'credential_id=? AND ordinal=1', [role.id]];
  const row = mutate(x, (db) =>
    db.prepare(`SELECT submission FROM ${table} WHERE ${where}`).get(...args),
  );
  const account = mutate(
    x,
    (db) =>
      db.prepare("SELECT account_id FROM promotions WHERE state!='cancelled'").get().account_id,
  );
  if (row)
    mutate(x, (db) =>
      db
        .prepare(`UPDATE ${table} SET submission=? WHERE ${where}`)
        .run(new Uint8Array([0]), ...args),
    );
  else
    mutate(x, (db) =>
      db.prepare('INSERT INTO publisher_witnesses VALUES (?,?,?)').run(account, role.id, '{}'),
    );
  const q = query(
    x,
    0,
    1,
    { reader: reader.id, publisher: role.id, head: f.p.head, epoch: f.p.epoch },
    reader.key,
  );
  const answer = await readThroughService(x, q);
  if (row)
    mutate(x, (db) =>
      db.prepare(`UPDATE ${table} SET submission=? WHERE ${where}`).run(row.submission, ...args),
    );
  else
    mutate(x, (db) =>
      db
        .prepare('DELETE FROM publisher_witnesses WHERE account_id=? AND credential_id=?')
        .run(account, role.id),
    );
  assert.deepEqual(answer, { kind: 'unknown', reason: 'ledger-integrity' });
  assert.equal(quarantined(f), before + 1, 'the read quarantined the ledger');
}

/** Two certified devices: O (the original device) wrote 2, J (joined) wrote 1 unless told not to. */
async function account(t, { joinedWrites = true } = {}) {
  const f = await devices(t, 2);
  await f.upload(2);
  if (joinedWrites) await f.upload(1, f.roles[1]);
  const [O, J] = f.roles;
  return { f, O, J, A: f.devices[0], B: f.devices[1] };
}
/** Each action: what to do first, the command that runs it on O's device, and what it committed. */
const ACTIONS = {
  publish: {
    prepare: async () => {},
    run: (a) => a.A.run('create'),
    committed: (a, result) => assert.equal(result.pending, 'waiting'),
  },
  prune: {
    // Two admitted snapshots; the older one covers O's 2 rows and J's 1 (or none).
    prepare: async (a) => {
      for (const sequence of [1, 2]) {
        assert.equal((await a.A.run('create')).pending, 'waiting');
        assert.equal((await a.B.run('verify')).sequence, sequence);
        assert.equal((await a.A.run('resume')).pending, 'none');
        if (sequence === 1) await a.f.upload(1);
      }
    },
    run: (a) => a.A.run('prune'),
    committed: (a, result) => {
      assert.equal(result.pruned, true);
      assert(converted(a.f) > 0);
    },
  },
};

/** Which device's ledger is quarantined, which one uploads during the attempt, and when. */
const ORDERINGS = [
  { name: 'J is quarantined and its bytes restored, then O uploads', bad: 'J', grows: 'O' },
  { name: 'O is quarantined and its bytes restored, then J uploads', bad: 'O', grows: 'J' },
  { name: 'J is quarantined and its bytes restored, and nothing is uploaded', bad: 'J' },
  { name: 'O is quarantined and its bytes restored, and nothing is uploaded', bad: 'O' },
  {
    name: 'J uploads, then is quarantined and its bytes restored while its append is proved',
    bad: 'J',
    grows: 'J',
    inProof: true,
  },
  {
    name: 'O uploads, then is quarantined and its bytes restored while its append is proved',
    bad: 'O',
    grows: 'O',
    inProof: true,
  },
];

for (const [action, how] of Object.entries(ACTIONS))
  for (const o of ORDERINGS)
    test(`${action} verified O and J; ${o.name}: refused ledger-integrity at commit, nothing stored or converted`, async (t) => {
      const a = await account(t);
      await how.prepare(a);
      const schedule = nextVerify(t);
      let snapshotAfter = null;
      const calls = during(a.f.x.f.core, async (call) => {
        if (call.action !== action || call.attempts !== 1) return;
        if (o.inProof) {
          await a.f.upload(1, a[o.grows]);
          // Inside the proof of that upload, after it began; the proof holds the rows it read.
          schedule(async () => {
            await quarantine(a.f, a[o.bad]);
            snapshotAfter = stored(a.f);
          });
          return;
        }
        await quarantine(a.f, a[o.bad]);
        if (o.grows) await a.f.upload(1, a[o.grows]);
        snapshotAfter = stored(a.f);
      });
      // Before phase 572 this committed: the restored bytes compare equal at commit.
      await assert.rejects(how.run(a), refusedAs('ledger-integrity'));
      assert(snapshotAfter, 'the quarantine happened during the attempt');
      assert.equal(stored(a.f), snapshotAfter, 'nothing stored or converted');
      assert.deepEqual(
        calls.filter((v) => v.action === action).map((v) => v.attempts),
        [1],
        'refused in the attempt that verified, at its commit',
      );
    });

test('publish verified O and a joined device that never published; that device is quarantined and its stray witness removed, then O uploads: refused ledger-integrity, nothing stored', async (t) => {
  const a = await account(t, { joinedWrites: false });
  assert.equal(a.f.x.f.rows('publisher_witnesses').length, 0, 'J has no ledger');
  let snapshotAfter = null;
  during(a.f.x.f.core, async (call) => {
    if (call.action !== 'publish' || call.attempts !== 1) return;
    await quarantine(a.f, a.J);
    await a.f.upload(1, a.O);
    snapshotAfter = stored(a.f);
  });
  await assert.rejects(a.A.run('create'), refusedAs('ledger-integrity'));
  assert.equal(stored(a.f), snapshotAfter);
  assert.equal(a.f.x.f.rows('history_checkpoint_records').length, 0);
});

// The controls: the same accounts and the same uploads with every ledger healthy commit on their
// first attempt, so the refusals above come from the quarantine.
for (const [action, how] of Object.entries(ACTIONS))
  test(`${action} with every ledger healthy commits on its first attempt across uploads by both devices`, async (t) => {
    const a = await account(t);
    await how.prepare(a);
    const calls = during(a.f.x.f.core, async (call) => {
      if (call.action !== action || call.attempts !== 1) return;
      await a.f.upload(1, a.O);
      await a.f.upload(1, a.J);
    });
    how.committed(a, await how.run(a));
    assert.deepEqual(
      calls.filter((v) => v.action === action).map((v) => v.attempts),
      [1],
    );
    assert.equal(quarantined(a.f), 0);
  });

// Reads already consult quarantine at their own commit: their captures come from the verified-tip
// cache, whose guard checks it, and a fresh capture checks it again. Unchanged by phase 572; this
// pins it (it passes before phase 572 too).
test('reads already refuse a quarantine that lands during them: a read of the pending snapshot is refused ledger-integrity', async (t) => {
  const a = await account(t);
  const fine = await a.A.request('read', 'pending');
  assert.equal(fine.ok, true, JSON.stringify(fine));
  during(a.f.x.f.core, async (call) => {
    if (call.action === 'read' && call.attempts === 1) await quarantine(a.f, a.J);
  });
  assert.deepEqual(await a.A.request('read', 'pending'), {
    ok: false,
    refusal: 'ledger-integrity',
  });
});

/** A connection of the test's own with a verification owner, as the core composes one. */
function owner(t, path) {
  const db = new DatabaseSync(path);
  enableMembershipStore(db);
  const reuse = createDeliveryVerification({ db, path, signal: () => {} });
  t.after(() => {
    reuse.close();
    db.close();
  });
  return { db, reuse };
}
/** A plain capture (no verified tip) in a read transaction of its own, as the history exchange takes. */
function capture(db, workspace, publisher, after = 0) {
  db.exec('BEGIN');
  try {
    return snapshot(db, workspace, publisher, after);
  } finally {
    db.exec('ROLLBACK');
  }
}
/** The publisher authority the history exchange verifies a ledger under. */
async function authorityFor(x, s, publisher) {
  const issuer = x.authority.owner.exchangeHistoryCheckpoint({
    exchangeHistoryCheckpoint: (_input, issuer) => issuer,
  });
  const { authority } = await verifyCurrentWorkspaceAuthorityWithHistory(s, issuer);
  return selectPublisher(authority, publisher);
}
// Each case passes the continuation input as the build under test offers it: a census's `complete`
// where it has one (phase 572), else the census result itself, which is what phase 570 accepted.
const input = (result) => result.complete ?? result;

test('a census that started from a verified tip is not complete and cannot be continued; the refusal quarantines nothing', async (t) => {
  const f = await setup(t);
  for (let n = 1; n <= 3; n++) await f.upload(n, 'row ' + n);
  const { db, reuse } = owner(t, f.f.path);
  const cold = read(db, f.workspace, undefined, reuse);
  const auth = await authorityFor(f, cold, f.credential);
  const full = await verifiedCensus(cold, auth, reuse);
  assert(full.complete, 'a census from the first row is complete');
  // The tip it left covers every row: this capture starts after it.
  const warmCapture = read(db, f.workspace, undefined, reuse);
  assert.equal(warmCapture.rows.length, 0);
  const warm = await verifiedCensus(warmCapture, auth, reuse);
  assert.equal(warm.count, 3);
  assert.equal(warm.accepted.size, 0, 'its maps cover only the rows after the tip');
  assert.equal(warm.complete, undefined);
  await f.upload(4, 'row 4');
  const next = capture(db, f.workspace, undefined, 3);
  assert.equal(next.rows.length, 1);
  // Before phase 572 this continued from the warm result's empty maps.
  await assert.rejects(verifiedCensus(next, auth, reuse, input(warm)), continuationRefused);
  assert.equal(reuse.tips.status().quarantined, 0);
  // The control: the complete census of the same ledger continues.
  const proved = await verifiedCensus(next, auth, reuse, input(full));
  assert.equal(proved.count, 4);
  assert.equal(proved.through, 4);
});

test('a complete census is not continued onto a capture that starts from a verified tip; the refusal quarantines nothing (phase 572, at review)', async (t) => {
  const f = await setup(t);
  for (let n = 1; n <= 3; n++) await f.upload(n, 'row ' + n);
  const { db, reuse } = owner(t, f.f.path);
  const cold = read(db, f.workspace, undefined, reuse);
  const auth = await authorityFor(f, cold, f.credential);
  const full = await verifiedCensus(cold, auth, reuse);
  assert(full.complete, 'a census from the first row is complete');
  // A capture through the verified-tip cache: it starts after the tip that census left.
  const warmCapture = read(db, f.workspace, undefined, reuse);
  assert.equal(warmCapture.rows.length, 0);
  assert.equal(reuse.tips.prefix(warmCapture)?.count, 3, 'the capture carries the verified tip');
  // Continuing onto it would return a result that is not complete, where the caller is promised
  // one. Refused before any row is read.
  await assert.rejects(verifiedCensus(warmCapture, auth, reuse, input(full)), continuationRefused);
  assert.equal(reuse.tips.status().quarantined, 0);
  // The control: the same position in a plain capture continues, and stays complete.
  const plain = capture(db, f.workspace, undefined, 3);
  assert.equal(plain.rows.length, 0);
  const next = await verifiedCensus(plain, auth, reuse, input(full));
  assert.equal(next.count, 3);
  assert(next.complete);
});

test('a complete census of another publisher cannot be continued, under either publisher’s authority; the refusal quarantines nothing', async (t) => {
  const a = await account(t);
  await a.f.upload(1, a.J);
  const { db, reuse } = owner(t, a.f.x.f.path);
  const ws = a.f.x.workspace;
  const sO = capture(db, ws),
    sJ = capture(db, ws, a.J.id);
  const authO = await authorityFor(a.f.x, sO, a.O.id),
    authJ = await authorityFor(a.f.x, sO, a.J.id);
  const fullO = await verifiedCensus(sO, authO, reuse),
    fullJ = await verifiedCensus(sJ, authJ, reuse);
  assert.deepEqual([fullO.count, fullJ.count], [2, 2]);
  await a.f.upload(1, a.J);
  const nextJ = capture(db, ws, a.J.id, 2);
  assert.equal(nextJ.rows.length, 1);
  // Before phase 572 these ran J's rows from O's state, failed as damage and quarantined J.
  await assert.rejects(verifiedCensus(nextJ, authO, reuse, input(fullO)), continuationRefused);
  await assert.rejects(verifiedCensus(nextJ, authJ, reuse, input(fullO)), continuationRefused);
  assert.equal(reuse.tips.status().quarantined, 0);
  // The control: J's own complete census, under J's authority, continues.
  assert.equal((await verifiedCensus(nextJ, authJ, reuse, input(fullJ))).count, 3);
});

test('a complete census cannot be continued under another authority: after a membership change, or a second verification of the same one', async (t) => {
  const f = await setup(t);
  for (let n = 1; n <= 2; n++) await f.upload(n, 'row ' + n);
  const { db, reuse } = owner(t, f.f.path);
  const s = capture(db, f.workspace);
  const auth = await authorityFor(f, s, f.credential);
  const full = await verifiedCensus(s, auth, reuse);
  // The binding is to the exact authority object the census ran under, not to an equal value.
  const again = await authorityFor(f, s, f.credential);
  assert.notEqual(again, auth);
  await assert.rejects(
    verifiedCensus(capture(db, f.workspace, undefined, 2), again, reuse, input(full)),
    continuationRefused,
  );
  await f.advance();
  const after = capture(db, f.workspace);
  const changed = await authorityFor(f, after, f.credential);
  assert.notEqual(changed.a.head, auth.a.head, 'the membership changed');
  await assert.rejects(
    verifiedCensus(capture(db, f.workspace, undefined, 2), changed, reuse, input(full)),
    continuationRefused,
  );
  assert.equal(reuse.tips.status().quarantined, 0);
});

test('nothing but a complete census continues: not the census result, a copy, an object with its prototype, or one built with its constructor', async (t) => {
  const f = await setup(t);
  for (let n = 1; n <= 2; n++) await f.upload(n, 'row ' + n);
  const { db, reuse } = owner(t, f.f.path);
  const s = capture(db, f.workspace);
  const auth = await authorityFor(f, s, f.credential);
  const full = await verifiedCensus(s, auth, reuse);
  assert(full.complete, 'a census from the first row is complete');
  await f.upload(3, 'row 3');
  const next = () => capture(db, f.workspace, undefined, 2);
  for (const fake of [
    full,
    { ...full.complete },
    Object.create(Object.getPrototypeOf(full.complete)),
  ])
    await assert.rejects(verifiedCensus(next(), auth, reuse, fake), continuationRefused);
  const Complete = full.complete.constructor;
  assert.throws(
    () => new Complete(Symbol('complete ledger census'), { ...full, account: s.account.id }),
    continuationRefused,
  );
  assert.equal(reuse.tips.status().quarantined, 0);
  assert.equal((await verifiedCensus(next(), auth, reuse, full.complete)).count, 3);
});

/** The history exchange on a connection of the test's own, with its own verification owner, as the
 * core composes it. `after()` is awaited once the service has signed the first attempt's reply and
 * before its write transaction. */
function direct(f, { db, reuse }, r, after) {
  db.exec('PRAGMA busy_timeout=5000; PRAGMA foreign_keys=ON;');
  const issuer = f.authority.owner.exchangeHistoryCheckpoint({
    exchangeHistoryCheckpoint: (_input, issuer) => issuer,
  });
  let attempts = 0;
  return exchangeHistoryCheckpoint(
    db,
    r,
    {
      ...issuer,
      async historyPage(value) {
        const page = await issuer.historyPage(value);
        if (++attempts === 1) await after();
        return page;
      },
    },
    () => 1000,
    () => {},
    reuse,
  );
}

// The commit check is the owner's own `check`, so it also refuses what a census refuses for reasons
// other than this ledger's quarantine. These two pin that (phase 572, at review).
test('a publish whose verification owner closes after it verified is refused unavailable at commit and stores nothing; with the owner open the same request commits (phase 572, at review)', async (t) => {
  const f = await setup(t);
  const cp = await f.create(null, [await f.upload(1, 'first')]);
  const r = await f.makeRequest('publish', cp);
  const closing = owner(t, f.f.path);
  // Before phase 572 this committed: nothing after verification asked the owner anything.
  assert.deepEqual(await direct(f, closing, r, async () => closing.reuse.close()), {
    ok: false,
    refusal: 'unavailable',
  });
  assert.equal(f.f.rows('history_checkpoint_records').length, 0);
  assert.equal(f.f.rows('history_checkpoint_catalog').length, 0);
  await f.check(r, await direct(f, owner(t, f.f.path), r, async () => {}));
  assert.equal(f.f.rows('history_checkpoint_records').length, 1);
});

test('a quarantine set that fills after a publish verified refuses it ledger-integrity at commit, though its own ledgers are healthy: the owner fails closed (phase 572, at review)', async (t) => {
  const f = await setup(t);
  const cp = await f.create(null, [await f.upload(1, 'first')]);
  const r = await f.makeRequest('publish', cp);
  const o = owner(t, f.f.path);
  const s = capture(o.db, f.workspace);
  const result = await direct(f, o, r, async () => {
    // 128 ledgers of other accounts fail, which is all the failures the owner keeps track of.
    for (let n = 0; n < 128; n++)
      assert.throws(() =>
        o.reuse.tips.failure({ ...s, account: { ...s.account, id: 'another-account-' + n } }),
      );
    assert.equal(o.reuse.tips.status().quarantined, 128);
  });
  assert.deepEqual(result, { ok: false, refusal: 'ledger-integrity' });
  assert.equal(f.f.rows('history_checkpoint_records').length, 0);
  assert.equal(f.f.rows('history_checkpoint_catalog').length, 0);
});

// The append view returns nothing only if two captured streams would share a key. No service
// write puts the original device's credential in the joined-publisher tables (delivery writes
// `publisher_decisions` only for a snapshot with a `publisher`, which `snapshot` never gives that
// credential; every other writer of `publisher_witnesses` skips it), and a capture's joined
// credentials are distinct. Damaged storage that adds such a row is refused before any comparison:
// the extra stream has no `publisher`, so no eligible publisher matches it. This pins that.
test('a joined-publisher row under the original device’s own credential is refused before any comparison: publish and prune answer unavailable and write nothing', async (t) => {
  const f = await setup(t);
  let previous = null,
    catalog,
    head;
  for (let n = 1; n <= 2; n++) {
    head = await f.upload(n, 'prune ' + n);
    const cp = await f.create(previous, [head]);
    const publish = await f.makeRequest('publish', cp);
    await f.check(publish, await f.exchange(publish));
    const admit = await f.makeRequest('admit', await f.admit(cp));
    catalog = (await f.check(admit, await f.exchange(admit))).catalog;
    previous = cp;
  }
  head = await f.upload(3, 'later');
  const prune = await f.makeRequest('prune', {
    latest: catalog.latest,
    previous: catalog.previous,
  });
  const publish = await f.makeRequest('publish', await f.create(previous, [head]));
  const witness = f.f
    .rows('promotions')
    .find((v) => v.workspace_id === f.workspace && v.state !== 'cancelled');
  const tamper = (db) =>
    db
      .prepare('INSERT INTO publisher_witnesses VALUES (?,?,?)')
      .run(witness.account_id, f.credential, witness.delivery_witness);
  mutate(f, tamper);
  const before = JSON.stringify([
    f.f.rows('history_checkpoint_records'),
    f.f.rows('history_checkpoint_catalog'),
    f.f.rows('delivery_decisions').map((v) => Buffer.from(v.submission).toString('hex')),
  ]);
  for (const r of [publish, prune])
    assert.deepEqual(await f.exchange(r), { ok: false, refusal: 'unavailable' }, r.action);
  assert.equal(
    JSON.stringify([
      f.f.rows('history_checkpoint_records'),
      f.f.rows('history_checkpoint_catalog'),
      f.f.rows('delivery_decisions').map((v) => Buffer.from(v.submission).toString('hex')),
    ]),
    before,
  );
  // The control: without that row the same prune commits.
  mutate(f, (db) =>
    db
      .prepare('DELETE FROM publisher_witnesses WHERE account_id=? AND credential_id=?')
      .run(witness.account_id, f.credential),
  );
  await f.check(prune, await f.exchange(prune));
  assert(f.f.rows('delivery_decisions').some((v) => isPrunedDecision(v.submission)));
});
