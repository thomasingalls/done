import assert from 'node:assert/strict';
import { device } from '../continuity/device.mjs';
import { online } from '../continuity/cuts.mjs';
import { position } from '../precommit/cases.mjs';
import { kinds, setup } from './setup.mjs';
import { writer } from './order-cases.mjs';

// Does a returning device have to read everything before it shows anything? One stream has a
// harmless upload, then a contradiction of this device's own unsent B!, then its deletion.
export async function check(env) {
  const { page, actors, source, connectTransport } = env;
  const d = device(env),
    initial = source.getText('master').toString();
  await d.save('empty');
  await connectTransport();
  const r = await setup(env, d);
  for (const kind of kinds) await r.save(kind, kind === 'reduced');
  const write = writer(env);
  await write('existing', 1, 75, [], (m) => m.insert(m.length, '.'));
  const a = await write('existing', 2, 73, [], (m) => m.insert(0, 'A'));
  await write('existing', 3, 74, [a], (m) => m.delete(0, 1));
  const kept = 'B!' + initial;
  for (const kind of kinds)
    for (const prefix of [false, true]) {
      await d.restore(kind, 92);
      await r.arm({ rule: 'whole', prefix });
      const first = (await r.step(actors.existing)).kind;
      const { disputed, ceilings } = await page.evaluate(() => trial.seen);
      if (prefix) {
        assert.equal(first, 'progress');
        assert.deepEqual(disputed, []);
        assert.equal(ceilings[actors.existing], 1);
        await r.check(kept + '.');
        // The next page is judged before it is admitted, and stops there.
        assert.equal((await r.step(actors.existing)).kind, 'trial-hold');
        assert.deepEqual(await page.evaluate(() => trial.seen.disputed), ['73:0']);
        await r.check(kept + '.');
        position(await r.cut(), 1, 0);
      } else {
        assert.equal(first, 'trial-hold');
        assert.deepEqual(disputed, ['73:0']);
        await r.check(kept);
      }
      console.log(
        kind,
        prefix ? 'one page of this stream read:' : 'whole stream read:          ',
        first,
        (await d.view()).text.replace(initial, '_'),
      );
      await online(page, false);
      await d.close();
    }
}
