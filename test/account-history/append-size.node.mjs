// Phase 570, at size, by hand: node --test test/account-history/append-size.node.mjs
// (not in the everyday suite; building each account takes several seconds). A prune over 2,207
// covered uploads while uploads keep landing, the size of the lab account that timed prune out six
// times of six before phase 570. The service's history exchange runs on a connection of its own,
// composed as AccountCore composes it, so the time it holds its write transaction can be read off
// that connection's own statements. Each case prints one JSON line of measurements.
import test from 'node:test';
import assert from 'node:assert/strict';
import { DatabaseSync } from 'node:sqlite';
import { setup } from './service-fixture.mjs';
import { isPrunedDecision } from '../../account-service/prunedDecision.ts';
import { exchangeHistoryCheckpoint } from '../../account-service/historyCheckpoint.ts';
import { createDeliveryVerification } from '../../account-service/deliveryVerification.ts';
import { enableMembershipStore } from '../../account-service/membershipStore.ts';

const COVERED = 2207,
  LATER = 3,
  LIMIT_MS = 10_000;

/** The exchange on its own connection, with each write transaction's statements and times. */
function direct(t, f) {
  const db = new DatabaseSync(f.f.path);
  db.exec('PRAGMA busy_timeout=5000; PRAGMA foreign_keys=ON;');
  enableMembershipStore(db);
  const reuse = createDeliveryVerification({ db, path: f.f.path, signal: () => {} });
  t.after(() => {
    reuse.close();
    db.close();
  });
  const log = [];
  const exec = db.exec.bind(db);
  db.exec = (sql) => {
    const at = performance.now();
    try {
      return exec(sql);
    } finally {
      log.push({ sql, at, end: performance.now() });
    }
  };
  const held = (begin) => {
    const out = [];
    for (let i = 0; i < log.length; i++)
      if (log[i].sql === begin) {
        const end = log.slice(i + 1).find((v) => v.sql === 'COMMIT' || v.sql === 'ROLLBACK');
        out.push({ end: end?.sql, heldMs: end ? +(end.end - log[i].at).toFixed(1) : null });
      }
    return out;
  };
  const issuer = f.authority.owner.exchangeHistoryCheckpoint({
    exchangeHistoryCheckpoint: (_input, issuer) => issuer,
  });
  return {
    run(r, after) {
      log.length = 0;
      let attempt = 0;
      return exchangeHistoryCheckpoint(
        db,
        r,
        after
          ? {
              ...issuer,
              async historyPage(value) {
                const page = await issuer.historyPage(value);
                await after(++attempt);
                return page;
              },
            }
          : issuer,
        () => 1000,
        () => {},
        reuse,
      );
    },
    /** Every write transaction of the last run: how it ended and how long it was held (ms). */
    writes: () => held('BEGIN IMMEDIATE'),
    /** Every read transaction of the last run (the captures each attempt starts with). */
    reads: () => held('BEGIN'),
    /** Between a write transaction rolled back and the next one opening (ms): the proof of what
     * that round found, when it found something. */
    proofs() {
      const out = [];
      for (let i = 1; i < log.length; i++)
        if (log[i].sql === 'ROLLBACK' && log[i - 1].sql === 'BEGIN IMMEDIATE') {
          const next = log.slice(i + 1).find((v) => v.sql.startsWith('BEGIN'));
          if (next?.sql === 'BEGIN IMMEDIATE') out.push(+(next.at - log[i].end).toFixed(1));
        }
      return out;
    },
  };
}

/** COVERED uploads under an admitted snapshot, LATER more under a second one, through the real
 * service; returns the account and its prune request. */
async function account(t) {
  const started = performance.now();
  const f = await setup(t);
  let position = 0,
    previous = null,
    catalog,
    head;
  const upload = (tag) => f.upload(++position, tag);
  const x = direct(t, f);
  const timings = {};
  for (const [name, count] of [
    ['older', COVERED],
    ['newer', LATER],
  ]) {
    for (let i = 0; i < count; i++) head = await upload(name);
    const cp = await f.create(previous, [head]);
    for (const action of ['publish', 'admit']) {
      const r = await f.makeRequest(action, action === 'publish' ? cp : await f.admit(cp));
      const begun = performance.now();
      const page = await f.check(r, await x.run(r));
      timings[`${name} ${action}`] = {
        ms: Math.round(performance.now() - begun),
        writes: x.writes(),
        reads: x.reads(),
      };
      catalog = page.catalog;
    }
    previous = cp;
  }
  const r = await f.makeRequest('prune', { latest: catalog.latest, previous: catalog.previous });
  return {
    f,
    x,
    r,
    upload,
    position: () => position,
    timings,
    buildMs: Math.round(performance.now() - started),
  };
}

test(`prune over ${COVERED} covered uploads, with uploads landing all through it, commits on its first attempt inside 10 s`, async (t) => {
  const a = await account(t);
  // A card every 50 ms while the prune runs, and one more in every attempt after the service has
  // verified it and before it commits. A deadline bounds the steady uploads.
  let running = true,
    steady = 0;
  const pump = (async () => {
    const deadline = performance.now() + 30_000;
    while (running) {
      if (performance.now() > deadline) throw Error('The prune did not end within 30 s');
      await a.upload('steady');
      steady++;
      await new Promise((resolve) => setTimeout(resolve, 50));
    }
  })();
  let attempts = 0;
  const begun = performance.now();
  let result;
  try {
    result = await a.x.run(a.r, async () => {
      attempts++;
      await a.upload('after verifying');
    });
  } finally {
    running = false;
    await pump;
  }
  const ms = Math.round(performance.now() - begun);
  const writes = a.x.writes();
  console.log(
    JSON.stringify({
      case: 'prune with uploads',
      covered: COVERED,
      buildMs: a.buildMs,
      before: a.timings,
      ok: result.ok,
      refusal: result.refusal,
      pruneMs: ms,
      attempts,
      steadyUploads: steady,
      decisionsAfter: a.f.f.rows('delivery_decisions').length,
      writes,
      reads: a.x.reads(),
      proofsMs: a.x.proofs(),
    }),
  );
  assert.equal(result.ok, true, JSON.stringify(result));
  assert.equal(attempts, 1);
  assert(steady > 0, 'uploads landed while the prune ran');
  assert(ms < LIMIT_MS, `${ms} ms`);
  const rows = a.f.f.rows('delivery_decisions');
  assert.equal(rows.filter((v) => isPrunedDecision(v.submission)).length, COVERED);
  assert(rows.length > COVERED + LATER, 'later uploads are kept');
  assert.equal(writes.at(-1).end, 'COMMIT');
});

test(`prune over ${COVERED} covered uploads with nothing landing: the time the write transaction is held`, async (t) => {
  const a = await account(t);
  const begun = performance.now();
  const result = await a.x.run(a.r);
  const ms = Math.round(performance.now() - begun);
  const writes = a.x.writes();
  console.log(
    JSON.stringify({
      case: 'prune alone',
      covered: COVERED,
      buildMs: a.buildMs,
      before: a.timings,
      ok: result.ok,
      pruneMs: ms,
      writes,
      reads: a.x.reads(),
    }),
  );
  assert.equal(result.ok, true, JSON.stringify(result));
  assert.deepEqual(
    writes.map((w) => w.end),
    ['COMMIT'],
  );
  assert(ms < LIMIT_MS, `${ms} ms`);
});
