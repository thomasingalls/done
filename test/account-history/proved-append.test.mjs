// Phase 570: publish, admit, discard and prune commit across uploads that land after the service
// captured the account, but only across an append it has proved (`appendView` and the round loop
// in account-service/historyCheckpoint.ts). Everything runs the real in-process service and the
// signed protocol. An upload "during" an exchange lands once the service has verified that attempt
// and signed its reply, and before its write transaction: `during` awaits it inside the reply
// signer, the last step of each attempt, as the plan review's probes did. Before phase 570 any such
// upload started the attempt over, and after four attempts the service answered `state-changed`.
import test from 'node:test';
import assert from 'node:assert/strict';
import { DatabaseSync } from 'node:sqlite';
import { setup } from './service-fixture.mjs';
import { devices } from './devices-fixture.mjs';
import { client as c } from './client.mjs';
import { mutate } from '../account-successor/service-fixtures.mjs';
import { isPrunedDecision } from '../../account-service/prunedDecision.ts';
import { exchangeHistoryCheckpoint } from '../../account-service/historyCheckpoint.ts';
import { createDeliveryVerification } from '../../account-service/deliveryVerification.ts';
import { enableMembershipStore } from '../../account-service/membershipStore.ts';
import { AuthorizationRefused } from '../../account-service/authorization.ts';
import { snapshot, verifyCurrentWorkspaceAuthority } from '../../account-service/delivery.ts';
import { decodePositionResponse } from '../../account-protocol/positionDecision.ts';

/** Awaits `fn(call)` in every attempt of every history exchange through `core`, once the service
 * has signed that attempt's reply and before its write transaction. `call` names the action and
 * counts its attempts. */
function during(core, fn) {
  const original = core.exchangeHistoryCheckpoint,
    calls = [];
  core.exchangeHistoryCheckpoint = function (input, issuer) {
    const call = { action: input?.action, attempts: 0 };
    calls.push(call);
    return original.call(this, input, {
      ...issuer,
      async historyPage(value) {
        const page = await issuer.historyPage(value);
        call.attempts++;
        await fn(call);
        return page;
      },
    });
  };
  return calls;
}
const attempts = (calls) => calls.map((v) => [v.action, v.attempts]);
const records = (f) => f.f.rows('history_checkpoint_records');
const catalogRows = (f) => f.f.rows('history_checkpoint_catalog');
const decisions = (f) => f.f.rows('delivery_decisions');
const compacted = (f) =>
  decisions(f)
    .filter((v) => isPrunedDecision(v.submission))
    .map((v) => v.position);
const witness = (f) =>
  f.f.rows('promotions').find((v) => v.workspace_id === f.workspace && v.state !== 'cancelled')
    .delivery_witness;
const setWitness = (f, value) =>
  mutate(f, (db) =>
    db
      .prepare('UPDATE promotions SET delivery_witness=? WHERE workspace_id=?')
      .run(value, f.workspace),
  );
const stored = (f) =>
  JSON.stringify({
    records: records(f),
    catalog: catalogRows(f),
    discards: f.f.rows('history_checkpoint_discards'),
    decisions: decisions(f).map((v) => [v.ordinal, Buffer.from(v.submission).toString('hex')]),
  });

/** Two admitted snapshots, cut at positions 1 and 2; a prune converts position 1 only. */
async function prunable(f) {
  let previous = null,
    catalog;
  for (let n = 1; n <= 2; n++) {
    const head = await f.upload(n, 'prune ' + n);
    const cp = await f.create(previous, [head]);
    const publish = await f.makeRequest('publish', cp);
    await f.check(publish, await f.exchange(publish));
    const admit = await f.makeRequest('admit', await f.admit(cp));
    catalog = (await f.check(admit, await f.exchange(admit))).catalog;
    previous = cp;
  }
  return f.makeRequest('prune', { latest: catalog.latest, previous: catalog.previous });
}
/** Each action's request against an account with `next - 1` accepted uploads, and what its commit
 * leaves behind. */
const prepare = {
  async publish(f) {
    const cp = await f.create(null, [await f.upload(1, 'first')]);
    return {
      r: await f.makeRequest('publish', cp),
      next: 2,
      done: async () => {
        const hash = await c.historyCheckpointHash(cp);
        assert.deepEqual(
          records(f).map((v) => [v.hash, v.admission]),
          [[hash, null]],
        );
        assert.equal(JSON.parse(catalogRows(f)[0].value).pending, hash);
      },
    };
  },
  async admit(f) {
    const cp = await f.create(null, [await f.upload(1, 'first')]);
    const publish = await f.makeRequest('publish', cp);
    await f.check(publish, await f.exchange(publish));
    return {
      r: await f.makeRequest('admit', await f.admit(cp)),
      next: 2,
      done: async () => {
        const catalog = JSON.parse(catalogRows(f)[0].value);
        assert.equal(catalog.latest, await c.historyCheckpointHash(cp));
        assert.equal(catalog.sequence, 1);
        assert(records(f)[0].admission);
      },
    };
  },
  async discard(f) {
    const cp = await f.create(null, [await f.upload(1, 'first')]);
    const publish = await f.makeRequest('publish', cp);
    await f.check(publish, await f.exchange(publish));
    return {
      r: await f.makeRequest('discard', await c.historyCheckpointHash(cp)),
      next: 2,
      done: async () => {
        assert.equal(records(f).length, 0);
        assert.equal(f.f.rows('history_checkpoint_discards').length, 1);
      },
    };
  },
  async prune(f) {
    return {
      r: await prunable(f),
      next: 3,
      done: async () => assert.deepEqual(compacted(f), [1]),
    };
  },
};
const ACTIONS = Object.keys(prepare);

for (const action of ACTIONS)
  test(`an ordinary upload landing during ${action} is proved, and ${action} commits on its first attempt`, async (t) => {
    const f = await setup(t);
    const { r, next, done } = await prepare[action](f);
    const calls = during(f.f.core, async (call) => {
      if (call.action === action && call.attempts === 1) await f.upload(next, 'during');
    });
    const page = await f.check(r, await f.exchange(r));
    // Before phase 570 this attempt started over: [[action, 2]].
    assert.deepEqual(attempts(calls), [[action, 1]]);
    assert.equal(decisions(f).length, next, 'the upload landed');
    await done();
    // The signed reply carries each publisher's tip as this attempt verified it, before the upload;
    // the released device's own check of a reply's heads accepts it.
    assert.deepEqual(
      page.heads.map((h) => h.position),
      [next - 1],
    );
    c.verifyHistoryHeads(page.heads, f.membership);
  });

for (const action of ACTIONS)
  test(`uploads landing during every attempt of ${action}: it commits on its first (before phase 570, state-changed after four)`, async (t) => {
    const f = await setup(t);
    const { r, next, done } = await prepare[action](f);
    let position = next;
    const calls = during(f.f.core, async (call) => {
      if (call.action === action) await f.upload(position++, 'every attempt');
    });
    await f.check(r, await f.exchange(r));
    assert.deepEqual(attempts(calls), [[action, 1]]);
    await done();
  });

for (const action of ACTIONS)
  test(`a ledger witness that disappears during ${action}, with no upload, is refused: nothing is stored or converted`, async (t) => {
    const f = await setup(t);
    const { r } = await prepare[action](f);
    const before = stored(f);
    during(f.f.core, async (call) => {
      if (call.action === action && call.attempts === 1) setWitness(f, null);
    });
    assert.deepEqual(await f.exchange(r), { ok: false, refusal: 'ledger-integrity' });
    assert.equal(stored(f), before);
  });

for (const action of ACTIONS)
  test(`a valid upload during ${action} whose witness then disappears is refused: nothing is stored or converted`, async (t) => {
    const f = await setup(t);
    const { r, next } = await prepare[action](f);
    let before;
    during(f.f.core, async (call) => {
      if (call.action !== action || call.attempts !== 1) return;
      await f.upload(next, 'during');
      before = stored(f);
      setWitness(f, null);
    });
    assert.deepEqual(await f.exchange(r), { ok: false, refusal: 'ledger-integrity' });
    assert.equal(stored(f), before);
    assert.equal(decisions(f).length, next);
  });

/** A witness the service's own acceptance key signs, over `value`. */
async function signedWitness(f, value) {
  const issuer = f.authority.owner.exchangeHistoryCheckpoint({
    exchangeHistoryCheckpoint: (_input, issuer) => issuer,
  });
  const db = new DatabaseSync(f.f.path);
  try {
    const s = snapshot(db, f.workspace);
    const auth = await verifyCurrentWorkspaceAuthority(s, issuer);
    return JSON.stringify(
      issuer.witness(
        auth.seal,
        s.promotion.request_digest,
        auth.a.acceptanceKey,
        auth.scope,
        value,
      ),
    );
  } finally {
    db.close();
  }
}
const mismatches = {
  // The witness from before the upload: one event short.
  stale: async (_f, _next, old) => old,
  // Another account's witness with the right count: signed under another scope and key.
  foreign: async (_f, next, _old, t) => {
    const g = await setup(t);
    for (let n = 1; n <= next; n++) await g.upload(n, 'foreign ' + n);
    return witness(g);
  },
  'wrong count': async (f) => {
    const w = JSON.parse(witness(f));
    return JSON.stringify({ ...w, events: w.events + 1 });
  },
  // Signed by the service's key, with the right count, over another chain hash.
  'wrong commitment': async (f) => {
    const w = JSON.parse(witness(f));
    // The control: re-signing the real value reproduces the stored witness exactly.
    assert.equal(await signedWitness(f, { events: w.events, hash: w.hash }), witness(f));
    return signedWitness(f, { events: w.events, hash: 'ab'.repeat(32) });
  },
};
for (const action of ['publish', 'prune'])
  for (const [name, make] of Object.entries(mismatches))
    test(`a valid upload during ${action} under a ${name} witness is refused: nothing is stored or converted`, async (t) => {
      const f = await setup(t);
      const { r, next } = await prepare[action](f);
      let before;
      during(f.f.core, async (call) => {
        if (call.action !== action || call.attempts !== 1) return;
        const old = witness(f);
        await f.upload(next, 'during');
        before = stored(f);
        const replacement = await make(f, next, old, t);
        assert.notEqual(replacement, witness(f));
        setWitness(f, replacement);
      });
      assert.deepEqual(await f.exchange(r), { ok: false, refusal: 'ledger-integrity' });
      assert.equal(stored(f), before);
    });

test('a refusal decision appended during publish is proved with the ledger: the ordinal advances, the accepted position does not, and publish commits on its first attempt', async (t) => {
  const f = await setup(t);
  const { r, done } = await prepare.publish(f);
  const calls = during(f.f.core, async (call) => {
    if (call.action !== 'publish' || call.attempts !== 1) return;
    const refused = await f.call(f.make(2, 'wrong generation', { gen: 2 }));
    assert.equal(decodePositionResponse(refused.bytes).kind, 'refused');
  });
  const page = await f.check(r, await f.exchange(r));
  assert.deepEqual(attempts(calls), [['publish', 1]]);
  assert.deepEqual(
    decisions(f).map((v) => [v.ordinal, v.position, v.kind]),
    [
      [1, 1, 'accepted'],
      [2, 2, 'refused'],
    ],
  );
  assert.deepEqual(
    page.heads.map((h) => h.position),
    [1],
  );
  await done();
});

test('an upload during publish that answers a refusal from before the capture is proved with that refusal’s issue: publish commits on its first attempt', async (t) => {
  const f = await setup(t);
  const head = await f.upload(1, 'first');
  const refused = decodePositionResponse((await f.call(f.make(2, 'wrong', { gen: 2 }))).bytes);
  assert.equal(refused.kind, 'refused');
  const r = await f.makeRequest('publish', await f.create(null, [head]));
  const calls = during(f.f.core, async (call) => {
    if (call.action !== 'publish' || call.attempts !== 1) return;
    const retry = await f.call(f.make(2, 'retry', { parent: refused.refusal }));
    assert.equal(decodePositionResponse(retry.bytes).kind, 'accepted');
  });
  await f.check(r, await f.exchange(r));
  // The proof must start from the verified census's issued refusals, not from nothing.
  assert.deepEqual(attempts(calls), [['publish', 1]]);
  assert.deepEqual(
    decisions(f).map((v) => [v.ordinal, v.position, v.kind]),
    [
      [1, 1, 'accepted'],
      [2, 2, 'refused'],
      [3, 2, 'accepted'],
    ],
  );
});

test('an earlier row changed during publish, beside a valid upload, is never committed against: the attempt starts over and is refused', async (t) => {
  const f = await setup(t);
  const { r, next } = await prepare.publish(f);
  let before;
  const calls = during(f.f.core, async (call) => {
    if (call.action !== 'publish' || call.attempts !== 1) return;
    await f.upload(next, 'during');
    mutate(f, (db) => db.exec("UPDATE delivery_decisions SET submission=X'00' WHERE ordinal=1"));
    before = stored(f);
  });
  assert.deepEqual(await f.exchange(r), { ok: false, refusal: 'ledger-integrity' });
  assert.equal(stored(f), before);
  assert.equal(records(f).length, 0);
  assert.deepEqual(attempts(calls), [['publish', 1]]);
});

test('a competing prune that rewrites an earlier row in place during prune, beside a valid upload: this prune starts over and converts nothing more', async (t) => {
  const f = await setup(t);
  const r = await prunable(f);
  const competing = await f.makeRequest('prune', r.payload);
  let first = null,
    afterCompeting;
  const calls = during(f.f.core, async (call) => {
    if (call.action !== 'prune' || first) return;
    first = call;
    await f.upload(3, 'during');
    await f.check(competing, await f.exchange(competing));
    afterCompeting = stored(f);
    assert.deepEqual(compacted(f), [1]);
  });
  await f.check(r, await f.exchange(r));
  // The first prune saw its earlier row rewritten and started over; its second attempt verified
  // the rewritten ledger and found nothing more to convert.
  assert.deepEqual(attempts(calls), [
    ['prune', 2],
    ['prune', 1],
  ]);
  assert.equal(stored(f), afterCompeting);
});

test('another publish landing during publish, beside a valid upload, is not overwritten: this publish starts over and is refused as busy (phase 570, at review)', async (t) => {
  const f = await setup(t);
  const head = await f.upload(1, 'first');
  const mine = await f.create(null, [head]),
    other = await f.create(null, [head]);
  const otherHash = await c.historyCheckpointHash(other);
  // Two proposals for the same cut are different snapshots; otherwise this case proves nothing.
  assert.notEqual(await c.historyCheckpointHash(mine), otherHash);
  const r = await f.makeRequest('publish', mine);
  const competing = await f.makeRequest('publish', other);
  let first = null,
    afterCompeting;
  during(f.f.core, async (call) => {
    if (call.action !== 'publish' || first) return;
    first = call;
    await f.upload(2, 'during');
    await f.check(competing, await f.exchange(competing));
    afterCompeting = stored(f);
  });
  // The upload is a proved append, but the catalog and the retained records are not what this
  // publish was decided on. It must not commit its own pending snapshot over the other one.
  assert.deepEqual(await f.exchange(r), { ok: false, refusal: 'checkpoint-busy' });
  assert.equal(stored(f), afterCompeting);
  assert.deepEqual(
    records(f).map((v) => [v.hash, v.admission]),
    [[otherHash, null]],
  );
  assert.equal(JSON.parse(catalogRows(f)[0].value).pending, otherHash);
  assert.equal(first.attempts, 1, 'the first attempt was verified, then started over');
});

test('a discard of the pending snapshot landing during its admit, beside a valid upload: the admit starts over and admits nothing (phase 570, at review)', async (t) => {
  const f = await setup(t);
  const cp = await f.create(null, [await f.upload(1, 'first')]);
  const publish = await f.makeRequest('publish', cp);
  await f.check(publish, await f.exchange(publish));
  const r = await f.makeRequest('admit', await f.admit(cp));
  const competing = await f.makeRequest('discard', await c.historyCheckpointHash(cp));
  let first = null,
    afterCompeting;
  const calls = during(f.f.core, async (call) => {
    if (call.action !== 'admit' || first) return;
    first = call;
    await f.upload(2, 'during');
    await f.check(competing, await f.exchange(competing));
    afterCompeting = stored(f);
  });
  const answer = await f.exchange(r);
  // Committing the admission would leave the catalog naming a snapshot whose record is gone.
  assert.equal(answer.ok, false);
  assert.equal(stored(f), afterCompeting);
  assert.equal(records(f).length, 0);
  assert.equal(JSON.parse(catalogRows(f)[0].value).sequence, 0);
  assert.equal(first.attempts, 1, 'the first attempt was verified, then started over');
  assert.equal(calls.filter((v) => v.action === 'admit').length, 1);
});

test('a joined publisher’s first upload during publish is a new stream, not an append: publish starts over once, then commits', async (t) => {
  const f = await devices(t, 2);
  await f.upload(2);
  const [A, B] = f.devices;
  const replies = [];
  A.afterSend((request, reply) => {
    if (request.action === 'publish') replies.push(reply);
  });
  const calls = during(f.x.f.core, async (call) => {
    if (call.action === 'publish' && call.attempts === 1) await f.upload(1, f.roles[1]);
  });
  assert.equal((await A.run('create')).pending, 'waiting');
  assert.deepEqual(
    attempts(calls).filter(([action]) => action === 'publish'),
    [['publish', 2]],
  );
  // The second attempt verified B's new stream: its reply names B's first position.
  const heads = Object.fromEntries(replies[0].page.heads.map((h) => [h.credentialId, h.position]));
  assert.deepEqual(heads, { [A.id]: 2, [B.id]: 1 });
  assert.equal((await B.run('verify')).sequence, 1);
});

test('uploads by both devices during publish, on the original stream and a joined one, are proved together: publish commits on its first attempt', async (t) => {
  const f = await devices(t, 2);
  await f.upload(2);
  // B's stream exists before the publish; its next upload is an append, not a new stream.
  await f.upload(1, f.roles[1]);
  const [A, B] = f.devices;
  const replies = [];
  A.afterSend((request, reply) => {
    if (request.action === 'publish') replies.push(reply);
  });
  const calls = during(f.x.f.core, async (call) => {
    if (call.action !== 'publish' || call.attempts !== 1) return;
    await f.upload(1, f.roles[0]);
    await f.upload(2, f.roles[1]);
  });
  assert.equal((await A.run('create')).pending, 'waiting');
  assert.deepEqual(
    attempts(calls).filter(([action]) => action === 'publish'),
    [['publish', 1]],
  );
  // The reply names both tips as verified, before the two uploads.
  const heads = Object.fromEntries(replies[0].page.heads.map((h) => [h.credentialId, h.position]));
  assert.deepEqual(heads, { [A.id]: 2, [B.id]: 1 });
  assert.deepEqual(
    f.positions().map((p) => p.position),
    [3, 3],
  );
  assert.equal((await B.run('verify')).sequence, 1);
});

test('a membership change during publish, beside a valid upload, is refused as before: nothing is stored', async (t) => {
  const f = await setup(t);
  const { r, next } = await prepare.publish(f);
  const before = stored(f);
  during(f.f.core, async (call) => {
    if (call.action !== 'publish' || call.attempts !== 1) return;
    await f.upload(next, 'during');
    await f.advance();
  });
  assert.deepEqual(await f.exchange(r), { ok: false, refusal: 'unavailable' });
  assert.equal(records(f).length, 0);
  assert.equal(JSON.stringify(catalogRows(f)), JSON.stringify(JSON.parse(before).catalog));
});

test('a grant lost at commit, beside a valid upload, refuses publish as before: nothing is stored', async (t) => {
  const f = await setup(t);
  const { r, next } = await prepare.publish(f);
  let checked = 0;
  during(f.f.core, async (call) => {
    if (call.action === 'publish' && call.attempts === 1) await f.upload(next, 'during');
  });
  await assert.rejects(
    f.exchange(r, () => () => {
      checked++;
      throw new AuthorizationRefused('sign-in-required');
    }),
    (e) => e instanceof AuthorizationRefused,
  );
  assert.equal(checked, 1);
  assert.equal(records(f).length, 0);
  assert.equal(catalogRows(f).length, 0);
});

// Reads keep today's exact comparison: an upload starts the read over, and its reply names the
// upload's position.
test('reads are unchanged: an upload landing during a read of the latest snapshot or the catalog starts the read over', async (t) => {
  const f = await setup(t);
  const r = await prunable(f);
  void r;
  let position = 3;
  const calls = during(f.f.core, async (call) => {
    if (call.action === 'read' && call.attempts === 1) await f.upload(position++, 'during read');
  });
  for (const payload of ['latest', 'pending', 'previous', 'catalog']) {
    const read = await f.makeRequest('read', payload);
    const page = await f.check(read, await f.exchange(read));
    assert.deepEqual(
      page.heads.map((h) => h.position),
      [position - 1],
      payload,
    );
  }
  assert.deepEqual(attempts(calls), [
    ['read', 2],
    ['read', 2],
    ['read', 2],
    ['read', 2],
  ]);
});

test('reads are unchanged on a freshly started service too: an upload landing during a read of the latest snapshot starts it over', async (t) => {
  const f = await setup(t);
  await prunable(f);
  // A new owner has no verified tips, so the read captures and verifies every row.
  f.f.restart();
  f.authority.restart();
  const calls = during(f.f.core, async (call) => {
    if (call.action === 'read' && call.attempts === 1) await f.upload(3, 'during read');
  });
  const read = await f.makeRequest('read', 'latest');
  const page = await f.check(read, await f.exchange(read));
  assert.deepEqual(attempts(calls), [['read', 2]]);
  assert.deepEqual(
    page.heads.map((h) => h.position),
    [3],
  );
});

test('reads are unchanged: an upload landing during a source read starts it over', async (t) => {
  const f = await devices(t, 3);
  await f.upload(1);
  const [A] = f.devices;
  const head = f.x.certification.head;
  const calls = during(f.x.f.core, async (call) => {
    if (call.action === 'source' && call.attempts === 1) await f.upload(1);
  });
  const reply = await A.request('source', head);
  assert.equal(reply.ok, true, JSON.stringify(reply));
  assert(reply.page.source, 'the account has a source to read');
  assert.deepEqual(attempts(calls), [['source', 2]]);
  assert.equal(reply.page.heads.find((h) => h.credentialId === A.id).position, 2);
});

/**
 * The service's history exchange composed as AccountCore composes it, on a connection of its own
 * whose transaction statements are recorded with their times (ms). `onExec(sql, log)` runs after
 * each statement.
 */
function direct(t, f, options = {}) {
  const db = new DatabaseSync(f.f.path);
  db.exec('PRAGMA busy_timeout=5000; PRAGMA foreign_keys=ON;');
  enableMembershipStore(db);
  const reuse = createDeliveryVerification({ db, path: f.f.path, signal: () => {} });
  t.after(() => {
    reuse.close();
    db.close();
  });
  const log = [];
  let attempts = 0;
  const exec = db.exec.bind(db);
  db.exec = (sql) => {
    const at = performance.now();
    try {
      return exec(sql);
    } finally {
      log.push({ sql, at, end: performance.now() });
      options.onExec?.(sql, log);
    }
  };
  const issuer = f.authority.owner.exchangeHistoryCheckpoint(
    { exchangeHistoryCheckpoint: (_input, issuer) => issuer },
    undefined,
    options.authorize,
  );
  return {
    db,
    log,
    /** `after(attempt)` is awaited once the service has signed that attempt's reply. */
    run: (r, after) => {
      attempts = 0;
      return exchangeHistoryCheckpoint(
        db,
        r,
        {
          ...issuer,
          async historyPage(value) {
            const page = await issuer.historyPage(value);
            await after?.(++attempts);
            return page;
          },
        },
        options.now ?? (() => 1000),
        options.hook ?? (() => {}),
        reuse,
      );
    },
    /** How many attempts of the last run reached the signed reply. */
    attempts: () => attempts,
    /** Write transactions: how many were opened, and how they ended. */
    writes: () => {
      const out = [];
      for (let i = 0; i < log.length; i++)
        if (log[i].sql === 'BEGIN IMMEDIATE') {
          const end = log.slice(i + 1).find((v) => v.sql === 'COMMIT' || v.sql === 'ROLLBACK');
          out.push({ end: end?.sql, held: end ? end.end - log[i].at : null });
        }
      return out;
    },
  };
}
/** A round that rolled back its write transaction. When it found new rows, the next asynchronous
 * step is their proof; the cases below arrange that it did. */
const roundEnded = (sql, log) => sql === 'ROLLBACK' && log.at(-2)?.sql === 'BEGIN IMMEDIATE';
/** Runs `fn` once, inside the next signature check: the proof that follows a rolled-back round. */
function nextVerify(t) {
  const verify = crypto.subtle.verify.bind(crypto.subtle);
  let pending = null;
  t.mock.method(crypto.subtle, 'verify', async (...args) => {
    if (pending) {
      const fn = pending;
      pending = null;
      await fn();
    }
    return verify(...args);
  });
  return (fn) => {
    pending = fn;
  };
}

test('nothing else runs while the write transaction is held: a microtask queued as it opens finds it closed', async (t) => {
  const f = await setup(t);
  const { r } = await prepare.publish(f);
  const open = [];
  const x = direct(t, f, {
    onExec: (sql) => {
      if (sql === 'BEGIN IMMEDIATE') queueMicrotask(() => open.push(x.db.isTransaction));
    },
  });
  const result = await x.run(r, async (attempt) => {
    if (attempt === 1) await f.upload(2, 'during');
  });
  await f.check(r, result);
  // The first round saw the upload and rolled back to prove it; the second committed. Another
  // request's code on the same connection would run where these microtasks ran.
  assert.deepEqual(
    x.writes().map((w) => w.end),
    ['ROLLBACK', 'COMMIT'],
  );
  assert.deepEqual(open, [false, false]);
  assert.equal(x.attempts(), 1);
});

test('an upload landing while the first append is proved is proved in a second round of the same attempt', async (t) => {
  const f = await setup(t);
  const { r } = await prepare.publish(f);
  const schedule = nextVerify(t);
  let armed = true;
  const x = direct(t, f, {
    onExec: (sql, log) => {
      if (armed && roundEnded(sql, log)) {
        armed = false;
        schedule(() => f.upload(3, 'while proving'));
      }
    },
  });
  const result = await x.run(r, async (attempt) => {
    if (attempt === 1) await f.upload(2, 'during');
  });
  await f.check(r, result);
  assert.equal(decisions(f).length, 3);
  // Round one saw upload 2; round two saw upload 3, which landed while 2 was proved; round three
  // committed, all in the first attempt.
  assert.deepEqual(
    x.writes().map((w) => w.end),
    ['ROLLBACK', 'ROLLBACK', 'COMMIT'],
  );
  assert.equal(x.attempts(), 1);
});

test('a refusal proved in one round is the parent of a retry proved in the next', async (t) => {
  const f = await setup(t);
  const { r } = await prepare.publish(f);
  const schedule = nextVerify(t);
  let refused,
    armed = true;
  const x = direct(t, f, {
    onExec: (sql, log) => {
      if (armed && roundEnded(sql, log)) {
        armed = false;
        schedule(async () => {
          const retry = await f.call(f.make(2, 'retry', { parent: refused.refusal }));
          assert.equal(decodePositionResponse(retry.bytes).kind, 'accepted');
        });
      }
    },
  });
  const result = await x.run(r, async (attempt) => {
    if (attempt !== 1) return;
    refused = decodePositionResponse((await f.call(f.make(2, 'wrong', { gen: 2 }))).bytes);
    assert.equal(refused.kind, 'refused');
  });
  await f.check(r, result);
  assert.deepEqual(
    decisions(f).map((v) => [v.ordinal, v.position, v.kind]),
    [
      [1, 1, 'accepted'],
      [2, 2, 'refused'],
      [3, 2, 'accepted'],
    ],
  );
  assert.deepEqual(
    x.writes().map((w) => w.end),
    ['ROLLBACK', 'ROLLBACK', 'COMMIT'],
  );
  assert.equal(x.attempts(), 1);
});

test('a witness that disappears once its append is proved, before the commit, is refused: the endpoint proved is the one compared', async (t) => {
  const f = await setup(t);
  const { r } = await prepare.publish(f);
  const schedule = nextVerify(t);
  let armed = true,
    before;
  const x = direct(t, f, {
    onExec: (sql, log) => {
      if (armed && roundEnded(sql, log)) {
        armed = false;
        // Inside the proof of upload 2, which read its rows and witness in the round just ended.
        schedule(async () => {
          before = stored(f);
          setWitness(f, null);
        });
      }
    },
  });
  const result = await x.run(r, async (attempt) => {
    if (attempt === 1) await f.upload(2, 'during');
  });
  assert.deepEqual(result, { ok: false, refusal: 'ledger-integrity' });
  assert.equal(stored(f), before);
  // The next round saw the proved stream's witness gone and started over; that attempt's full
  // census refused.
  assert.deepEqual(
    x.writes().map((w) => w.end),
    ['ROLLBACK', 'ROLLBACK'],
  );
  assert.equal(x.attempts(), 1);
});

test('the last proof is compared: uploads landing during each of the first seven proofs, then none, commit in the first attempt (phase 572)', async (t) => {
  const f = await setup(t);
  const { r } = await prepare.publish(f);
  const schedule = nextVerify(t);
  let position = 3,
    rounds = 0;
  const x = direct(t, f, {
    onExec: (sql, log) => {
      // Each round that found rows rolled back and proves them next. An upload lands inside each
      // of the first seven proofs, so rounds two to eight find rows too; none lands in the eighth.
      if (roundEnded(sql, log) && ++rounds < 8)
        schedule(() => f.upload(position++, 'while proving'));
    },
  });
  const result = await x.run(r, async (attempt) => {
    if (attempt === 1) await f.upload(2, 'during');
  });
  await f.check(r, result);
  assert.equal(decisions(f).length, 9);
  // Eight rounds found rows and were proved; the ninth compared and committed. Before phase 572 the
  // eighth proof was discarded and the attempt started over: two attempts.
  assert.equal(x.attempts(), 1);
  assert.deepEqual(
    x.writes().map((w) => w.end),
    [...Array(8).fill('ROLLBACK'), 'COMMIT'],
  );
});

test('the comparison after the last proof is the complete one: another publish landing inside the eighth proof is not overwritten (phase 572, at review)', async (t) => {
  const f = await setup(t);
  const head = await f.upload(1, 'first');
  const mine = await f.create(null, [head]),
    other = await f.create(null, [head]);
  const otherHash = await c.historyCheckpointHash(other);
  assert.notEqual(await c.historyCheckpointHash(mine), otherHash);
  const r = await f.makeRequest('publish', mine);
  const competing = await f.makeRequest('publish', other);
  const schedule = nextVerify(t);
  let position = 3,
    rounds = 0,
    afterCompeting = null;
  const x = direct(t, f, {
    onExec: (sql, log) => {
      if (!roundEnded(sql, log) || afterCompeting) return;
      // An upload lands inside each of the first seven proofs. Inside the eighth no upload lands:
      // another publish does, of a different snapshot for the same cut, so the round after the last
      // proof finds no new rows and only its complete comparison can tell.
      if (++rounds < 8) schedule(() => f.upload(position++, 'while proving'));
      else
        schedule(async () => {
          await f.check(competing, await f.exchange(competing));
          afterCompeting = stored(f);
        });
    },
  });
  const result = await x.run(r, async (attempt) => {
    if (attempt === 1) await f.upload(2, 'during');
  });
  // The ninth round rolled back and the attempt started over; the next one found the other
  // snapshot pending. Committing in the ninth round would have put this one over it.
  assert.deepEqual(result, { ok: false, refusal: 'checkpoint-busy' });
  assert(afterCompeting, 'the other publish landed inside the eighth proof');
  assert.equal(stored(f), afterCompeting);
  assert.deepEqual(
    records(f).map((v) => [v.hash, v.admission]),
    [[otherHash, null]],
  );
  assert.equal(JSON.parse(catalogRows(f)[0].value).pending, otherHash);
  // Upload 1, the one during the attempt, and one inside each of the first seven proofs.
  assert.equal(decisions(f).length, 9);
  assert.equal(x.attempts(), 1);
  assert.deepEqual(
    x.writes().map((w) => w.end),
    Array(9).fill('ROLLBACK'),
  );
});

test('the backstop: uploads landing while every round is proved end in state-changed after four attempts of eight proofs', async (t) => {
  const f = await setup(t);
  const { r } = await prepare.publish(f);
  const schedule = nextVerify(t);
  // A deadline, not a wait: at most 48 uploads, so an unbounded loop would end and commit.
  let position = 2;
  const upload = async () => {
    if (position <= 49) await f.upload(position++, 'steady');
  };
  const x = direct(t, f, {
    onExec: (sql, log) => {
      if (roundEnded(sql, log)) schedule(upload);
    },
  });
  let signed = 0;
  const result = await x.run(r, async () => {
    signed++;
    await upload();
  });
  assert.deepEqual(result, { ok: false, refusal: 'state-changed' });
  assert.equal(signed, 4);
  // Each attempt: eight rounds that found rows and were proved, and a ninth that found rows again.
  assert.deepEqual(
    x.writes().map((w) => w.end),
    Array(36).fill('ROLLBACK'),
  );
  assert.equal(records(f).length, 0);
});

test('a grant lost while an append is being proved refuses at commit: the grant is checked in the final transaction', async (t) => {
  const f = await setup(t);
  const { r } = await prepare.publish(f);
  const schedule = nextVerify(t);
  let revoked = false,
    armed = true,
    checked = 0;
  const x = direct(t, f, {
    authorize: () => () => {
      checked++;
      if (revoked) throw new AuthorizationRefused('sign-in-required');
    },
    onExec: (sql, log) => {
      if (armed && roundEnded(sql, log)) {
        armed = false;
        schedule(async () => {
          revoked = true;
        });
      }
    },
  });
  await assert.rejects(
    x.run(r, async (attempt) => {
      if (attempt === 1) await f.upload(2, 'during');
    }),
    (e) => e instanceof AuthorizationRefused,
  );
  assert.equal(checked, 1);
  assert.equal(records(f).length, 0);
  assert.equal(x.attempts(), 1);
});

test('a request that expires while an append is being proved is refused at commit: its lifetime is checked in the final transaction', async (t) => {
  const f = await setup(t);
  const { r } = await prepare.publish(f);
  const schedule = nextVerify(t);
  let now = 1000,
    armed = true;
  const x = direct(t, f, {
    now: () => now,
    onExec: (sql, log) => {
      if (armed && roundEnded(sql, log)) {
        armed = false;
        schedule(async () => {
          now = r.expiresAt;
        });
      }
    },
  });
  const result = await x.run(r, async (attempt) => {
    if (attempt === 1) await f.upload(2, 'during');
  });
  assert.deepEqual(result, { ok: false, refusal: 'unavailable' });
  assert.equal(now, r.expiresAt, 'the clock passed expiry during the proof');
  assert.equal(records(f).length, 0);
  assert.equal(x.attempts(), 1);
});

const MUTATIONS = ['publish', 'admit', 'discard', 'prune'];
test('through the real client and HTTP route: while B uploads steadily, A creates, B verifies and A resumes, twice, then A prunes; nothing is refused', async (t) => {
  t.mock.method(Date, 'now', () => 1000);
  const f = await devices(t, 2, { http: true });
  await f.upload(2);
  // B's stream exists before the commands start; its first upload would be a new stream.
  await f.upload(1, f.roles[1]);
  const [A, B] = f.devices;
  // B types steadily, a card every 0.4 s as in the lab's constant-typing runs, until the commands
  // end. (Much faster typing starves reads instead: they keep the exact comparison, so each upload
  // still starts a read over.) A deadline bounds it.
  let typing = true,
    typed = 0;
  const steady = (async () => {
    const deadline = performance.now() + 60_000;
    while (typing) {
      if (performance.now() > deadline) throw Error('The commands did not end within 60 s');
      await f.upload(1, f.roles[1]);
      typed++;
      await new Promise((resolve) => setTimeout(resolve, 400));
    }
  })();
  // And A types once in every attempt of every publish, admit, discard and prune, after the
  // service has verified it and before it commits: before phase 570, each restarted four times.
  const calls = during(f.x.f.core, async (call) => {
    if (MUTATIONS.includes(call.action)) await f.upload(1);
  });
  const begun = performance.now();
  try {
    for (const sequence of [1, 2]) {
      assert.equal((await A.run('create')).pending, 'waiting');
      assert.equal((await B.run('verify')).sequence, sequence);
      assert.equal((await A.run('resume')).pending, 'none');
    }
    assert.equal((await A.run('prune')).pruned, true);
  } finally {
    typing = false;
    await steady;
  }
  assert.deepEqual([...A.refusals, ...B.refusals], []);
  const mutations = calls.filter((v) => MUTATIONS.includes(v.action));
  // A publishes, B admits, A's resume publishes again (an exact retry), twice; then the prune.
  assert.deepEqual(
    mutations.map((v) => v.action),
    ['publish', 'admit', 'publish', 'publish', 'admit', 'publish', 'prune'],
  );
  assert(
    mutations.every((v) => v.attempts === 1),
    JSON.stringify(attempts(mutations)),
  );
  assert(typed > 0, 'B typed during the commands');
  // The record's measurement line: how long the commands took, how many cards B typed meanwhile.
  console.log(
    JSON.stringify({
      case: 'real client under steady typing',
      ms: Math.round(performance.now() - begun),
      typedByB: typed,
      mutations: attempts(mutations),
    }),
  );
  assert(f.x.f.rows('delivery_decisions').some((v) => isPrunedDecision(v.submission)));
});
