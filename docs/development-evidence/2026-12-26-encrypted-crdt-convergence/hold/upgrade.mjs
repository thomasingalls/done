import assert from 'node:assert/strict';
import { online } from '../continuity/cuts.mjs';
import { both } from './command.mjs';
import { accepted } from './accepted.mjs';

// What an update leaves behind. Both contradictory originals are at the service. An older build
// saves part of a History command, the device updates and reopens, and the command is resumed.
export async function check(env) {
  const { page, request, d, r, peers, write, command, originals } = await both(env);
  const updated = await accepted(env, true),
    refusal = 'refused coverage-identity-conflict';
  await page.evaluate(() => {
    const send = window.fetch;
    window.fetch = async (input, init) => {
      const drop = globalThis.dropAction;
      if (drop && String(input).endsWith('/checkpoint') && JSON.parse(init.body).action === drop) {
        globalThis.dropAction = undefined;
        return new Response(null, { status: 503 });
      }
      return send(input, init);
    };
  });
  const older = (on, drop) =>
    page.evaluate(
      ([on, drop]) => {
        globalThis.olderBuild = on;
        globalThis.dropAction = drop;
      },
      [on, drop],
    );
  const update = async () => {
    await older(false);
    await d.reopen(92);
    await online(page);
  };
  const catalog = async () => (await request('new', 'read', 'catalog')).catalog.sequence;
  await d.restore('ordinary', 92);
  await online(page);
  assert.equal(await command('create'), refusal);

  // 1. A proposal the older build saved but could not send.
  await older(true, 'publish');
  assert.match(await command('create'), /^refused/);
  assert.equal((await request('new', 'read', 'pending')).checkpoint, null);
  await update();
  const resumed = await command('resume');
  assert.equal(resumed, 'done, sequence 0, pending waiting');
  assert((await request('new', 'read', 'pending')).checkpoint);
  await assert.rejects(updated.admit('new'), /coverage-identity-conflict/);
  console.log('1. saved proposal, then updated: resume', resumed + '. An updated peer refuses it');
  assert.match(await command('discard'), /^done/);

  // 2. An admission the older build signed but could not send.
  await peers.create('existing');
  await older(true, 'admit');
  assert.match(await command('verify'), /^refused/);
  assert.equal(await catalog(), 0);
  await update();
  const admitted = await command('resume');
  assert.equal(admitted, 'done, sequence 1, pending none');
  assert.equal(await catalog(), 1);
  console.log('2. saved admission, then updated: resume', admitted);

  // 3. Everyone is updated now. The next replay starts from that snapshot.
  const all = originals();
  await write('existing', 2, 75, [], (m) => m.insert(m.length, '.'));
  const kept = await updated.create('existing');
  const verified = await command('verify');
  assert.equal(verified, 'done, sequence 2, pending none');
  assert.equal(originals(), all + 1);
  const pruned = await command('prune');
  assert.match(pruned, /^done/);
  assert.equal(originals(), 1, 'only the upload after the first snapshot is left');
  console.log('3. updated create and verify:', verified + '. Prune', pruned);
  console.log('   originals at the service', all + 1, 'then', originals());
  console.log('   the snapshot kept', kept.slice(0, 2) === 'B!' ? 'B!' : 'A and !', 'only');
  await d.close();
  void r;
}
