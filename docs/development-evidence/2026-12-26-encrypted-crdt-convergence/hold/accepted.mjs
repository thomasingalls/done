import assert from 'node:assert/strict';
import { signed } from '../../../../test/account-ceremony/exchange-oracle.mjs';
import { client as h } from '../../../../test/account-history/client.mjs';

// The application's own producer and verifier, run for one of the two generated peers. Each
// replays the accepted history from the service independently. `checked` peers have the comparison
// from phase 884. The others stand for a build without it.
export async function accepted(env, checked = false) {
  const { x, f, actors, request } = env;
  const { base, proofs } = f.authority;
  const binding = await x.authority.owner.promotionBinding(x.f.core, {
    retryKey: x.account.retryKey,
    requestDigest: base.receipt.offer.epoch.requestDigest,
  });
  const authority = h.historyMembership((await h.verifyMembershipChain(proofs, base)).history);
  const key = () => new Uint8Array(f.kg);
  const sign = (role) => async (bytes) => signed(x.keys[role], bytes);
  const latest = async (role) => {
    const { checkpoint, admission } = await request(role, 'read', 'latest');
    return checkpoint ? { checkpoint, admission } : null;
  };
  const replay = async (role, { heads, sources }, previous) =>
    h.readHistorySource({
      base,
      proofs,
      binding,
      producer: actors[role],
      keys: new Map([[1, key()]]),
      heads,
      sources,
      previous,
      ...(checked ? {} : { acceptContradictions: true }),
      lifetime: { assertCurrent() {} },
      sign: sign(role),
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
  // Each returns the master text its own replay arrived at.
  const create = async (role) => {
    const inventory = await request(role, 'read', 'latest'),
      previous = await latest(role);
    const doc = await replay(role, inventory, previous);
    try {
      const checkpoint = await h.createHistoryCheckpoint(
        doc,
        key(),
        authority,
        actors[role],
        inventory.heads,
        previous?.checkpoint ?? null,
        sign(role),
        inventory.sources,
      );
      await request(role, 'publish', checkpoint);
      return doc.getText('master').toString();
    } finally {
      doc.destroy();
    }
  };
  const admit = async (role) => {
    const { checkpoint } = await request(role, 'read', 'pending');
    const doc = await replay(role, checkpoint, await latest(role));
    try {
      const admission = await h.admitHistoryCheckpoint(
        checkpoint,
        key(),
        authority,
        actors[role],
        doc,
        sign(role),
      );
      await request(role, 'admit', admission);
      return doc.getText('master').toString();
    } finally {
      doc.destroy();
    }
  };
  return { create, admit };
}
