import assert from 'node:assert/strict';
import { decodeSubmission } from '../../../../account-protocol/submission.ts';
import {
  fixtureAcceptance,
  head,
  response,
  signBytes,
  hash,
} from '../../../../test/account-decisions/oracle.mjs';
import { device } from '../continuity/device.mjs';
import { online } from '../continuity/cuts.mjs';
import { position } from '../precommit/cases.mjs';
import { setup, kinds } from './setup.mjs';
import { writer } from './order-cases.mjs';

// A held device then meets two signed uploads at one position of an unrelated stream. The rule of
// 30 November puts that first: keep both receipts, stop account networking, keep editing.
export async function check(env) {
  const { page, x, f, actors, source, readPeer, Y, connectTransport } = env;
  const d = device(env),
    initial = source.getText('master').toString();
  await d.save('empty');
  await connectTransport();
  const r = await setup(env, d);
  // Read S from the healthy stream first, then type B! while offline.
  await writer(env)('new', 1, 76, [], (m) => m.insert(m.length, 'S'));
  for (const kind of kinds) {
    await d.restore('empty', 73);
    await online(page);
    assert.equal((await readPeer(actors.new)).kind, 'received');
    await online(page, false);
    await d.edit('B!', 0);
    if (kind === 'reduced') await d.reduce();
    await d.save(kind);
  }
  await writer(env)('existing', 1, 73, [], (m) => m.insert(0, 'A'));
  const signer = fixtureAcceptance(
    { dbPath: x.f.path, pin: x.authority.pin, testOperatorKey: x.authority.key },
    x.workspace,
  );
  const other = new Y.Doc({ gc: false });
  env.t.after(() => other.destroy());
  other.clientID = 77;
  other.getText('master').insert(0, 'Z');
  // As in the existing fork test. The service signs a second acceptance for a used position.
  const forked = (request) => {
    const w = x.make(1, '', {
      epoch: 5,
      credential: actors.new,
      signer: x.keys.new,
      generationKey: f.kg,
      updates: [Y.encodeStateAsUpdate(other)],
    });
    const proof = response({
      kind: 'accepted',
      head: head(w.subject, '00'.repeat(32), 5, signer),
      leaf: w.subject,
    });
    const entry = [decodeSubmission(w.bytes).envelope, proof].map((b) =>
      Buffer.from(b).toString('hex'),
    );
    const body = ['done/private-read-page/v2', 2, hash(Buffer.from(request)), 1, 1, [entry]];
    return [
      ...Buffer.from(
        JSON.stringify([...body, signBytes(Buffer.from(JSON.stringify(body)), signer)]),
      ),
    ];
  };
  const kept = 'B!' + initial + 'S';
  await page.evaluate(() => {
    const send = window.fetch;
    globalThis.requests = 0;
    window.fetch = (...args) => (globalThis.requests++, send(...args));
  });
  const status = () =>
    page.evaluate(async () => ({
      notice: retiredDevice.sync.status.identityConflict,
      receive: (await retiredDevice.receiveStatus()).state,
      send: (await drainOne()).reason,
    }));
  const forkedState = { notice: 'signed-fork', receive: 'conflict', send: 'conflict' };
  const asked = async (opts) => {
    await page.evaluate((opts) => Object.assign(trial, opts) && (globalThis.requests = 0), opts);
    const { kind } = await r.step(actors.existing);
    return [kind, await page.evaluate(() => globalThis.requests)];
  };
  for (const kind of kinds) {
    await d.restore(kind, 92);
    await r.check(kept);
    await r.arm({ rule: 'whole', stop: false });
    assert.equal((await r.step(actors.existing)).kind, 'trial-hold');
    position(await r.cut(), 0, 1);
    const request = await page.evaluate(async (id) => {
      globalThis.fixturePublisher = id;
      return [...(await retiredDevice.prepareRead(0))];
    }, actors.new);
    const met = await page.evaluate(
      (b) => retiredDevice.receivePage(Uint8Array.from(b)),
      forked(request),
    );
    assert.equal(met.kind, 'conflict');
    assert.equal(met.recorded, true);
    assert.deepEqual(await status(), forkedState);
    const [before, sent] = await asked({ fork: false });
    assert.equal(before, 'trial-hold');
    assert(sent > 0);
    assert.deepEqual(await asked({ fork: undefined }), ['signed-fork', 0]);
    await r.check(kept);
    await online(page, false);
    await d.reopen();
    assert.deepEqual(await status(), forkedState);
    await r.check(kept);
    await d.edit('?', 0);
    console.log(
      kind.padEnd(8),
      'held, then a signed fork: both receipts kept, send and receive stopped, same after reopening, still editable. Requests after it:',
      sent,
      'before the rule yielded, then 0',
    );
    await d.close();
  }
}
