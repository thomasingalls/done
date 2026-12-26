import test from 'node:test';
import assert from 'node:assert/strict';
import { setup } from './service-fixture.mjs';
import { client as c } from './client.mjs';

async function legacyProposal(t) {
  const f = await setup(t);
  const head = await f.upload(1, 'accepted');
  const extra = new c.Y.Doc({ gc: false });
  t.after(() => extra.destroy());
  c.Y.applyUpdate(extra, c.Y.encodeStateAsUpdate(f.doc));
  extra.getText('master').insert(0, 'offline ');
  const cp = await c.createHistoryCheckpoint(
    extra,
    f.key,
    f.membership,
    f.credential,
    [head],
    null,
    f.signer,
  );
  const hash = await c.historyCheckpointHash(cp);
  const r = await f.makeRequest('publish', cp);
  const page = await f.check(r, await f.exchange(r));
  const durable = {
    value: {
      v: 1,
      kind: 'history-maintenance-progress',
      workspaceId: f.p.workspaceId,
      lineageId: f.p.lineageId,
      credentialId: f.credential,
      catalog: page.catalog,
      attempt: { checkpoint: cp, admission: null },
      discard: null,
    },
  };
  const open = (attempt, after) => {
    const io = {
      signal: new AbortController().signal,
      now: () => 1000,
      load: async () => structuredClone(durable.value),
      replace: async (old, value) => {
        assert.deepEqual(old, durable.value);
        durable.value = structuredClone(value);
      },
      async exchange(req) {
        const result = await f.exchange(req);
        const page = await f.check(req, result);
        await after?.(req);
        return page;
      },
    };
    const owner = {
      authority: f.membership,
      credentialId: f.credential,
      sign: f.signer,
      prepare: assert.fail,
      beforePrune: assert.fail,
      authorityAt: async () => f.membership,
      admit:
        attempt ??
        ((cp) => c.admitHistoryCheckpoint(cp, f.key, f.membership, f.credential, f.doc, f.signer)),
    };
    return () => c.runHistoryMaintenance(owner, { command: 'resume', observedOwn() {} }, io);
  };
  return { f, hash, cp, durable, open };
}

test('sole producer reconciles the exact discarded proposal after a lost reply and reopen', async (t) => {
  const x = await legacyProposal(t),
    requests = [];
  await assert.rejects(
    x.open(undefined, (req) => {
      if (req.action === 'discard') {
        requests.push(req.payload);
        throw Error('lost discard reply');
      }
    }),
    /lost discard reply/,
  );
  assert.deepEqual(requests, [x.hash]);
  assert.equal(x.durable.value.discard, x.hash);
  assert.deepEqual(x.durable.value.attempt.checkpoint, x.cp);
  await x.open(undefined, (req) => {
    if (req.action === 'discard') requests.push(req.payload);
  })();
  assert.deepEqual(requests, [x.hash, x.hash]);
  assert.equal(x.durable.value.attempt, null);
  assert.equal(x.durable.value.discard, null);
  assert.equal(x.f.doc.getText('master').toString(), 'first accepted text');
});
test('unsigned refusal, timeout and proof for a different proposal keep the saved writing', async (t) => {
  const x = await legacyProposal(t);
  for (const cause of [
    new c.HistoryRefusal('history-unaccepted-writing', 'not replay evidence'),
    new c.HistoryTransportUnavailable('timeout'),
    new c.UnacceptedCheckpointWriting('ff'.repeat(32)),
  ]) {
    await assert.rejects(
      x.open(
        async () => {
          throw cause;
        },
        (req) => assert.notEqual(req.action, 'discard'),
      ),
      (e) => e === cause,
    );
    assert.deepEqual(x.durable.value.attempt.checkpoint, x.cp);
    assert.equal(x.durable.value.discard, null);
  }
});
