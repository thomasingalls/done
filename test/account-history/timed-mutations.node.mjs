// Opt-in disposable SQLite and scoped HTTP measurement; no service instrumentation or request log.
import test from 'node:test';
import { randomUUID } from 'node:crypto';
import { client as c } from './client.mjs';
import assert from 'node:assert/strict';
import { setTimeout as wait } from 'node:timers/promises';
import { setup } from './service-fixture.mjs';
import { historyHttp } from './http-fixture.mjs';
import { isPrunedDecision } from '../../account-service/prunedDecision.ts';
import { historyCheckpointHash } from '../../account-protocol/historyCheckpoint.ts';
const profile =
  process.env.HISTORY_TIMING_PROFILE === '1' ? await import('./mutation-stage-profile.mjs') : undefined;
const size = Number(process.env.HISTORY_TIMING_ROWS);
const traffic = process.env.HISTORY_TIMING_TRAFFIC === '1';
const selected = process.env.HISTORY_TIMING_ACTION;
if (selected && !['publish','admit','prune'].includes(selected)) throw Error('Unknown action');
test('time signed history mutations through the scoped HTTP route', { skip: !size }, async (t) => {
  const origin = performance.now();
  const now = () => 1000 + Math.floor(performance.now() - origin);
  const f = await setup(t, undefined, { now });
  const request = (action, payload) =>
    f.makeRequest(action, payload, { expiresAt: now() + 30_000 });
  let position = 0,
    head;
  const upload = async (card = false) => {
    let update;
    if (card) {
      const id = randomUUID(),
        location = { date: '2026-11-30', section: 'done' };
      f.doc.once('update', (bytes) => {
        update = bytes;
      });
      f.doc.transact(() => {
        const day = c.ensureDay(f.doc, 'generated', location.date);
        const item = c.newCard('Generated arrival ' + (position + 1), f.p.principalId, {
          id,
          createdAt: '2026-11-30T12:00:00Z',
        });
        c.registerCard(f.doc, id, item, location);
        c.collectionOf(day, location.section).push([id]);
      });
      assert.ok(update?.length);
    }
    head = await f.upload(++position, 'generated', update);
  };
  for (let i = 1; i < size; i++) await upload();
  const old = await f.create(null, [head]);
  let firstPublishMs;
  // Prerequisite for a full-depth prune. The predecessor is issued before measuring the next pair.
  for (const [action, payload] of [
    ['publish', old],
    ['admit', await f.admit(old)],
  ]) {
    const r = await request(action, payload);
    const start = performance.now();
    assert.equal((await f.exchange(r)).ok, true, 'predecessor ' + action);
    if (action === 'publish') firstPublishMs = Math.round(performance.now() - start);
  }
  await upload();
  const next = await f.create(old, [head]),
    latest = await historyCheckpointHash(next),
    previous = await historyCheckpointHash(old);
  // Pinned browser-side access checks must use the same advancing clock as the fixture service.
  t.mock.method(Date, 'now', now);
  const network = await historyHttp(t, f);
  const send = network.connect(f.membership, f.credential, f.signer);
  await send(await request('read', 'catalog'));
  for (const [action, payload] of [
    ['publish', next],
    ['admit', await f.admit(next)],
    ['prune', { latest, previous }],
  ]) {
    if (selected && selected !== action) {
      // A fresh independent store per action keeps the measured starting position exact.
      const ready = await f.exchange(await request(action, payload));
      assert.equal(ready.ok,true,'quiet setup for '+selected);
      continue;
    }
    const coldPrune =
      profile && selected === 'prune' && traffic
        ? (await import('./cold-prune-timing.mjs')).captureColdPrune(f, request, size)
        : undefined;
    const r = await request(action, payload),
      began = performance.now(),
      startPosition = position;
    // Observe completion of this invocation even if HTTP closes first. Never inspect request bodies.
    let completion, stages;
    const original = f.f.core.exchangeHistoryCheckpoint;
    f.f.core.exchangeHistoryCheckpoint = function (...args) {
      const finish = profile?.measureNextMutation();
      completion = original.apply(this, args);
      if (finish) {
        completion = completion.finally(() => {
          stages = finish();
        });
      }
      return completion;
    };
    let done = false,
      offered = 0,
      accepted = 0;
    const pump = (async () => {
      if (!traffic) return;
      while (!done) {
        await wait(Math.max(0, began + (offered + 1) * 50 - performance.now()));
        if (done) break;
        offered++;
        await upload(true);
        accepted++;
      }
    })();
    let reply = 'received',
      responseMs,
      completed,
      commitMs;
    try {
      try {
        await send(r);
      } catch (e) {
        reply = e.code ?? e.reason ?? e.name;
      }
      responseMs = Math.round(performance.now() - began);
      assert.ok(completion, 'request reached the core');
      completed = await completion;
      commitMs = Math.round(performance.now() - began);
    } finally {
      done = true;
      await pump;
      delete f.f.core.exchangeHistoryCheckpoint;
    }
    let catalog,
      reconciliation = 'signed HTTP read';
    try {
      catalog = (await send(await request('read', 'catalog'))).catalog;
    } catch (e) {
      reconciliation = 'HTTP ' + (e.code ?? e.name) + '; fresh signed domain read';
      const fresh = await request('read', 'catalog');
      catalog = (await f.check(fresh, await f.exchange(fresh))).catalog;
    }
    const authoritative =
      action === 'publish'
        ? catalog.pending === latest
        : action === 'admit'
          ? catalog.latest === latest
          : f.f.rows('delivery_decisions').filter((row) => isPrunedDecision(row.submission))
              .length ===
            size - 1;
    console.log(
      JSON.stringify({
        action,
        ...(stages && { stagesMs: stages, firstPublishMs }),
        traffic,
        startPosition,
        offered,
        accepted,
        reply,
        responseMs,
        finishedByMs: commitMs,
        outcome: completed.ok ? 'committed' : completed.refusal,
        authoritative,
        reconciliation,
      }),
    );
    assert.equal(authoritative, completed.ok, 'durable result agrees after HTTP');
    if (coldPrune) t.diagnostic('coldPrune ' + JSON.stringify(await coldPrune(payload)));
    if (selected) break;
    if (!completed.ok && action !== 'prune') {
      // Prepare the next independent operation without contention. This is setup, not a timed result.
      const setup = await f.exchange(await request(action, payload));
      assert.equal(setup.ok, true, 'quiet prerequisite ' + action);
    }
  }
});
