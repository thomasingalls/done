import assert from 'node:assert/strict';
import { client as h } from '../../../../test/account-history/client.mjs';
import { isPrunedDecision } from '../../../../account-service/prunedDecision.ts';
import { device } from '../continuity/device.mjs';
import { online } from '../continuity/cuts.mjs';
import { setup } from './setup.mjs';
import { writer, drain } from './order-cases.mjs';

// Two accepted uploads contradict each other and nobody notices before a snapshot covers both.
// The application's own producer and verifier each replay the accepted history independently.
export async function check(env) {
  const { page, x, f, actors, source, request, connectTransport } = env;
  const d = device(env),
    initial = source.getText('master').toString();
  await d.save('empty');
  await connectTransport();
  const r = await setup(env, d);
  const write = writer(env);
  const upload = {
    existing: await write('existing', 1, 73, [], (m) => m.insert(0, 'A')),
    new: await write('new', 1, 73, [], (m) => m.insert(0, 'C')),
  };
  const seen = () => page.evaluate(() => trial.seen);
  await d.restore('empty', 92);
  const zero = await r.cut();
  await r.arm({ rule: 'whole' });
  assert.equal((await r.step()).kind, 'trial-hold');
  assert.deepEqual((await seen()).disputed, ['73:0']);
  assert.deepEqual(await r.cut(), zero);
  await d.close();
  console.log('before any snapshot: both originals readable, disputed, held');

  const { base, proofs } = f.authority;
  const binding = await x.authority.owner.promotionBinding(x.f.core, {
    retryKey: x.account.retryKey,
    requestDigest: base.receipt.offer.epoch.requestDigest,
  });
  const authority = h.historyMembership((await h.verifyMembershipChain(proofs, base)).history);
  const { signed } = globalThis.ceremony;
  let previous = null;
  const replay = async (role) => {
    const { heads, sources } = await request(role, 'read', 'latest');
    const doc = await h.readHistorySource({
      base,
      proofs,
      binding,
      producer: actors[role],
      keys: new Map([[1, new Uint8Array(f.kg)]]),
      heads,
      sources,
      previous,
      lifetime: { assertCurrent() {} },
      sign: async (bytes) => signed(x.keys[role], bytes),
      read: async (bytes) => {
        const reply = await x.authority.owner.readInbound(x.f.core, bytes);
        assert.equal(reply.kind, 'decision', JSON.stringify(reply));
        return reply.bytes;
      },
      exchange: async (body) => {
        const reply = await x.authority.owner.exchangeHistoryCheckpoint(x.f.core, body);
        assert.equal(reply.ok, true, JSON.stringify(reply));
        return reply.page;
      },
    });
    return { doc, heads, sources };
  };
  const snapshot = async () => {
    const mine = await replay('existing'),
      theirs = await replay('new');
    try {
      const key = () => new Uint8Array(f.kg);
      const checkpoint = await h.createHistoryCheckpoint(
        mine.doc,
        key(),
        authority,
        actors.existing,
        mine.heads,
        previous?.checkpoint ?? null,
        async (bytes) => signed(x.keys.existing, bytes),
        mine.sources,
      );
      const admission = await h.admitHistoryCheckpoint(
        checkpoint,
        key(),
        authority,
        actors.new,
        theirs.doc,
        async (bytes) => signed(x.keys.new, bytes),
      );
      await request('existing', 'publish', checkpoint);
      await request('new', 'admit', admission);
      previous = { checkpoint, admission };
      return mine.doc.getText('master').toString();
    } finally {
      mine.doc.destroy();
      theirs.doc.destroy();
    }
  };
  const first = await snapshot();
  assert.equal(first.length, initial.length + 1);
  const kept = first[0];
  assert(['A', 'C'].includes(kept));
  const loser = kept === 'A' ? 'new' : 'existing';
  console.log(
    'snapshot 1: produced and admitted without a refusal, keeping one of the two letters',
  );
  await write('existing', 2, 75, [], (m) => m.insert(m.length, '.'));
  assert.equal(await snapshot(), kept + initial + '.');
  const { catalog } = await request('existing', 'read', 'latest');
  await request('existing', 'prune', { latest: catalog.latest, previous: catalog.previous });
  assert.equal(
    ['delivery_decisions', 'publisher_decisions']
      .flatMap((table) => x.f.rows(table))
      .filter((row) => row.position === 1 && row.kind === 'accepted')
      .every((row) => isPrunedDecision(row.submission)),
    true,
  );
  console.log('snapshot 2, then prune: neither original can be read any more');
  // The author of the letter that vanished deletes its own letter. An ordinary, honest edit.
  const n = loser === 'existing' ? 3 : 2;
  await write(loser, n, 90, [upload[loser]], (m) => m.delete(0, 1));
  await d.restore('empty', 92);
  await r.arm({ rule: 'whole', stop: false });
  assert.equal(await drain(r.step, actors[loser]), 'trial-current');
  const s = await seen();
  assert.deepEqual(s.disputed, []);
  await r.check(initial + '.');
  const end = await r.cut();
  assert.equal(end.installed.sequence, 2);
  assert.equal(end.prefixes[loser === 'existing' ? 0 : 1].position, n);
  await online(page, false);
  await r.cold(initial + '.', end);
  console.log('new reader, full rule: no dispute left to find, the surviving letter was deleted');
}
