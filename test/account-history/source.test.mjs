import test from 'node:test';
import assert from 'node:assert/strict';
import { sourceFixture } from '../account-membership/replacement-source-fixture.mjs';
import { signed, hash } from '../account-membership/fixtures.mjs';
import { client as c } from './client.mjs';
import { historySourceHash } from '../../account-protocol/historySources.ts';
import { deliveryFixture } from '../account-membership/delivery-fixtures.mjs';
import {
  parseMembershipDelivery,
  parseMembershipInstallation,
  membershipDeliveryMessage,
  membershipDeliveryHash,
  membershipInstallationMessage,
} from '../../account-protocol/membershipDelivery.ts';
import {
  replacementCheckpointHash,
  replacementCheckpointAdmissionBody,
  replacementCheckpointAdmissionMessage,
  replacementCheckpointMessage,
} from '../../account-protocol/replacementCheckpoint.ts';
import {
  historyCatalogMessage,
  historyCheckpointPageMessage,
  historyExchangeHash,
} from '../../account-protocol/historyExchange.ts';
const json = (value) => new Uint8Array(Buffer.from(JSON.stringify(value)));
const zero = '00'.repeat(32);
async function fixture(t, options = {}) {
  const f = await sourceFixture({ ...options, client: c });
  t.after(() => f.cleanup());
  const base = f.input.authority.base;
  const authority = c.historyMembership((await c.verifyMembershipChain(f.proofs, base)).history);
  const p = c.membershipState(authority);
  const heads = [
    ...p.heads,
    ...p.finalized.map((h) => ({ credentialId: h.credential, position: h.position, link: h.link })),
  ].sort((a, b) => a.credentialId.localeCompare(b.credentialId));
  const privateDoc = new c.Y.Doc({ gc: false });
  if (options.handoffWriter) privateDoc.clientID = options.handoffWriter;
  c.Y.applyUpdate(privateDoc, c.Y.encodeStateAsUpdate(f.root));
  privateDoc
    .getText('master')
    .insert(privateDoc.getText('master').length, 'handoff-only writing\n');
  if (options.handoffFrame) c.Y.applyUpdate(privateDoc, options.handoffFrame);
  t.after(() => privateDoc.destroy());
  const handoff = await c.createContentCheckpoint(
    privateDoc,
    f.input.keys.get(1),
    f.input.authority,
    f.input.checkpoint.binding,
    f.sign,
  );
  const ref = {
    epoch: 3,
    head: f.input.authority.certification.head,
    kind: 'original',
    hash: await historySourceHash('original', handoff),
  };
  let requests = 0,
    sourceReads = 0,
    previous = null;
  const input = {
    base,
    proofs: f.proofs,
    binding: f.input.checkpoint.binding,
    producer: f.input.producer,
    keys: f.input.keys,
    heads,
    sources: [ref],
    previous: null,
    lifetime: { assertCurrent() {}, now: () => 1000 },
    sign: f.sign,
    async read(request) {
      requests++;
      const r = JSON.parse(Buffer.from(request).toString());
      const entry = f.entries.find((e) => e.publisher === r[6] && e.position === r[10] + 1);
      assert(entry, 'unexpected prefix request');
      const body = [
        'done/private-read-page/v2',
        2,
        hash(request),
        entry.position,
        entry.position,
        [[Buffer.from(entry.envelope).toString('hex'), Buffer.from(entry.proof).toString('hex')]],
      ];
      return json([...body, signed(f.x.f.f.keys.acceptance, json(body))]);
    },
    async exchange(request) {
      sourceReads++;
      const cat = {
        v: 1,
        kind: 'history-checkpoint-catalog',
        workspaceId: p.workspaceId,
        lineageId: p.lineageId,
        sequence: previous ? 1 : 0,
        latest: previous ? await c.historyCheckpointHash(previous.checkpoint) : zero,
        previous: zero,
        pending: zero,
        signature: zero.repeat(2),
      };
      cat.signature = signed(f.x.f.f.keys.authority, await historyCatalogMessage(cat));
      const page = {
        v: 1,
        kind: 'history-checkpoint-page',
        requestHash: await historyExchangeHash(request),
        catalog: cat,
        checkpoint: null,
        admission: null,
        heads,
        sources: [ref],
        source: { ref, checkpoint: handoff },
        signature: zero.repeat(2),
      };
      page.signature = signed(f.x.f.f.keys.authority, await historyCheckpointPageMessage(page));
      return page;
    },
  };
  return {
    f,
    input,
    authority,
    privateDoc,
    ref,
    counts: () => ({ requests, sourceReads }),
    setPrevious(value) {
      previous = value;
      input.previous = value;
    },
  };
}
for (const [name, shifts] of [
  ['rebuilds after slow signing and a backward clock change', [12_000, -90_000, 0]],
  ['sends the original signature at the ten-second boundary', [10_000]],
])
  test(`carried-source exchange ${name}`, async (t) => {
    const x = await fixture(t);
    let now = 100_000;
    x.input.lifetime.now = () => now;
    const sign = x.input.sign,
      exchange = x.input.exchange;
    const messages = [];
    let dispatched;
    x.input.sign = async (message) => {
      const signature = await sign(message);
      if (!dispatched) {
        messages.push(Buffer.from(message));
        assert.ok(messages.length <= shifts.length, 'unexpected extra signature');
        now += shifts[messages.length - 1];
      }
      return signature;
    };
    x.input.exchange = async (request) => {
      assert.equal(request.action, 'source');
      assert.equal(request.payload, x.ref.head);
      assert.equal(request.expiresAt - now, 30_000 - shifts.at(-1));
      dispatched = request;
      return exchange(request);
    };
    const doc = await c.readHistorySource(x.input);
    try {
      assert.equal(new Set(messages.map((message) => message.toString('hex'))).size, shifts.length);
      assert.deepEqual(x.counts(), { requests: 2, sourceReads: 1 });
      assert.match(doc.getText('master').toString(), /handoff-only writing/);
    } finally {
      doc.destroy();
    }
  });

test('owner retirement during a stale source signature stops both dispatch and re-signing', async (t) => {
  const x = await fixture(t);
  const sign = x.input.sign;
  const retired = Error('Retired while signing the carried source');
  let signatures = 0;
  x.input.lifetime = {
    now: () => (signatures ? 32_000 : 1000),
    assertCurrent() {
      if (signatures) throw retired;
    },
  };
  x.input.sign = async (message) => {
    const signature = await sign(message);
    signatures++;
    return signature;
  };
  await assert.rejects(c.readHistorySource(x.input), (cause) => cause === retired);
  assert.equal(signatures, 1);
  assert.deepEqual(x.counts(), { requests: 0, sourceReads: 0 });
});

test('cold source preserves accepted removed-device edits, deletions and writing present only in a handoff', async (t) => {
  const x = await fixture(t),
    doc = await c.readHistorySource(x.input);
  try {
    const expected = new c.Y.Doc({ gc: false });
    try {
      for (const d of [x.privateDoc, x.f.survivor, x.f.removed])
        c.Y.applyUpdate(expected, c.Y.encodeStateAsUpdate(d));
      assert(c.sameDocState(expected, doc));
      assert.match(doc.getText('master').toString(), /handoff-only writing/);
      assert.match(doc.getText('master').toString(), /removed accepted/);
      assert.deepEqual(x.counts(), { requests: 2, sourceReads: 1 });
    } finally {
      expected.destroy();
    }
    const cp = await c.createHistoryCheckpoint(
      doc,
      x.f.key2,
      x.authority,
      x.input.producer,
      x.input.heads,
      null,
      x.f.sign,
      x.input.sources,
    );
    const admission = await c.admitHistoryCheckpoint(
      cp,
      x.f.key2,
      x.authority,
      x.input.producer,
      doc,
      x.f.sign,
    );
    x.setPrevious({ checkpoint: cp, admission });
    const again = await c.readHistorySource(x.input);
    try {
      assert(c.sameDocState(doc, again));
      assert.deepEqual(
        x.counts(),
        { requests: 2, sourceReads: 1 },
        'admitted baseline skips already covered streams and handoffs',
      );
    } finally {
      again.destroy();
    }
  } finally {
    doc.destroy();
  }
});
test('two different edits under one identifier refuse a replay, except for adding a device (phase 884)', async (t) => {
  for (const [name, options] of [
    ['two streams', { contradiction: true }],
    ['a handoff and a stream', { handoffWriter: 1001 }],
  ]) {
    const x = await fixture(t, options);
    await assert.rejects(
      c.readHistorySource(x.input),
      (cause) => cause instanceof c.CoverageIdentityConflict,
      name,
    );
    assert(
      x.f.key2.every((v) => v === 42),
      'a refused replay does not erase borrowed keys',
    );
    // As before phase 884: one edit is kept, and nothing says which.
    const doc = await c.readHistorySource({ ...x.input, acceptContradictions: true });
    try {
      const kept = ['handoff-only', 'survivor accepted', 'removed accepted'].filter((edit) =>
        doc.getText('master').toString().includes(edit),
      );
      assert.equal(kept.length, 2, name);
    } finally {
      doc.destroy();
    }
  }
});
test('a contradiction with writing that the rebuilt document no longer shows still refuses a replay (phase 886)', async (t) => {
  const { Y } = c;
  const edit = (writer, seen, act) => {
    const doc = new Y.Doc({ gc: false });
    for (const u of seen) Y.applyUpdate(doc, u);
    doc.clientID = writer;
    const before = Y.encodeStateVector(doc);
    act(doc.getText('master'));
    const made = Y.encodeStateAsUpdate(doc, before),
      state = Y.encodeStateAsUpdate(doc);
    doc.destroy();
    return { made, state };
  };
  const make = (s) => edit(73, [], (text) => text.insert(0, s)).made;
  const cut = (u) => edit(74, [u], (text) => text.delete(0, 1));
  const [a, b] = ['A', 'C'].map(make),
    [x, y] = ['😀', '😁'].map(make);
  for (const [name, refused, handoffFrame, ...frames] of [
    ['two deleted letters, then the first alive', true, cut(a).state, cut(b).state, a],
    ['two deleted letters, then the second alive', true, cut(a).state, cut(b).state, b],
    ['half an emoji deleted, then another emoji', true, x, cut(x).made, y],
    ['half an emoji deleted, then the same emoji', false, x, cut(x).made, x],
    ['two deleted letters alone', false, cut(a).state, cut(b).state, cut(a).state],
  ]) {
    const { input } = await fixture(t, { handoffFrame, frames });
    const replay = c.readHistorySource(input);
    if (refused)
      await assert.rejects(replay, (cause) => cause instanceof c.CoverageIdentityConflict, name);
    else (await replay).destroy();
  }
});
test('before a prune, uploads under a key this device never had are passed over, not refused (phase 887)', async (t) => {
  const { f, input, authority, counts } = await fixture(t, { contradiction: true });
  const { history } = await c.verifyMembershipChain(f.proofs, input.base),
    doc = await c.readHistorySource({ ...input, acceptContradictions: true });
  t.after(() => doc.destroy());
  const make = (previous) =>
    c.createHistoryCheckpoint(
      doc,
      f.key2,
      authority,
      input.producer,
      input.heads,
      previous,
      input.sign,
      input.sources,
    );
  const previous = await make(null),
    latest = await make(previous);
  const compare = (keys) =>
    c.comparePrunedOriginals({
      history,
      authorityAt: async () => authority,
      reader: {
        id: input.producer,
        publicKey: c
          .membershipState(authority)
          .certificate.members.find(({ id }) => id === input.producer).sPub,
      },
      keys,
      latest,
      previous,
      boundary: {
        heads: input.heads,
        removed: input.heads.map((h) => ({ ...h, position: 0, link: zero })),
      },
      lifetime: input.lifetime,
      sign: input.sign,
      read: input.read,
    });
  await assert.rejects(compare(input.keys), (cause) => cause instanceof c.CoverageIdentityConflict);
  // Both uploads were made before the key changed. The later key opens only the snapshot.
  const before = counts().requests;
  await compare(new Map([[2, f.key2]]));
  assert.equal(counts().requests, before + 2, 'both streams are still read and linked');
});
test('missing prefixes, false cuts, unresolved dependencies and missing keys never produce a source', async (t) => {
  for (const mode of ['missing', 'wrong-cut', 'pending', 'missing-key']) {
    const x = await fixture(t, { wrongCut: mode === 'wrong-cut', pending: mode === 'pending' });
    if (mode === 'missing')
      x.input.read = async () => {
        throw Error('Unavailable accepted publisher');
      };
    if (mode === 'missing-key') x.input.keys = new Map([[2, x.f.key2]]);
    await assert.rejects(c.readHistorySource(x.input));
    assert(
      x.f.key2.every((v) => v === 42),
      'failed replay does not erase borrowed keys',
    );
  }
});
test('handoff substitution and owner cancellation refuse before returning plaintext', async (t) => {
  const x = await fixture(t),
    ref = structuredClone(x.input.sources[0]);
  x.input.sources = [{ ...ref, hash: 'ff'.repeat(32) }];
  await assert.rejects(c.readHistorySource(x.input), /source (inventory|selection)/);
  x.input.sources = [ref];
  let cancelled = false;
  x.input.lifetime.assertCurrent = () => {
    if (cancelled) throw Error('Locked');
  };
  const read = x.input.read;
  x.input.read = async (request) => {
    const page = await read(request);
    cancelled = true;
    return page;
  };
  await assert.rejects(c.readHistorySource(x.input), /Locked/);
});

test('carried sources that changed on the service during a replay are named as the account moving; a changed source is not (phase 568)', async (t) => {
  const x = await fixture(t),
    exchange = x.input.exchange,
    later = {
      epoch: x.ref.epoch + 2,
      head: 'ab'.repeat(32),
      kind: 'replacement',
      hash: 'cd'.repeat(32),
    };
  // Another device's handoff added a carried source after this replay read the catalog.
  x.input.exchange = async (request) => {
    const page = await exchange(request);
    page.sources = [x.ref, later];
    page.signature = signed(x.f.x.f.f.keys.authority, await historyCheckpointPageMessage(page));
    return page;
  };
  await assert.rejects(
    c.readHistorySource(x.input),
    (e) =>
      e instanceof c.HistoryAccountMoved &&
      e.code === 'history-failed' &&
      e.message === 'History source inventory changed during replay',
  );
  // The service's source no longer matches its reference: an integrity failure, never a race.
  x.input.exchange = async (request) => {
    const page = await exchange(request);
    page.source = {
      ...page.source,
      checkpoint: { ...page.source.checkpoint, ct: 'ef'.repeat(40) },
    };
    page.signature = signed(x.f.x.f.f.keys.authority, await historyCheckpointPageMessage(page));
    return page;
  };
  await assert.rejects(
    c.readHistorySource(x.input),
    (e) => e instanceof Error && !(e instanceof c.HistoryAccountMoved),
  );
});
test('a single-device account replays only the suffix after its admitted epoch-one checkpoint', async (t) => {
  const f = await sourceFixture({ client: c });
  t.after(() => f.cleanup());
  const base = f.input.authority.base,
    authority = await c.verifyEarlyMembership(base),
    p = c.membershipState(authority);
  const input = {
    base,
    proofs: null,
    binding: f.input.checkpoint.binding,
    producer: f.input.producer,
    keys: new Map([[1, f.input.keys.get(1)]]),
    heads: p.heads,
    sources: [],
    previous: null,
    lifetime: { assertCurrent() {}, now: () => 1000 },
    sign: f.sign,
    read: async () => {
      throw Error('No accepted suffix yet');
    },
    exchange: async () => {
      throw Error('No handoff sources');
    },
  };
  const first = await c.readHistorySource(input);
  try {
    const cp = await c.createHistoryCheckpoint(
      first,
      input.keys.get(1),
      authority,
      input.producer,
      input.heads,
      null,
      f.sign,
    );
    input.previous = {
      checkpoint: cp,
      admission: await c.admitHistoryCheckpoint(
        cp,
        input.keys.get(1),
        authority,
        input.producer,
        first,
        f.sign,
      ),
    };
    const entry = f.entry(
      input.producer,
      f.x.f.keys.existing,
      c.Y.encodeStateAsUpdate(f.survivor, c.Y.encodeStateVector(first)),
      13,
      { epoch: 1 },
    );
    input.heads = [{ credentialId: input.producer, position: 1, link: entry.link }];
    let reads = 0;
    input.read = async (request) => {
      reads++;
      const r = JSON.parse(Buffer.from(request).toString());
      assert.equal(r[10], 0);
      const body = [
        'done/private-read-page/v2',
        2,
        hash(request),
        1,
        1,
        [[Buffer.from(entry.envelope).toString('hex'), Buffer.from(entry.proof).toString('hex')]],
      ];
      return json([...body, signed(f.x.f.f.keys.acceptance, json(body))]);
    };
    const second = await c.readHistorySource(input);
    try {
      assert(c.sameDocState(second, f.survivor));
      assert.equal(reads, 1);
    } finally {
      second.destroy();
    }
  } finally {
    first.destroy();
  }
});

test('a certified replacement uses exact history and handoff coverage with only its current key', async (t) => {
  const x = await fixture(t),
    f = x.f,
    base = x.input.base;
  const early = c.historyMembership(
    (await c.verifyMembershipChain({ ...f.proofs, continuations: [] }, base)).history,
  );
  const old = await c.createHistoryCheckpoint(
    x.privateDoc,
    f.input.keys.get(1),
    early,
    x.input.producer,
    c.membershipState(early).heads,
    null,
    f.sign,
    x.input.sources,
  );
  const oldAdmission = await c.admitHistoryCheckpoint(
    old,
    f.input.keys.get(1),
    early,
    f.x.f.context.candidate.id,
    x.privateDoc,
    async (b) => signed(f.x.f.keys.new, b),
  );
  x.setPrevious({ checkpoint: old, admission: oldAdmission });
  const accepted = await c.readHistorySource(x.input);
  t.after(() => accepted.destroy());
  const cp = await c.createReplacementCheckpoint(
    accepted,
    f.root,
    f.key2,
    x.authority,
    x.input.producer,
    f.input.candidate,
    f.sign,
    { checkpoint: await c.historyCheckpointHash(old), sources: x.input.sources },
  );
  const d = await deliveryFixture('existing', {
    f: f.x.f,
    anchor: f.rotated,
    admission: f.admission,
  });
  const delivery = parseMembershipDelivery({
    ...d.delivery,
    v: 3,
    checkpointHash: await replacementCheckpointHash(cp),
  });
  delivery.signature = signed(d.keys.existing, await membershipDeliveryMessage(delivery));
  const admission = await replacementCheckpointAdmissionBody(cp);
  admission.signature = signed(d.keys.new, await replacementCheckpointAdmissionMessage(admission));
  const installation = parseMembershipInstallation({
    ...d.installation,
    v: 3,
    deliveryHash: await membershipDeliveryHash(delivery),
    checkpoint: admission,
  });
  installation.signature = signed(d.keys.new, await membershipInstallationMessage(installation));
  const certification = d.certify({ ...d.epoch, delivery, installation });
  const proofs = { ...f.proofs, continuations: [...f.proofs.continuations, certification] };
  const authority = c.historyMembership((await c.verifyMembershipChain(proofs, base)).history);
  const p = c.membershipState(authority);
  const heads = [
    ...p.heads,
    ...p.finalized.map((h) => ({ credentialId: h.credential, position: h.position, link: h.link })),
  ].sort((a, b) => a.credentialId.localeCompare(b.credentialId));
  const source = {
    ...x.input,
    proofs,
    producer: f.input.candidate,
    keys: new Map([[2, f.key2]]),
    heads,
    sources: [
      ...x.input.sources,
      {
        epoch: cp.manifest.epoch,
        head: cp.manifest.epochHead,
        kind: 'replacement',
        hash: await historySourceHash('replacement', cp),
      },
    ],
    replacement: { checkpoint: cp, admission },
    read: async () => {
      throw Error('Old covered streams must not be replayed');
    },
    exchange: async () => {
      throw Error('Old covered snapshots must not be opened');
    },
  };
  const reopened = await c.readHistorySource(source);
  try {
    assert(c.sameDocState(reopened, accepted));
    assert.match(reopened.getText('master').toString(), /handoff-only writing/);
    assert.match(reopened.getText('master').toString(), /removed accepted/);
    // It can prepare the next current-key history proposal; another approved device must admit it.
    const newest = await c.createHistoryCheckpoint(
      reopened,
      f.key2,
      authority,
      source.producer,
      heads,
      old,
      async (b) => signed(d.keys.new, b),
      source.sources,
    );
    assert.equal(newest.manifest.sequence, 2);
  } finally {
    reopened.destroy();
  }
  await assert.rejects(
    c.readHistorySource({ ...source, replacement: undefined }),
    /available generation/,
  );
  await assert.rejects(
    c.readHistorySource({ ...source, sources: x.input.sources }),
    /covered handoff/,
  );
  const changed = structuredClone(cp);
  changed.history.checkpoint = zero;
  changed.signature = signed(d.keys.existing, await replacementCheckpointMessage(changed));
  await assert.rejects(
    c.readHistorySource({ ...source, replacement: { checkpoint: changed, admission } }),
    /does not establish/,
  );
  await assert.rejects(
    c.readHistorySource({
      ...source,
      replacement: { checkpoint: cp, admission: { ...admission, signature: zero.repeat(2) } },
    }),
    /does not establish/,
  );
});

test('history progress counts only completed source and accepted-prefix verification', async (t) => {
  const x = await fixture(t),
    progress = [];
  x.input.progress = (value) => progress.push(structuredClone(value));
  const read = x.input.read;
  let returned = 0;
  x.input.read = async (request) => {
    assert.equal(progress.at(-1).completed, returned);
    const page = await read(request);
    returned++;
    return page;
  };
  const doc = await c.readHistorySource(x.input);
  try {
    assert.deepEqual(progress, [
      { stage: 'baseline' },
      { stage: 'sources', completed: 0, total: 1 },
      { stage: 'sources', completed: 1, total: 1 },
      { stage: 'history', completed: 0, total: 2 },
      { stage: 'history', completed: 1, total: 2 },
      { stage: 'history', completed: 2, total: 2 },
    ]);
    assert.match(doc.getText('master').toString(), /handoff-only writing/);
    assert.match(doc.getText('master').toString(), /removed accepted/);
  } finally {
    doc.destroy();
  }
});

test('a rejected history page cannot advance the displayed verified count', async (t) => {
  const x = await fixture(t),
    progress = [],
    read = x.input.read;
  x.input.progress = (value) => progress.push(structuredClone(value));
  x.input.read = async (request) => {
    const page = JSON.parse(Buffer.from(await read(request)).toString());
    page[6] = (page[6][0] === '0' ? '1' : '0') + page[6].slice(1);
    return json(page);
  };
  await assert.rejects(c.readHistorySource(x.input));
  assert.deepEqual(
    progress.filter((p) => p.stage === 'history'),
    [{ stage: 'history', completed: 0, total: 2 }],
  );
});

test('a failing progress observer cannot interrupt genuine history verification', async (t) => {
  const x = await fixture(t);
  let calls = 0;
  x.input.progress = () => {
    calls++;
    throw Error('Presentation failed');
  };
  const doc = await c.readHistorySource(x.input);
  try {
    assert.equal(calls, 6);
    assert.match(doc.getText('master').toString(), /removed accepted/);
    assert.deepEqual(x.counts(), { requests: 2, sourceReads: 1 });
  } finally {
    doc.destroy();
  }
});

test('retirement during a history read cannot publish progress or return writing', async (t) => {
  const x = await fixture(t),
    progress = [],
    read = x.input.read;
  let retired = false;
  x.input.progress = (value) => {
    assert.equal(retired, false, 'no progress may escape a retired lifetime');
    progress.push(structuredClone(value));
  };
  x.input.lifetime.assertCurrent = () => {
    if (retired) throw Error('Retired source');
  };
  x.input.read = async (request) => {
    const page = await read(request);
    retired = true;
    return page;
  };
  await assert.rejects(c.readHistorySource(x.input), /Retired source/);
  assert.deepEqual(
    progress.filter((p) => p.stage === 'history'),
    [{ stage: 'history', completed: 0, total: 2 }],
  );
  assert.equal(
    x.input.keys.get(1).every((n) => n === 41),
    true,
  );
  assert.equal(
    x.input.keys.get(2).every((n) => n === 42),
    true,
  );
});

test('a snapshot built on one an earlier build admitted, which holds writing the service never accepted, is admitted and keeps it; one rebuilt from genesis without it is refused (phase 571)', async (t) => {
  // The single-device account above. Its first snapshot is made and admitted as the released build
  // did (dc6003f2d, frozen in release-checkpoint.ts): the accepted replay merged with writing only
  // that device held, which the released verifier accepted.
  const f = await sourceFixture({ client: c });
  t.after(() => f.cleanup());
  const base = f.input.authority.base,
    authority = await c.verifyEarlyMembership(base),
    p = c.membershipState(authority);
  const input = {
    base,
    proofs: null,
    binding: f.input.checkpoint.binding,
    producer: f.input.producer,
    keys: new Map([[1, f.input.keys.get(1)]]),
    heads: p.heads,
    sources: [],
    previous: null,
    lifetime: { assertCurrent() {}, now: () => 1000 },
    sign: f.sign,
    read: async () => {
      throw Error('No accepted suffix yet');
    },
    exchange: async () => {
      throw Error('No handoff sources');
    },
  };
  const first = await c.readHistorySource(input);
  t.after(() => first.destroy());
  const local = new c.Y.Doc({ gc: false });
  t.after(() => local.destroy());
  c.Y.applyUpdate(local, c.Y.encodeStateAsUpdate(first));
  local
    .getText('only-in-old-snapshot')
    .insert(0, 'written into a snapshot an earlier build admitted');
  const key = input.keys.get(1);
  const old = await c.release.createHistoryCheckpoint(
    first,
    local,
    key,
    authority,
    input.producer,
    input.heads,
    null,
    f.sign,
  );
  // This build would refuse it; the release admitted it.
  await assert.rejects(
    c.admitHistoryCheckpoint(old, key, authority, input.producer, first, f.sign),
    (e) => e?.code === 'history-unaccepted-writing',
  );
  input.previous = {
    checkpoint: old,
    admission: await c.release.admitHistoryCheckpoint(
      old,
      key,
      authority,
      input.producer,
      first,
      f.sign,
    ),
  };
  // One accepted position after it.
  const entry = f.entry(
    input.producer,
    f.x.f.keys.existing,
    c.Y.encodeStateAsUpdate(f.survivor, c.Y.encodeStateVector(first)),
    13,
    { epoch: 1 },
  );
  input.heads = [{ credentialId: input.producer, position: 1, link: entry.link }];
  input.read = async (request) => {
    const r = JSON.parse(Buffer.from(request).toString());
    assert.equal(r[10], 0);
    const body = [
      'done/private-read-page/v2',
      2,
      hash(request),
      1,
      1,
      [[Buffer.from(entry.envelope).toString('hex'), Buffer.from(entry.proof).toString('hex')]],
    ];
    return json([...body, signed(f.x.f.f.keys.acceptance, json(body))]);
  };
  // This build's producer replays from the admitted snapshot, so its next snapshot keeps the old
  // writing, and a verifier's own replay from the same snapshot equals it.
  const replay = await c.readHistorySource(input);
  t.after(() => replay.destroy());
  assert.equal(
    replay.getText('only-in-old-snapshot').toString(),
    'written into a snapshot an earlier build admitted',
  );
  const next = await c.createHistoryCheckpoint(
    replay,
    key,
    authority,
    input.producer,
    input.heads,
    old,
    f.sign,
  );
  const verifying = await c.readHistorySource(input);
  t.after(() => verifying.destroy());
  assert.equal(
    (await c.admitHistoryCheckpoint(next, key, authority, input.producer, verifying, f.sign))
      .selfAdmitted,
    1,
  );
  const opened = await c.openHistoryCheckpoint(next, key, authority);
  try {
    assert(c.sameDocState(opened, verifying));
    assert.equal(
      opened.getText('only-in-old-snapshot').toString(),
      'written into a snapshot an earlier build admitted',
    );
    assert.equal(opened.getText('master').toString(), f.survivor.getText('master').toString());
  } finally {
    opened.destroy();
  }
  // A producer that rebuilt from genesis, without the snapshot it built on, leaves that writing
  // out; the verifier's replay from the admitted snapshot holds it, so the proposal is refused.
  const genesis = await c.readHistorySource({ ...input, previous: null });
  t.after(() => genesis.destroy());
  assert.equal(genesis.getText('only-in-old-snapshot').toString(), '');
  const stripped = await c.createHistoryCheckpoint(
    genesis,
    key,
    authority,
    input.producer,
    input.heads,
    old,
    f.sign,
  );
  await assert.rejects(
    c.admitHistoryCheckpoint(stripped, key, authority, input.producer, verifying, f.sign),
    /omits accepted writing/,
  );
});
