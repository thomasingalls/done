import assert from 'node:assert/strict';

// Two other devices upload different letters under one identifier. This device has read neither,
// so nothing here has noticed. Its own commands and its own handoff replay the accepted history.
export async function checkSnapshotContradiction({
  t, page, x, f, c, Y, source, actors, send, request, prv, open, connectTransport, pending,
  authorityForHistory, admitNext,
}) {
  await connectTransport();
  const history = (command) =>
    page.evaluate(
      (command) =>
        retiredDevice.devices.history(command).then(
          ({ sequence, pending }) => ({ sequence, pending }),
          (cause) => ({ code: cause.code }),
        ),
      command,
    );
  const waiting = async () => !!(await request('new', 'read', 'pending')).checkpoint;
  const key = () => new Uint8Array(f.kg);
  const start = Y.encodeStateAsUpdate(source);
  const type = async (role, position, writer, letter) => {
    const doc = new Y.Doc({ gc: false });
    t.after(() => doc.destroy());
    Y.applyUpdate(doc, start);
    doc.clientID = writer;
    await send(role, position, () => doc.getText('master').insert(0, letter), doc);
    return Y.encodeStateAsUpdate(doc);
  };
  // An ordinary history first: the same command makes a snapshot, which is then withdrawn.
  const healthy = await type('existing', 1, 71, 'H');
  assert.deepEqual(await history('create'), { sequence: 0, pending: 'waiting' });
  assert.equal(await waiting(), true);
  assert.equal((await history('discard')).pending, 'none');

  const a = await type('existing', 2, 73, 'A'),
    b = await type('new', 1, 73, 'C');
  const refused = { code: 'history-identity-conflict' };
  assert.deepEqual(await history('create'), refused);
  assert.equal(await waiting(), false, 'nothing may be proposed');

  // A build without the check proposes a snapshot that kept one letter. This one does not verify it.
  const kept = new Y.Doc({ gc: false });
  t.after(() => kept.destroy());
  for (const u of [start, healthy, a, b]) Y.applyUpdate(kept, u);
  const { heads, sources } = await request('existing', 'read', 'latest');
  await request(
    'existing',
    'publish',
    await c.createHistoryCheckpoint(
      kept, key(), authorityForHistory, actors.existing, heads, null, prv('existing'), sources,
    ),
  );
  assert.deepEqual(await history('verify'), refused);
  const { catalog } = await request('existing', 'read', 'catalog');
  assert.equal(catalog.sequence, 0, 'nothing may be admitted');
  assert.equal(await waiting(), true);

  // The person can still write here, and can still add a device.
  await page.evaluate(async () => {
    const w = retiredDevice.workspace;
    await w.text({ kind: 'master' }).input(
      { name: 'insert', text: 'Still writing. ' },
      { ranges: [{ anchor: 0, head: 0 }], main: 0 },
    ).accepted;
    await w.whenDurable();
    await MembershipActivation.closeEditor();
  });
  const proofs = f.authority.proofs,
    next = await admitNext(x, proofs.continuations.at(-1)),
    candidate = next.admission.epoch.preparation.context.candidate.credentialId;
  const authority = {
    base: f.authority.base,
    proofs: { ...proofs, continuations: [...proofs.continuations, next.admission] },
  };
  const handoff = await page.evaluate(
    ({ p, authority, candidate }) =>
      MembershipActivation.prepareHandoff(p.slotId, p.code, authority, candidate),
    { p: pending, authority, candidate },
  );
  const { history: members } = await c.verifyMembershipChain(authority.proofs, authority.base);
  const opened = await c.openReplacementCheckpoint(handoff, key(), c.historyMembership(members));
  try {
    const text = opened.getText('master').toString();
    // The accepted history, one of the two letters, and this device's own unsent writing.
    assert.match(text, /^(HA|AH|HC|CH)Still writing\. /);
  } finally {
    opened.destroy();
  }
  await open();
}
