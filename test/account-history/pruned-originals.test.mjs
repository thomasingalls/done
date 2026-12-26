// Phases 887 and 889: before a prune, every upload the service still has is compared with the others
// and with the latest snapshot. The service signs where they begin. Three certified devices, the real
// service, real encrypted uploads and real prunes. The snapshots are made here as an older build
// would make them: without looking.
import test from 'node:test';
import assert from 'node:assert/strict';
import { webcrypto } from 'node:crypto';
import { devices } from './devices-fixture.mjs';
import { client as c } from './client.mjs';
import { historyHttp } from './http-fixture.mjs';
import { signed } from '../account-ceremony/exchange-oracle.mjs';
import { verifyHistoryCheckpointPage } from '../../account-protocol/historyExchange.ts';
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
  const snapshots = [],
    admissions = [];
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
    admissions.push(await c.admitHistoryCheckpoint(cp, key, membership, roles[1].id, doc, sign(1)));
    await send(B, 'admit', admissions.at(-1));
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
  /** The service's signed answer for the current pair, checked as the application checks it. */
  const boundary = async (role = 2) => {
    const { latest, previous } = pair();
    return send(f.devices[role], 'retained', {
      latest: await c.historyCheckpointHash(latest),
      previous: await c.historyCheckpointHash(previous),
    });
  };
  /** Runs the comparison as device C. Counts its reads and the uploads it compared. */
  const compare = async ({ known, change = (v) => v } = {}) => {
    const seen = { reads: 0, compared: 0, total: 0 };
    const { compared, read } = await c.comparePrunedOriginals({
      history,
      authorityAt: async () => membership,
      reader: {
        id: roles[2].id,
        publicKey: p.certificate.members.find((m) => m.id === roles[2].id).sPub,
      },
      keys: new Map([[1, key]]),
      ...pair(),
      boundary: change(await boundary()),
      ...(known ? { known } : {}),
      lifetime: { assertCurrent() {} },
      sign: async (bytes) => signed(roles[2].key, bytes),
      async read(request) {
        seen.reads++;
        const reply = await x.authority.owner.readInbound(x.f.core, request);
        assert.equal(reply.kind, 'decision', reply.reason);
        return new Uint8Array(reply.bytes);
      },
      progress: ({ completed, total }) => Object.assign(seen, { compared: completed, total }),
    });
    assert.equal(seen.compared, seen.total);
    assert.equal(read, seen.total);
    return { ...seen, known: compared };
  };
  const refuses = (options) =>
    assert.rejects(compare(options), (cause) => cause instanceof c.CoverageIdentityConflict);
  return {
    f,
    key,
    upload,
    edit,
    type,
    snapshot,
    prune,
    compare,
    refuses,
    boundary,
    pair,
    admissions,
  };
}

test('an ordinary account is compared from its first upload, then only from where the last prune stopped', async (t) => {
  const a = await account(t);
  await a.type(0, 11);
  await a.type(1, 3);
  await a.snapshot();
  await a.type(0, 6);
  await a.snapshot();
  // Pages of at most eight uploads.
  const first = await a.compare();
  assert.deepEqual([first.reads, first.total], [3 + 1, 20]);
  await a.prune();
  await a.type(0, 4);
  await a.type(2, 2);
  await a.snapshot();
  // A: 11 of 17 are gone. B: all 3 are gone and nothing followed. C: never pruned.
  const seen = await a.compare();
  assert.equal(seen.total, 21 - 11 + 2);
  const { removed } = await a.boundary();
  const gone = (role) => removed.find((cut) => cut.credentialId === a.f.roles[role].id).position;
  assert.deepEqual([gone(0), gone(1), gone(2)], [11, 3, 0]);
  // The same pair again reads only what came since.
  assert.equal((await a.compare({ known: seen.known })).total, 0);
  await a.type(1, 2);
  assert.equal((await a.compare({ known: seen.known })).total, 2);
  await a.prune();
  await a.snapshot();
  assert.equal((await a.compare()).total, 6 + 2);
  await a.prune();
  await a.snapshot();
  assert.equal((await a.compare()).total, 2);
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
test('a boundary that does not fit the snapshots or the streams is refused (phase 889)', async (t) => {
  const a = await account(t);
  await a.type(0, 4);
  await a.snapshot();
  await a.type(0, 2);
  await a.type(1, 1);
  await a.snapshot();
  const at =
    (position, link = 'ab'.repeat(32)) =>
    ({ change }) =>
      a.compare({
        change: (page) => ({
          ...page,
          removed: page.removed.map((cut) =>
            cut.credentialId === a.f.roles[change].id ? { ...cut, position, link } : cut,
          ),
        }),
      });
  const refused = (cause) =>
    cause instanceof c.HistoryReplyRefused || cause.reason === 'unverified';
  // Beyond what the older snapshot covers, at its end with another link, and a wrong start.
  await assert.rejects(at(5)({ change: 0 }), refused);
  await assert.rejects(at(4)({ change: 0 }), refused);
  await assert.rejects(at(2)({ change: 0 }), refused);
  await assert.rejects(at(1)({ change: 1 }), refused);
  await assert.rejects(a.compare({ change: ({ removed: _, ...page }) => page }), refused);
  assert.equal((await a.compare()).total, 7);
});

/** The application's own History command on device C, over its own transports and the real routes.
 * Only this device's storage is replaced. Counts what reaches the service. */
async function commands(t, a, role = 2) {
  const { x, p, roles, proofs, history, generationKey } = a.f,
    { id, key } = roles[role];
  const network = await historyHttp(t, x, { committed() {}, reconcile() {} });
  const binding = await x.authority.owner.promotionBinding(x.f.core, {
    retryKey: x.account.retryKey,
    requestDigest: x.receipt.offer.epoch.requestDigest,
  });
  const seen = { reads: 0, prunes: 0 },
    memory = {};
  let fault,
    lie,
    old = false,
    during;
  network.intercept(async (path, init) => {
    const { reads } = seen;
    const answer =
      path.endsWith('/read-v2') && lie?.(JSON.parse(Buffer.from(init.body).toString()));
    if (answer)
      return new Response(JSON.stringify({ v: 1, kind: 'unknown', reason: answer }), {
        status: 409,
        headers: { 'Content-Type': 'application/json' },
      });
    if (old && !path.endsWith('/read-v2') && JSON.parse(init.body).action === 'retained')
      return new Response(JSON.stringify({ ok: false, refusal: 'malformed' }), {
        status: 409,
        headers: { 'Content-Type': 'application/json' },
      });
    if (path.endsWith('/read-v2')) {
      seen.reads++;
      await during?.(reads);
    } else if (['prune', 'prune-step'].includes(JSON.parse(init.body).action)) seen.prunes++;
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
    /** Answers a read, decoded, with this refusal instead of sending it. */
    refuse(fn) {
      lie = fn;
    },
    /** Runs before each read reaches the service. */
    whileReading(fn) {
      during = fn;
    },
    /** A service from before the signed boundary does not know the request. */
    older(value) {
      old = value;
    },
    /** Whether the owner still holds compared text. */
    holds: () => !!memory.held,
    /** The saved verification of the latest snapshot, which lets this device prune by itself. */
    async saveAdmission() {
      const { catalog } = await a.boundary(role);
      saved = {
        v: 1,
        kind: 'history-maintenance-progress',
        workspaceId: p.workspaceId,
        lineageId: p.lineageId,
        credentialId: id,
        catalog,
        discard: null,
        attempt: { checkpoint: a.pair().latest, admission: a.admissions.at(-1) },
      };
      return catalog.latest;
    },
    /** By hand, or with `target` one slice as automatic history sends it. */
    async prune({ lose, target } = {}) {
      Object.assign(seen, { reads: 0, prunes: 0 });
      fault = lose;
      const steps = {
        signal: new AbortController().signal,
        guard() {},
        read: (work) => work({}),
        write: (work) => work({}),
        compared: memory,
      };
      const command = target
        ? {
            command: 'prune',
            pruneTarget: target,
            discardTarget: undefined,
            observedOwn() {},
            observedAdmission() {},
          }
        : 'prune';
      try {
        const status = await c.runHistoryCommand(steps, storage, command, access);
        return { pruned: status.pruned, pending: status.prunePending, ...seen };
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
test('the command compares before it prunes, and sends nothing if it cannot', async (t) => {
  t.mock.method(Date, 'now', () => 1000);
  const a = await account(t);
  const d = await commands(t, a);
  await a.type(0, 9);
  await a.snapshot();
  await a.type(1, 3);
  await a.snapshot();
  // The connection goes on the second page. Nothing is sent, and automatic history tries again.
  const lost = await d.prune({ lose: (read) => read === 1 });
  assert(lost.cause instanceof c.HistoryTransportUnavailable, lost.cause?.stack);
  assert.deepEqual([lost.cause.code, lost.prunes, d.left()], ['history-unreachable', 0, 12]);
  assert.deepEqual(await d.prune(), { pruned: true, pending: undefined, reads: 2 + 1, prunes: 1 });
  assert.deepEqual([d.left(), d.holds()], [3, false], 'no compared text is kept');
  // Asked again for the same pair, it starts from what is left.
  assert.deepEqual(await d.prune(), { pruned: true, pending: undefined, reads: 1, prunes: 1 });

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
    const { cause, prunes } = await d.prune();
    assert(cause instanceof c.CoverageIdentityConflict, cause?.stack);
    assert.equal(c.namedHistoryFailure(cause), 'history-identity-conflict');
    assert.deepEqual([prunes, d.left(), d.holds()], [0, all, false]);
  }
});
test('a slice reads only what came since the last one, and stops if that contradicts (phase 889)', async (t) => {
  t.mock.method(Date, 'now', () => 1000);
  for (const contradiction of [false, true]) {
    const a = await account(t),
      d = await commands(t, a, 1);
    await a.upload(
      0,
      a.edit(73, (text) => text.insert(0, 'A')),
    );
    // More than one slice removes at a time. The same writing again keeps the snapshot small.
    const long = a.edit(6000, (text) => text.insert(0, 'long '.repeat(40_000)));
    for (let i = 0; i < 24; i++) await a.upload(0, long);
    await a.snapshot();
    await a.type(0, 1);
    await a.snapshot();
    const target = await d.saveAdmission();
    const one = await d.prune({ target });
    assert.equal(one.pending, target, JSON.stringify(one));
    assert.equal(d.holds(), true);
    const left = d.left();
    // The service signs a boundary in the middle of the prune, and it is where the uploads begin.
    assert.equal((await a.compare()).total, left);
    assert(left > 1 && left < 26);
    // The letter's own upload is gone already. Only the snapshot and this owner still know it.
    await a.upload(
      2,
      a.edit(73, (text) => text.insert(0, contradiction ? 'C' : 'A')),
    );
    const two = await d.prune({ target });
    assert.equal(two.reads, 1);
    if (contradiction) {
      assert(two.cause instanceof c.CoverageIdentityConflict, two.cause?.stack);
      assert.deepEqual([two.prunes, d.left(), d.holds()], [0, left + 1, false]);
    } else {
      assert.deepEqual([two.prunes, two.cause], [1, undefined]);
      assert(d.left() < left);
    }
  }
});
test('a refusal that says nothing about pruning never lets a prune through (phase 889)', async (t) => {
  t.mock.method(Date, 'now', () => 1000);
  for (const failures of [1, 2, 3, 50]) {
    const a = await account(t),
      d = await commands(t, a);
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
    let left = failures;
    d.refuse((r) => r[6] === a.f.roles[1].id && left-- > 0 && 'unavailable');
    const { cause, prunes } = await d.prune();
    assert.deepEqual([failures, prunes, d.left()], [failures, 0, 3]);
    assert(cause, 'the prune must not be confirmed');
  }
});
test('uploads accepted after the latest snapshot are compared too (phase 889)', async (t) => {
  t.mock.method(Date, 'now', () => 1000);
  const typedAndDeleted = (a, s) =>
    a.edit(73, (text) => {
      text.insert(0, s);
      text.delete(0, s.length);
    });
  for (const late of [false, true]) {
    const a = await account(t),
      d = await commands(t, a);
    const alive = () =>
      a.upload(
        2,
        a.edit(73, (text) => text.insert(0, 'A')),
      );
    await a.upload(0, typedAndDeleted(a, 'A'));
    await a.upload(1, typedAndDeleted(a, 'C'));
    await a.snapshot();
    await a.type(0, 1);
    if (!late) await alive();
    await a.snapshot();
    if (late) await alive();
    const { cause, prunes } = await d.prune();
    assert(cause instanceof c.CoverageIdentityConflict, String(late) + cause?.stack);
    assert.deepEqual([prunes, d.left()], [0, 4]);
  }
});
test('a service that cannot sign the boundary gets no prune (phase 889)', async (t) => {
  t.mock.method(Date, 'now', () => 1000);
  const a = await account(t),
    d = await commands(t, a);
  await a.type(0, 3);
  await a.snapshot();
  await a.type(0, 1);
  await a.snapshot();
  d.older(true);
  const { cause, prunes } = await d.prune();
  assert(cause instanceof c.HistoryTransportUnavailable, cause?.stack);
  assert.deepEqual([cause.code, prunes, d.left()], ['history-malformed', 0, 4]);
  d.older(false);
  assert.equal((await d.prune()).pruned, true);
});
test('an upload that lands while the others are read is compared before the prune (phase 889)', async (t) => {
  t.mock.method(Date, 'now', () => 1000);
  for (const letter of ['A', 'C']) {
    const a = await account(t),
      d = await commands(t, a);
    await a.upload(
      0,
      a.edit(73, (text) => text.insert(0, 'A')),
    );
    await a.type(0, 8);
    await a.snapshot();
    await a.type(0, 1);
    await a.snapshot();
    const before = d.left();
    d.whileReading(async (read) => {
      if (read === 0)
        await a.upload(
          1,
          a.edit(73, (text) => text.insert(0, letter)),
        );
    });
    const { cause, pruned, reads } = await d.prune();
    if (letter === 'C') {
      assert(cause instanceof c.CoverageIdentityConflict, cause?.stack);
      assert.equal(d.left(), before + 1);
    } else assert.deepEqual([pruned, reads], [true, 2 + 1]);
  }
});
test('the signed boundary answers only for the current pair, and only its own request (phase 889)', async (t) => {
  const a = await account(t);
  await a.type(0, 2);
  await a.snapshot();
  await a.type(0, 1);
  await a.snapshot();
  const { latest, previous } = a.pair(),
    device = a.f.devices[2],
    pair = {
      latest: await c.historyCheckpointHash(latest),
      previous: await c.historyCheckpointHash(previous),
    };
  await a.snapshot();
  assert.deepEqual(await device.request('retained', pair), {
    ok: false,
    refusal: 'retention-boundary-changed',
  });
  const page = await a.boundary();
  const { p, x } = a.f;
  // Shape checks come before the signature, so a changed copy of a real answer shows each of them.
  const answer = (action, change) =>
    verifyHistoryCheckpointPage(
      change(structuredClone(page)),
      {
        v: 1,
        kind: 'history-checkpoint-request',
        workspaceId: p.workspaceId,
        lineageId: p.lineageId,
        epoch: p.epoch,
        head: p.head,
        credentialId: device.id,
        nonce: 'ab'.repeat(32),
        expiresAt: 31000,
        action,
        payload:
          action === 'read'
            ? 'catalog'
            : { latest: page.catalog.latest, previous: page.catalog.previous },
        signature: '00'.repeat(64),
      },
      x.authority.pin,
    );
  await assert.rejects(
    answer('retained', (v) => v),
    /History page request changed/,
  );
  for (const [action, change, reason] of [
    ['read', (v) => v, /Unexpected retention boundary/],
    ['retained', ({ removed: _, ...v }) => v, /Unexpected retention boundary/],
    ['retained', (v) => ({ ...v, removed: v.removed.slice(1) }), /exceeds the accepted uploads/],
    [
      'retained',
      (v) => ({
        ...v,
        removed: v.heads.map((cut) => ({ ...cut, position: 9, link: 'ab'.repeat(32) })),
      }),
      /exceeds the accepted uploads/,
    ],
    [
      'retained',
      (v) => ({
        ...v,
        removed: v.heads.map((cut) => (cut.position ? { ...cut, link: 'ab'.repeat(32) } : cut)),
      }),
      /exceeds the accepted uploads/,
    ],
  ])
    await assert.rejects(answer(action, change), reason);
});
