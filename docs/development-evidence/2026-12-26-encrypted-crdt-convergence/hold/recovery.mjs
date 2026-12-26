import assert from 'node:assert/strict';
import {
  historyExchangeMessage,
  verifyHistoryCheckpointPage,
} from '../../../../account-protocol/historyExchange.ts';
import { sourceFixture, client } from '../../../../test/account-recovery/source-fixtures.mjs';
import { recoveryReader } from '../../../../test/account-recovery/read-fixtures.mjs';

// A device uploads C and is then removed. The remaining device, under the next key, uploads a
// different letter at the same identifier. Then everything is lost and the saved code is used.
export async function check({
  t,
  removalFixture,
  rotationRequest,
  decision,
  lp,
  signed,
  randomBytes,
}) {
  const { Y } = client;
  const x = await sourceFixture(t, {}, removalFixture),
    key = new Uint8Array(32).fill(74),
    initial = x.root.getText('master').toString(),
    removed = x.context.candidate.id;
  const typed = (letter) => {
    const doc = new Y.Doc({ gc: false });
    t.after(() => doc.destroy());
    Y.applyUpdate(doc, Y.encodeStateAsUpdate(x.root));
    const before = Y.encodeStateVector(doc);
    doc.clientID = 73;
    doc.getText('master').insert(0, letter);
    return Y.encodeStateAsUpdate(doc, before);
  };
  const c = x.make(1, 'unused', {
    updates: [typed('C')],
    epoch: 3,
    credential: removed,
    signer: x.keys.new,
  });
  decision(x, await x.deliveryCall(c), c, undefined, 3);
  const { request, sign } = await rotationRequest(x);
  const { workspaceId, lineageId, rPub } = x.recovery.draft;
  const wrap = await client.sealGeneration(
    new Uint8Array(Buffer.from(rPub, 'hex')),
    new Uint8Array(lp('done/gen-wrap/v1', workspaceId, lineageId, x.authority.pin.authRoot, '2')),
    key,
  );
  const { ok, rotation } = await x.authority.owner.commitRotation(
    x.f.core,
    await sign({ ...request, payload: { ...request.payload, recoveryWrap: wrap } }),
  );
  assert.equal(ok, true);
  const a = x.make(1, 'unused', { updates: [typed('A')], epoch: 4, gen: 2, generationKey: key });
  decision(x, await x.deliveryCall(a), a, undefined, 4);

  // The signed reply the reading-order rule uses still names the removed device's stream.
  const catalog = {
    v: 1,
    kind: 'history-checkpoint-request',
    workspaceId,
    lineageId,
    epoch: 4,
    head: rotation.head,
    credentialId: x.context.existing.id,
    nonce: randomBytes(32).toString('hex'),
    expiresAt: 61000,
    action: 'read',
    payload: 'catalog',
    signature: '00'.repeat(64),
  };
  catalog.signature = signed(x.keys.existing, await historyExchangeMessage(catalog));
  const reply = await x.authority.owner.exchangeHistoryCheckpoint(x.f.core, catalog);
  assert.equal(reply.ok, true, reply.refusal);
  await verifyHistoryCheckpointPage(reply.page, catalog, x.authority.pin);
  assert.equal(reply.page.heads.length, 2);
  assert.equal(reply.page.heads.find((h) => h.credentialId === removed).position, 1);
  console.log('after removal: the signed reply still lists the removed stream at position 1');

  const reader = await recoveryReader(x);
  const input = {
    ...x.input,
    prepared: reader.verified.prepared,
    begin: reader.input,
    bootstrap: reader.bootstrap,
    sign: async (bytes) =>
      Buffer.from(await crypto.subtle.sign('Ed25519', reader.signer, bytes)).toString('hex'),
    read: reader.read,
  };
  const result = await client.readRecoverySource(input);
  const doc = new Y.Doc({ gc: false });
  t.after(() => doc.destroy());
  Y.applyUpdate(doc, result.snapshot);
  const text = doc.getText('master').toString();
  assert.equal(text.length, initial.length + 1);
  assert(['A', 'C'].includes(text[0]));
  assert(result.heads.every((h) => h.position === 1));
  const intent = await client.prepareRecoveryCommit(input);
  const recovered = await x.authority.owner.commitRecovery(x.f.core, intent.request);
  assert.equal(recovered.stage, 'committed', JSON.stringify(recovered));
  intent.key.fill(0);
  console.log(
    'recovery: read both uploads, kept one of the two letters, committed without a notice',
  );
}
