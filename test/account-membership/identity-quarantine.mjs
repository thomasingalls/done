import assert from 'node:assert/strict';

// All calls use the same unlocked generated owner and its signed service fixture.
export async function checkPublisherQuarantine(
  scenario,
  {
    page, Y, x, generationKey, actors, send, append, readPeer, open, connectTransport,
    inspectBeforeDispute, reduceFirst: reduced, history, proofFault,
  },
) {
  let position = 0;
  // First authenticated inspection saves this generated account's catalog.
  // Leave the scheduler off to put that write exactly between the receipts.
  const inspectHistory = () => page.evaluate(() =>
    retiredDevice.devices.history({ command: 'inspect', discardTarget: undefined, observedOwn() {} }),
  );
  const savedPosition = (publisher = actors.existing) =>
    page.evaluate((id) => globalThis.savedPublisherPosition(id), publisher);
  // Phase 888: give up the saved originals first, as automatic reduction does. From then on this
  // device has only its snapshot and the rows saved since.
  let revision = 0;
  const reduceFirst = async () => {
    if (!reduced) return;
    revision = await page.evaluate(async () => {
      for (let i = 0; i < 16; i++) {
        // A reduction waits for this device's own uploads.
        while (navigator.onLine && (await drainOne()).kind === 'progress');
        const r = await retiredDevice.removeLocalHistory(0);
        if (r.kind === 'removed') return r.revision;
        if (
          !['activity-or-journal', 'already-preparing', 'ineligible'].includes(r.reason) &&
          !['checkpoint-saved', 'preparation-saved'].includes(r.kind)
        )
          throw Error('Reduction withheld ' + JSON.stringify(r));
        await new Promise((resolve) => setTimeout(resolve, 150));
      }
      throw Error('Reduction did not settle');
    });
  };
  if (scenario === 'history-changed') {
    await connectTransport();
    await assert.rejects(inspectHistory());
    assert.equal(await page.evaluate(() => globalThis.ownerRetired()), true);
    return;
  }
  if (typeof scenario === 'string' && scenario.startsWith('history-')) {
    await connectTransport();
    const interrupted = scenario === 'history-interrupted';
    const result = await page.evaluate(async (interrupt) => {
      const d = retiredDevice,
        w = d.workspace;
      await w.text({ kind: 'master' }).input(
        { name: 'insert', text: 'generated local' },
        { ranges: [{ anchor: 0, head: 0 }], main: 0 },
      ).accepted;
      await w.whenDurable();
      const p = await d.outbound.prepareNextEnvelope();
      p.bytes.fill(0);
      const observe = globalThis.observeHistory();
      globalThis.interruptProgress = interrupt;
      let refused = false;
      try {
        await d.devices.history({ command: 'inspect', discardTarget: undefined, observedOwn() {} });
      } catch {
        refused = true;
      }
      const refreshed = observe();
      const sub = await d.outbound.prepareSubmission(p.position);
      sub.bytes?.fill(0);
      return {
        refused,
        armed: globalThis.interruptProgress,
        ready: sub.kind,
        refreshed,
        saved: observe(),
      };
    }, interrupted);
    const invalidated = scenario === 'history-invalidated';
    const refreshed = { retained: !invalidated, invalidated: true, replays: 0, refreshes: 1 };
    assert.deepEqual(result, {
      refused: interrupted,
      armed: false,
      ready: 'ready',
      refreshed,
      saved: { ...refreshed, replays: invalidated ? 1 : 0 },
    });
    return;
  }
  if (scenario === 'AB' || scenario === 'BA') {
    if (inspectBeforeDispute) await connectTransport();
    const order = scenario;
    const role = (letter) => (letter === 'A' ? 'existing' : 'new');
    for (const letter of 'AB') {
      const doc = new Y.Doc({ gc: false });
      try {
        doc.clientID = 73;
        await send(role(letter), 1, () => doc.getText('master').insert(0, letter + '-marker'), doc);
      } finally {
        doc.destroy();
      }
    }
    if (proofFault) {
      await page.evaluate((phase) => {
        if (phase === 'before-load') globalThis.dropReceiptProof();
        else globalThis.proofFault = phase;
      }, proofFault);
      if (proofFault !== 'before-load') {
        await assert.rejects(readPeer(actors.existing), /Receive authority was superseded/);
        assert.equal(await page.evaluate(() => globalThis.proofFault), undefined);
        await page.evaluate(() => MembershipActivation.closeEditor());
        await open();
        assert.equal(await savedPosition(), 0);
      }
    }
    for (const [i, letter] of [...order].entries()) {
      if (i === 1 && inspectBeforeDispute) await inspectHistory();
      if (i === 1) await reduceFirst();
      const outcome = await page.evaluate(async (id) => {
        globalThis.fixturePublisher = id;
        const req = await retiredDevice.prepareRead();
        return retiredDevice.receivePage(new Uint8Array(await fixtureRead([...req])));
      }, actors[role(letter)]);
      assert.equal(outcome.recorded, i === 0);
      assert.equal(outcome.kind, i === 0 ? 'received' : 'publisher-stopped');
    }
    const evidence = await page.evaluate(() => ({
      first: retiredDevice.workspace.read().master,
      notice: retiredDevice.sync.status.identityConflict,
    }));
    assert(evidence.first.includes(order[0] + '-marker'));
    assert(!evidence.first.includes(order[1] + '-marker'));
    assert.deepEqual(evidence.notice, { refusedPublisher: actors[role(order[1])] });
    if (inspectBeforeDispute) {
      const disputed = actors[role(order[1])];
      assert.equal(await savedPosition(disputed), 0);
      await page.evaluate(() => MembershipActivation.closeEditor());
      await open();
      assert.equal(await page.evaluate(() => navigator.onLine), false);
      assert.equal(await savedPosition(disputed), 0);
      assert.equal(await page.evaluate(() => retiredDevice.workspace.read().master), evidence.first);
    }
    return;
  }
  if (scenario === 'half an emoji') {
    // Deleting its first half replaces the other half in the text this device shows. The upload
    // that brought it still says what it was, and a reduced device keeps that upload (phase 889).
    const emoji = async (role, value) => {
      const doc = new Y.Doc({ gc: false });
      doc.clientID = 73;
      await send(role, 1, () => doc.getText('master').insert(0, value), doc);
      doc.destroy();
    };
    const text = () => page.evaluate(() => retiredDevice.workspace.read().master);
    await emoji('existing', '\u{1F600}');
    assert.equal((await readPeer(actors.existing)).kind, 'received');
    await page.evaluate(async () => {
      const w = retiredDevice.workspace,
        at = w.read().master.indexOf('\u{1F600}');
      await w
        .text({ kind: 'master' })
        .input({ name: 'backspace' }, { ranges: [{ anchor: at, head: at + 1 }], main: 0 }).accepted;
      await w.whenDurable();
    });
    const shown = await text();
    assert(shown.includes('\ufffd') && !shown.includes('\u{1F600}'));
    await connectTransport();
    await reduceFirst();
    await emoji('new', '\u{1F601}!');
    assert.equal((await readPeer(actors.new)).kind, 'publisher-stopped');
    assert.equal(await text(), shown);
    await page.evaluate(() => MembershipActivation.closeEditor());
    await open();
    assert.equal(await text(), shown);
    return;
  }
  if (scenario === 'batched') {
    await connectTransport();
    for (const [id, text] of [
      [731, 'A'],
      [732, 'Good prefix'],
      [731, 'B-refused-tail'],
    ]) {
      const doc = new Y.Doc({ gc: false });
      try {
        doc.clientID = id;
        await send('existing', ++position, () => doc.getText('master').insert(0, text), doc);
      } finally {
        doc.destroy();
      }
    }
    const text = () => page.evaluate(() => retiredDevice.workspace.read().master);
    const first = await readPeer(actors.existing);
    assert.equal(first.kind, 'received');
    await reduceFirst();
    const next = () => page.evaluate(() => retiredDevice.receiveNext('generated-test-access'));
    if (inspectBeforeDispute) await inspectHistory();
    const retry = await next();
    assert.equal(retry.kind, 'retry-single', JSON.stringify(retry));
    assert.equal(retry.recorded, false);
    assert.equal(await savedPosition(), 1, 'the refused batch must not commit a partial prefix');

    // A different stream advances between the batch refusal and its single-position retry.
    await send('new', 1, () => append(' Independent peer.'));
    assert.equal((await readPeer(actors.new)).kind, 'received');
    await page.evaluate((id) => {
      globalThis.fixturePublisher = id;
    }, actors.existing);
    const prefix = await next();
    assert.equal(prefix.kind, 'received', JSON.stringify(prefix));
    assert.equal(prefix.recorded, true);
    assert.equal(await savedPosition(), 2);

    const refusal = await next();
    assert.equal(refusal.kind, 'publisher-stopped');
    assert.equal(refusal.recorded, false);
    assert.equal(await savedPosition(), 2, 'refusal advanced the disputed publisher');
    assert.deepEqual(await page.evaluate(() => retiredDevice.sync.status.identityConflict), {
      refusedPublisher: actors.existing,
    });
    const saved = await text();
    assert(saved.includes('Good prefix') && saved.includes('Independent peer.'));
    assert(!saved.includes('refused-tail'));

    await page.evaluate(() => MembershipActivation.closeEditor());
    await open();
    assert.equal(await page.evaluate(() => navigator.onLine), false);
    assert.equal(await savedPosition(), 2, 'cold replay advanced the disputed publisher');
    assert.equal(await text(), saved);

    await page.evaluate(() =>
      Object.defineProperty(navigator, 'onLine', { configurable: true, get: () => true }),
    );
    const repeated = await readPeer(actors.existing);
    assert.equal(repeated.after, 2, 'the signed retry must request the refused position again');
    assert.equal(repeated.kind, 'publisher-stopped');
    assert.equal(repeated.recorded, false);
    assert.equal(await savedPosition(), 2);
    assert.equal(await text(), saved);
    return;
  }
  if (scenario === 'unattributed') {
    const frames = ['A', 'BX'].map((text) => {
      const d = new Y.Doc({ gc: false });
      try {
        d.clientID = 0x6191;
        d.getText('master').insert(0, text);
        return [...Y.encodeStateAsUpdate(d)];
      } finally {
        d.destroy();
      }
    });
    await page.evaluate(async (frames) => {
      globalThis.legacyFixtureRead = true;
      await appendGeneratedContent(frames);
      await MembershipActivation.closeEditor();
    }, frames);
    await open();
    const previous = await page.evaluate(async () => {
      const w = retiredDevice.workspace,
        text = w.read().master;
      const at = text.indexOf('AX') + 2;
      if (at === 1) throw Error('Missing disputed legacy text');
      await w
        .text({ kind: 'master' })
        .input({ name: 'insert', text: '!' }, { ranges: [{ anchor: at, head: at }], main: 0 })
        .accepted;
      const result = w.exportEntries();
      await MembershipActivation.closeEditor();
      delete globalThis.legacyFixtureRead;
      return result;
    });
    await page.evaluate(() => {
      const openTransaction = IDBDatabase.prototype.transaction;
      globalThis.contentWriteTransactions = 0;
      IDBDatabase.prototype.transaction = function (...args) {
        if (args[1] === 'readwrite' && this.objectStoreNames.contains('outbound'))
          globalThis.contentWriteTransactions++;
        return openTransaction.apply(this, args);
      };
    });
    const oldActivations = await page.evaluate(() => globalThis.writerActivations);
    assert(oldActivations > 0);
    for (let i = 0; i < 2; i++) {
      await open();
      const view = await page.evaluate(async () => {
        const r = retiredDevice,
          w = r.workspace;
        const entries = w.exportEntries();
        const blocked = [];
        for (const action of [
          () => w.command({ kind: 'initialize' }),
          () => w.text({ kind: 'master' }),
          () => r.removeLocalHistory(0),
          () => r.compactContent(),
          () => r.receiveNext('generated-test-access'),
        ]) {
          try {
            await action();
            blocked.push(false);
          } catch {
            blocked.push(true);
          }
        }
        const v = {
          text: w.read().master,
          readOnly: w.identityReadOnly,
          entries,
          zip: [...w.exportArchive().slice(0, 4)],
          blocked,
          history: !!r.devices.history,
          scheduler: !!r.sync,
        };
        await MembershipActivation.closeEditor();
        return v;
      });
      assert.equal(
        await page.evaluate(() => globalThis.writerActivations),
        oldActivations,
        'read-only opening entered writer activation',
      );
      assert.equal(await page.evaluate(() => globalThis.contentWriteTransactions), 0);
      assert.equal(view.readOnly, true);
      assert(view.text.includes('AX!'));
      assert.deepEqual(view.entries, previous);
      assert.deepEqual(view.zip, [80, 75, 3, 4]);
      assert.deepEqual(view.blocked, Array(5).fill(true));
      assert.equal(view.history, false);
      assert.equal(view.scheduler, false);
    }
    return;
  }
  if (scenario === 'signed fork' || scenario === 'signed fork without overlapping clocks') {
    await connectTransport();
    const { decodeSubmission } = await import('../../account-protocol/submission.ts');
    const { fixtureAcceptance, head, response, signBytes, hash } =
      await import('../account-decisions/oracle.mjs');
    const testSigner = fixtureAcceptance(
      { dbPath: x.f.path, pin: x.authority.pin, testOperatorKey: x.authority.key },
      x.workspace,
    );
    for (const letter of ['A', 'B']) {
      const doc = new Y.Doc({ gc: false });
      doc.clientID =
        scenario === 'signed fork without overlapping clocks' && letter === 'B' ? 74 : 73;
      doc.getText('master').insert(0, letter);
      const w = x.make(1, '', {
        epoch: 5,
        credential: actors.existing,
        signer: x.keys.existing,
        generationKey,
        updates: [Y.encodeStateAsUpdate(doc)],
      });
      doc.destroy();
      if (letter === 'A') {
        assert.equal((await x.deliveryCall(w)).kind, 'decision');
        assert.equal((await readPeer(actors.existing)).kind, 'received');
      } else {
        const req = await page.evaluate(async () => [...(await retiredDevice.prepareRead(0))]);
        const proof = response({
          kind: 'accepted',
          head: head(w.subject, '00'.repeat(32), 5, testSigner),
          leaf: w.subject,
        });
        const body = [
          'done/private-read-page/v2',
          2,
          hash(Buffer.from(req)),
          1,
          1,
          [
            [
              Buffer.from(decodeSubmission(w.bytes).envelope).toString('hex'),
              Buffer.from(proof).toString('hex'),
            ],
          ],
        ];
        const bytes = Buffer.from(
          JSON.stringify([...body, signBytes(Buffer.from(JSON.stringify(body)), testSigner)]),
        );
        const r = await page.evaluate(
          (b) => retiredDevice.receivePage(Uint8Array.from(b)),
          [...bytes],
        );
        assert.equal(r.kind, 'conflict');
        assert(r.recorded);
      }
    }
    for (const reopening of [false, true]) {
      if (reopening) {
        await page.evaluate(() => MembershipActivation.closeEditor());
        await open();
      }
      const view = await page.evaluate(async () => ({
        text: retiredDevice.workspace.read().master,
        notice: retiredDevice.sync.status.identityConflict,
        receive: (await retiredDevice.receiveStatus()).state,
        send: (await drainOne()).reason,
      }));
      assert.equal(view.notice, 'signed-fork');
      assert(view.text.includes('A'));
      assert(!view.text.replace('Before sync began.', '').includes('B'));
      if (reopening) assert(view.text.endsWith('!'));
      assert.equal(view.receive, 'conflict');
      assert.equal(view.send, 'conflict');
      assert.equal(
        await page.evaluate(async () => (await retiredDevice.refreshAuthority()).kind),
        'paused',
      );
      await assert.rejects(
        page.evaluate((id) => retiredDevice.devices.remove(id), actors.existing),
        /halted by signed fork/,
      );
      await page.evaluate(async () => {
        const w = retiredDevice.workspace,
          at = w.read().master.length;
        await w
          .text({ kind: 'master' })
          .input({ name: 'insert', text: '!' }, { ranges: [{ anchor: at, head: at }], main: 0 })
          .accepted;
        await w.whenDurable();
      });
    }
    return;
  }
  const legacy = scenario === 'legacy';
  await connectTransport();
  await page.evaluate((v) => {
    globalThis.legacyAdmissionFixture = v;
  }, legacy);
  const inspect = () =>
    page.evaluate(() => ({
      text: retiredDevice.workspace.read().master,
      notice: retiredDevice.sync.status.identityConflict,
    }));
  const typeAfter = async (needle, letter) =>
    page.evaluate(
      async ({ needle, letter }) => {
        const w = retiredDevice.workspace;
        const text = w.read().master,
          index = text.indexOf(needle);
        if (index < 0) throw Error('Fixture text missing');
        const at = index + needle.length;
        await w
          .text({ kind: 'master' })
          .input({ name: 'insert', text: letter }, { ranges: [{ anchor: at, head: at }], main: 0 })
          .accepted;
        await w.whenDurable();
      },
      { needle, letter },
    );
  for (const value of ['A', 'BX']) {
    const doc = new Y.Doc({ gc: false });
    try {
      doc.clientID = 0x614627;
      await send('existing', ++position, () => doc.getText('master').insert(0, value), doc);
    } finally {
      doc.destroy();
    }
    if (inspectBeforeDispute && value === 'BX') await inspectHistory();
    const result = await readPeer(actors.existing);
    assert.equal(result.recorded, value === 'A' || legacy);
    assert.equal(result.kind, value === 'A' || legacy ? 'received' : 'publisher-stopped');
    if (value === 'A') await reduceFirst();
  }
  const reducing = () =>
    assert.rejects(
      page.evaluate((r) => retiredDevice.removeLocalHistory(r), revision),
      /coverage-identity-conflict/,
    );
  // A reduced device cannot say who brought which saved edit. It finds out when it next reduces.
  const unnamed = legacy && reduced;
  if (unnamed) {
    assert.equal((await inspect()).notice, undefined);
    await reducing();
  }
  const before = await inspect();
  const expected = legacy ? 'AX' : 'A';
  assert(before.text.includes(expected), JSON.stringify(before));
  if (!legacy) assert(!before.text.includes('X'));
  assert.deepEqual(before.notice, legacy ? true : { refusedPublisher: actors.existing });
  await typeAfter(expected, '!');
  for (const command of ['create', 'verify', 'prune']) {
    await page.evaluate(() => {
      delete globalThis.lastHistoryRefusal;
    });
    await assert.rejects(page.evaluate((c) => retiredDevice.devices.history(c), command));
    assert.equal(
      await page.evaluate(() => globalThis.lastHistoryRefusal),
      'coverage-identity-conflict',
    );
  }
  await reducing();
  await send('new', 1, () => append(' Third-device writing.'));
  await page.evaluate(
    async ({ stopped, healthy }) => {
      delete globalThis.fixturePublisher;
      for (let i = 0; i < 6; i++) {
        const req = await retiredDevice.prepareRead(),
          publisher = JSON.parse(new TextDecoder().decode(req))[6];
        if (publisher === stopped) throw Error('Selected the stopped publisher');
        const reply = await retiredDevice.receivePage(new Uint8Array(await fixtureRead([...req])));
        if (publisher === healthy && reply.kind === 'received') return;
      }
      throw Error('Starved the third device');
    },
    { stopped: unnamed ? undefined : actors.existing, healthy: actors.new },
  );
  assert((await inspect()).text.includes('Third-device writing.'));
  const accepted = () =>
    page.evaluate(async () => (await retiredDevice.outbound.deliveryStatus()).acceptedThrough);
  let sent = await accepted();
  if (unnamed) {
    // Phase 889: the others shorten the shared history, which covers writing not read here yet.
    // Nobody's stream is stopped on this device, so it may still catch up through their snapshot.
    const { historyPeers } = await import('./accepted-history.mjs');
    const peers = await historyPeers(history);
    await send('new', 2, () => append(' Only in a snapshot.'));
    await peers.snapshot();
    await send('new', 3, () => append(' Later.'));
    await peers.snapshot();
    await peers.prune();
    assert.equal(await page.evaluate(() => retiredReceive()), true);
    const caught = await inspect();
    assert(caught.text.includes('Only in a snapshot.'), JSON.stringify(caught));
    assert(caught.text.includes(expected + '!'), JSON.stringify(caught));
    assert.equal(caught.notice, true);
    assert.equal(await page.evaluate(() => !!retiredDevice.workspace.identityReadOnly), false);
    // It is still editable, and what it types goes out.
    sent = await accepted();
    await typeAfter('Later.', '?');
  }
  // Flush and submit through the device's own real outbound owner.
  await page.evaluate(async (sent) => {
    for (let i = 0; i < 24; i++) {
      const r = await drainOne();
      if (r.kind === 'idle') break;
      if (r.kind !== 'progress') throw Error('Own send ' + r.kind);
    }
    const end = await retiredDevice.outbound.deliveryStatus();
    if (end.acceptedThrough <= sent) throw Error('Own edit did not send');
  }, sent);
  await page.evaluate(() => MembershipActivation.closeEditor());
  await open();
  assert.equal(await page.evaluate(() => navigator.onLine), false);
  if (inspectBeforeDispute) assert.equal(await savedPosition(), 1);
  const reopened = await inspect();
  assert(reopened.text.includes(expected + '!'), JSON.stringify(reopened));
  assert(reopened.text.includes('Third-device writing.'));
  assert.equal(reopened.notice, legacy && !reduced ? true : undefined);
  assert.equal(await page.evaluate(() => globalThis.identityPending()), false);
  if (!legacy) {
    // After an offline reopen there is no durable copy of the refused position.
    await page.evaluate(() =>
      Object.defineProperty(navigator, 'onLine', { configurable: true, get: () => true }),
    );
    const repeat = await readPeer(actors.existing);
    assert.equal(repeat.after, 1);
    assert.equal(repeat.recorded, false);
    await assert.rejects(
      page.evaluate(() => retiredDevice.prepareRead()),
      /stream is conflicted/,
    );
    assert.equal(repeat.kind, 'publisher-stopped');
    assert((await inspect()).notice);
  }
}
