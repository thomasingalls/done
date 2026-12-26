import assert from 'node:assert/strict';
import { client as h } from '../../../../test/account-history/client.mjs';

// Admit a further device through the real service. `local` is the existing device's own document,
// including anything it has not uploaded, as the application's handoff does.
export async function join(env, accepted, local) {
  const { x, f, request } = env;
  const { admitNext, continuationExchange, continuationDelivery, signed } = globalThis.ceremony;
  const { base, proofs } = f.authority;
  const { sources } = await request('existing', 'read', 'catalog');
  const y = await admitNext(x, proofs.continuations.at(-1));
  // One Yjs realm per bundle. Re-create both documents with the handoff builder's constructors.
  const same = (doc) => {
    const next = new h.Y.Doc({ gc: false });
    env.t.after(() => next.destroy());
    h.Y.applyUpdate(next, env.Y.encodeStateAsUpdate(doc));
    return next;
  };
  let handoff;
  y.realHandoff = async (e, continuations) => {
    const parent = h.historyMembership(
      (await h.verifyMembershipChain({ ...proofs, continuations }, base)).history,
    );
    handoff = await h.createReplacementCheckpoint(
      same(accepted),
      same(local),
      new Uint8Array(f.kg),
      parent,
      e.context.existing.id,
      e.context.candidate.id,
      async (bytes) => signed(e.keys.existing, bytes),
      { checkpoint: '00'.repeat(32), sources },
    );
    return handoff;
  };
  // The suite's ceremony context keeps its original fixed clock. The reader fixture runs live.
  const lifetime = y.context.expiresAt - y.context.createdAt,
    createdAt = Date.now();
  const live = { ...y, context: { ...y.context, createdAt, expiresAt: createdAt + lifetime } };
  const e = continuationExchange(live, y.admission, y.entry);
  const d = await continuationDelivery(y, e);
  await d.approve();
  const delivered = await d.transfer(d.request('existing', 'deliver', d.delivery));
  assert.equal(delivered.ok, true, JSON.stringify(delivered));
  const installed = await d.transfer(d.request('new', 'install', d.installation));
  assert.equal(installed.ok, true, JSON.stringify(installed));
  const { epoch } = installed.certification.epoch;
  const id = e.context.candidate.id;
  const { Y } = env;
  // Upload under the new epoch, as the joining device or as an earlier one.
  const post = async (credential, signer, n, doc, change) => {
    const vector = Y.encodeStateVector(doc);
    change();
    const wire = x.make(n, '', {
      epoch,
      credential,
      signer,
      generationKey: f.kg,
      updates: [Y.encodeStateAsUpdate(doc, vector)],
    });
    const reply = await x.deliveryCall(wire);
    assert.equal(reply.kind, 'decision', JSON.stringify(reply));
    assert.equal(JSON.parse(Buffer.from(reply.bytes).toString())[2], 'accepted');
  };
  return {
    id,
    epoch,
    handoff,
    send: (n, doc, change) => post(id, y.entry.key, n, doc, change),
    sendAs: (role, n, doc, change) => post(env.actors[role], x.keys[role], n, doc, change),
    proofs: {
      ...proofs,
      continuations: [...proofs.continuations, y.admission, installed.certification],
    },
  };
}
