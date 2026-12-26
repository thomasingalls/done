import assert from 'node:assert/strict';
import { device } from '../continuity/device.mjs';
import { online } from '../continuity/cuts.mjs';
import { setup, kinds } from './setup.mjs';
import { writer } from './order-cases.mjs';

// The case of noticed.mjs in the app since phase 888. No experimental rule. A healthy publisher
// goes on, and the letter's own deletion, which would remove this device's B, is not taken either.
export async function check(env) {
  const { page, actors, source, readPeer, connectTransport } = env;
  const d = device(env),
    initial = source.getText('master').toString();
  await d.save('empty');
  await connectTransport();
  const r = await setup(env, d);
  for (const kind of kinds) await r.save(kind, kind === 'reduced');
  const write = writer(env);
  const a = await write('existing', 1, 73, [], (m) => m.insert(0, 'A'));
  await write('existing', 2, 74, [a], (m) => m.delete(0, 1));
  await write('new', 1, 75, [], (m) => m.insert(m.length, '.'));
  for (const kind of kinds) {
    await d.restore(kind, 92);
    await online(page);
    const reply = await readPeer(actors.existing);
    const healthy = await readPeer(actors.new);
    const conflict = await page.evaluate(() => retiredDevice.sync.status.identityConflict);
    const text = (await d.view()).text.replace(initial, '_');
    const { prefixes } = await r.cut();
    const [stopped, other] = prefixes.map((p) => p.position);
    console.log(kind, reply.kind, 'at', stopped + ', the other device at', other + ',', text);
    assert.deepEqual(
      [reply.kind, healthy.kind, stopped, other, text],
      ['publisher-stopped', 'received', 0, 1, 'B!_.'],
    );
    assert.deepEqual(conflict, { refusedPublisher: actors.existing });
    await online(page, false);
    await d.close();
  }
}
