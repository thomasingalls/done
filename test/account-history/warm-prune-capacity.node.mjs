// Fixed ledger depth and identical signed decision rows. Only the authenticated checkpoint cut
// varies between trials. Measure actual expiry and atomic conversion, not a per-row projection.
import assert from 'node:assert/strict';
import test from 'node:test';
import { DatabaseSync } from 'node:sqlite';
import { join } from 'node:path';
import { rmSync } from 'node:fs';
import { AccountCore } from '../../account-service/core.ts';
import { policy } from '../account-core/fixtures.mjs';
import { historyCheckpointHash } from '../../account-protocol/historyCheckpoint.ts';
import { setup } from './service-fixture.mjs';

const cuts = process.env.HISTORY_PRUNE_CUTS?.split(',').map(Number);
test('quiet warm prune cut sweep', { skip: !cuts }, async (t) => {
  assert.ok(cuts.every((n) => Number.isSafeInteger(n) && n > 1));
  let origin;
  const now = () => (origin === undefined ? 1000 : 1000 + Math.floor(performance.now() - origin));
  const f = await setup(t, undefined, { now });
  const retained = new Map(),
    wanted = new Set(cuts.flatMap((n) => [n, n + 1]));
  const size = Math.max(...cuts) + 1;
  for (let i = 1; i <= size; i++) {
    const head = await f.upload(i, 'generated');
    if (wanted.has(i)) retained.set(i, head);
  }
  const seed = new DatabaseSync(f.f.path);
  t.after(() => seed.close());
  for (const cut of cuts) {
    const old = await f.create(null, [retained.get(cut)]);
    const next = await f.create(old, [retained.get(cut + 1)]);
    const previous = await historyCheckpointHash(old),
      latest = await historyCheckpointHash(next);
    seed.exec('DELETE FROM history_checkpoint_records; DELETE FROM history_checkpoint_catalog');
    await f.legacy(
      [
        { cp: old, hash: previous, admitted: true, admission: await f.admit(old) },
        { cp: next, hash: latest, admitted: true, admission: await f.admit(next) },
      ],
      { sequence: 2, previous, latest },
    );
    const path = join(f.authority.dir, 'cut-' + cut + '.sqlite');
    seed.prepare('VACUUM INTO ?').run(path);
    const core = new AccountCore(path, policy, f.options);
    const db = new DatabaseSync(path);
    const exchange = (r) => f.authority.owner.exchangeHistoryCheckpoint(core, r);
    try {
      const warm = await f.makeRequest('publish', next, { expiresAt: 31000 });
      assert.ok((await exchange(warm)).ok);
      origin = performance.now();
      const request = await f.makeRequest(
        'prune',
        { latest, previous },
        { expiresAt: now() + 30000 },
      );
      const result = await exchange(request);
      const ms = Math.round(performance.now() - origin);
      const rows = db
        .prepare("SELECT count(*) n FROM delivery_decisions WHERE substr(submission,1,1)=X'7B'")
        .get().n;
      assert.equal(rows, result.ok ? cut : 0);
      if (result.ok) await f.check(request, result);
      console.log(
        JSON.stringify({ size, cut, ms, result: result.ok ? 'committed' : result.refusal, rows }),
      );
    } finally {
      origin = undefined;
      db.close();
      core.close();
      rmSync(path);
    }
  }
});
