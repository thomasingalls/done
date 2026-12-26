import assert from 'node:assert/strict';
import { both } from './command.mjs';
import { drain } from './order-cases.mjs';
import { kinds } from './setup.mjs';

// The hold together with the application's own block for a contradictory publisher: notice, no
// local reduction, no snapshot work, healthy devices continue.
export async function check(env) {
  const { page, actors, d, r, peers, write, command, reduction, text } = await both(env);
  const refused = 'refused coverage-identity-conflict';
  const at = async () => (await r.cut()).prefixes.map((p) => p.position).join('/');
  let n = 0;
  const healthy = () => write('new', ++n, 80 + n, [], (m) => m.insert(m.length, 'S'));
  for (const kind of kinds)
    for (const mode of ['no block', 'block as it is', 'block, reply still read']) {
      await d.restore(kind, 92);
      // Start level with the healthy device, holding only the disputed stream.
      const options = { rule: 'scoped', stop: false };
      await r.arm(options);
      await drain(r.step, actors.new);
      const level = 'B!_' + 'S'.repeat(n);
      assert.equal(await text(), level);
      const block = mode !== 'no block',
        reads = mode === 'block, reply still read';
      await r.arm({ ...options, block, reads });
      assert.equal((await r.step(actors.existing)).kind, 'trial-hold');
      const notice = await page.evaluate(() => retiredDevice.sync.status.identityConflict);
      assert.deepEqual(notice, block ? { refusedPublisher: actors.existing } : undefined);
      const reduced = await reduction(kind === 'reduced' ? 1 : 0),
        made = await command('create');
      if (block) assert.deepEqual([reduced, made], [refused, refused]);
      else {
        assert.equal(reduced, 'removed');
        assert.match(made, /^done/);
        await command('discard');
      }
      const before = n;
      await healthy();
      for (let i = 0; i < 3; i++) await r.step(actors.new);
      const arrives = !block || reads;
      assert.equal(await at(), '0/' + (arrives ? n : before));
      assert.equal(await text(), arrives ? level + 'S' : level);
      console.log(
        kind.padEnd(8),
        (mode + ':').padEnd(25),
        'notice',
        !!notice + ', reduction',
        block ? 'refused' : 'ran',
        'and create',
        (block ? 'refused' : 'ran') + ', healthy writing',
        arrives ? 'arrives' : 'STOPS',
      );
      await d.close();
    }
  // Two devices that have not noticed publish a snapshot covering both letters. The blocked device
  // may not install it, and this rule will not read past a snapshot it has not compared.
  await d.restore('ordinary', 92);
  await r.arm({ rule: 'scoped', stop: false });
  await drain(r.step, actors.new);
  await r.arm({ rule: 'scoped', stop: false, block: true, reads: true });
  assert.equal((await r.step(actors.existing)).kind, 'trial-hold');
  await peers.create('existing');
  await peers.admit('new');
  const before = await at();
  await healthy();
  for (let i = 0; i < 3; i++) assert.equal((await r.step(actors.new)).kind, 'trial-wait');
  assert.equal(await at(), before);
  console.log('a snapshot over both letters is admitted elsewhere: healthy writing STOPS again');
  await d.close();
}
