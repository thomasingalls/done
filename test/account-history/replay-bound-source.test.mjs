// Authenticated page replay across multiple unlocked turns, from genesis or a prior snapshot.
import test from 'node:test';
import assert from 'node:assert/strict';
import { sourceFixture } from '../account-membership/replacement-source-fixture.mjs';
import { signed, hash } from '../account-membership/fixtures.mjs';
import { client as c } from './client.mjs';
const json = (v) => new Uint8Array(Buffer.from(JSON.stringify(v)));

/** `total` accepted positions; replay from `previous` (an admitted snapshot at `at`) or genesis. */
async function fixture(t, total, at = 0) {
  const f = await sourceFixture({ client: c });
  t.after(() => f.cleanup());
  const base = f.input.authority.base,
    authority = await c.verifyEarlyMembership(base),
    p = c.membershipState(authority);
  const requests = [],
    progress = [],
    input = {
      base,
      proofs: null,
      binding: f.input.checkpoint.binding,
      producer: f.input.producer,
      keys: new Map([[1, f.input.keys.get(1)]]),
      heads: p.heads,
      sources: [],
      previous: null,
      lifetime: { assertCurrent() {}, now: () => 1000 },
      sign: f.sign,
      read: async () => {
        throw Error('No suffix yet');
      },
      exchange: async () => {
        throw Error('No source');
      },
      progress: (value) => progress.push(structuredClone(value)),
    };
  const baseline = await c.readHistorySource(input),
    expected = new c.Y.Doc({ gc: false }),
    rows = [];
  t.after(() => {
    baseline.destroy();
    expected.destroy();
  });
  c.Y.applyUpdate(expected, c.Y.encodeStateAsUpdate(baseline));
  expected.clientID = 9001;
  let previous = null;
  for (let i = 1; i <= total; i++) {
    const before = c.Y.encodeStateVector(expected);
    expected.getText('master').insert(expected.getText('master').length, ` ${i};`);
    rows.push(
      f.entry(
        input.producer,
        f.x.f.keys.existing,
        c.Y.encodeStateAsUpdate(expected, before),
        (i % 250) + 3,
        { epoch: 1, position: i, previous: rows.at(-1)?.link ?? '00'.repeat(32) },
      ),
    );
    if (i === at) {
      const heads = [{ credentialId: input.producer, position: at, link: rows[at - 1].link }];
      const checkpoint = await c.createHistoryCheckpoint(
        expected,
        input.keys.get(1),
        authority,
        input.producer,
        heads,
        null,
        f.sign,
      );
      const admission = await c.admitHistoryCheckpoint(
        checkpoint,
        input.keys.get(1),
        authority,
        input.producer,
        expected,
        f.sign,
      );
      previous = { checkpoint, admission };
    }
  }
  input.previous = previous;
  input.heads = [{ credentialId: input.producer, position: total, link: rows[total - 1].link }];
  progress.length = 0;
  input.read = async (request) => {
    const r = JSON.parse(Buffer.from(request));
    requests.push({ after: r[10], limit: r[11] });
    const selected = rows.slice(r[10], r[10] + r[11]);
    const entries = selected.map((e) => [
      Buffer.from(e.envelope).toString('hex'),
      Buffer.from(e.proof).toString('hex'),
    ]);
    const body = [
      'done/private-read-page/v2',
      2,
      hash(request),
      total,
      r[10] + selected.length,
      entries,
    ];
    return json([...body, signed(f.x.f.f.keys.acceptance, json(body))]);
  };
  return { input, requests, progress, expected, rows };
}

const historyStages = (h) => h.progress.filter((x) => x.stage === 'history');

for (const at of [0, 3])
  test(`a replay of exactly 4,096 positions completes${at ? ' after an admitted snapshot' : ''}`, async (t) => {
    const h = await fixture(t, at + 4096, at),
      doc = await c.readHistorySource(h.input);
    try {
      assert(c.sameDocState(doc, h.expected));
      assert.equal(h.requests.length, 512);
      assert.equal(h.requests[0].after, at);
      assert.deepEqual(historyStages(h).at(-1), { stage: 'history', completed: 4096, total: 4096 });
    } finally {
      doc.destroy();
    }
  });

for (const at of [0, 3])
  test(`replay crosses 4,096 positions from ${at} with one exact suffix read and a verified terminal link`, async (t) => {
    const h = await fixture(t, at + 4097, at);
    const doc = await c.readHistorySource(h.input);
    try {
      assert(c.sameDocState(doc, h.expected));
      assert.equal(h.requests.length, 513);
      assert.deepEqual(h.requests.at(-1), { after: at + 4096, limit: 1 });
      assert.deepEqual(historyStages(h).at(-1), { stage: 'history', completed: 4097, total: 4097 });
    } finally {
      doc.destroy();
    }
  });
test('a later signed service head and a changed caller object cannot extend the chosen cut', async (t) => {
  const h = await fixture(t, 137, 0);
  h.input.heads = [{ ...h.input.heads[0], position: 128, link: h.rows[127].link }];
  const real = h.input.read;
  h.input.read = async (req) => {
    const bytes = await real(req);
    if (h.requests.length === 1) h.input.heads[0].link = '00'.repeat(32);
    return bytes;
  };
  const doc = await c.readHistorySource(h.input);
  try {
    assert.ok(doc.getText('master').toString().endsWith(' 128;'));
    assert.equal(h.requests.length, 16);
  } finally {
    doc.destroy();
  }
  await assert.rejects(c.readHistorySource(h.input));
});
test('lock at an unlocked turn boundary drops the partial replay; a fresh call starts at its authenticated baseline', async (t) => {
  const h = await fixture(t, 133, 0);
  let live = true;
  const input = {
    ...h.input,
    lifetime: {
      assertCurrent() {
        if (!live) throw Error('locked');
      },
    },
    progress(stage) {
      if (stage.stage === 'history' && stage.completed === 128)
        setTimeout(() => {
          live = false;
        }, 0);
    },
  };
  await assert.rejects(c.readHistorySource(input), /locked/);
  assert.equal(h.requests.length, 16);
  h.requests.length = 0;
  const doc = await c.readHistorySource(h.input);
  try {
    assert.equal(h.requests[0].after, 0);
    assert(c.sameDocState(doc, h.expected));
  } finally {
    doc.destroy();
  }
});

for (const size of (process.env.HISTORY_EXACT_REPLAY_SIZES ?? '')
  .split(',')
  .filter(Boolean)
  .map(Number))
  test(`measure an unlocked exact-cut replay at ${size} positions`, async (t) => {
    const h = await fixture(t, size);
    const started = performance.now();
    const doc = await c.readHistorySource(h.input);
    try {
      assert(c.sameDocState(doc, h.expected));
      console.log(
        JSON.stringify({
          size,
          pages: h.requests.length,
          replayMs: Math.round(performance.now() - started),
        }),
      );
    } finally {
      doc.destroy();
    }
  });
