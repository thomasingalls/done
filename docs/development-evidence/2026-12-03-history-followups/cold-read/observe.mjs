import assert from 'node:assert/strict';
import { join } from 'node:path';
import { setTimeout as delay } from 'node:timers/promises';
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

async function run(fixture, connection, retryPauseMs, counted) {
  const { f, clock, pair, count, bytes } = fixture;
  // The first HTTP timing includes the scoped grant, unlike the direct driver.
  const attempts = [];
  const began = performance.now();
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
      if (attempt < 2 && retryPauseMs) await delay(retryPauseMs);
    }
  }
  const elapsedMs = Math.round(performance.now() - began);
  const stats = await connection.result();
  console.log(
    JSON.stringify({
      positions: count,
      ledgerBlobsBytes: bytes,
      attempts,
      elapsedMs,
      retryPauseMs,
      ...stats,
    }),
  );
  assert.equal(stats.server.length, attempts.length);
  assert.ok(stats.server.every((s) => s.accepted));
  assert.equal(attempts.at(-1)?.result, 'verified');
  if (counted) assert.ok(stats.rowsAuthenticated >= count, 'counter missed the cold census');
}

export async function measure(fixture) {
  const realNow = Date.now;
  Date.now = fixture.clock;
  try {
    const image = process.env.COLD_READ_IMAGE;
    const counted = process.env.COLD_READ_COMPARE === '1';
    if (counted) assert.ok(image, 'use the pinned service image for the counted comparison');
    for (const pause of counted ? [0, 15000] : [0]) {
      const connection = image
        ? await connectImage({ ...fixture, realNow, image, counted })
        : await connectLocal(fixture);
      await run(fixture, connection, pause, counted);
    }
  } finally {
    Date.now = realNow;
  }
}
