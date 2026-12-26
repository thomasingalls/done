import assert from 'node:assert/strict';
import { online } from '../continuity/cuts.mjs';
import { both } from './command.mjs';
import { accepted } from './accepted.mjs';

// The same devices as command.mjs, running the application as it is since phase 884.
export async function check(env) {
  const { page, actors, readPeer, d, peers, write, command, text, originals } = await both(env);
  const updated = await accepted(env, true);
  const refusal = 'refused coverage-identity-conflict';
  const all = originals();
  await d.restore('ordinary', 92);
  await online(page);
  assert.equal(await command('create'), refusal);
  await d.close();
  await d.restore('reduced', 92);
  await online(page);
  assert.equal((await readPeer(actors.existing)).kind, 'received');
  assert.equal(await command('create'), refusal);
  await assert.rejects(updated.create('existing'), /coverage-identity-conflict/);
  console.log('create: refused on both device kinds and by a peer');
  // An older build proposes one anyway. A device that has the check does not admit it.
  await peers.create('existing');
  assert.equal(await command('verify'), refusal);
  await assert.rejects(updated.admit('new'), /coverage-identity-conflict/);
  assert.equal(originals(), all);
  assert.equal(await text(), 'B!_');
  console.log('verify: refused. Nothing pruned, both originals still at the service');
  await write('new', 1, 75, [], (m) => m.insert(m.length, '.'));
  assert.equal((await readPeer(actors.new)).kind, 'received');
  await page.evaluate(async () => {
    const w = retiredDevice.workspace,
      at = w.read().master.length;
    await w
      .text({ kind: 'master' })
      .input({ name: 'insert', text: '?' }, { ranges: [{ anchor: at, head: at }], main: 0 })
      .accepted;
    await w.whenDurable();
    for (let i = 0; i < 8; i++) if ((await drainOne()).kind === 'idle') return;
    throw Error('Generated writing did not settle');
  });
  assert.equal(await text(), 'B!_.?');
  console.log('typing, sending and receiving continue: B!_.?');
  await d.close();
}
