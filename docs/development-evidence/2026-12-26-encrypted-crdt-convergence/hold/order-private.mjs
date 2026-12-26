import assert from 'node:assert/strict';
import { device } from '../continuity/device.mjs';
import { online } from '../continuity/cuts.mjs';
import { position } from '../precommit/cases.mjs';
import { setup, kinds } from './setup.mjs';
import { drain } from './order-cases.mjs';

// The deleting device saw A without the service holding it in any stream. The add-a-device
// handoff can do this, because it carries the source device's own unsent writing.
export async function check(env) {
  const { page, actors, source, send, Y, connectTransport } = env;
  const d = device(env),
    text = source.getText('master'),
    initial = text.toString();
  await d.save('empty');
  await connectTransport();
  const r = await setup(env, d);
  for (const kind of kinds)
    for (const writer of [73, 74]) await r.save(kind + writer, kind === 'reduced', writer);
  const author = new Y.Doc({ gc: false });
  env.t.after(() => author.destroy());
  Y.applyUpdate(author, Y.encodeStateAsUpdate(source));
  author.clientID = source.clientID = 73;
  text.insert(0, 'A');
  await send('new', 1, () => text.delete(0, 1));
  const kept = 'B!' + initial;
  const seen = () => page.evaluate(() => trial.seen);
  for (const kind of kinds) {
    await d.restore(kind + '73', 92);
    const zero = await r.cut();
    await r.arm({ rule: 'whole' });
    assert.equal((await r.step()).kind, 'trial-hold');
    assert.deepEqual((await seen()).disputed, ['73:0']);
    await online(page, false);
    await r.cold(kept, zero);
    console.log(kind, 'A absent from the service, B never offered: held, B!_ at 0/0');
    await r.arm({ rule: 'whole', hidden: false });
    assert.equal((await r.step()).kind, 'progress');
    await r.check('!' + initial);
    console.log(kind, 'same without the never-offered rule: !_ at 0/1');
    await d.close();
    await d.restore(kind + '74', 92);
    const other = await r.cut();
    await r.arm({ rule: 'whole' });
    assert.equal((await r.step()).kind, 'trial-current');
    assert.deepEqual(
      (await seen()).held.map((h) => h.reason),
      ['unresolved'],
    );
    await r.check(kept);
    assert.deepEqual(await r.cut(), other);
    await online(page, false);
    await d.save(kind + 'waiting');
    console.log(
      kind,
      'distinct writer, A absent: waits at 0/0 with nothing pending in the document',
    );
  }
  // The missing original finally arrives. The wait must end by itself, the dispute must not.
  await send('existing', 1, () => author.getText('master').insert(0, 'A'), author);
  for (const kind of kinds) {
    await d.restore(kind + 'waiting', 92);
    await r.arm({ rule: 'whole' });
    assert.equal(await drain(r.step), 'trial-current');
    assert.equal(await drain(r.step, actors.existing), 'trial-current');
    await r.check(kept);
    position(await r.cut(), 1, 1);
    await d.close();
    await d.restore(kind + '73', 92);
    await r.arm({ rule: 'whole', hidden: false });
    assert.equal((await r.step()).kind, 'trial-hold');
    await r.check(kept);
    await d.close();
    console.log(kind, 'A arrives: the wait ends at 1/1 with B!_, the dispute stays held');
  }
}
