// What does comparing before a prune add to one automatic cycle? The real service in process, three
// devices, small real uploads. A cycle is 1,024 uploads, which is when automatic history makes a
// snapshot. Network time and the session's request allowance are left out and counted instead.
import test from 'node:test';
import assert from 'node:assert/strict';
import { devices } from '../../../../test/account-history/devices-fixture.mjs';
import { client as c } from '../../../../test/account-history/client.mjs';
import { signed } from '../../../../test/account-ceremony/exchange-oracle.mjs';
const { Y } = c,
  CYCLE = 1024;

test('cost of comparing before a prune', async (t) => {
  const f = await devices(t, 3),
    { x, p, membership, history, proofs, generationKey: key, roles } = f,
    [A, B] = f.devices;
  const binding = await x.authority.owner.promotionBinding(x.f.core, {
    retryKey: x.account.retryKey,
    requestDigest: x.receipt.offer.epoch.requestDigest,
  });
  const doc = new Y.Doc({ gc: false });
  t.after(() => doc.destroy());
  Y.applyUpdate(doc, Y.encodeStateAsUpdate(f.doc));
  const heads = new Map(
    roles.map(({ id }) => [id, { credentialId: id, position: 0, link: '00'.repeat(32) }]),
  );
  let made;
  doc.on('update', (u) => (made = u));
  const type = async (n) => {
    for (let i = 0; i < n; i++) {
      const role = roles[Math.floor(i / 20) % 2],
        { id, key: signer } = role,
        position = heads.get(id).position + 1;
      doc.clientID = 100 + roles.indexOf(role);
      const text = doc.getText('master');
      text.insert(i % 20 ? text.length : 0, 'word');
      const wire = x.make(position, '', {
        epoch: p.epoch,
        credential: id,
        signer,
        generationKey: key,
        updates: [made],
      });
      const reply = await x.deliveryCall(wire);
      const proof = JSON.parse(Buffer.from(reply.bytes).toString());
      assert.equal(proof[2], 'accepted');
      heads.set(id, { credentialId: id, position, link: proof[6] });
    }
  };
  const page = async (device, action, payload) => {
    const r = await device.request(action, payload);
    assert.equal(r.ok, true, JSON.stringify(r));
    return r.page;
  };
  const sign = (role) => async (bytes) => signed(roles[role].key, bytes);
  const snapshots = [];
  const snapshot = async () => {
    const { sources, heads: at } = await page(A, 'read', 'catalog');
    const cp = await c.createHistoryCheckpoint(
      doc,
      key,
      membership,
      roles[0].id,
      at,
      snapshots.at(-1)?.cp ?? null,
      sign(0),
      sources,
    );
    await page(A, 'publish', cp);
    const admission = await c.admitHistoryCheckpoint(
      cp,
      key,
      membership,
      roles[1].id,
      doc,
      sign(1),
    );
    await page(B, 'admit', admission);
    snapshots.push({ cp, admission });
  };
  const reader = roles[2],
    wire = { requests: 0, bytes: 0, service: 0 };
  const read = async (request) => {
    const began = performance.now();
    const reply = await x.authority.owner.readInbound(x.f.core, request);
    wire.service += performance.now() - began;
    wire.requests++;
    if (reply.kind !== 'decision') return undefined;
    wire.bytes += reply.bytes.length;
    return new Uint8Array(reply.bytes);
  };
  const timed = async (name, run) => {
    Object.assign(wire, { requests: 0, bytes: 0, service: 0 });
    const began = performance.now();
    await run();
    const all = performance.now() - began;
    console.log(
      name.padEnd(46),
      String(wire.requests).padStart(4) + ' requests,',
      (wire.bytes / 1048576).toFixed(1) + ' MiB,',
      (wire.service / 1000).toFixed(1) + ' s at the service,',
      ((all - wire.service) / 1000).toFixed(1) + ' s on the device',
    );
  };
  const common = {
    keys: new Map([[1, key]]),
    lifetime: { assertCurrent() {} },
    sign: async (bytes) => signed(reader.key, bytes),
    read,
  };
  // What one device already reads to make or verify a snapshot.
  const replay = async () => {
    const last = snapshots.at(-1).cp;
    const { heads: at, sources } = await page(f.devices[2], 'read', 'catalog');
    const rebuilt = await c.readHistorySource({
      ...common,
      base: x.base,
      proofs,
      binding,
      producer: reader.id,
      heads: at,
      sources,
      previous: { checkpoint: last, admission: snapshots.at(-1).admission },
      exchange: assert.fail,
    });
    rebuilt.destroy();
  };
  const compare = async () => {
    const [previous, latest] = await Promise.all(
      snapshots.slice(-2).map(({ cp }) => c.historyCheckpointHash(cp)),
    );
    const began = performance.now();
    const boundary = await page(f.devices[2], 'retained', { latest, previous });
    wire.service += performance.now() - began;
    wire.requests++;
    await c.comparePrunedOriginals({
      ...common,
      history,
      authorityAt: async () => membership,
      reader: {
        id: reader.id,
        publicKey: p.certificate.members.find((m) => m.id === reader.id).sPub,
      },
      latest: snapshots.at(-1).cp,
      previous: snapshots.at(-2).cp,
      boundary,
    });
  };
  for (let cycle = 1; cycle <= 4; cycle++) {
    await type(CYCLE);
    if (cycle > 1) await timed(`cycle ${cycle}: one replay, to make or verify`, replay);
    await snapshot();
    if (cycle === 1) continue;
    await timed(
      `cycle ${cycle}: comparing, ${cycle > 2 ? 'after an earlier prune' : 'never pruned before'}`,
      compare,
    );
    const [previous, latest] = await Promise.all(
      snapshots.slice(-2).map(({ cp }) => c.historyCheckpointHash(cp)),
    );
    await page(B, 'prune', { latest, previous });
  }
});
