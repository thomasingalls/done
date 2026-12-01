// Run from the repository root. One disposable seed and an independent SQLite copy per child.
import assert from 'node:assert/strict';
import { fork } from 'node:child_process';
import { once } from 'node:events';
import { join } from 'node:path';
import { rmSync, mkdirSync, chmodSync } from 'node:fs';
import { policy } from '../../../../test/account-core/fixtures.mjs';
import { DatabaseSync } from 'node:sqlite';
import { setup } from '../../../../test/account-history/service-fixture.mjs';
import { client } from '../../../../test/account-history/client.mjs';
import { ZERO, hash, link, lp } from '../../../../test/account-service-delivery/fixtures.mjs';
import { read, verifyCurrentWorkspaceAuthority } from '../../../../account-service/delivery.ts';

const count = Number(process.argv[2] ?? 35000);
assert.ok(Number.isSafeInteger(count) && count >= 3);
const image = process.argv[3];
if (image) assert.match(image, /^sha256:[a-f0-9]{64}$/);
const retry = process.argv[4] === 'retry';
if (retry) assert.ok(image);
const cleanups = [];
try {
  const f = await setup({ after: (fn) => cleanups.push(fn) });
  const seed = new DatabaseSync(f.f.path);
  cleanups.push(() => seed.close());
  const issuer = f.authority.owner.decideSubmission({ decideSubmission: (_input, i) => i }, {});
  const source = read(seed, f.workspace);
  const auth = await verifyCurrentWorkspaceAuthority(source, issuer);
  const insert = seed.prepare('INSERT INTO delivery_decisions VALUES (?,?,?,?,?,?,?,?)');
  const update = client.Y.encodeStateAsUpdate(f.doc);
  let previous = ZERO,
    commitment = ZERO;
  const cuts = [];
  seed.exec('BEGIN IMMEDIATE');
  for (let position = 1; position <= count; position++) {
    const w = f.make(position, 'seed', { updates: [update] });
    previous = link(w.subject, previous);
    const response = issuer.issue(
      auth.seal,
      source.promotion.request_digest,
      auth.a.acceptanceKey,
      {
        kind: 'accepted',
        head: {
          workspace: f.workspace,
          credential: f.credential,
          position,
          epoch: 1,
          link: previous,
          final: false,
          signature: '00'.repeat(64),
        },
        leaf: { epoch: 1, digest: w.subject.digest },
      },
    );
    insert.run(
      source.account.id,
      position,
      position,
      w.subject.digest,
      1,
      'accepted',
      w.bytes,
      response,
    );
    commitment = hash(
      lp(
        'done/service-delivery-chain/v1',
        commitment,
        String(position),
        hash(w.bytes),
        hash(response),
      ),
    );
    if (position >= count - 1) cuts.push({ credentialId: f.credential, position, link: previous });
  }
  seed
    .prepare('UPDATE promotions SET delivery_witness=? WHERE account_id=?')
    .run(
      JSON.stringify(
        issuer.witness(
          auth.seal,
          source.promotion.request_digest,
          auth.a.acceptanceKey,
          auth.scope,
          { events: count, hash: commitment },
        ),
      ),
      source.account.id,
    );
  seed.exec('COMMIT');
  const records = [];
  for (const cut of cuts) {
    const cp = await f.create(records.at(-1)?.cp, [cut]);
    records.push({
      cp,
      admission: await f.admit(cp),
      hash: await client.historyCheckpointHash(cp),
      admitted: true,
    });
  }
  const pair = { previous: records[0].hash, latest: records[1].hash };
  await f.legacy(records, { sequence: 2, ...pair });
  const bytes = seed
    .prepare('SELECT sum(length(submission)+length(response)) AS n FROM delivery_decisions')
    .get().n;
  console.error('Signed seed ready:', count, 'positions');
  for (const warm of image ? [false] : [false, true]) {
    for (const overlap of retry ? [true] : [false, true]) {
      const arm = (warm ? 'warm' : 'cold') + (overlap ? '-with-latest' : '-alone');
      const dir = join(f.authority.dir, arm);
      mkdirSync(dir, { mode: 0o700 });
      const path = join(dir, 'account.sqlite');
      seed.prepare('VACUUM INTO ?').run(path);
      let authorityPath = f.authority.path;
      if (image) {
        const db = new DatabaseSync(authorityPath);
        authorityPath = join(dir, 'authority.sqlite');
        try {
          db.prepare('VACUUM INTO ?').run(authorityPath);
          chmodSync(authorityPath, 0o600);
        } finally {
          db.close();
        }
      }
      const child = fork(
        new URL(image ? './container-arm.mjs' : './service-arm.mjs', import.meta.url),
        [],
        {
          serialization: 'advanced',
        },
      );
      const exit = once(child, 'exit');
      let observation;
      let error;
      child.on('message', async (m) => {
        try {
          if (m.want) {
            const payload = { 'prune-step': pair, read: 'latest', admit: records[1].admission };
            const requests = [];
            for (const action of m.want)
              requests.push(
                await f.makeRequest(action, payload[action], { expiresAt: Date.now() + 30000 }),
              );
            child.send(requests);
          } else observation = m;
        } catch (e) {
          error = e;
          child.kill();
        }
      });
      child.send({
        path,
        warm,
        overlap,
        retry,
        count,
        authorityPath,
        policy,
        image,
        pin: f.authority.pin,
        key: f.authority.key,
      });
      const [code] = await exit;
      if (error) throw error;
      assert.equal(code, 0, arm);
      assert.ok(observation?.prune || observation?.oomKilled || observation?.heapExhausted, arm);
      console.log(
        JSON.stringify({ arm, positions: count, ledgerBlobsBytes: bytes, ...observation }),
      );
      rmSync(path);
    }
  }
} finally {
  for (const cleanup of cleanups.reverse()) await cleanup();
}
