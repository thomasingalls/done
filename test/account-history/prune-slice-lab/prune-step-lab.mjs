import test from 'node:test';
import assert from 'node:assert/strict';
import { DatabaseSync } from 'node:sqlite';
import { join, resolve } from 'node:path';
import { pathToFileURL } from 'node:url';
import { writeFileSync } from 'node:fs';
import { setTimeout as delay } from 'node:timers/promises';
import { AccountCore } from '../../../account-service/core.ts';
import { randomUUID } from 'node:crypto';
import { client as c } from '../client.mjs';
import { setup } from '../service-fixture.mjs';
import { policy } from '../../account-core/fixtures.mjs';
import { query } from '../../account-service-inbound/oracle.mjs';
import { historyCheckpointHash } from '../../../account-protocol/historyCheckpoint.ts';
import { verifyHistoryCheckpointPage } from '../../../account-protocol/historyExchange.ts';
const old = process.env.PRUNE_LAB_REFERENCE;
const { AccountCore: Released } = await import(
  pathToFileURL(resolve(old, 'account-service/core.ts')).href
);
const unchanged = await import(
  pathToFileURL(resolve(old, 'account-protocol/historyExchange.ts')).href
);
const isolatedTraffic = process.env.PRUNE_LAB_ISOLATED_TRAFFIC === '1';
const sharedReader = process.env.PRUNE_LAB_SHARED_READER === '1';
const stableReaderTurn = process.env.PRUNE_LAB_STABLE_READER_TURN === '1';
const retryBusyReader = process.env.PRUNE_LAB_RETRY_BUSY_READER === '1';
const n = Number(process.env.PRUNE_LAB_ROWS || 250);
test('committed slices against atomic on matched signed SQLite ledgers', async (t) => {
  let time = 0,
    offset = 0;
  const now = () => 1000 + (time ? Math.round(performance.now() - time) : 0) + offset;
  const f = await setup(t, undefined, { now });
  let floor, tip;
  for (let i = 1; i <= n; i++) {
    tip = await f.upload(i, 'generated');
    if (i === n - 1) floor = tip;
    if (i % 5000 === 0)
      writeFileSync(process.env.PRUNE_LAB_OUTPUT + '.progress', JSON.stringify({ seed: i, n }));
  }
  const one = await f.create(null, [floor]),
    two = await f.create(one, [tip]);
  const target = {
    previous: await historyCheckpointHash(one),
    latest: await historyCheckpointHash(two),
  };
  await f.legacy(
    [
      { cp: one, admission: await f.admit(one), hash: target.previous, admitted: true },
      { cp: two, admission: await f.admit(two), hash: target.latest, admitted: true },
    ],
    { sequence: 2, ...target },
  );
  const seed = new DatabaseSync(f.f.path);
  t.after(() => seed.close());
  const output = [];
  for (const traffic of isolatedTraffic ? [true] : [false, true])
    for (const sliced of [false, true]) {
      const path = join(f.authority.dir, 'case-' + traffic + '-' + sliced + '.sqlite');
      seed.prepare('VACUUM INTO ?').run(path);
      const db = new DatabaseSync(path);
      let expired = false,
        armed = false,
        restarted = false,
        lost = false,
        core;
      const fault = process.env.PRUNE_LAB_FAULTS === '1' && sliced && !traffic;
      const options = {
        ...f.options,
        hook(point, op) {
          if (armed && point === 'before-commit' && op === 'history-checkpoint') {
            offset += 65000;
            armed = false;
            expired = true;
          }
        },
      };
      const current = () =>
        sliced ? new AccountCore(path, policy, options) : new Released(path, policy, options);
      core = current();
      const reader = sharedReader ? undefined : new Released(path, policy, f.options);
      const count = () =>
        Number(
          db
            .prepare("SELECT count(*) n FROM delivery_decisions WHERE substr(submission,1,1)=X'7B'")
            .get().n,
        );
      const request = (a, p) => f.makeRequest(a, p, { expiresAt: now() + 30000 });
      const call = (owner, r) => f.authority.owner.exchangeHistoryCheckpoint(owner, r);
      const progress = [],
        keys = [],
        prefixes = [];
      let cursor = n,
        pumping = false;
      let pump, inFlight;
      let pauseWriter = false;
      const readerRetries = [];
      const started = performance.now();
      time = started;
      offset = 0;
      try {
        // First measured request has no remembered mutation evidence.
        let pending = true,
          finalSeen = false;
        let firstUsefulMs,
          readerProbeMs = 0,
          terminalRefusal;

        while (pending) {
          assert.ok(progress.length < 200, 'turns must advance or explain a refusal');
          const r = await request(sliced ? 'prune-step' : 'prune', target);
          const before = count(),
            start = performance.now();
          if (traffic && !pumping) {
            pumping = true;
            pump = (async () => {
              while (pumping) {
                const intended = performance.now() + 50;
                await delay(50);
                if (!pumping) break;
                if (pauseWriter) continue;
                let update;
                f.doc.once('update', (bytes) => {
                  update = bytes;
                });
                f.doc.transact(() => {
                  const loc = { date: '2026-11-30', section: 'done' },
                    id = randomUUID(),
                    day = c.ensureDay(f.doc, 'generated', loc.date);
                  const item = c.newCard('Generated arrival ' + (cursor + 1), f.p.principalId, {
                    id,
                    createdAt: '2026-11-30T12:00:00Z',
                  });
                  c.registerCard(f.doc, id, item, loc);
                  c.collectionOf(day, loc.section).push([id]);
                });
                assert.ok(update?.length);
                const w = f.make(++cursor, 'card-' + cursor, { updates: [update] });
                inFlight = f.authority.owner.decideSubmission(core, {
                  workspaceId: f.workspace,
                  bytes: w.bytes,
                });
                const result = await inFlight;
                assert.equal(result.kind, 'decision');
                assert.equal(JSON.parse(Buffer.from(result.bytes).toString())[2], 'accepted');
                keys.push(Math.round(performance.now() - intended));
              }
            })();
            // Surface failed assertions rather than losing them as rejected background promises.
            pump.catch(() => {});
          }
          armed = fault && !expired && before > 0;
          const result = await call(core, r);
          const duration = Math.round(performance.now() - start),
            after = count();
          if (
            armed === false &&
            fault &&
            !result.ok &&
            after === before &&
            expired &&
            !progress.some((p) => p.expired)
          ) {
            assert.equal(result.page, undefined);
            progress.push({ duration, before, after, expired: true });
            continue;
          }
          if (!result.ok) {
            assert.equal(after, before);
            progress.push({ duration, before, after, refusal: result.refusal });
            if (progress.filter((p) => p.refusal).length >= 3) {
              terminalRefusal = result.refusal;
              break;
            }
            await delay(100);
            continue;
          }
          assert.ok(after >= before);
          writeFileSync(
            process.env.PRUNE_LAB_OUTPUT + '.progress',
            JSON.stringify({ n, sliced, traffic, before, after, duration }),
          );
          const page = await (
            sliced ? verifyHistoryCheckpointPage : unchanged.verifyHistoryCheckpointPage
          )(result.page, r, f.authority.pin);
          if (after > before && firstUsefulMs === undefined)
            firstUsefulMs = Math.round(performance.now() - started);
          pending = sliced && page.remaining > 0;
          assert.equal(pending, after < n - 1);
          progress.push({ duration, before, after, remaining: page.remaining ?? 0 });
          if (!isolatedTraffic) {
            const checking = performance.now();
            const observe = async () => {
              const checkpoint = await request('read', 'latest');
              const cp = await call(reader ?? core, checkpoint);
              if (!cp.ok && cp.refusal === 'state-changed') return 'checkpoint';
              assert.equal(cp.ok, true, JSON.stringify(cp));
              const legacy = await unchanged.verifyHistoryCheckpointPage(
                cp.page,
                checkpoint,
                f.authority.pin,
              );
              assert.equal(await historyCheckpointHash(legacy.checkpoint), target.latest);
              for (const [position, expected] of [
                [0, 'unavailable'],
                [after, 'decision'],
              ]) {
                const q = query(f, position, 1);
                const read = await f.authority.owner.readInbound(reader ?? core, q);
                if (read.kind === 'unknown' && read.reason === 'state-changed')
                  return 'position-' + position;
                if (expected === 'unavailable')
                  assert.deepEqual(read, { kind: 'unknown', reason: 'unavailable' });
                else assert.equal(read.kind, 'decision', JSON.stringify(read));
              }
              return null;
            };
            if (stableReaderTurn && traffic) {
              pauseWriter = true;
              await inFlight;
            }
            const busy = await observe();
            if (busy && retryBusyReader && traffic) {
              // An old service core uses a second SQLite connection. Give its retry a stable
              // read turn if concurrent uploads prevented its first transaction from committing.
              // The next slice is still withheld until all three ordinary reads really pass.
              readerRetries.push({ prefix: after, read: busy });
              pauseWriter = true;
              try {
                await inFlight;
                assert.equal(await observe(), null);
              } finally {
                pauseWriter = false;
              }
            } else assert.equal(busy, null);
            if (stableReaderTurn) pauseWriter = false;
            readerProbeMs += performance.now() - checking;
            prefixes.push(after);
          }
          if (fault && !restarted && pending) {
            core.close();
            core = current();
            restarted = true;
          }
          if (fault && !pending && !lost) {
            lost = true;
            pending = true;
          }
          if (pending) await delay(isolatedTraffic ? 1000 : 100);
          else finalSeen = true;
        }
        pumping = false;
        if (pump) await pump;
        const totalMs = Math.round(performance.now() - started);
        if (!terminalRefusal) {
          assert.equal(count(), n - 1);
          assert.equal(finalSeen, true);
        }
        const entry = {
          n,
          sliced,
          traffic,
          isolatedTraffic,
          cardWaitMs: keys,
          firstUsefulMs,
          totalMs,
          readerProbeMs: Math.round(readerProbeMs),
          terminalRefusal,
          progress,
          prefixes,
          ...(sharedReader ? { sharedReader } : {}),
          ...(stableReaderTurn ? { stableReaderTurn } : {}),
          ...(retryBusyReader ? { readerRetries } : {}),
          cards: keys.length,
          maxCardWaitMs: Math.max(0, ...keys),
          peakProcessRssKiB: process.resourceUsage().maxRSS,
          expired,
          restarted,
          lost,
        };
        output.push(entry);
        writeFileSync(process.env.PRUNE_LAB_OUTPUT, JSON.stringify(output, null, 2));
      } finally {
        pumping = false;
        if (pump) await pump;
        db.close();
        reader?.close();
        core.close();
        time = 0;
        offset = 0;
      }
    }
});
