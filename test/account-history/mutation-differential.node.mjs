// Opt-in development comparison with the pinned pre-repair verifier. Same signed inputs and
// SQLite bytes on both sides; no account data or request bodies leave the fixture.
import test from 'node:test';
import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { registerHooks } from 'node:module';
import { createHash, randomBytes, sign } from 'node:crypto';
import { DatabaseSync } from 'node:sqlite';
import { join } from 'node:path';
import { setup } from './service-fixture.mjs';
import { devices, thirdDevice } from './devices-fixture.mjs';
import {
  historyExchangeMessage,
  verifyHistoryCheckpointPage,
} from '../../account-protocol/historyExchange.ts';
import { createDeliveryVerification } from '../../account-service/deliveryVerification.ts';
import { enableMembershipStore } from '../../account-service/membershipStore.ts';
import { decodePositionResponse } from '../../account-protocol/positionDecision.ts';
import { historyCheckpointHash } from '../../account-protocol/historyCheckpoint.ts';
import { exchangeHistoryCheckpoint } from '../../account-service/historyCheckpoint.ts';

const base = '5b215616c61f8dabed06f3df918917f12a208400';
const root = new URL('../../', import.meta.url);
const referenceFiles = new Set(['historyCheckpoint.ts', 'delivery.ts', 'prunedDecision.ts']);
const marker = '?history-verification-reference';
const loaded = new Set();
registerHooks({
  resolve(specifier, ctx, next) {
    const result = next(specifier, ctx);
    if (
      ctx.parentURL?.endsWith(marker) &&
      result.url.startsWith(new URL('account-service/', root).href) &&
      referenceFiles.has(result.url.split('/').pop())
    )
      return { ...result, url: result.url + marker };
    return result;
  },
  load(url, ctx, next) {
    if (!url.endsWith(marker)) return next(url, ctx);
    const file = new URL(url).pathname.split('/').pop();
    assert.ok(referenceFiles.has(file));
    loaded.add(file);
    return {
      format: 'module-typescript',
      shortCircuit: true,
      source: execFileSync('git', ['show', base + ':account-service/' + file], { cwd: root }),
    };
  },
});
const { exchangeHistoryCheckpoint: reference } = await import(
  '../../account-service/historyCheckpoint.ts' + marker
);
assert.deepEqual(loaded, referenceFiles);

const evidenceTables = [
  'history_checkpoint_catalog',
  'history_checkpoint_records',
  'history_checkpoint_discards',
  'delivery_decisions',
  'publisher_decisions',
  'publisher_witnesses',
  'promotions',
];
function fingerprint(db) {
  const digest = createHash('sha256');
  for (const table of evidenceTables)
    digest.update(JSON.stringify(db.prepare('SELECT * FROM ' + table + ' ORDER BY rowid').all()));
  return digest.digest('hex');
}
function fork(source, path) {
  source.prepare('VACUUM INTO ?').run(path);
  const db = new DatabaseSync(path);
  db.exec('PRAGMA foreign_keys=ON');
  enableMembershipStore(db);
  return db;
}

for (const action of ['publish', 'admit', 'prune']) {
  test(action + ' agrees with the pinned verifier on replies and durable history', async (t) => {
    const f = await setup(t);
    const issuer = f.authority.owner.exchangeHistoryCheckpoint({
      exchangeHistoryCheckpoint: (_input, value) => value,
    });
    let head;
    // Span more than one bounded group. The second checkpoint has an older accepted cut.
    for (let p = 1; p <= 40; p++) head = await f.upload(p, 'prior');
    const old = await f.create(null, [head]);
    const setupAction = async (name, value) => {
      assert.equal((await f.exchange(await f.makeRequest(name, value))).ok, true);
    };
    await setupAction('publish', old);
    await setupAction('admit', await f.admit(old));
    head = await f.upload(41, 'new');
    const next = await f.create(old, [head]);
    const admission = await f.admit(next);
    const boundary = {
      latest: await historyCheckpointHash(next),
      previous: await historyCheckpointHash(old),
    };
    if (action !== 'publish') await setupAction('publish', next);
    if (action === 'prune') await setupAction('admit', admission);
    const value = { publish: next, admit: admission, prune: boundary }[action];
    const request = await f.makeRequest(action, value);
    const warmRequest = await f.makeRequest('publish', old);
    const source = new DatabaseSync(f.f.path);
    const template = fork(source, f.authority.dir + '/seed.sqlite');
    t.after(() => {
      template.close();
      source.close();
    });
    const refusal = decodePositionResponse((await f.call(f.make(42, 'later', { gen: 2 }))).bytes);
    assert.equal(refusal.kind, 'refused');
    const refusedRow = source.prepare('SELECT * FROM delivery_decisions WHERE ordinal=42').get();
    const refusedWitness = source
      .prepare('SELECT delivery_witness FROM promotions')
      .get().delivery_witness;
    const retried = decodePositionResponse(
      (await f.call(f.make(42, 'retry', { parent: refusal.refusal }))).bytes,
    );
    assert.equal(retried.kind, 'accepted');
    const later = source.prepare('SELECT * FROM delivery_decisions WHERE ordinal=43').get();
    const witness = source
      .prepare('SELECT delivery_witness FROM promotions')
      .get().delivery_witness;
    const cases = [
      ['valid', true],
      ['append during verification', true],
      ['conditional append already on disk', true],
      ['prefix changes during verification', false],
      ['response bytes', false],
      ['submission bytes', false],
      ['position column', false],
      ['last ordinal', false],
      ['digest column', false],
      ['epoch column', false],
      ['decision kind', false],
      ['same length submission', false],
      ['same length response', false],
      ['witness signature', false],
      ['missing old row', false],
      ['missing witness', false],
      ['expiry at commit', false],
      ['closed owner at entry', false],
      ['lost reply and exact retry', true],
    ];
    if (action === 'publish') cases.push(['signed wrong cut', false]);
    if (action === 'prune')
      cases.push(['changed retention pair', false], ['damaged retired row on retry', false]);
    const trials = cases.flatMap(([label, expected]) =>
      [false, true].map((cold) => ({ label, expected, cold })),
    );
    for (const [index, trial] of trials.entries())
      await t.test((trial.cold ? 'fresh owner: ' : 'warm owner: ') + trial.label, async () => {
        const { label, expected, cold } = trial;
        let r = request;
        if (label === 'signed wrong cut')
          r = await f.makeRequest(
            action,
            await f.create(old, [{ ...head, link: '11'.repeat(32) }]),
          );
        if (label === 'changed retention pair')
          r = await f.makeRequest(action, { ...boundary, previous: boundary.latest });
        const outcomes = [];
        for (const [i, run] of [reference, exchangeHistoryCheckpoint].entries()) {
          const path = f.authority.dir + '/' + index + '-' + i + '.sqlite';
          const db = fork(template, path);
          const reuse = createDeliveryVerification({ db, path, signal() {} });
          try {
            const appendRow = (row, signedWitness) => {
              const keys = Object.keys(row);
              const placeholders = keys.map(() => '?').join(',');
              db.prepare(
                'INSERT INTO delivery_decisions (' +
                  keys.join(',') +
                  ') VALUES (' +
                  placeholders +
                  ')',
              ).run(...Object.values(row));
              db.prepare('UPDATE promotions SET delivery_witness=?').run(signedWitness);
            };
            appendRow(refusedRow, refusedWitness);
            if (!cold) {
              const prewarm = fingerprint(db);
              assert.equal(
                (
                  await run(
                    db,
                    warmRequest,
                    issuer,
                    () => 1000,
                    () => {},
                    reuse,
                  )
                ).ok,
                true,
              );
              assert.equal(
                fingerprint(db),
                prewarm,
                'exact predecessor retry leaves the seed intact',
              );
            }
            const damage = {
              'response bytes': "UPDATE delivery_decisions SET response=X'00' WHERE ordinal=18",
              'submission bytes': "UPDATE delivery_decisions SET submission=X'00' WHERE ordinal=33",
              'position column': 'UPDATE delivery_decisions SET position=99 WHERE ordinal=21',
              'last ordinal': 'UPDATE delivery_decisions SET ordinal=44 WHERE ordinal=42',
              'digest column': "UPDATE delivery_decisions SET digest='changed' WHERE ordinal=11",
              'epoch column': 'UPDATE delivery_decisions SET envelope_epoch=9 WHERE ordinal=19',
              'decision kind': "UPDATE delivery_decisions SET kind='accepted' WHERE ordinal=42",
              'witness signature':
                "UPDATE promotions SET delivery_witness=json_set(delivery_witness,'$.signature',lower(hex(zeroblob(64))))",
              'missing old row': 'DELETE FROM delivery_decisions WHERE ordinal=16',
              'missing witness': 'UPDATE promotions SET delivery_witness=NULL',
            }[label];
            if (label === 'closed owner at entry') reuse.close();
            if (damage) db.exec(damage);
            for (const column of ['submission', 'response']) {
              if (label !== 'same length ' + column) continue;
              const bytes = db
                .prepare('SELECT ' + column + ' AS bytes FROM delivery_decisions WHERE ordinal=20')
                .get().bytes;
              bytes[bytes.length >> 1] ^= 1;
              db.prepare('UPDATE delivery_decisions SET ' + column + '=? WHERE ordinal=20').run(
                bytes,
              );
            }
            if (label === 'conditional append already on disk') appendRow(later, witness);
            let now = 1000,
              fired = false;
            let issuedRetirements = 0;
            const countedIssuer = {
              ...issuer,
              pruneSign(bytes) {
                issuedRetirements++;
                return issuer.pruneSign(bytes);
              },
            };
            const invoke = () =>
              run(
                db,
                r,
                countedIssuer,
                () => now,
                (point) => {
                  if (fired) return;
                  if (point === 'after-verify' && label === 'append during verification') {
                    appendRow(later, witness);
                    fired = true;
                  }
                  if (point === 'after-verify' && label === 'prefix changes during verification') {
                    db.exec("UPDATE delivery_decisions SET digest='changed' WHERE ordinal=3");
                    fired = true;
                  }
                  if (point === 'before-commit' && label === 'expiry at commit') now = r.expiresAt;
                  if (point === 'after-commit' && label === 'lost reply and exact retry') {
                    fired = true;
                    throw Error('simulate lost reply');
                  }
                },
                reuse,
              );
            let result = await invoke();
            const first = result.ok ? 'ok' : result.refusal;
            if (label === 'lost reply and exact retry') {
              assert.equal(first, 'unavailable');
              result = await invoke();
            }
            if (label === 'damaged retired row on retry') {
              assert.equal(first, 'ok');
              // Legitimately rewritten tombstones first pass a fresh full verification.
              assert.equal((await invoke()).ok, true);
              // A warm verification over these compact rows must also accept the clean copy.
              assert.equal((await invoke()).ok, true);
              db.exec("UPDATE delivery_decisions SET submission=X'7b7d' WHERE ordinal=3");
              result = await invoke();
            }
            assert.equal(result.ok, expected, label);
            outcomes.push({
              issuedRetirements,
              first,
              reply: createHash('sha256').update(JSON.stringify(result)).digest('hex'),
              stored: fingerprint(db),
            });
          } finally {
            reuse.close();
            db.close();
          }
        }
        assert.deepEqual(outcomes[0], outcomes[1]);
      });
  });
}

test('cold checkpoint read replies match the pinned reader before and immediately after prune', async (t) => {
  const f = await setup(t);
  const issuer = f.authority.owner.exchangeHistoryCheckpoint({
    exchangeHistoryCheckpoint: (_input, value) => value,
  });
  let head;
  for (let i = 1; i <= 40; i++) head = await f.upload(i, 'old');
  const first = await f.create(null, [head]);
  const mutate = async (action, payload) =>
    assert.ok((await f.exchange(await f.makeRequest(action, payload))).ok);
  await mutate('publish', first);
  await mutate('admit', await f.admit(first));
  const next = await f.create(first, [await f.upload(41, 'new')]);
  await mutate('publish', next);
  await mutate('admit', await f.admit(next));
  const reads = await Promise.all(
    ['latest', 'pending', 'previous', 'catalog'].map((selection) =>
      f.makeRequest('read', selection),
    ),
  );
  const source = new DatabaseSync(f.f.path);
  t.after(() => source.close());
  for (const pruned of [false, true]) {
    if (pruned)
      await mutate('prune', {
        latest: await historyCheckpointHash(next),
        previous: await historyCheckpointHash(first),
      });
    for (const [label, damage] of Object.entries({
      intact: undefined,
      witness: 'UPDATE promotions SET delivery_witness=NULL',
      gap: 'DELETE FROM delivery_decisions WHERE ordinal=19',
      response: "UPDATE delivery_decisions SET response=X'00' WHERE ordinal=23",
      submission: "UPDATE delivery_decisions SET submission=X'7b7d' WHERE ordinal=17",
      terminal: "UPDATE delivery_decisions SET digest='changed' WHERE ordinal=41",
    }))
      await t.test(`${pruned ? 'retired' : 'live'} rows, ${label}`, async () => {
        const results = [];
        for (const [i, run] of [reference, exchangeHistoryCheckpoint].entries()) {
          const path = f.authority.dir + '/catalog-' + pruned + '-' + label + i + '.sqlite';
          const db = fork(source, path);

          try {
            if (damage) db.exec(damage);
            const before = fingerprint(db);
            const replies = [];
            for (const read of reads) {
              const owner = createDeliveryVerification({ db, path, signal() {} });
              try {
                const result = await run(
                  db,
                  read,
                  issuer,
                  () => 1000,
                  () => {},
                  owner,
                );
                assert.equal(result.ok, !damage);
                assert.equal(fingerprint(db), before);
                replies.push(result);
              } finally {
                owner.close();
              }
            }
            results.push(replies);
          } finally {
            db.close();
          }
        }
        assert.deepEqual(results[0], results[1]);
      });
  }
});

test('cold pending read across a joined publisher membership boundary agrees with the pinned verifier', async (t) => {
  const f = await devices(t, 2);
  const [a, b] = f.devices;
  await f.upload(2);
  await f.upload(7, f.roles[1]);
  assert.equal((await a.run('create')).pending, 'waiting');
  const pending = a.saved().attempt.checkpoint;
  const before = await b.request('read', 'pending');
  assert.equal(before.ok, true);
  const third = await thirdDevice(f.x);
  const epoch = third.continuations.at(-1).epoch.epoch;
  for (let position = 8; position <= 40; position++) {
    const wire = f.x.make(position, 'after join ' + position, {
      epoch,
      credential: b.id,
      signer: f.roles[1].key,
    });
    const answer = await f.x.deliveryCall(wire);
    assert.equal(JSON.parse(Buffer.from(answer.bytes))[2], 'accepted');
  }
  const r = {
    v: 1,
    kind: 'history-checkpoint-request',
    workspaceId: f.p.workspaceId,
    lineageId: f.p.lineageId,
    epoch,
    head: third.head,
    credentialId: b.id,
    nonce: randomBytes(32).toString('hex'),
    expiresAt: 31000,
    action: 'read',
    payload: 'pending',
    signature: '00'.repeat(64),
  };
  r.signature = sign(null, await historyExchangeMessage(r), f.roles[1].key).toString('hex');
  const issuer = f.x.authority.owner.exchangeHistoryCheckpoint({
    exchangeHistoryCheckpoint: (_r, i) => i,
  });
  const source = new DatabaseSync(f.x.f.path);
  t.after(() => source.close());
  for (const damaged of [0, 7, 8]) {
    const pages = [];
    for (const [index, run] of [reference, exchangeHistoryCheckpoint].entries()) {
      const path = join(f.x.authority.dir, 'pending-' + damaged + '-' + index + '.sqlite');
      const db = fork(source, path);
      const owner = createDeliveryVerification({ db, path, signal() {} });
      try {
        if (damaged)
          assert.equal(
            db
              .prepare("UPDATE publisher_decisions SET submission=X'00' WHERE ordinal=?")
              .run(damaged).changes,
            1,
          );
        const initial = fingerprint(db);
        const page = await run(
          db,
          r,
          issuer,
          () => 1000,
          () => {},
          owner,
        );
        assert.equal(fingerprint(db), initial);
        if (damaged) assert.deepEqual(page, { ok: false, refusal: 'ledger-integrity' });
        else {
          assert.equal(page.ok, true, JSON.stringify(page));
          const checked = await verifyHistoryCheckpointPage(page.page, r, f.x.authority.pin);
          assert.deepEqual(checked.checkpoint, pending);
          assert.equal(checked.heads.find((h) => h.credentialId === b.id).position, 40);
          assert.equal(checked.checkpoint.heads.find((h) => h.credentialId === b.id).position, 7);
        }
        pages.push(page);
      } finally {
        owner.close();
        db.close();
      }
    }
    assert.deepEqual(pages[1], pages[0]);
  }
});
