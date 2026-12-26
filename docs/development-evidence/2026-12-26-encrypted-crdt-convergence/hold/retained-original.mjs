import assert from 'node:assert/strict';
import { device } from '../continuity/device.mjs';
import { online } from '../continuity/cuts.mjs';
import { setup } from './setup.mjs';
import { writer } from './order-cases.mjs';

// The device's own text shows a replacement character, because the first half of an emoji was
// deleted. A reduction keeps the original beside that text, as writing not uploaded yet, as the
// receipt of this device's last upload, or as the receipt of another device's. A later emoji at the
// same identifier differs only in what the text no longer shows. No experimental rule.
const EMOJI = '\u{1F600}',
  OTHER = '\u{1F601}';
export async function check(env) {
  const { page, actors, source, connectTransport } = env;
  const d = device(env),
    initial = source.getText('master').toString();
  await d.save('empty');
  await connectTransport();
  await setup(env, d);
  const half = () =>
    page.evaluate(async () => {
      const w = retiredDevice.workspace;
      await w
        .text({ kind: 'master' })
        .input({ name: 'backspace' }, { ranges: [{ anchor: 0, head: 1 }], main: 0 }).accepted;
      await w.whenDurable();
    });
  const read = (publisher) =>
    page.evaluate(async (id) => {
      globalThis.fixturePublisher = id;
      const r = await retiredDevice.prepareRead();
      return (await retiredDevice.receivePage(new Uint8Array(await fixtureRead([...r])))).kind;
    }, publisher);
  const keep = async (name) => {
    await d.save(name + ' ordinary');
    await d.restore(name + ' ordinary', 92);
    await d.reduce();
    await d.save(name + ' reduced');
  };
  await d.restore('empty', 73);
  await online(page, false);
  await d.edit(EMOJI, 0);
  await half();
  await keep('unsent');
  const write = writer(env);
  const text = async () => (await d.view()).text.replace(initial, '_');
  // Another device's emoji, at an identifier of its own, is received and then halved here.
  await write('existing', 1, 74, [], (m) => m.insert(0, EMOJI));
  await d.restore('empty', 92);
  await online(page);
  assert.equal(await read(actors.existing), 'received');
  await online(page, false);
  await half();
  await page.evaluate(async () => {
    Object.defineProperty(navigator, 'onLine', { configurable: true, get: () => true });
    for (let i = 0; i < 12; i++) if ((await drainOne()).kind === 'idle') return;
    throw Error('Generated writing did not settle');
  });
  await online(page, false);
  await keep('received');
  await write('new', 1, 73, [], (m) => m.insert(0, OTHER + '!'));
  await write('new', 2, 74, [], (m) => m.insert(0, OTHER + '!'));
  for (const name of ['unsent', 'received'])
    for (const store of ['ordinary', 'reduced']) {
      await d.restore(name + ' ' + store, 92);
      await online(page);
      // The first upload touches only what the first device typed itself.
      const got = [];
      do got.push(await read(actors.new));
      while (got.at(-1) === 'received' && got.length < 2);
      await online(page, false);
      const shown = await text();
      await d.reopen(92);
      console.log(name.padEnd(8), store.padEnd(8), got.join(', then '), JSON.stringify(shown));
      assert.equal(got.at(-1), 'publisher-stopped');
      assert.equal(await text(), shown);
      assert.equal(shown, name === 'unsent' ? '\ufffd_' : OTHER + '!\ufffd_');
      await d.close();
    }
  // The same emoji contradicts nothing, and its new letter arrives.
  await write('existing', 2, 73, [], (m) => m.insert(0, EMOJI + '!'));
  for (const store of ['ordinary', 'reduced']) {
    await d.restore('unsent ' + store, 92);
    await online(page);
    const got = [await read(actors.existing), await read(actors.existing)];
    const shown = await text();
    console.log('the same emoji,', store.padEnd(8), got.join(', then '), JSON.stringify(shown));
    assert.deepEqual(got, ['received', 'received']);
    assert(shown.includes('\ufffd!'));
    await online(page, false);
    await d.close();
  }
}
