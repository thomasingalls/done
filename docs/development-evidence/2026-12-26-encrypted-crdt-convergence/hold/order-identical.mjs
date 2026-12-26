import assert from 'node:assert/strict';
import { device, frame } from '../continuity/device.mjs';
import { online } from '../continuity/cuts.mjs';
import { setup } from './setup.mjs';

// Two devices independently type exactly the same thing at the same identifier.
export async function check(env) {
  const { t, page, source, send, Y, connectTransport } = env;
  const d = device(env),
    initial = source.getText('master').toString();
  await d.save('empty');
  await connectTransport();
  const r = await setup(env, d);
  await d.restore('empty', 73);
  await online(page, false);
  const b = await d.edit('B!', 0);
  await d.save('private');
  await d.restore('private', 73);
  await online(page, false);
  await d.reduce();
  await d.save('private-reduced');
  const doc = new Y.Doc({ gc: false });
  t.after(() => doc.destroy());
  Y.applyUpdate(doc, Y.encodeStateAsUpdate(source));
  doc.clientID = 73;
  const vector = Y.encodeStateVector(doc);
  await send('existing', 1, () => doc.getText('master').insert(0, 'B!'), doc);
  const theirs = Y.decodeUpdate(Y.encodeStateAsUpdate(doc, vector)).structs,
    ours = Y.decodeUpdate(frame(b)).structs;
  assert.deepEqual(
    theirs.map((s) => [s.id, s.origin, s.rightOrigin, s.content.str]),
    ours.map((s) => [s.id, s.origin, s.rightOrigin, s.content.str]),
  );
  await send('new', 1, () => doc.getText('master').delete(0, 2), doc);
  const seen = () => page.evaluate(() => trial.seen);
  const upload = async () => {
    await d.restore('empty', 73);
    await online(page, false);
    await d.submit(1);
    await d.edit('B!', 0);
    await d.submit(2);
    await d.save('uploaded');
  };
  for (const [name, options, kind, text] of [
    ['private', { hidden: false }, 'progress', ''],
    ['private', {}, 'trial-hold', 'B!'],
    ['private-reduced', {}, 'trial-hold', 'B!'],
    ['uploaded', {}, 'progress', ''],
  ]) {
    // Upload last. Afterwards the service holds this device's own copy, which explains the clock.
    if (name === 'uploaded') await upload();
    await d.restore(name, 92);
    await r.arm({ rule: 'whole', ...options });
    assert.equal((await r.step()).kind, kind);
    const s = await seen();
    assert.deepEqual(s.disputed, kind === 'trial-hold' ? ['73:0', '73:1'] : []);
    await r.check(text + initial);
    console.log(
      name,
      options.hidden === false ? 'comparing content only' : 'full rule',
      kind,
      text + '_',
      'disputed',
      s.disputed.join() || 'none',
    );
    await d.close();
  }
}
