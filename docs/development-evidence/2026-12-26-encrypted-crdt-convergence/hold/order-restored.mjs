import assert from 'node:assert/strict';
import { device, frame } from '../continuity/device.mjs';
import { online } from '../continuity/cuts.mjs';
import { position } from '../precommit/cases.mjs';
import { setup } from './setup.mjs';

// Two lives of one device. A backup is restored while the original copy keeps writing under the
// same credential and uploads something different.
export async function check(env) {
  const { t, page, source, send, Y, connectTransport } = env;
  const d = device(env),
    initial = source.getText('master').toString();
  await d.save('empty');
  await connectTransport();
  const r = await setup(env, d);
  await d.restore('empty', 73);
  await online(page, false);
  await d.edit('B!', 0);
  await d.save('restored');
  // The other life types C at the same identifier, uploads it, and another device sees it.
  await d.restore('empty', 73);
  await online(page, false);
  await d.submit(1);
  const c = await d.edit('C?', 0);
  await d.submit(2);
  await d.save('original');
  const reader = new Y.Doc({ gc: false });
  t.after(() => reader.destroy());
  for (const u of [Y.encodeStateAsUpdate(source), frame(c)]) Y.applyUpdate(reader, u);
  assert.equal(reader.getText('master').toString(), 'C?' + initial);
  await send('new', 1, () => reader.getText('master').delete(0, 1), reader);
  const kept = 'B!' + initial;
  const seen = () => page.evaluate(() => trial.seen);
  await d.restore('original', 92);
  await r.arm({ rule: 'whole' });
  assert.equal((await r.step()).kind, 'progress');
  await r.check('?' + initial);
  await d.close();
  console.log('the copy that wrote C: genuine deletion applied, ?_');
  await d.restore('restored', 92);
  await r.arm({ rule: 'whole', ownStream: false });
  assert.equal((await r.step()).kind, 'progress');
  assert.deepEqual((await seen()).disputed, []);
  await r.check('!' + initial);
  await d.close();
  console.log('restored copy, first version of the rule: deletion of C removed B, !_');
  await d.restore('restored', 92);
  await online(page, false);
  await d.reduce();
  await d.save('restored-reduced');
  for (const name of ['restored-reduced', 'restored']) {
    await d.restore(name, 92);
    const zero = await r.cut();
    await r.arm({ rule: 'whole' });
    assert.equal((await r.step()).kind, 'trial-hold');
    assert.deepEqual((await seen()).disputed, ['73:0', '73:1']);
    await online(page, false);
    await r.cold(kept, zero);
    console.log(name, 'copy, own stream read as evidence: held, B!_ at 0/0, same after reopening');
    if (name !== 'restored') await d.close();
  }
  // The existing rule for two uploads at one signed position still has the last word.
  await assert.rejects(d.submit(1), /conflict/i);
  await r.check(kept);
  await d.reopen();
  const status = await page.evaluate(() => retiredDevice.outbound.deliveryStatus());
  assert.equal(status.state, 'conflict');
  assert.equal(status.acceptedThrough, 0);
  const view = await d.view();
  assert.equal(view.text, kept);
  console.log('then it tries to upload: signed fork kept, nothing accepted, B!_ still shown');
  await d.close();
  // This copy typed elsewhere. The deleted original exists only in its own stream, written by the
  // other life, so nothing here can supply it. Wait outside the document.
  await d.restore('empty', 75);
  await online(page, false);
  await d.edit('D', 0);
  await d.save('elsewhere');
  await d.restore('elsewhere', 92);
  await r.arm({ rule: 'whole' });
  assert.equal((await r.step()).kind, 'trial-current');
  assert.deepEqual((await seen()).disputed, []);
  await r.check('D' + initial);
  position(await r.cut(), 0);
  console.log('restored copy with other writing: waits at 0/0, D_ untouched, nothing pending');
  await d.close();
}
