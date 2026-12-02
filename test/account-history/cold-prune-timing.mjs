// Disposable pre-prune twin. No requests to the measured store after taking the SQLite snapshot.
import assert from 'node:assert/strict';
import { join } from 'node:path';
import { DatabaseSync } from 'node:sqlite';
import { AccountCore } from '../../account-service/core.ts';
import { policy } from '../account-core/fixtures.mjs';

export function captureColdPrune(f, request, size) {
  const path = join(f.authority.dir, 'cold-prune.sqlite');
  const source = new DatabaseSync(f.f.path);
  try {
    source.prepare('VACUUM INTO ?').run(path);
  } finally {
    source.close();
  }
  return async (payload) => {
    const core = new AccountCore(path, policy, f.options);
    const db = new DatabaseSync(path);
    const observations = [];
    try {
      for (let attempt = 1; attempt <= 2; attempt++) {
        const signed = await request('prune', payload);
        const start = performance.now();
        const result = await f.authority.owner.exchangeHistoryCheckpoint(core, signed);
        const elapsedMs = Math.round(performance.now() - start);
        if (result.ok) await f.check(signed, result);
        const converted = db
          .prepare(
            "SELECT count(*) AS n FROM delivery_decisions WHERE substr(submission,1,1)=X'7B'",
          )
          .get().n;
        assert.equal(converted, result.ok ? size - 1 : 0);
        observations.push({
          attempt,
          elapsedMs,
          result: result.ok ? 'committed' : result.refusal,
          converted,
        });
        if (result.ok) break;
      }
    } finally {
      db.close();
      core.close();
    }
    return observations;
  };
}
