import assert from 'node:assert/strict';
import { device } from '../continuity/device.mjs';
import { online } from '../continuity/cuts.mjs';
import { position } from '../precommit/cases.mjs';
import { setup, kinds } from './setup.mjs';
import { writer } from './order-cases.mjs';

// The comparison is clean because the person has typed nothing yet. They type while the page that
// was compared is on its way into storage, and the session's writer is the one the page names.
export async function check(env) {
  const { page, actors, source, connectTransport } = env;
  const d = device(env),
    initial = source.getText('master').toString();
  await d.save('empty');
  await connectTransport();
  const r = await setup(env, d);
  await d.restore('empty', 91);
  await online(page, false);
  await d.edit('D', 0);
  await d.save('ordinary');
  await d.restore('ordinary', 91);
  await d.reduce();
  await d.save('reduced');
  const write = writer(env);
  const a = await write('existing', 1, 73, [], (m) => m.insert(0, 'A'));
  await write('new', 1, 75, [a], (m) => m.delete(0, 1));
  const order = [actors.existing, actors.new, actors.existing, actors.new];
  for (const kind of kinds)
    for (const when of ['reading', 'after'])
      for (const nextWriter of [undefined, 74]) {
        await d.restore(kind, 73);
        const zero = await r.cut();
        await r.arm({ rule: 'whole', stop: false, nextWriter });
        await page.evaluate((when) => {
          trial[when] = async () => {
            delete trial[when];
            trial.typed = await retiredDevice.workspace
              .text({ kind: 'master' })
              .input({ name: 'insert', text: 'B!' }, { ranges: [{ anchor: 0, head: 0 }], main: 0 })
              .accepted.then(() => true);
          };
        }, when);
        const turns = [];
        for (const p of order) turns.push((await r.step(p)).kind);
        assert.equal(await page.evaluate(() => trial.typed), true);
        const held = when === 'reading' && nextWriter;
        const text = nextWriter ? 'B!D' : '!D';
        assert.deepEqual(
          turns,
          held
            ? Array(4).fill('trial-hold')
            : ['progress', 'progress', 'trial-current', 'trial-current'],
        );
        await r.check(text + initial);
        const cut = await r.cut();
        if (held) assert.deepEqual(cut, zero);
        else position(cut, 1, 1);
        await d.durable();
        await online(page, false);
        let after = 'same after reopening';
        if (nextWriter || kind === 'reduced') await r.cold(text + initial, cut);
        else {
          // Two saved edits now disagree and neither names a stream at fault. The present rule for
          // that case opens the writing without editing.
          await d.reopen();
          const cold = await page.evaluate(() => ({
            text: retiredDevice.workspace.read().master,
            readOnly: !!retiredDevice.workspace.identityReadOnly,
          }));
          assert.equal(cold.readOnly, true);
          after = 'read-only after reopening, showing ' + cold.text.replace(initial, '_');
        }
        console.log(
          kind.padEnd(8),
          when === 'reading' ? 'typed while reading evidence.' : 'typed after the comparison. ',
          nextWriter ? 'Writer replaced, text saved first:' : 'Neither step:',
          held ? 'held at 0/0,' : 'admitted to 1/1,',
          text + '_,',
          after,
        );
        await d.close();
      }
}
