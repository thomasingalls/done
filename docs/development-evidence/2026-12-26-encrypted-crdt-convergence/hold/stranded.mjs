import assert from 'node:assert/strict';
import { online } from '../continuity/cuts.mjs';
import { both } from './command.mjs';

// The present application, no experimental rule. One device noticed and stopped the publisher.
// Two others did not, and their ordinary snapshot and prune cover healthy writing it still needs.
export async function check(env) {
  const { page, actors, readPeer, request, d, r, peers, write, command, text } = await both(env);
  await d.restore('ordinary', 92);
  await online(page);
  assert.equal((await readPeer(actors.existing)).kind, 'publisher-stopped');
  await write('new', 1, 81, [], (m) => m.insert(m.length, 'S'));
  // Replay follows the order of generated device names, so either letter can be the one kept.
  const kept = (await peers.create('existing')).slice(0, 2);
  assert(['A!', 'B!'].includes(kept));
  await peers.admit('new');
  await write('new', 2, 82, [], (m) => m.insert(m.length, 'T'));
  await peers.create('existing');
  await peers.admit('new');
  const { catalog } = await request('existing', 'read', 'latest');
  await request('existing', 'prune', { latest: catalog.latest, previous: catalog.previous });
  assert.equal(await page.evaluate(() => globalThis.trial), undefined);
  const attempt = await page.evaluate(async (id) => {
    globalThis.fixturePublisher = id;
    const installed = await retiredReceive();
    const { kind } = await retiredDevice.receiveNext('generated-test-access');
    return { installed, kind };
  }, actors.new);
  assert.deepEqual(attempt, { installed: false, kind: 'unknown' });
  assert.equal(await text(), 'B!_');
  assert.equal(await command('create'), 'refused coverage-identity-conflict');
  const cut = await r.cut();
  assert.deepEqual(
    cut.prefixes.map((p) => p.position),
    [0, 0],
  );
  console.log('the device that noticed: B!_, cannot install the snapshot or read S and T');
  // The stop lasts only as long as this owner. The next one installs the snapshot.
  await online(page, false);
  await d.reopen(92);
  await online(page);
  const installed = await page.evaluate(() =>
    retiredReceive().then(
      (v) => v,
      (e) => e.message,
    ),
  );
  const agrees = kept === 'B!';
  if (agrees) assert.equal(installed, true);
  else assert.match(installed, /no longer live/);
  await online(page, false);
  await d.reopen(92);
  const view = await page.evaluate(() => ({
    text: retiredDevice.workspace.read().master,
    readOnly: !!retiredDevice.workspace.identityReadOnly,
  }));
  assert(view.text.startsWith('B!') && view.text.endsWith('ST'), view.text.slice(0, 2));
  assert.equal(view.readOnly, !agrees);
  console.log(
    'reopened. The snapshot kept',
    agrees
      ? "this device's own letter: it installs, stays editable, and A is not in it"
      : 'the other letter: it installs, closes, and opens read-only from then on',
  );
  await d.close();
}
