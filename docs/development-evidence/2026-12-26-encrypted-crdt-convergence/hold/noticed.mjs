import assert from 'node:assert/strict';
import { device } from '../continuity/device.mjs';
import { online } from '../continuity/cuts.mjs';
import { setup, kinds } from './setup.mjs';
import { writer } from './order-cases.mjs';

// No experimental rule. Does the application itself notice a contradictory upload?
export async function check(env) {
  const { page, actors, source, readPeer, connectTransport } = env;
  const d = device(env),
    initial = source.getText('master').toString();
  await d.save('empty');
  await connectTransport();
  const r = await setup(env, d);
  for (const kind of kinds) await r.save(kind, kind === 'reduced');
  await writer(env)('existing', 1, 73, [], (m) => m.insert(0, 'A'));
  const status = () =>
    page.evaluate(() => {
      const s = retiredDevice.sync.status;
      return {
        conflict: !!s.identityConflict,
        readOnly: !!retiredDevice.workspace.identityReadOnly,
      };
    });
  for (const kind of kinds) {
    await d.restore(kind, 92);
    await online(page);
    const reply = await readPeer(actors.existing);
    const live = await status();
    const text = (await d.view()).text.replace(initial, '_');
    const { prefixes } = await r.cut();
    await online(page, false);
    await d.reopen();
    const cold = await status();
    console.log(
      kind,
      reply.kind,
      'position',
      prefixes[0].position,
      'text',
      text,
      'conflict shown',
      live.conflict,
      'after reopening',
      cold.conflict,
      'read-only',
      cold.readOnly,
    );
    // Characterization of the present build, not the wanted result for the reduced device.
    const refused = kind === 'ordinary';
    assert.equal(reply.kind, refused ? 'publisher-stopped' : 'received');
    assert.equal(prefixes[0].position, refused ? 0 : 1);
    assert.equal(live.conflict, refused);
    assert.equal(cold.conflict, false);
    await d.close();
  }
}
