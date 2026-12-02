import test from 'node:test';
import assert from 'node:assert/strict';
import { client as c } from './client.mjs';
import { fixture, signed, message } from '../account-membership/fixtures.mjs';
import { checkpointFixture } from '../account-membership/replacement-checkpoint-fixture.mjs';
/** `doc` stands for the independent replay of accepted writing; `local` for this device's own
 * document, which may hold writing the service never accepted (phase 571: no snapshot holds it). */
async function setup(t, two = false) {
  const f = fixture();
  const authority = two
    ? await c.verifyMembershipAnchor(f.f.base, f.f.successor, f.certification, f.anchor)
    : await c.verifyEarlyMembership(f.f.base);
  const p = c.membershipState(authority),
    doc = new c.Y.Doc({ gc: false }),
    local = new c.Y.Doc({ gc: false });
  doc.getMap('meta').set('schemaVersion', 4);
  doc
    .getMap('meta')
    .set('actor:' + p.principalId, { kind: 'human', name: 'Writer', color: 'blue' });
  doc.getText('master').insert(0, 'accepted writing');
  c.Y.applyUpdate(local, c.Y.encodeStateAsUpdate(doc));
  const key = new Uint8Array(32).fill(47),
    producer = f.context.existing.id;
  const sign = async (bytes) => signed(f.keys.existing, bytes);
  const create = (previous = null, heads = p.heads) =>
    c.createHistoryCheckpoint(doc, key, authority, producer, heads, previous, sign);
  t.after(() => {
    doc.destroy();
    local.destroy();
    key.fill(0);
  });
  return { f, p, authority, doc, local, key, producer, sign, create };
}
test('sole device can propose and admit repeated snapshots with exact ancestry and deletion coverage', async (t) => {
  const f = await setup(t),
    first = await f.create();
  const admission = await c.admitHistoryCheckpoint(
    first,
    f.key,
    f.authority,
    f.producer,
    f.doc,
    f.sign,
  );
  assert.equal(admission.selfAdmitted, 1);
  assert.deepEqual(
    await c.verifyHistoryCheckpointAdmission(admission, first, f.authority),
    admission,
  );
  const { signature: _, ct: _ct, ...body } = first;
  assert.deepEqual(
    Buffer.from(await c.historyCheckpointMessage(first)),
    message('done/history-checkpoint/v1', body),
  );
  // Accepted later: a deletion and an insertion. This device also holds writing never accepted.
  f.doc.getText('master').delete(0, 8);
  f.doc.getText('master').insert(f.doc.getText('master').length, ' + accepted later');
  f.local.getText('master').insert(f.local.getText('master').length, ' + never accepted');
  const second = await f.create(first);
  assert.equal(second.manifest.sequence, 2);
  assert.equal(second.manifest.parent, await c.historyCheckpointHash(first));
  assert.notEqual(first.salt, second.salt);
  assert.notEqual(first.nonce, second.nonce);
  const opened = await c.openHistoryCheckpoint(second, f.key, f.authority);
  try {
    assert.equal(opened.getText('master').toString(), ' writing + accepted later');
  } finally {
    opened.destroy();
  }
  assert.equal(
    (await c.admitHistoryCheckpoint(second, f.key, f.authority, f.producer, f.doc, f.sign))
      .selfAdmitted,
    1,
  );
  assert(f.key.every((v) => v === 47));
  await assert.rejects(c.openHistoryCheckpoint(second, new Uint8Array(32), f.authority));
  await assert.rejects(c.verifyHistoryCheckpointParent(second, null), /Missing/);
  await assert.rejects(
    c.verifyHistoryCheckpointParent(
      { ...second, manifest: { ...second.manifest, parent: 'ff'.repeat(32) } },
      first,
    ),
    /parent/,
  );
});
test('a second eligible device must admit, with both self-admission flag directions checked', async (t) => {
  const f = await setup(t, true),
    cp = await f.create();
  await assert.rejects(
    c.admitHistoryCheckpoint(cp, f.key, f.authority, f.producer, f.doc, f.sign),
    /admission authority/,
  );
  const other = f.f.context.candidate.id,
    sign = async (bytes) => signed(f.f.keys.new, bytes);
  const admission = await c.admitHistoryCheckpoint(cp, f.key, f.authority, other, f.doc, sign);
  assert.equal(admission.selfAdmitted, 0);
  for (const [credential, key, flag] of [
    [f.producer, f.f.keys.existing, 0],
    [other, f.f.keys.new, 1],
  ]) {
    const changed = { ...admission, admittingCredential: credential, selfAdmitted: flag };
    changed.signature = signed(key, await c.historyCheckpointAdmissionMessage(changed));
    await assert.rejects(c.verifyHistoryCheckpointAdmission(changed, cp, f.authority), /authority/);
  }
  await assert.rejects(c.verifyHistoryCheckpoint(cp, { ...f.authority }), /Unverified/);
});
test('independent accepted replay prevents admitting missing insertions or deletions', async (t) => {
  const f = await setup(t),
    cp = await f.create();
  f.doc.getText('master').insert(0, 'missing insert:');
  await assert.rejects(
    c.admitHistoryCheckpoint(cp, f.key, f.authority, f.producer, f.doc, f.sign),
    /omits/,
  );
  f.doc.getText('master').delete(0, f.doc.getText('master').length);
  await assert.rejects(
    c.admitHistoryCheckpoint(cp, f.key, f.authority, f.producer, f.doc, f.sign),
    /omits/,
  );
  const next = await f.create(cp);
  assert.notEqual(next.manifest.ds, cp.manifest.ds);
});
test('a genuinely signed false coverage claim still fails decryption/replay admission', async (t) => {
  const f = await setup(t),
    cp = await f.create();
  for (const field of ['sv', 'ds']) {
    const changed = structuredClone(cp);
    changed.manifest[field] = cp.manifest[field] === '00' ? '0101' : '00';
    changed.signature = await f.sign(await c.historyCheckpointMessage(changed));
    assert.deepEqual(await c.verifyHistoryCheckpoint(changed, f.authority), changed);
    await assert.rejects(c.openHistoryCheckpoint(changed, f.key, f.authority), /coverage/);
  }
  for (const mutate of [
    (v) => (v.salt = '11'.repeat(16)),
    (v) => (v.nonce = '11'.repeat(12)),
    (v) => (v.manifest.producer = '11'.repeat(16)),
    (v) => (v.manifest.epochHead = '11'.repeat(32)),
  ]) {
    const changed = structuredClone(cp);
    mutate(changed);
    await assert.rejects(c.openHistoryCheckpoint(changed, f.key, f.authority));
  }
});
test('pending dependencies refuse before a checkpoint is signed; inputs freeze before async signing', async (t) => {
  const f = await setup(t),
    source = new c.Y.Doc({ gc: false }),
    pending = new c.Y.Doc({ gc: false });
  t.after(() => {
    source.destroy();
    pending.destroy();
  });
  source.getText('master').insert(0, 'dependency');
  const sv = c.Y.encodeStateVector(source);
  source.getText('master').insert(source.getText('master').length, 'dependent');
  c.Y.applyUpdate(pending, c.Y.encodeStateAsUpdate(source, sv));
  assert(c.hasPendingUpdates(pending));
  let signedCount = 0;
  await assert.rejects(
    c.createHistoryCheckpoint(
      pending,
      f.key,
      f.authority,
      f.producer,
      f.p.heads,
      null,
      async () => {
        signedCount++;
        return '00'.repeat(64);
      },
    ),
    /dependencies/,
  );
  assert.equal(signedCount, 0);
  const creating = f.create();
  f.doc.getText('master').insert(0, 'later change');
  const cp = await creating,
    opened = await c.openHistoryCheckpoint(cp, f.key, f.authority);
  try {
    assert.equal(opened.getText('master').toString(), 'accepted writing');
  } finally {
    opened.destroy();
  }
});
test('finalized publishers cannot be omitted or advanced, and ancestry cannot rewind their cuts', async () => {
  const f = await checkpointFixture();
  const { history } = await c.verifyMembershipChain(
    { ...f.x.proofs, continuations: [f.rotation, f.admission] },
    f.x.f.f.base,
  );
  const authority = c.historyMembership(history),
    heads = f.checkpoint.heads;
  assert.deepEqual(c.verifyHistoryHeads(heads, authority), heads);
  await assert.rejects(
    async () =>
      c.verifyHistoryHeads(
        heads.filter((h) => h.credentialId !== f.x.target),
        authority,
      ),
    /omitted/,
  );
  const changed = structuredClone(heads);
  changed.find((h) => h.credentialId === f.x.target).position++;
  await assert.rejects(async () => c.verifyHistoryHeads(changed, authority), /cut/);
});

test('history ancestry and AEAD bind the complete handoff inventory', async (t) => {
  const f = await setup(t, true);
  const sources = [{ epoch: 3, head: f.p.head, kind: 'original', hash: 'ab'.repeat(32) }];
  const first = await c.createHistoryCheckpoint(
    f.doc,
    f.key,
    f.authority,
    f.producer,
    f.p.heads,
    null,
    f.sign,
    sources,
  );
  assert.deepEqual(first.sources, sources);
  await assert.rejects(
    c.createHistoryCheckpoint(f.doc, f.key, f.authority, f.producer, f.p.heads, first, f.sign),
    /omitted.*handoff/,
  );
  const changed = structuredClone(first);
  changed.sources[0].hash = 'cd'.repeat(32);
  changed.signature = await f.sign(await c.historyCheckpointMessage(changed));
  await assert.rejects(c.verifyHistoryCheckpoint(changed, f.authority), /source inventory/);
  changed.manifest.sourcesDigest = await c.historySourcesDigest(changed.sources);
  changed.signature = await f.sign(await c.historyCheckpointMessage(changed));
  await c.verifyHistoryCheckpoint(changed, f.authority);
  await assert.rejects(
    c.openHistoryCheckpoint(changed, f.key, f.authority),
    undefined,
    'even a newly signed inventory cannot substitute the original AEAD binding',
  );
});

// Phase 571: a new snapshot holds exactly the accepted writing, and the verifying device requires
// the proposal to equal its own replay. Proposals here are made as the released producer made them
// (dc6003f2d, frozen in release-checkpoint.ts: the accepted replay merged with `extra`), or as a
// faulty or forged producer could, so that each case is the same at 0976dd619 and only the
// verifier differs. `c.release.admitHistoryCheckpoint` is the released verifier: it admits each.
const asReleased = (f, accepted, extra, previous = null) =>
  c.release.createHistoryCheckpoint(
    accepted,
    extra,
    f.key,
    f.authority,
    f.producer,
    f.p.heads,
    previous,
    f.sign,
  );
const verifier = (f) => ({ id: f.f.context.candidate.id, sign: (b) => signed(f.f.keys.new, b) });
const unaccepted = (e) =>
  e instanceof c.HistoryRefusal &&
  e.code === 'history-unaccepted-writing' &&
  e.message === 'History checkpoint holds writing that was not accepted';
const hexOf = (bytes) => Buffer.from(bytes).toString('hex');
const coverage = (doc) => {
  const parts = c.genesisCoverageParts(doc);
  return { sv: hexOf(parts.sv), ds: hexOf(parts.ds) };
};
function copy(t, doc, gc = false) {
  const next = new c.Y.Doc({ gc });
  t.after(() => next.destroy());
  c.Y.applyUpdate(next, c.Y.encodeStateAsUpdate(doc));
  return next;
}
const LONG = ' and more, in a run of text longer than thirty-two characters';
const changes = [
  // State vector unchanged: only the delete set grows.
  ['an extra deletion only', (d) => d.getText('master').delete(0, 9)],
  ['an extra insertion only', (d) => d.getText('master').insert(16, ' never accepted')],
  ['an extra insertion only, long', (d) => d.getText('master').insert(16, LONG)],
  [
    'text changed beyond the cut',
    (d) => {
      d.getText('master').delete(0, 16);
      d.getText('master').insert(0, 'after');
    },
  ],
  [
    'text changed beyond the cut, long',
    (d) => {
      d.getText('master').delete(0, 16);
      d.getText('master').insert(0, 'after' + LONG);
    },
  ],
];
test('a second device and a sole device refuse a snapshot holding an extra deletion, an extra insertion or text changed beyond its cut, which the released verifier admitted (phase 571)', async (t) => {
  for (const two of [true, false])
    for (const [name, change] of changes) {
      const f = await setup(t, two);
      const extra = copy(t, f.doc);
      change(extra);
      const cp = await asReleased(f, f.doc, extra);
      const opened = await c.openHistoryCheckpoint(cp, f.key, f.authority);
      try {
        assert.notEqual(opened.getText('master').toString(), 'accepted writing', name);
        if (name === 'an extra deletion only')
          assert.equal(coverage(opened).sv, coverage(f.doc).sv, 'state vector unchanged');
      } finally {
        opened.destroy();
      }
      const v = two ? verifier(f) : { id: f.producer, sign: f.sign };
      const old = await c.release.admitHistoryCheckpoint(
        cp,
        f.key,
        f.authority,
        v.id,
        f.doc,
        v.sign,
      );
      assert.equal(old.selfAdmitted, two ? 0 : 1, name);
      await assert.rejects(
        c.admitHistoryCheckpoint(cp, f.key, f.authority, v.id, f.doc, v.sign),
        unaccepted,
        name,
      );
    }
});
test('the outside reviewer’s case: a second credential no longer admits a snapshot whose text changed from "before" to "after" beyond its cut (phase 571)', async (t) => {
  // test/.../plan-review-evidence/device-probe.mjs.txt in the phase 569 record, against this build.
  const f = await setup(t, true);
  const doc = new c.Y.Doc({ gc: false }),
    peer = new c.Y.Doc({ gc: false });
  t.after(() => {
    doc.destroy();
    peer.destroy();
  });
  doc.getMap('meta').set('schemaVersion', 4);
  doc
    .getMap('meta')
    .set('actor:' + f.p.principalId, { kind: 'human', name: 'Writer', color: 'blue' });
  doc.getText('master').insert(0, 'before');
  c.Y.applyUpdate(peer, c.Y.encodeStateAsUpdate(doc));
  peer.getText('master').delete(0, 6);
  peer.getText('master').insert(0, 'after');
  const cp = await asReleased(f, doc, peer),
    v = verifier(f);
  const opened = await c.openHistoryCheckpoint(cp, f.key, f.authority);
  try {
    assert.equal(opened.getText('master').toString(), 'after');
  } finally {
    opened.destroy();
  }
  assert.equal(
    (await c.release.admitHistoryCheckpoint(cp, f.key, f.authority, v.id, doc, v.sign))
      .selfAdmitted,
    0,
  );
  await assert.rejects(
    c.admitHistoryCheckpoint(cp, f.key, f.authority, v.id, doc, v.sign),
    unaccepted,
  );
});
/** Two documents with the same identifiers: one writer, the same operations, text of one length. */
function sameIdentifiers(t, f, text, deleted = 0) {
  const doc = new c.Y.Doc({ gc: false });
  t.after(() => doc.destroy());
  doc.clientID = 424242;
  doc.getMap('meta').set('schemaVersion', 4);
  doc
    .getMap('meta')
    .set('actor:' + f.p.principalId, { kind: 'human', name: 'Writer', color: 'blue' });
  doc.getText('master').insert(0, text);
  if (deleted) doc.getText('master').delete(0, deleted);
  return doc;
}
test('rewritten text under identifiers the service accepted is refused: the same insertions and deletions, other content, under and over 32 characters (phase 571)', async (t) => {
  for (const [accepted, forged] of [
    ['accepted writing', 'rewritten words!'],
    ['accepted:' + LONG, 'replaced:' + LONG],
  ]) {
    const f = await setup(t, true);
    const a = sameIdentifiers(t, f, accepted),
      forgedDoc = sameIdentifiers(t, f, forged),
      v = verifier(f);
    const cp = await asReleased(f, forgedDoc, new c.Y.Doc({ gc: false }));
    const opened = await c.openHistoryCheckpoint(cp, f.key, f.authority);
    try {
      assert.deepEqual(coverage(opened), coverage(a), 'the same identifiers and deletions');
      assert.equal(opened.getText('master').toString(), forged);
    } finally {
      opened.destroy();
    }
    // The released verifier merged the replay into the proposal, which keeps the proposal's text
    // for every identifier it already holds, so it admitted this.
    await c.release.admitHistoryCheckpoint(cp, f.key, f.authority, v.id, a, v.sign);
    await assert.rejects(
      c.admitHistoryCheckpoint(cp, f.key, f.authority, v.id, a, v.sign),
      unaccepted,
    );
  }
});
test('an exact snapshot is admitted by a sole device and by a second credential, also when the verifier’s replay splits its items differently and the proposal holds deleted text as placeholders (phase 571)', async (t) => {
  // Sole device, then a second credential: exactly the replay, a deletion included.
  for (const two of [false, true]) {
    const f = await setup(t, two);
    f.doc.getText('master').delete(0, 9);
    const cp = await asReleased(f, f.doc, new c.Y.Doc({ gc: false })),
      v = two ? verifier(f) : { id: f.producer, sign: f.sign };
    const a = await c.admitHistoryCheckpoint(cp, f.key, f.authority, v.id, f.doc, v.sign);
    assert.equal(a.selfAdmitted, two ? 0 : 1);
    if (!two) continue;
    // The verifier's replay with one of its items split where a transaction would have merged it
    // again: the same state, a different item boundary.
    const split = copy(t, f.doc);
    const items = () => split.store.clients.get(f.doc.clientID).length;
    const before = items();
    c.Y.getItemCleanStart({ doc: split, _mergeStructs: [] }, c.Y.createID(f.doc.clientID, 14));
    assert.equal(items(), before + 1);
    assert(c.sameDocState(split, f.doc));
    await c.admitHistoryCheckpoint(cp, f.key, f.authority, v.id, split, v.sign);
    // The proposal holds the deleted text as Yjs's content-free placeholders, as a collected
    // encoding of the same writing does, so its bytes and item boundaries differ from the replay's.
    const placeholders = copy(t, copy(t, f.doc, true));
    assert(c.sameDocState(placeholders, f.doc));
    assert.notEqual(
      hexOf(c.Y.encodeStateAsUpdate(placeholders)),
      hexOf(c.Y.encodeStateAsUpdate(f.doc)),
    );
    const held = await asReleased(f, placeholders, new c.Y.Doc({ gc: false }));
    await c.admitHistoryCheckpoint(held, f.key, f.authority, v.id, f.doc, v.sign);
  }
});
test('content deleted on both sides is not compared: a proposal that rewrites only text the replay also holds deleted is admitted, under and over 32 characters (phase 571; a documented limit, filed in the backlog)', async (t) => {
  // `sameDocState` falls back to comparing both documents normalised through a collecting Yjs
  // document, which keeps deleted items' identifiers and lengths but drops their content.
  for (const [accepted, forged] of [
    ['accepted writing', 'xxxxxxxx writing'],
    ['accepted:' + LONG + ' writing', 'replaced:' + LONG + ' writing'],
  ]) {
    const f = await setup(t, true);
    const length = accepted.length - ' writing'.length;
    const a = sameIdentifiers(t, f, accepted, length),
      forgedDoc = sameIdentifiers(t, f, forged, length),
      v = verifier(f);
    assert.equal(a.getText('master').toString(), ' writing');
    const cp = await asReleased(f, forgedDoc, new c.Y.Doc({ gc: false }));
    await c.admitHistoryCheckpoint(cp, f.key, f.authority, v.id, a, v.sign);
    const opened = await c.openHistoryCheckpoint(cp, f.key, f.authority);
    try {
      assert.equal(opened.getText('master').toString(), ' writing', 'nothing visible differs');
    } finally {
      opened.destroy();
    }
  }
});
