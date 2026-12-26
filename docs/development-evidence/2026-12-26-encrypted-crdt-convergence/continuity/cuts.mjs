import assert from 'node:assert/strict';
import { isPrunedDecision } from '../../../../account-service/prunedDecision.ts';
import { device } from './device.mjs';

export const online = (page, value = true) =>
  page.evaluate(
    (flag) =>
      Object.defineProperty(navigator, 'onLine', { configurable: true, get: () => flag }) &&
      undefined,
    value,
  );
export async function cuts(env, beforePrune, embedded = false) {
  const {
    t,
    page,
    f,
    x,
    c,
    source,
    Y,
    send,
    actors,
    prv,
    authorityForHistory: auth,
    request,
    connectTransport,
  } = env;
  const d = device(env),
    text = source.getText('master'),
    initial = text.toString();
  await d.read(initial);
  assert(
    !source.store.clients.has(73) && !source.store.clients.has(74) && !source.store.clients.has(75),
  );
  const start = Y.encodeStateAsUpdate(source);
  await d.save('empty');
  await connectTransport();
  const key = () => new Uint8Array(f.kg);
  const peer = new Y.Doc({ gc: false });
  t.after(() => peer.destroy());
  Y.applyUpdate(peer, start);
  const publish = async (prior, n) => {
    const inventory = await request('existing', 'read', 'latest');
    const head = inventory.heads.find((h) => h.credentialId === actors.existing);
    assert.equal(head.position, n);
    const cp = await c.createHistoryCheckpoint(
      source,
      key(),
      auth,
      actors.existing,
      inventory.heads,
      prior,
      prv('existing'),
      inventory.sources,
    );
    assert.equal(cp.manifest.sequence, n);
    const admit = await c.admitHistoryCheckpoint(cp, key(), auth, actors.new, peer, prv('new'));
    await request('existing', 'publish', cp);
    await request('new', 'admit', admit);
    const opened = await c.openHistoryCheckpoint(cp, key(), auth);
    try {
      assert.deepEqual(Y.encodeStateAsUpdate(opened), Y.encodeStateAsUpdate(peer));
    } finally {
      opened.destroy();
    }
    return cp;
  };
  const next = async (n, writer, op) => {
    const sv = Y.encodeStateVector(source);
    source.clientID = writer;
    await send('existing', n, op);
    const frame = Y.encodeStateAsUpdate(source, sv);
    Y.applyUpdate(peer, frame);
    return frame;
  };
  const root = await next(1, 73, () => text.insert(0, 'A'));
  const afterFirst = 'A' + initial;
  assert.equal(text.toString(), afterFirst);
  const first = await publish(null, 1);
  if (beforePrune) await beforePrune({ d, initial, root, afterFirst });
  const suffix = await next(2, 75, () => {
    if (embedded) text.delete(0, 1);
    text.insert(text.length, '.');
  });
  const latest = await publish(first, 2);
  assert.deepEqual(latest.sources, first.sources);
  assert(latest.sources.every((s) => ['original', 'replacement', 'recovery'].includes(s.kind)));
  const inventory = await request('existing', 'read', 'latest');
  const { latest: hash, previous } = inventory.catalog;
  assert.equal(hash, await c.historyCheckpointHash(latest));
  assert.equal(previous, await c.historyCheckpointHash(first));
  const decisions = () =>
    x.f
      .rows('delivery_decisions')
      .sort((a, b) => a.position - b.position)
      .map((r) => isPrunedDecision(r.submission));
  assert.deepEqual(decisions(), [false, false]);
  await request('existing', 'prune', { latest: hash, previous });
  assert.deepEqual(decisions(), [true, false]);
  const install = async () => {
    await online(page);
    const result = await page.evaluate(async () => {
      delete globalThis.fixturePublisher;
      const installed = await retiredReceive();
      return { installed, decisions: retiredObservation.decisions };
    });
    return result;
  };
  const reopened = await c.openHistoryCheckpoint(latest, key(), auth);
  let update;
  try {
    update = Y.encodeStateAsUpdate(reopened);
  } finally {
    reopened.destroy();
  }
  return {
    d,
    root,
    suffix,
    initial,
    latest,
    first,
    install,
    afterFirst,
    update,
    expected: text.toString(),
  };
}
