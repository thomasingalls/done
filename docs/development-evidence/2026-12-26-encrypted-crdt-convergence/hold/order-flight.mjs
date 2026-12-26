import assert from 'node:assert/strict';
import { device, frame } from '../continuity/device.mjs';
import { online } from '../continuity/cuts.mjs';
import { position } from '../precommit/cases.mjs';
import { setup, kinds } from './setup.mjs';
import { writer, drain } from './order-cases.mjs';
import { accepted } from './accepted.mjs';

// Work that is already under way when the comparison runs.
export async function check(env) {
  const { page, actors, source, request, connectTransport } = env;
  const d = device(env),
    initial = source.getText('master').toString();
  await d.save('empty');
  await connectTransport();
  const r = await setup(env, d);
  const peers = await accepted(env);
  const write = writer(env);
  for (const kind of kinds)
    for (const id of [73, 74]) await r.save(kind + id, kind === 'reduced', id);
  await write('existing', 1, 73, [], (m) => m.insert(0, 'A'));

  // 1. The history this turn is about to read is shortened by two other devices first.
  await page.exposeFunction('shorten', async () => {
    await peers.create('existing');
    await peers.admit('new');
    await write('existing', 2, 75, [], (m) => m.insert(m.length, '.'));
    await peers.create('existing');
    await peers.admit('new');
    const { catalog } = await request('existing', 'read', 'latest');
    await request('existing', 'prune', { latest: catalog.latest, previous: catalog.previous });
  });
  await d.restore('ordinary74', 92);
  const zero = await r.cut();
  await r.arm({ rule: 'whole', stop: false });
  await page.evaluate(() => {
    trial.between = async () => {
      delete trial.between;
      await shorten();
    };
  });
  assert.equal((await r.step(actors.existing)).kind, 'trial-wait');
  assert.deepEqual(await r.cut(), zero);
  await r.check('B!' + initial);
  assert.equal(await drain(r.step, actors.existing), 'trial-current');
  await r.check('AB!' + initial + '.');
  position(await r.cut(), 2, 0, 2);
  await d.close();
  console.log('pruned before it was read: waited at 0/0, next turns installed snapshot 2, AB!_.');
  for (const kind of kinds) {
    await d.restore(kind + 73, 92);
    const start = await r.cut();
    await r.arm({ rule: 'whole', stop: false });
    assert.equal((await r.step(actors.existing)).kind, 'trial-hold');
    await online(page, false);
    await r.cold('B!' + initial, start);
    await d.close();
  }
  console.log('same history with the shared identifier: held at 0/0 on both stores, B!_');

  // 2. An upload is accepted and its reply is lost. This device cannot tell.
  await d.restore('empty', 76);
  await online(page, false);
  const e = await d.edit('E', 0);
  await d.reopen(73);
  await d.edit('B!', 0);
  await online(page);
  await page.evaluate(() => {
    const send = window.fetch;
    window.fetch = async (input, init) => {
      const reply = await send(input, init);
      if (!trial.lose || !new URL(input).pathname.endsWith('/delivery/submit')) return reply;
      return new Response(null, { status: 503 });
    };
  });
  const send = () => page.evaluate(() => drainOne());
  const own = () =>
    request('existing', 'read', 'catalog').then(
      ({ heads }) =>
        heads.find((h) => ![actors.existing, actors.new].includes(h.credentialId))?.position ?? 0,
    );
  // The reader's own starting upload comes first and is answered normally.
  await r.arm({ rule: 'scoped', stop: false });
  assert.equal((await send()).kind, 'progress');
  await page.evaluate(() => (trial.lose = true));
  const before = await own();
  const lost = await send();
  assert.equal(lost.kind, 'unknown');
  const uploaded = await own();
  assert(uploaded > before);
  assert.equal(lost.acceptedThrough, before);
  // Another device read E from that upload and deletes it. Nobody has seen B and A together.
  await write('new', 1, 77, [frame(e)], (m) => m.delete(0, 1));
  assert.equal((await r.step(actors.new)).kind, 'progress');
  await r.check('B!' + initial);
  assert.equal((await r.step(actors.existing)).kind, 'trial-hold');
  position(await r.cut(), 0, 1);
  console.log('reply lost: genuine deletion of E admitted, the disputed stream held at 0, B!_');
  await page.evaluate(() => (trial.lose = false));
  const resolved = await send();
  assert.equal(resolved.kind, 'progress');
  assert.equal(resolved.acceptedThrough, uploaded);
  for (let i = 0; i < 8 && (await send()).kind !== 'idle'; i++);
  assert.equal((await r.step(actors.existing)).kind, 'trial-hold');
  const cut = await r.cut();
  await online(page, false);
  await r.cold('B!' + initial, cut);
  console.log(
    'sending again resolves it with the same bytes, without the receive lane. Still held',
  );
  await d.close();
}
