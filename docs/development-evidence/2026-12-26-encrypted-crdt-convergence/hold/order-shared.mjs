import assert from 'node:assert/strict';
import { device, frame } from '../continuity/device.mjs';
import { online } from '../continuity/cuts.mjs';
import { position } from '../precommit/cases.mjs';
import { setup } from './setup.mjs';

// The local letter has reached other devices, so a deletion of it can be perfectly genuine.
export async function check(env) {
  const { t, page, source, send, Y, connectTransport } = env;
  const d = device(env),
    text = source.getText('master'),
    initial = text.toString();
  await d.save('empty');
  await connectTransport();
  const r = await setup(env, d);
  const copy = (doc) => {
    const next = new Y.Doc({ gc: false });
    t.after(() => next.destroy());
    Y.applyUpdate(next, Y.encodeStateAsUpdate(doc));
    return next;
  };
  await d.restore('empty', 73);
  await online(page, false);
  const b = await d.edit('B!', 0);
  await d.save('stale');
  await d.restore('stale', 92);
  for (let i = 1; ; i++) {
    await d.submit(i);
    const s = await page.evaluate(
      async () => (await retiredDevice.outbound.spoolStatus()).positions.length,
    );
    if (i >= 2) {
      console.log('own positions accepted', i, 'allocated', s);
      break;
    }
  }
  await d.save('shared');
  const reader = copy(source);
  Y.applyUpdate(reader, frame(b));
  assert.equal(reader.getText('master').toString(), 'B!' + initial);
  await send('new', 1, () => reader.getText('master').delete(0, 1), reader);
  const seen = () => page.evaluate(() => trial.seen);
  for (const [name, options, kind, expected] of [
    ['shared', {}, 'progress', '!'],
    ['stale', {}, 'progress', '!'],
    ['stale', { ownStream: false, ignoreOwnHead: true }, 'trial-hold', 'B!'],
  ]) {
    await d.restore(name, 92);
    await r.arm({ rule: 'whole', ...options });
    const got = (await r.step()).kind;
    if (got !== kind) console.log(name, got, JSON.stringify(await seen()));
    assert.equal(got, kind);
    await r.check(expected + initial);
    position(await r.cut(), 0, Number(kind === 'progress'));
    console.log(
      name === 'shared' ? 'uploaded copy' : 'copy restored from before the upload',
      options.ignoreOwnHead ? 'ignoring its own stream' : '',
      'genuine deletion of B:',
      kind,
      expected + '_',
      'disputed',
      (await seen()).disputed,
    );
    await d.close();
  }
  // What remains. C is uploaded and shared. The other device saw a different, never uploaded
  // letter at the same clock and deletes that one.
  await d.restore('shared', 75);
  await online(page, false);
  await d.edit('C', 0);
  await d.submit(3);
  await d.reopen(92);
  const other = copy(reader);
  other.clientID = 75;
  other.getText('master').insert(0, 'A');
  await send('new', 2, () => other.getText('master').delete(0, 1), other);
  await r.arm({ rule: 'whole' });
  for (let i = 0; i < 2; i++) assert.equal((await r.step()).kind, 'progress');
  assert.deepEqual((await seen()).disputed, []);
  await r.check('!' + initial);
  position(await r.cut(), 0, 2);
  console.log('A absent from the service, C already offered: not detected, C lost at 0/2');
}
