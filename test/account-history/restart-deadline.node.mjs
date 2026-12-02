// Disposable, opt-in. The original owner supplies authentic prerequisite history. Each timed
// operation starts from a coherent SQLite copy with a new AccountCore and a real network login.
import assert from 'node:assert/strict';
import test from 'node:test';
import { DatabaseSync } from 'node:sqlite';
import { join } from 'node:path';
import { AccountCore } from '../../account-service/core.ts';
import { historyCheckpointHash } from '../../account-protocol/historyCheckpoint.ts';
import { policy } from '../account-core/fixtures.mjs';
import { historyHttp } from './http-fixture.mjs';
import { setup } from './service-fixture.mjs';
import { measureNextMutation } from './mutation-stage-profile.mjs';

const size = Number(process.env.HISTORY_RESTART_ROWS);
test('first signed history mutation on fresh SQLite owners', { skip: !size }, async (t) => {
  const started = performance.now(),
    now = () => 1000 + Math.floor(performance.now() - started);
  const f = await setup(t, undefined, { now });
  const request = (action, payload) =>
    f.makeRequest(action, payload, { expiresAt: now() + 30_000 });
  const source = new DatabaseSync(f.f.path);
  t.after(() => source.close());
  let head;
  for (let i = 1; i < size; i++) head = await f.upload(i, 'generated');
  const old = await f.create(null, [head]),
    previous = await historyCheckpointHash(old);
  const oldAdmission = await f.admit(old);
  assert.ok((await f.exchange(await request('publish', old))).ok);
  assert.ok((await f.exchange(await request('admit', oldAdmission))).ok);
  head = await f.upload(size, 'generated');
  const next = await f.create(old, [head]),
    latest = await historyCheckpointHash(next);
  const admission = await f.admit(next);
  t.mock.method(Date, 'now', now);
  for (const [action, payload] of [
    ['publish', next],
    ['admit', admission],
    ['prune', { latest, previous }],
  ]) {
    const path = join(f.authority.dir, 'fresh-' + action + '.sqlite');
    source.prepare('VACUUM INTO ?').run(path);
    const core = new AccountCore(path, policy, f.options);
    const db = new DatabaseSync(path);
    try {
      const network = await historyHttp(t, { ...f, f: { ...f.f, core } });
      const send = network.connect(f.membership, f.credential, f.signer);
      let domain;
      const wrapped = core.exchangeHistoryCheckpoint;
      core.exchangeHistoryCheckpoint = function (...args) {
        domain = wrapped.apply(this, args);
        return domain;
      };
      const measure = async (label, action, payload) => {
        domain = undefined;
        const signed = await request(action, payload);
        const finish = measureNextMutation(),
          begin = performance.now();
        let reply = 'received';
        try {
          await send(signed);
        } catch (e) {
          reply = e.code ?? e.name;
        }
        const replyMs = Math.round(performance.now() - begin);
        assert.ok(domain, 'scoped request reached owner');
        const result = await domain;
        const finishedMs = Math.round(performance.now() - begin),
          stages = finish();
        if (result.ok) await f.check(signed, result);
        console.log(
          JSON.stringify({
            label,
            size,
            reply,
            replyMs,
            finishedMs,
            outcome: result.ok ? 'committed' : result.refusal,
            stages,
          }),
        );
        return result.ok;
      };
      const ok = await measure('cold-' + action, action, payload);
      if (action === 'prune' && ok) {
        assert.equal(
          db
            .prepare("SELECT count(*) n FROM delivery_decisions WHERE substr(submission,1,1)=X'7B'")
            .get().n,
          size - 1,
        );
        await measure('first-mutation-after-prune', 'admit', admission);
      }
    } finally {
      db.close();
      core.close();
    }
    if (action === 'publish' || action === 'admit') {
      // Untimed setup of the next independent twin.
      assert.ok((await f.exchange(await request(action, payload))).ok);
    }
  }
});
