import assert from 'node:assert/strict';
import { join } from 'node:path';
import { AccountCore } from '../../../../account-service/core.ts';
import { policy } from '../../../../test/account-core/fixtures.mjs';
import { historyHttp } from '../../../../test/account-history/http-fixture.mjs';
import { connectImage } from './image-client.mjs';

async function connectLocal({ f, seed, t }) {
  const path = join(f.authority.dir, 'cold-read.sqlite');
  seed.prepare('VACUUM INTO ?').run(path);
  const core = new AccountCore(path, policy, f.options);
  t.after(() => core.close());
  const http = await historyHttp(t, { ...f, f: { ...f.f, core } });
  const domains = [];
  const original = core.exchangeHistoryCheckpoint;
  core.exchangeHistoryCheckpoint = function (...args) {
    const start = performance.now();
    const p = original.apply(this, args);
    domains.push(
      p.then((answer) => ({ ms: Math.round(performance.now() - start), accepted: answer.ok })),
    );
    return p;
  };
  return {
    read: http.connect(f.membership, f.credential, f.signer),
    result: async () => ({ server: await Promise.all(domains), node: process.version }),
  };
}

export async function measure(fixture) {
  const { f, clock, pair, count, bytes } = fixture;
  const realNow = Date.now;
  Date.now = clock;
  try {
    const image = process.env.COLD_READ_IMAGE;
    const connection = image
      ? await connectImage({ ...fixture, realNow, image })
      : await connectLocal(fixture);
    // The first HTTP timing includes the scoped grant, unlike the direct driver.
    const attempts = [];
    for (let attempt = 0; attempt < 3; attempt++) {
      const request = await f.makeRequest('read', 'latest', { expiresAt: clock() + 30000 });
      const start = performance.now();
      try {
        const page = await connection.read(request);
        assert.equal(page.catalog.latest, pair.latest);
        assert.equal(page.catalog.sequence, 2);
        attempts.push({ ms: Math.round(performance.now() - start), result: 'verified' });
        if (attempt > 0) break;
      } catch (e) {
        if (e.code !== 'history-timeout') throw e;
        attempts.push({ ms: Math.round(performance.now() - start), result: e.code });
      }
    }
    const stats = await connection.result();
    console.log(JSON.stringify({ positions: count, ledgerBlobsBytes: bytes, attempts, ...stats }));
    assert.equal(stats.server.length, attempts.length);
    assert.ok(stats.server.every((s) => s.accepted));
    assert.equal(attempts.at(-1)?.result, 'verified');
  } finally {
    Date.now = realNow;
  }
}
