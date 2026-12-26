// Phase 887: before a prune, the uploads it would remove are compared with each other, with the
// later ones the latest snapshot covers, and with that snapshot. Three certified devices, the real
// service, real encrypted uploads and real prunes. The snapshots are made here as an older build
// would make them: without looking.
import test from 'node:test';
import assert from 'node:assert/strict';
import { webcrypto } from 'node:crypto';
import { devices } from './devices-fixture.mjs';
import { client as c } from './client.mjs';
import { historyHttp } from './http-fixture.mjs';
import { signed } from '../account-ceremony/exchange-oracle.mjs';
const { Y } = c;

async function account(t, options) {
  const f = await devices(t, 3, options),
    { x, p, membership, history, generationKey: key, roles } = f;
  const doc = new Y.Doc({ gc: false });
  t.after(() => doc.destroy());
  Y.applyUpdate(doc, Y.encodeStateAsUpdate(f.doc));
  const heads = new Map(
    roles.map(({ id }) => [id, { credentialId: id, position: 0, link: '00'.repeat(32) }]),
  );
  /** One accepted upload. Also applied here, where Yjs keeps whichever claim came first. */
  const upload = async (role, update, apply = true) => {
    const { id, key: signer } = roles[role],
      position = heads.get(id).position + 1;
    const wire = x.make(position, '', {
      epoch: p.epoch,
      credential: id,
      signer,
      generationKey: key,
      updates: [update],
    });
    const reply = await x.deliveryCall(wire);
    assert.equal(reply.kind, 'decision', JSON.stringify(reply));
    const proof = JSON.parse(Buffer.from(reply.bytes).toString());
    assert.equal(proof[2], 'accepted');
    heads.set(id, { credentialId: id, position, link: proof[6] });
    if (apply) Y.applyUpdate(doc, update);
  };
  const edit = (writer, act, seen = [Y.encodeStateAsUpdate(f.doc)]) => {
    const next = new Y.Doc({ gc: false });
    for (const u of seen) Y.applyUpdate(next, u);
    next.clientID = writer;
    const before = Y.encodeStateVector(next);
    act(next.getText('master'));
    const made = Y.encodeStateAsUpdate(next, before);
    next.destroy();
    return made;
  };
  let writer = 5000;
  const type = async (role, n) => {
    for (let i = 0; i < n; i++)
      await upload(
        role,
        edit(writer++, (text) => text.insert(0, 'x')),
      );
  };
  const [A, B] = f.devices;
  const send = async (device, action, payload) => {
    const r = await device.request(action, payload);
    assert.equal(r.ok, true, JSON.stringify(r));
    return r.page;
  };
  const snapshots = [];
  /** Made by A and admitted by B, from what Yjs kept. */
  const snapshot = async () => {
    const { sources } = await send(A, 'read', 'catalog');
    const sign = (role) => async (bytes) => signed(roles[role].key, bytes);
    const at = [...heads.values()].sort((a, b) => (a.credentialId < b.credentialId ? -1 : 1));
    const cp = await c.createHistoryCheckpoint(
      doc,
      key,
      membership,
      roles[0].id,
      at,
      snapshots.at(-1) ?? null,
      sign(0),
      sources,
    );
    await send(A, 'publish', cp);
    await send(
      B,
      'admit',
      await c.admitHistoryCheckpoint(cp, key, membership, roles[1].id, doc, sign(1)),
    );
    snapshots.push(cp);
    return cp;
  };
  const pair = () => ({ latest: snapshots.at(-1), previous: snapshots.at(-2) });
  const prune = async () => {
    const { latest, previous } = pair();
    await send(B, 'prune', {
      latest: await c.historyCheckpointHash(latest),
      previous: await c.historyCheckpointHash(previous),
    });
  };
  /** Runs the comparison as device C. Counts its reads and the uploads it compared. */
  const compare = async ({ keys = new Map([[1, key]]), refuse = () => false } = {}) => {
    const seen = { reads: 0, compared: 0, total: 0 };
    await c.comparePrunedOriginals({
      history,
      authorityAt: async () => membership,
      reader: {
        id: roles[2].id,
        publicKey: p.certificate.members.find((m) => m.id === roles[2].id).sPub,
      },
      keys,
      ...pair(),
      lifetime: { assertCurrent() {} },
      sign: async (bytes) => signed(roles[2].key, bytes),
      async read(request) {
        if (refuse(seen.reads++)) return undefined;
        const reply = await x.authority.owner.readInbound(x.f.core, request);
        if (reply.kind === 'decision') return new Uint8Array(reply.bytes);
        assert.equal(reply.reason, 'unavailable');
        return undefined;
      },
      progress: ({ completed, total }) => Object.assign(seen, { compared: completed, total }),
    });
    assert.equal(seen.compared, seen.total);
    return seen;
  };
  const refuses = (options) =>
    assert.rejects(compare(options), (cause) => cause instanceof c.CoverageIdentityConflict);
  return { f, key, upload, edit, type, snapshot, prune, compare, refuses };
}

test('an ordinary account is compared from its first upload, then only from where the last prune stopped', async (t) => {
  const a = await account(t);
  await a.type(0, 11);
  await a.type(1, 3);
  await a.snapshot();
  await a.type(0, 6);
  await a.snapshot();
  // One probe for each stream the prune touches, then pages of at most eight uploads.
  assert.deepEqual(await a.compare(), { reads: 2 + 3 + 1, compared: 20, total: 20 });
  await a.prune();
  await a.type(0, 4);
  await a.type(2, 2);
  await a.snapshot();
  // A: 11 of 17 are gone. B: all 3 are gone and nothing followed. C: never pruned.
  const seen = await a.compare();
  assert.equal(seen.total, 21 - 11 + 2);
  await a.prune();
  await a.snapshot();
  assert.equal((await a.compare()).total, 6);
  await a.prune();
  await a.snapshot();
  assert.equal((await a.compare()).total, 0, 'every upload is gone and none followed');
});
test('contradictory uploads refuse, wherever the second of them is', async (t) => {
  const letter = (a, s) => a.edit(73, (text) => text.insert(0, s));
  await t.test('both would be removed', async (t) => {
    const a = await account(t);
    await a.upload(0, letter(a, 'A'));
    await a.upload(1, letter(a, 'C'));
    await a.snapshot();
    await a.type(0, 1);
    await a.snapshot();
    await a.refuses();
  });
  await t.test('one would be removed, the other follows it', async (t) => {
    const a = await account(t);
    await a.upload(0, letter(a, 'A'));
    await a.snapshot();
    await a.upload(1, letter(a, 'C'));
    await a.snapshot();
    await a.refuses();
  });
  await t.test('one went in an earlier prune, and only the snapshot still has it', async (t) => {
    const a = await account(t);
    await a.type(0, 4);
    await a.upload(0, letter(a, 'A'));
    await a.snapshot();
    await a.type(0, 2);
    await a.snapshot();
    await a.compare();
    await a.prune();
    await a.upload(1, letter(a, 'C'));
    await a.snapshot();
    await a.type(0, 1);
    await a.snapshot();
    await a.refuses();
  });
  await t.test('it is the very first upload that is left', async (t) => {
    const a = await account(t);
    await a.type(0, 5);
    await a.snapshot();
    await a.upload(0, letter(a, 'A'));
    await a.type(0, 5);
    await a.snapshot();
    await a.compare();
    await a.prune();
    await a.upload(1, letter(a, 'C'));
    await a.snapshot();
    await a.refuses();
  });
  await t.test('the snapshot lost what it kept, and both originals are deleted ones', async (t) => {
    const a = await account(t);
    const typedAndDeleted = (s) =>
      a.edit(73, (text) => {
        text.insert(0, s);
        text.delete(0, s.length);
      });
    await a.upload(0, typedAndDeleted('A'));
    await a.upload(1, typedAndDeleted('C'));
    await a.snapshot();
    await a.type(0, 1);
    await a.snapshot();
    assert.equal((await a.compare()).total, 3, 'they do not contradict each other');
    await a.upload(2, letter(a, 'A'));
    await a.snapshot();
    // The earlier two are still at the service, because nothing was pruned.
    await a.refuses();
  });
});
test('a passing refusal never makes a prune skip uploads', async (t) => {
  const a = await account(t);
  await a.type(0, 9);
  await a.snapshot();
  await a.upload(
    0,
    a.edit(73, (text) => text.insert(0, 'A')),
  );
  await a.type(0, 9);
  await a.snapshot();
  await a.compare();
  await a.prune();
  await a.type(0, 1);
  await a.snapshot();
  const { reads, total } = await a.compare();
  assert.equal(total, 11);
  const outcomes = [];
  for (let n = 0; n < reads; n++)
    outcomes.push(
      await a.compare({ refuse: (read) => read === n }).then(
        (seen) => seen.total,
        (cause) => {
          assert(cause instanceof c.HistoryTransportUnavailable, cause.stack);
          return 'again';
        },
      ),
    );
  assert.deepEqual(new Set(outcomes), new Set([11, 'again']), JSON.stringify(outcomes));
});

/** The application's own History command on device C, over its own transports and the real routes.
 * Only this device's storage is replaced. Counts what reaches the service. */
async function commands(t, a) {
  const { x, p, roles, proofs, history, generationKey } = a.f,
    { id, key } = roles[2];
  const network = await historyHttp(t, x, { committed() {}, reconcile() {} });
  const binding = await x.authority.owner.promotionBinding(x.f.core, {
    retryKey: x.account.retryKey,
    requestDigest: x.receipt.offer.epoch.requestDigest,
  });
  const seen = { reads: 0, prunes: 0 };
  let fault;
  network.intercept((path, init) => {
    const { reads } = seen;
    if (path.endsWith('/read-v2')) seen.reads++;
    else if (JSON.parse(init.body).action === 'prune') seen.prunes++;
    if (path.endsWith('/read-v2') && fault?.(reads)) throw TypeError('connection lost');
    return undefined;
  });
  let saved = null;
  const storage = {
    open: async () => ({
      base: x.base,
      proofs,
      earlySuccessor: null,
      binding,
      current: history.current,
      producer: id,
      keys: new Map([[p.generation, generationKey.slice()]]),
      signing: await webcrypto.subtle.importKey(
        'jwk',
        key.export({ format: 'jwk' }),
        'Ed25519',
        false,
        ['sign'],
      ),
      snapshot: null,
    }),
    custody: async () => {},
    load: async () => structuredClone(saved),
    replace: async (_task, _agree, _before, next) => (saved = structuredClone(next)),
  };
  const access = network.access(id, async (bytes) => signed(key, bytes));
  return {
    /** `compared` is the memory one open owner keeps. */
    async prune(compared, lose) {
      Object.assign(seen, { reads: 0, prunes: 0 });
      fault = lose;
      const steps = {
        signal: new AbortController().signal,
        guard() {},
        read: (work) => work({}),
        write: (work) => work({}),
        ...(compared ? { compared } : {}),
      };
      try {
        const { pruned } = await c.runHistoryCommand(steps, storage, 'prune', access);
        return { pruned, ...seen };
      } catch (cause) {
        return { cause, ...seen };
      }
    },
    left: () =>
      ['delivery_decisions', 'publisher_decisions']
        .flatMap((table) => x.f.rows(table))
        .filter((row) => row.kind === 'accepted' && row.submission[0] !== 123).length,
  };
}
test('the command compares before it prunes, once for each pair, and sends nothing if it cannot', async (t) => {
  t.mock.method(Date, 'now', () => 1000);
  const a = await account(t);
  const d = await commands(t, a);
  await a.type(0, 9);
  await a.snapshot();
  await a.type(1, 3);
  await a.snapshot();
  // The connection goes on the second page. Nothing is sent, and automatic history tries again.
  const lost = await d.prune({}, (read) => read === 2);
  assert(lost.cause instanceof c.HistoryTransportUnavailable, lost.cause?.stack);
  assert.deepEqual([lost.cause.code, lost.prunes, d.left()], ['history-unreachable', 0, 12]);
  const memory = {};
  assert.deepEqual(await d.prune(memory), { pruned: true, reads: 1 + 2 + 1, prunes: 1 });
  assert.equal(d.left(), 3);
  assert.deepEqual(await d.prune(memory), { pruned: true, reads: 0, prunes: 1 });
  // Another owner, for example after reopening, starts from what is left.
  const again = await d.prune({});
  assert.equal(again.pruned, true);
  assert(again.reads > 1);

  // A later pair is another question, and this one hides a contradiction.
  await a.upload(
    0,
    a.edit(73, (text) => text.insert(0, 'A')),
  );
  await a.upload(
    1,
    a.edit(73, (text) => text.insert(0, 'C')),
  );
  await a.snapshot();
  await a.type(0, 1);
  await a.snapshot();
  const all = d.left();
  for (let i = 0; i < 2; i++) {
    const { cause, prunes } = await d.prune(memory);
    assert(cause instanceof c.CoverageIdentityConflict, cause?.stack);
    assert.equal(c.namedHistoryFailure(cause), 'history-identity-conflict');
    assert.deepEqual([prunes, d.left()], [0, all]);
  }
});
