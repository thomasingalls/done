import test from 'node:test';
import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { registerHooks } from 'node:module';
import { createHash } from 'node:crypto';
import { DatabaseSync } from 'node:sqlite';
import { writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { setup } from '../service-fixture.mjs';
import { enableMembershipStore } from '../../../account-service/membershipStore.ts';
import { createDeliveryVerification } from '../../../account-service/deliveryVerification.ts';
import { exchangeHistoryCheckpoint } from '../../../account-service/historyCheckpoint.ts';
import { historyCheckpointHash } from '../../../account-protocol/historyCheckpoint.ts';
const base = '5b215616c61f8dabed06f3df918917f12a208400';
const root = new URL('../../../', import.meta.url);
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
      source: execFileSync('git', ['show', base + ':account-service/' + file], {
        cwd: process.env.PRUNE_LAB_REFERENCE ?? root,
      }),
    };
  },
});
const { exchangeHistoryCheckpoint: reference } = await import(
  '../../../account-service/historyCheckpoint.ts' + marker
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

test('each committed prefix agrees with the pinned full verifier', async (t) => {
  const f = await setup(t);
  const issuer = f.authority.owner.exchangeHistoryCheckpoint({
    exchangeHistoryCheckpoint: (_r, i) => i,
  });
  let floor, tip;
  for (let i = 1; i <= 88; i++) {
    tip = await f.upload(i, 'tiny');
    if (i === 87) floor = tip;
  }
  const one = await f.create(null, [floor]),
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
  const from = new DatabaseSync(f.f.path),
    results = [];
  const path = join(f.authority.dir, 'prefix.sqlite'),
    db = fork(from, path),
    owner = createDeliveryVerification({ db, path, signal() {} });
  const run = async (verify, db, owner, action) => {
    const r = await f.makeRequest(action, pair, { expiresAt: 31000 });
    const result = await verify(
      db,
      r,
      issuer,
      () => 1000,
      () => {},
      owner,
    );
    if (result.ok) await f.check(r, result);
    return result;
  };
  try {
    let count = 0,
      last;
    do {
      for (const [name, sql] of Object.entries({
        intact: null,
        changedSubmission: "UPDATE delivery_decisions SET submission=X'01' WHERE ordinal=1",
        changedResponse: "UPDATE delivery_decisions SET response=X'10' WHERE ordinal=77",
        missingOldRow: 'DELETE FROM delivery_decisions WHERE ordinal=9',
        missingWitness: 'UPDATE promotions SET delivery_witness=NULL',
      })) {
        const verdicts = [];
        for (const [v, verify, action] of [
          ['atomic', reference, 'prune'],
          ['sliced', exchangeHistoryCheckpoint, 'prune-step'],
        ]) {
          const path = join(f.authority.dir, [count, name, v, '.sqlite'].join('-')),
            copy = fork(db, path);
          const verifier = createDeliveryVerification({ db: copy, path, signal() {} });
          try {
            if (sql) copy.exec(sql);
            const before = fingerprint(copy);
            let reply,
              turns = 0;
            do {
              reply = await run(verify, copy, verifier, action);
              turns++;
              assert.ok(turns <= 8);
            } while (reply.ok && reply.page.remaining > 0);
            if (!reply.ok) assert.equal(fingerprint(copy), before);
            verdicts.push({ ok: reply.ok, refusal: reply.refusal, final: fingerprint(copy) });
          } finally {
            verifier.close();
            copy.close();
          }
        }
        assert.deepEqual(verdicts[1], verdicts[0]);
        assert.equal(verdicts[0].ok, !sql);
        results.push({ prefix: count, case: name, accepted: verdicts[0].ok });
      }
      last = await run(exchangeHistoryCheckpoint, db, owner, 'prune-step');
      assert.ok(last.ok);
      count = Number(
        db
          .prepare("SELECT count(*) n FROM delivery_decisions WHERE substr(submission,1,1)=X'7B'")
          .get().n,
      );
    } while (last.page.remaining > 0);
    // Warm proof cannot bless an unrelated change after the transaction it witnessed.
    db.prepare("UPDATE delivery_decisions SET response=X'00' WHERE ordinal=1").run();
    const before = fingerprint(db),
      bad = await run(exchangeHistoryCheckpoint, db, owner, 'prune-step');
    assert.equal(bad.ok, false);
    assert.equal(fingerprint(db), before);
    assert.ok(new Set(results.map((r) => r.prefix)).size > 1);
    if (process.env.PRUNE_LAB_PAIRED_OUTPUT)
      writeFileSync(
        process.env.PRUNE_LAB_PAIRED_OUTPUT,
        JSON.stringify({ results, warmChangeRefused: true }, null, 2),
      );
  } finally {
    owner.close();
    db.close();
    from.close();
  }
});
