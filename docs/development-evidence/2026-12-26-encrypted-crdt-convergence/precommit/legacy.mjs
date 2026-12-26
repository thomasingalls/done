import assert from 'node:assert/strict';
import { cuts, online } from '../continuity/cuts.mjs';
import { reader, position } from './cases.mjs';
export async function check(env) {
  const { page, source, actors, request, c, f, send, prv, Y, authorityForHistory: auth } = env;
  const { initial, d, latest, install, update } = await cuts(
    env,
    async ({ d }) => {
      await d.restore('empty', 73);
      await online(page, false);
      await d.edit('B', 0);
      await d.reopen(91);
      await online(page, false);
      await d.edit('!', 1);
      await d.save('branch');
    },
    true,
  );
  const r = reader(env, d);
  // Create pre-existing disputes with the probe disabled. No patch to
  // replay, signature verification, the ledger or the resulting disk image.
  for (const reduced of [false, true]) {
    await d.restore('branch', 92);
    await online(page, false);
    if (reduced) await d.reduce();
    await d.reopen();
    await r.check('B!' + initial);
    await page.evaluate(() => {
      delete globalThis.trial;
    });
    if (reduced) assert.equal((await install()).installed, true);
    else await assert.rejects(install(), /This write capability is no longer live/);
    assert.equal(await page.evaluate(() => !!retiredObservation.committedAt), true);
    await d.close();
    await r.reset({ mode: 'fenced' });
    await d.start();
    const state = await page.evaluate(() => {
      const w = retiredDevice.workspace;
      return {
        ro: !!w.identityReadOnly,
        sync: !!retiredDevice.sync,
        text: w.read().master,
        md: w.exportEntries().find((e) => e.path === 'master.md')?.content,
      };
    });
    assert.deepEqual(state, {
      ro: !reduced,
      sync: reduced,
      text: '!' + initial + '.',
      md: '!' + initial + '.',
    });
    console.log(
      'legacy',
      reduced ? 'reduced' : 'ordinary',
      'readOnly',
      state.ro,
      'sync',
      state.sync,
      'cold text and export already lack B',
    );
    if (!reduced) await d.close();
  }
  // Offer a genuine later cut. A prior local contradiction must not be
  // described as a new publisher fault or silently overwritten.
  const peer = new Y.Doc({ gc: false });
  try {
    Y.applyUpdate(peer, update);
    const v = Y.encodeStateVector(source);
    const text = source.getText('master');
    await send('existing', 3, () => text.insert(text.length, '?'));
    Y.applyUpdate(peer, Y.encodeStateAsUpdate(source, v));
    const inv = await request('existing', 'read', 'latest');
    const cp = await c.createHistoryCheckpoint(
      source,
      new Uint8Array(f.kg),
      auth,
      actors.existing,
      inv.heads,
      latest,
      prv('existing'),
      inv.sources,
    );
    assert.equal(cp.manifest.sequence, 3);
    const admission = await c.admitHistoryCheckpoint(
      cp,
      new Uint8Array(f.kg),
      auth,
      actors.new,
      peer,
      prv('new'),
    );
    await request('existing', 'publish', cp);
    await request('new', 'admit', admission);
  } finally {
    peer.destroy();
  }
  const old = await r.cut();
  position(old, 2, 0, 2);
  const db = await r.disk();
  await r.reset({ mode: 'fenced' });
  const attempt = await install();
  const log = await r.inspect();
  assert.equal(attempt.installed, false);
  assert.equal(log.results.length, 1, JSON.stringify(log));
  assert.equal(log.results[0].prior, 'coverage-identity-conflict');
  assert.equal(log.committed, false);
  assert.equal(log.promoted, false);
  await r.unchanged(db);
  await r.cold('!' + initial + '.', old);
  console.log(
    'older conflict observed before considering snapshot 3. No new commit. Snapshot 2 and positions retained.',
  );
  await d.close();
}
