import assert from 'node:assert/strict';

export async function check(kind, { page, Y, source, actors, send, readPeer, open }) {
  const distinct = kind === 'distinct';
  const base = source.getText('master').toString();
  const view = () =>
    page.evaluate(
      async ({ existing, new: other }) => ({
        text: retiredDevice.workspace.read().master,
        positionB: await globalThis.savedPublisherPosition(existing),
        positionFollow: await globalThis.savedPublisherPosition(other),
        refusal: retiredDevice.sync.status.identityConflict?.refusedPublisher === existing,
        pending: globalThis.identityPending(),
      }),
      actors,
    );
  // The receiver really types and saves A. Observe its actual fresh ID, never set it.
  // The first open can create local metadata. Reopen for a fresh writer before typing.
  await page.evaluate(() => MembershipActivation.closeEditor());
  await open();
  await page.evaluate(() =>
    Object.defineProperty(navigator, 'onLine', { configurable: true, get: () => true }),
  );
  const id = await page.evaluate(async () => {
    if (globalThis.legacyAdmissionFixture) throw Error('Expected live admission');
    const w = retiredDevice.workspace;
    await w
      .text({ kind: 'master' })
      .input({ name: 'insert', text: 'A' }, { ranges: [{ anchor: 0, head: 0 }], main: 0 }).accepted;
    await w.whenDurable();
    return globalThis.firstID();
  });

  assert.equal((await view()).text, 'A' + base);
  const doc = new Y.Doc({ gc: false });
  try {
    Y.applyUpdate(doc, Y.encodeStateAsUpdate(source));
    const text = doc.getText('master');
    assert.equal(id.clock, 0);
    assert(!doc.store.clients.has(id.client));
    const unused = () => [71, 72, 73, 74].find((n) => n !== id.client && !doc.store.clients.has(n));
    doc.clientID = distinct ? unused() : id.client;
    await send('existing', 1, () => text.insert(0, 'B'), doc);
    assert.equal(text.toString(), 'B' + base);
    // Construct the next publisher's delta on the B branch, with no A in sight.
    // The service accepts both signed uploads before the receiver reads either.
    doc.clientID = unused();
    await send('new', 1, () => (kind === 'insert' ? text.insert(1, '!') : text.delete(0, 1)), doc);
    const follow = async () => {
      const result = await readPeer(actors.new);
      assert.equal(result.kind, 'received');
      assert.equal(result.recorded, true);
    };
    const early = kind === 'delete-first';
    if (early) {
      await follow();
      assert.deepEqual(await view(), {
        text: base,
        positionB: 0,
        positionFollow: 1,
        refusal: false,
        pending: false,
      });
      assert.equal(
        await page.evaluate(() => retiredDevice.sync.status.identityConflict),
        undefined,
      );
    }
    const b = await readPeer(actors.existing);
    assert.equal(b.kind, distinct ? 'received' : 'publisher-stopped');
    assert.equal(b.recorded, distinct);
    const before = await view();
    if (distinct) assert(['AB' + base, 'BA' + base].includes(before.text));
    else assert.equal(before.text, (early ? '' : 'A') + base);
    assert.equal(before.positionB, Number(distinct));
    assert.equal(before.positionFollow, Number(early));
    assert.equal(before.refusal, !distinct);
    if (!early) await follow();
    const expected = {
      text: (kind === 'insert' ? 'A!' : distinct ? 'A' : '') + base,
      positionB: Number(distinct),
      positionFollow: 1,
      refusal: !distinct,
      pending: false,
    };
    assert.deepEqual(await view(), expected);
    await page.evaluate(() => MembershipActivation.closeEditor());
    await open();
    assert.equal(await page.evaluate(() => navigator.onLine), false);
    assert.deepEqual(await view(), { ...expected, refusal: false });
    assert.equal(await page.evaluate(() => retiredDevice.sync.status.identityConflict), undefined);
    console.log(
      kind,
      'final prefix',
      JSON.stringify(expected.text.slice(0, -base.length)),
      'cursors',
      expected.positionB,
      expected.positionFollow,
      'offline replay agrees',
    );
  } finally {
    doc.destroy();
  }
}
