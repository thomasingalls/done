import assert from 'node:assert/strict';
import { device } from '../continuity/device.mjs';
import { online } from '../continuity/cuts.mjs';
import { position } from '../precommit/cases.mjs';
import { setup, kinds } from './setup.mjs';

// A and its deletion are both accepted after discovery and before the streams are read.
// Compare one signed cut with a cut assembled stream by stream.
export async function check(env) {
  const { page, actors, source, send, readPeer, connectTransport } = env;
  const d = device(env),
    text = source.getText('master'),
    initial = text.toString();
  await d.save('empty');
  await connectTransport();
  const r = await setup(env, d);
  let n = 0;
  await page.exposeFunction('acceptBoth', async () => {
    source.clientID = 73 + n;
    n++;
    await send('existing', n, () => text.insert(0, 'A'));
    await send('new', n, () => text.delete(0, 1));
  });
  const kept = 'B!' + initial;
  for (const kind of kinds)
    for (const piecemeal of [false, true]) {
      // Start level with every earlier pair, so only the new pair is in play.
      await d.restore('empty', 91);
      await online(page);
      for (let i = 0; i < n; i++) {
        assert.equal((await readPeer(actors.existing)).recorded, true);
        assert.equal((await readPeer(actors.new)).recorded, true);
      }
      await online(page, false);
      const before = n;
      await d.reopen(73 + n);
      await d.edit('B!', 0);
      if (kind === 'reduced') await d.reduce();
      await d.reopen(92);
      await r.check(kept);
      await r.arm({ rule: 'whole', piecemeal });
      // Leave the local-only rule out. This comparison is about the cut alone.
      await page.evaluate(() => {
        trial.hidden = false;
        trial.between = async () => {
          delete trial.between;
          await acceptBoth();
        };
      });
      const first = await r.step();
      assert.equal(n, before + 1);
      if (piecemeal) {
        assert.equal(first.kind, 'progress');
        assert.deepEqual(await page.evaluate(() => trial.seen.disputed), []);
        await r.check('!' + initial);
        position(await r.cut(), before, before + 1);
        console.log(
          kind,
          'cut assembled per stream: deletion admitted, !_ at',
          before + '/' + (before + 1),
        );
      } else {
        assert.equal(first.kind, 'trial-current');
        await r.check(kept);
        position(await r.cut(), before, before);
        assert.equal((await r.step()).kind, 'trial-hold');
        assert.deepEqual(await page.evaluate(() => trial.seen.disputed), [
          '' + (73 + before) + ':0',
        ]);
        const cut = await r.cut();
        position(cut, before, before);
        await online(page, false);
        await r.cold(kept, cut);
        console.log(
          kind,
          'one signed cut: nothing beyond it admitted, next turn holds B!_ at',
          before + '/' + before,
        );
      }
      await d.close();
    }
}
