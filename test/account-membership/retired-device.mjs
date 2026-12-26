import { appendFileSync } from 'node:fs';
import assert from 'node:assert/strict';
import { generateKeyPairSync, randomBytes } from 'node:crypto';
import { signed } from '../account-ceremony/exchange-oracle.mjs';
import {
  historyExchangeMessage,
  verifyHistoryCheckpointPage,
} from '../../account-protocol/historyExchange.ts';
import { decodeInboundRequest } from '../../account-protocol/inboundTransport.ts';
import { decodeSubmit } from '../../account-protocol/deliveryTransport.ts';
import { retiredDeviceBundle } from './retired-device-build.mjs';

export async function reducedDeviceInstall(
  t,
  membershipReadingFixture,
  checkOrdinaryConflict = false,
  { hintBeforeRead = false, inspectBeforeDispute = false, reduceFirst = false, proofFault, admitNext } = {},
) {
  const { chromium } = await import('@playwright/test');
  const browser = await chromium.launch({ headless: true });
  t.after(() => browser.close());
  const page = await browser.newPage();
  await page.route('http://localhost:4999/**', (r) =>
    r.fulfill({
      contentType: 'text/html',
      body: '<!doctype html><title>Disposable reduced Account</title>',
    }),
  );
  await page.goto('http://localhost:4999/');
  await page.evaluate(await retiredDeviceBundle(checkOrdinaryConflict, hintBeforeRead));
  assert.equal(await page.evaluate(() => MembershipActivation.fakeStorage()), true);
  const signing = generateKeyPairSync('ed25519'),
    wrapping = generateKeyPairSync('x25519');
  const material = (p) => ({
    private: p.privateKey.export({ format: 'der', type: 'pkcs8' }).toString('hex'),
    public: p.publicKey.export({ format: 'der', type: 'spki' }).subarray(-32).toString('hex'),
  });
  const pending = await page.evaluate((keys) => window.MembershipActivation.seed(keys), {
    signing: material(signing),
    wrapping: material(wrapping),
  });
  const f = await membershipReadingFixture(t, {
    nextCandidate(x) {
      const entry = x.candidate();
      return {
        ...entry,
        key: signing.privateKey,
        input: {
          ...entry.input,
          candidate: {
            ...entry.input.candidate,
            credentialId: pending.participant.id,
            sPub: pending.participant.sPub,
            wPub: pending.participant.wPub,
          },
        },
      };
    },
    createWrap: (kg, e) =>
      page.evaluate(
        ({ key, recipient, transcript }) =>
          window.MembershipActivation.wrap(key, recipient, transcript),
        {
          key: kg.toString('hex'),
          recipient: pending.participant.wPub,
          transcript: e.approval.payload.transcriptHash,
        },
      ),
  });
  const { x, Y, source, client: c } = f;
  await page.exposeFunction('fixtureCheckpoint', (body) =>
    x.authority.owner.readMembershipCheckpoint(x.f.core, body),
  );
  await page.exposeFunction('fixtureHistory', (body) =>
    x.authority.owner.exchangeHistoryCheckpoint(x.f.core, body),
  );
  let primaryWidths;
  await page.exposeFunction('fixtureRead', async (bytes, allowPruned = false) => {
    if (primaryWidths) {
      const r = decodeInboundRequest(new Uint8Array(bytes));
      if (r.publisher === x.context.existing.id) primaryWidths.push([r.after, r.limit]);
    }
    const result = await x.authority.owner.readInbound(x.f.core, new Uint8Array(bytes));
    // What the real route answers for uploads that were pruned (phase 887).
    if (allowPruned && result.reason === 'unavailable') return result.reason;
    assert.equal(result.kind, 'decision');
    return [...result.bytes];
  });
  await page.exposeFunction('fixturePasskey', (challenge) => {
    const assertion = x.account.key.assert({
      options: { challenge: Buffer.from(challenge).toString('base64url') },
    });
    return {
      credentialId: assertion.id,
      ...Object.fromEntries(
        ['authenticatorData', 'clientDataJSON', 'signature'].map((field) => [
          field,
          [...Buffer.from(assertion.response[field], 'base64url')],
        ]),
      ),
    };
  });
  await page.evaluate(
    ({ slotId, code, content }) => window.MembershipActivation.retain(slotId, code, content),
    {
      ...pending,
      content: f.saved.content,
    },
  );
  const authority = { base: f.authority.base, ...f.authority.proofs };
  await page.evaluate(
    ({ slotId, code, authority }) => window.MembershipActivation.install(slotId, code, authority),
    { ...pending, authority },
  );

  await page.evaluate(({ p, pin }) => MembershipActivation.activate(p.slotId, p.code, pin, false), {
    p: pending,
    pin: x.authority.pin,
  });
  // The activation-only fixture saves its partial setup envelope. The generated active slot has no unfinished connection.
  await page.evaluate((p) => MembershipActivation.finishFixtureSetup(p.slotId, p.code), pending);
  const open = () =>
    page.evaluate(({ p, pin, id }) => MembershipActivation.openEditor(p.slotId, p.code, pin, id), {
      p: pending,
      pin: x.authority.pin,
      id: x.context.principalId,
    });
  await open();
  const hub = await c.verifyMembershipChain(f.authority.proofs, f.authority.base);
  const authorityForHistory = c.historyMembership(hub.history);
  const actors = { existing: x.context.existing.id, new: x.context.candidate.id };
  const prv = (role) => async (bytes) => signed(x.keys[role], bytes);
  const send = async (role, n, change, doc = source) => {
    const sv = Y.encodeStateVector(doc);
    change();
    const w = x.make(n, '', {
      epoch: 5,
      credential: actors[role],
      signer: x.keys[role],
      generationKey: f.kg,
      updates: [Y.encodeStateAsUpdate(doc, sv)],
    });
    const reply = await x.deliveryCall(w);
    assert.equal(reply.kind, 'decision');
    assert.equal(JSON.parse(Buffer.from(reply.bytes).toString())[2], 'accepted');
  };
  const append = (ch) => source.getText('master').insert(source.getText('master').length, ch);
  const request = async (role, action, payload) => {
    const req = {
      v: 1,
      kind: 'history-checkpoint-request',
      workspaceId: x.workspace,
      lineageId: x.context.lineageId,
      epoch: 5,
      head: f.authority.proofs.continuations.at(-1).head,
      credentialId: actors[role],
      nonce: randomBytes(32).toString('hex'),
      expiresAt: Date.now() + 30000,
      action,
      payload,
      signature: '00'.repeat(64),
    };
    req.signature = await prv(role)(await historyExchangeMessage(req));
    const res = await x.authority.owner.exchangeHistoryCheckpoint(x.f.core, req);
    assert.equal(res.ok, true, res.refusal);
    await verifyHistoryCheckpointPage(res.page, req, x.authority.pin);
    return res.page;
  };
  const depth = Number(process.env.FOLD_DEPTH || 14);
  let a = 0;
  const readPeer = async (publisher) => {
    const { request, result } = await page.evaluate(async (id) => {
      globalThis.fixturePublisher = id;
      const request = [...(await globalThis.retiredDevice.prepareRead())];
      const result = await globalThis.retiredDevice.receivePage(
        new Uint8Array(await fixtureRead(request)),
      );
      return { request, result };
    }, publisher);
    const signedRead = decodeInboundRequest(Uint8Array.from(request));
    assert.equal(signedRead.publisher, publisher);
    return { ...result, after: signedRead.after };
  };
  const readA = () => readPeer(actors.existing);
  async function grow(count) {
    const startRows = count;
    // Each signed position contributes one heads row plus one saved row per update.
    while (count) {
      const rows = Math.min(count === 257 ? 255 : 256, count);
      assert(rows >= 2);
      const updates = [];
      const collect = (u) => updates.push(u);
      source.on('update', collect);
      try {
        for (let i = 1; i < rows; i++) append('x');
      } finally {
        source.off('update', collect);
      }
      const r = await x.deliveryCall(
        x.make(++a, '', {
          epoch: 5,
          credential: actors.existing,
          signer: x.keys.existing,
          generationKey: f.kg,
          updates,
        }),
      );
      assert.equal(JSON.parse(Buffer.from(r.bytes).toString())[2], 'accepted');
      const received = await readA();
      assert.equal(received.kind, 'received', JSON.stringify(received));
      count -= rows;
      if (a % 32 === 0)
        process.stderr.write(
          'Generated signed control rows ' + (startRows - count) + '/' + startRows + '\n',
        );
    }
  }
  async function connectTransport() {
    await page.exposeFunction('fixtureSubmit', async (bytes) => {
      const decision = await x.authority.owner.decideSubmission(
        x.f.core,
        decodeSubmit(new Uint8Array(bytes)),
      );
      assert.equal(decision.kind, 'decision');
      return [...decision.bytes];
    });
    await page.evaluate(async (individualFallback) => {
      delete globalThis.fixturePublisher;
      Object.defineProperty(navigator, 'onLine', { configurable: true, get: () => true });
      window.fetch = async (input, init) => {
        const path = new URL(input).pathname;
        if (path === '/account/history/v1/checkpoint') {
          const reply = await fixtureHistory(JSON.parse(init.body));
          return new Response(JSON.stringify(reply), {
            headers: { 'Content-Type': 'application/json' },
          });
        }
        if (path === '/account/delivery/submit') {
          return new Response(new Uint8Array(await fixtureSubmit([...init.body])), {
            headers: { 'Content-Type': 'application/octet-stream' },
          });
        }
        if (individualFallback && path === '/account/delivery/read-v2-batch')
          return new Response(null, { status: 404 });
        if (path === '/account/delivery/read-v2') {
          const reply = await fixtureRead([...init.body], true);
          if (reply === 'unavailable')
            return new Response(JSON.stringify({ v: 1, kind: 'unknown', reason: reply }), {
              status: 409,
              headers: { 'Content-Type': 'application/json' },
            });
          return new Response(new Uint8Array(reply), {
            headers: { 'Content-Type': 'application/octet-stream' },
          });
        }
        throw Error('Unexpected fixture transport');
      };
    }, checkOrdinaryConflict === 'batched');
  }
  if (checkOrdinaryConflict === 'snapshot') {
    const { checkSnapshotContradiction } = await import('./snapshot-contradiction.mjs');
    return checkSnapshotContradiction({
      t,
      page,
      x,
      f,
      c,
      Y,
      source,
      actors,
      send,
      request,
      prv,
      open,
      connectTransport,
      pending,
      authorityForHistory,
      admitNext,
    });
  }
  if (checkOrdinaryConflict) {
    const { checkPublisherQuarantine } = await import('./identity-quarantine.mjs');
    // Activation reads before the generated conflicting history exists. Observe only this scenario.
    if (hintBeforeRead) primaryWidths = [];
    const checked = await checkPublisherQuarantine(checkOrdinaryConflict, {
      page,
      Y,
      x,
      generationKey: f.kg,
      actors,
      send,
      append,
      readPeer,
      open,
      connectTransport,
      inspectBeforeDispute,
      reduceFirst,
      proofFault,
    });
    if (hintBeforeRead) {
      // Manual discovery, hinted range, isolated good prefix, disputed entry, cold retry.
      assert.deepEqual(primaryWidths, [
        [0, 1],
        [1, 4],
        [1, 1],
        [2, 1],
        [2, 1],
      ]);
    }
    return checked;
  }
  if (process.env.ORDINARY_PEER_ROWS) {
    const n = Number(process.env.ORDINARY_PEER_ROWS);
    const count = () =>
      page.evaluate(async () => {
        const image = await MembershipActivation.ordinaryImage();
        const [content] = image.filter((db) => db.stores.some((s) => s.name === 'outbound'));
        return content.stores
          .filter((s) => ['outbound', 'heads', 'content'].includes(s.name))
          .reduce((n, s) => n + s.keys.length, 0);
      });
    await grow(n - (await count()));
    assert.equal(await count(), n);
    const { measurePeer } = await import('../ordinary-replay/member-worker.mjs');
    return measurePeer({
      page,
      pending,
      x,
      actors,
      size: n,
      sendPeer: () => send('existing', ++a, () => append('P')),
      startPosition: a,
    });
  }
  await grow(depth - 14);
  await send('existing', ++a, () => append(' First cut.'));
  await readA();
  const checkpointDoc = new Y.Doc({ gc: false });
  t.after(() => checkpointDoc.destroy());
  Y.applyUpdate(checkpointDoc, Y.encodeStateAsUpdate(source));
  await send(
    'new',
    1,
    () => {
      const card = new Y.Map(),
        text = new Y.Text();
      text.insert(0, 'Card from peer');
      for (const [k, v] of Object.entries({
        id: 'late-card',
        text,
        author: x.context.principalId,
        origin: null,
        createdAt: '2026-11-29T00:00:00Z',
      }))
        card.set(k, v);
      checkpointDoc.getMap('cards').set('late-card', card);
    },
    checkpointDoc,
  );
  const inventory = await request('existing', 'read', 'latest');
  const cp = await c.createHistoryCheckpoint(
    checkpointDoc,
    new Uint8Array(f.kg),
    authorityForHistory,
    actors.existing,
    inventory.heads,
    null,
    prv('existing'),
    inventory.sources,
  );
  const receipt = await c.admitHistoryCheckpoint(
    cp,
    new Uint8Array(f.kg),
    authorityForHistory,
    actors.new,
    checkpointDoc,
    prv('new'),
  );
  await request('existing', 'publish', cp);
  await request('new', 'admit', receipt);
  // The past cut is A1. This device receives A2 but still has no receipt for B1.
  await send('existing', ++a, () => append(' Later independently received.'));
  await readA();
  await connectTransport();
  await page.evaluate(async () => {
    for (let i = 0; i < 8; i++) {
      const step = await globalThis.drainOne();
      if (step.kind === 'idle') return;
      if (step.kind !== 'progress') throw Error('Unsettled generated writer: ' + step.kind);
    }
    throw Error('Generated startup writing did not settle');
  });
  const reduced = await page.evaluate(async (measuring) => {
    const d = globalThis.retiredDevice;
    let removal;
    for (let attempt = 0; attempt < 20; attempt++) {
      removal = await d.removeLocalHistory(0);
      if (!measuring || removal.kind === 'removed') break;
      if (
        !['activity-or-journal', 'already-preparing'].includes(removal.reason) &&
        !['checkpoint-saved', 'preparation-saved'].includes(removal.kind)
      )
        break;
      await new Promise((r) => setTimeout(r, 150));
    }
    if (removal.kind !== 'removed') throw Error('Physical reduction: ' + JSON.stringify(removal));
    return {
      revision: removal.revision,
      removed: removal.removed,
      cards: d.workspace.read().cards.map((c) => c.id),
    };
  }, !!process.env.FOLD_MEASURE);
  assert.equal(reduced.revision, 1);
  assert(reduced.removed > 0);
  assert(!reduced.cards.includes('late-card'));
  await new Promise((resolve) => setTimeout(resolve, 350)); // Generated startup editing has settled.
  if (process.env.FOLD_MEASURE) {
    assert.equal(reduced.removed, depth);
    await grow(Number(process.env.FOLD_SUFFIX || 1024));
    await page.evaluate(() => {
      delete globalThis.fixturePublisher;
    });
    const mode = process.env.FOLD_MEASURE;
    const { foldMeasurement } = await import('./fold-measurement.mjs');
    if (process.env.FOLD_FAULT === 'outbound') {
      await page.evaluate(async () => {
        const w = globalThis.retiredDevice.workspace;
        const at = w.read().master.length;
        await w
          .text({ kind: 'master' })
          .input(
            { name: 'insert', text: 'Own suffix.' },
            { ranges: [{ anchor: at, head: at }], main: 0 },
          ).accepted;
        await w.whenDurable();
        for (let i = 0; i < 12; i++) {
          const step = await globalThis.drainOne();
          if (step.kind === 'idle') return;
          if (step.kind !== 'progress') throw Error('Invalid own-suffix fixture');
        }
        throw Error('Unsettled own-suffix fixture');
      });
      await new Promise((resolve) => setTimeout(resolve, 400));
    }
    if (process.env.FOLD_FAULT) {
      const refused = await page.evaluate(async () => {
        let kind;
        try {
          kind = await globalThis.retiredReceive();
        } catch {
          kind = 'refused';
        }
        return {
          injected: globalThis.injectedFoldFault === true,
          fullRetries: globalThis.foldFallbacks ?? 0,
          published: globalThis.retiredObservation.verifiedAt !== undefined,
          kind: typeof kind === 'string' ? kind : !!kind,
        };
      });
      assert.equal(refused.injected, true);
      assert.equal(refused.published, false);
      assert.equal(refused.kind, 'refused');
      appendFileSync(
        process.env.FOLD_RESULTS,
        JSON.stringify({
          reader: process.env.FOLD_READBACK,
          fault: process.env.FOLD_FAULT,
          ...refused,
        }) + '\n',
      );
      return;
    }
    const row = await page.evaluate(foldMeasurement, mode);
    row.reader = process.env.FOLD_READBACK;
    if (process.env.FOLD_READBACK === 'suffix') {
      row.incrementalInstalls = await page.evaluate(() => globalThis.foldExtensionCount ?? 0);
      if (process.env.FOLD_FORCE_DECLINE) {
        row.fullRetries = await page.evaluate(() => globalThis.foldFallbacks ?? 0);
        assert.equal(row.fullRetries, 1);
      }
      if (process.env.FOLD_COMPARE) {
        row.matchedFull = await page.evaluate(() => globalThis.foldCompared ?? 0);
        assert.equal(row.matchedFull, row.incrementalInstalls);
      }
      assert.ok(row.incrementalInstalls > 0, 'Actual committed install exercised cheaper readback');
    }
    row.depth = depth;
    row.suffix = Number(process.env.FOLD_SUFFIX || 1024);
    appendFileSync(process.env.FOLD_RESULTS, JSON.stringify(row) + '\n');
    t.diagnostic(JSON.stringify(row));
    return;
  }
  const installed = await page.evaluate(async () => {
    const d = globalThis.retiredDevice,
      observations = globalThis.retiredObservation;
    let edit, start;
    observations.onFenced = () => {
      start = performance.now();
      const n = d.workspace.read().master.length;
      edit = d.workspace
        .text({ kind: 'master' })
        .input(
          { name: 'insert', text: ' Concurrent typing.' },
          { ranges: [{ anchor: n, head: n }], main: 0 },
        )
        .accepted.then(() => performance.now());
    };
    const received = await globalThis.retiredReceive();
    const acceptedAt = await edit;
    await d.workspace.whenDurable();
    return {
      received,
      timings: {
        commit: observations.committedAt - start,
        verified: observations.verifiedAt - start,
        accepted: acceptedAt - start,
      },
      decisions: observations.decisions,
      view: d.workspace.read(),
    };
  });
  assert.equal(installed.received, true, JSON.stringify(installed.decisions));
  assert.deepEqual(installed.decisions, ['history-required', 'fence-required', 'installed']);
  const { commit, verified, accepted } = installed.timings;
  assert(
    commit > 0 && verified >= commit && accepted >= verified,
    'Input was queued through authenticated readback',
  );
  const assertWriting = (view) => {
    assert.equal(view.master.split(' Concurrent typing.').length, 2);
    assert.equal(
      view.cards.filter((c) => c.id === 'late-card' && c.text === 'Card from peer').length,
      1,
    );
    assert(view.master.includes(' Later independently received.'));
  };
  assertWriting(installed.view);
  await page.evaluate(() => MembershipActivation.closeEditor());
  await open();
  assertWriting(await page.evaluate(() => globalThis.retiredDevice.workspace.read()));
  t.diagnostic(
    JSON.stringify({
      revision: reduced.revision,
      removedRows: reduced.removed,
      results: installed.decisions,
      msFromKey: installed.timings,
    }),
  );
}
