import assert from 'node:assert/strict';
import { client as h } from '../account-history/client.mjs';
import { signed } from '../account-ceremony/exchange-oracle.mjs';

// The two generated peers of a native device make, verify and prune real snapshots of everything
// the service accepted, as a build from before phase 884: a contradiction is kept without a word.
export async function historyPeers({ x, f, actors, request }) {
  const { base, proofs } = f.authority,
    key = () => new Uint8Array(f.kg),
    sign = (role) => async (bytes) => signed(x.keys[role], bytes);
  const binding = await x.authority.owner.promotionBinding(x.f.core, {
    retryKey: x.account.retryKey,
    requestDigest: base.receipt.offer.epoch.requestDigest,
  });
  const authority = h.historyMembership((await h.verifyMembershipChain(proofs, base)).history);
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
      acceptContradictions: true,
      lifetime: { assertCurrent() {} },
      sign: sign(role),
      async read(bytes) {
        const reply = await x.authority.owner.readInbound(x.f.core, bytes);
        assert.equal(reply.kind, 'decision', JSON.stringify(reply));
        return reply.bytes;
      },
      async exchange(body) {
        const reply = await x.authority.owner.exchangeHistoryCheckpoint(x.f.core, body);
        assert.equal(reply.ok, true, JSON.stringify(reply));
        return reply.page;
      },
    });
  const latest = async (role) => {
    const { checkpoint, admission } = await request(role, 'read', 'latest');
    return checkpoint ? { checkpoint, admission } : null;
  };
  return {
    async snapshot() {
      const inventory = await request('existing', 'read', 'latest'),
        previous = await latest('existing'),
        made = await replay('existing', inventory, previous);
      const checkpoint = await h.createHistoryCheckpoint(
        made, key(), authority, actors.existing, inventory.heads,
        previous?.checkpoint ?? null, sign('existing'), inventory.sources,
      );
      made.destroy();
      await request('existing', 'publish', checkpoint);
      const checked = await replay('new', checkpoint, previous);
      await request(
        'new',
        'admit',
        await h.admitHistoryCheckpoint(checkpoint, key(), authority, actors.new, checked, sign('new')),
      );
      checked.destroy();
    },
    async prune() {
      const { catalog } = await request('new', 'read', 'catalog');
      await request('new', 'prune', { latest: catalog.latest, previous: catalog.previous });
    },
  };
}
