import assert from 'node:assert/strict';
import { AsyncLocalStorage } from 'node:async_hooks';
import { once } from 'node:events';
import { realpathSync } from 'node:fs';
import { monitorEventLoopDelay } from 'node:perf_hooks';
import { DatabaseSync } from 'node:sqlite';
import { setTimeout as delay } from 'node:timers/promises';
import { PrivateAuthority } from '../../../../account-service/authority.ts';
import { AccountCore } from '../../../../account-service/core.ts';
import { createInterface } from 'node:readline';
import { verifyHistoryCheckpointPage } from '../../../../account-protocol/historyExchange.ts';

// The isolated container uses stdin/stdout for the same private protocol as local fork IPC.
const lines = process.send ? null : createInterface({ input: process.stdin });
const messages = lines?.[Symbol.asyncIterator]();
const receive = async () =>
  messages ? JSON.parse((await messages.next()).value) : (await once(process, 'message'))[0];
const send = (message) =>
  process.send ? process.send(message) : process.stdout.write(JSON.stringify(message) + '\n');
const config = await receive();
const { path, pin, policy, warm, overlap, count } = config;
const key = Buffer.from(config.key);
const dbPath = realpathSync(path);
const owner = PrivateAuthority.open(config.authorityPath, pin, key);
const core = new AccountCore(path, policy, {
  membershipContinuation: true,
  sessions: { pin, operatorKey: key },
});
const signed = async (...want) => {
  const response = receive();
  send({ want });
  return response;
};
const exchange = (r) => owner.exchangeHistoryCheckpoint(core, r);
const ms = (n) => Math.round(n * 10) / 10;
const mib = (n) => Math.round(n / 1048576);
try {
  if (warm) {
    for (const action of ['admit', 'read']) {
      const [r] = await signed(action);
      const answer = await exchange(r);
      assert.equal(answer.ok, true, 'warm-up ' + action + ': ' + answer.refusal);
      await verifyHistoryCheckpointPage(answer.page, r, pin);
    }
  }
  const [pruneRequest, readRequest] = await signed(
    ...(overlap ? ['prune-step', 'read'] : ['prune-step']),
  );
  const scope = new AsyncLocalStorage();
  const lockTimes = [];
  const begin = new WeakMap();
  const base = process.memoryUsage();
  let heap = base.heapUsed,
    peakRss = base.rss;
  function sample() {
    const m = process.memoryUsage();
    heap = Math.max(heap, m.heapUsed);
    peakRss = Math.max(peakRss, m.rss);
  }
  const original = DatabaseSync.prototype.exec;
  DatabaseSync.prototype.exec = function (sql) {
    const result = original.call(this, sql);
    if (this.location() === path || this.location() === dbPath) {
      if (sql === 'BEGIN IMMEDIATE')
        begin.set(this, { at: performance.now(), operation: scope.getStore() });
      if ((sql === 'COMMIT' || sql === 'ROLLBACK') && begin.has(this)) {
        const { at, operation } = begin.get(this);
        lockTimes.push({ operation, end: sql, ms: ms(performance.now() - at) });
        begin.delete(this);
      }
      sample();
    }
    return result;
  };
  const lag = monitorEventLoopDelay({ resolution: 10 });
  lag.enable();
  await delay(20);
  lag.reset();
  const polling = setInterval(sample, 10);
  const start = performance.now();
  const time = async (label, request) => {
    const at = performance.now();
    const response = await scope.run(label, () => exchange(request));
    return { startMs: ms(at - start), ms: ms(performance.now() - at), response };
  };
  let prune, latest;
  try {
    [prune, latest] = await Promise.all([
      time('prune', pruneRequest),
      readRequest ? delay(5).then(() => time('latest', readRequest)) : undefined,
    ]);
    sample();
    await delay(20);
  } finally {
    clearInterval(polling);
    lag.disable();
    DatabaseSync.prototype.exec = original;
  }
  const maxRssKiB = process.resourceUsage().maxRSS;
  async function checked(result, request) {
    const { response, ...timing } = result;
    if (!response.ok) return { ...timing, refusal: response.refusal };
    const page = await verifyHistoryCheckpointPage(response.page, request, pin);
    return {
      ...timing,
      verified: true,
      remaining: page.remaining,
      sequence: page.catalog.sequence,
    };
  }
  const result = await checked(prune, pruneRequest);
  const db = new DatabaseSync(path);
  try {
    const retiredCount = () =>
      db
        .prepare("SELECT count(*) n FROM delivery_decisions WHERE substr(submission,1,1)=X'7B'")
        .get().n;
    const retired = retiredCount();
    if (result.verified) {
      assert.ok(retired > 0 && retired <= 2048);
      assert.equal(result.remaining, count - 1 - retired);
    } else assert.equal(retired, 0);
    assert.ok(lockTimes.length || !result.verified, 'account write-timing observer was inactive');
    let retry;
    if (config.retry) {
      // Same service owner and exact pair. Sign a fresh request after both first calls settle.
      const [next] = await signed('prune-step');
      assert.deepEqual(next.payload, pruneRequest.payload);
      assert.notEqual(next.nonce, pruneRequest.nonce);
      const measured = await time('retry', next);
      const outcome = await checked(measured, next);
      const after = retiredCount();
      if (outcome.verified) {
        if (retired < count - 1) assert.ok(after > retired && after - retired <= 2048);
        else assert.equal(after, retired);
        assert.equal(outcome.remaining, count - 1 - after);
      } else assert.equal(after, retired);
      retry = { ...outcome, retiredBefore: retired, retiredAfter: after };
    }
    send({
      retry,
      node: process.version,
      prune: result,
      latest: latest && (await checked(latest, readRequest)),
      retired,
      lockTimes,
      eventLoopMaxMs: ms(lag.max / 1e6),
      baselineHeapMiB: mib(base.heapUsed),
      sampledPeakHeapMiB: mib(heap),
      baselineRssMiB: mib(base.rss),
      sampledPeakRssMiB: mib(peakRss),
      processHighWaterRssMiB: mib(maxRssKiB * 1024),
    });
  } finally {
    db.close();
  }
} finally {
  core.close();
  owner.close();
  key.fill(0);
  if (lines) {
    lines.close();
    process.stdin.destroy();
  } else process.disconnect();
}
