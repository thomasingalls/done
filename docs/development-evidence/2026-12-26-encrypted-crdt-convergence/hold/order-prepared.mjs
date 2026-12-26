import assert from 'node:assert/strict';
import { device, frame } from '../continuity/device.mjs';
import { online } from '../continuity/cuts.mjs';
import { setup } from './setup.mjs';

// This device has prepared and saved the upload of its B! and does not know whether it arrived.
// Either it never did, or the service accepted it and the reply was lost. Then a deletion of the
// same identifier arrives. In the first history it can only mean another device's letter, which is
// not at the service either. In the second, its author had read B! and meant it.
export async function check(env) {
  const { t, page, actors, source, send, Y, x, connectTransport } = env;
  const d = device(env),
    initial = source.getText('master').toString(),
    start = Y.encodeStateAsUpdate(source);
  await d.save('empty');
  await connectTransport();
  const r = await setup(env, d);
  await d.restore('empty', 72);
  await online(page, false);
  await d.submit(1);
  await d.save('joined');
  const prepare = async (writer) => {
    await d.restore('joined', writer);
    await online(page, false);
    const b = await d.edit('B!', 0);
    const made = await page.evaluate(async () => {
      const o = retiredDevice.outbound,
        { position } = await o.prepareNextEnvelope(),
        { kind, bytes } = await o.prepareSubmission(position);
      return { kind, position, bytes: [...bytes] };
    });
    assert.deepEqual([made.kind, made.position], ['ready', 2]);
    await d.save('prepared' + writer);
    return { b: frame(b), bytes: Uint8Array.from(made.bytes) };
  };
  const doc = (...updates) => {
    const next = new Y.Doc({ gc: false });
    t.after(() => next.destroy());
    for (const u of [start, ...updates]) Y.applyUpdate(next, u);
    return next;
  };
  const step = async (name, writer, publisher, options, kind, text) => {
    await d.restore('prepared' + writer, 92);
    await r.arm({ rule: 'whole', ...options });
    const got = (await r.step(publisher)).kind;
    const shown = (await d.view()).text.replace(initial, '_');
    console.log(name.padEnd(42), got, shown);
    assert.deepEqual([got, shown], [kind, text]);
    await d.close();
  };
  await prepare(73);
  const { b, bytes } = await prepare(74);
  // Another device typed A at 73:0, never uploaded it, and deleted it.
  const other = doc();
  other.clientID = 73;
  other.getText('master').insert(0, 'A');
  await send('new', 1, () => other.getText('master').delete(0, 1), other);
  const never = 'never arrived, ';
  const counted = { prepared: 'offered' };
  await step(never + 'prepared counts as sent', 73, actors.new, counted, 'progress', '!_');
  await step(never + 'asked the service', 73, actors.new, {}, 'trial-hold', 'B!_');
  // The other device's upload is accepted, a third device reads it and deletes that B.
  const answer = await x.authority.owner.decideSubmission(x.f.core, {
    workspaceId: x.workspace,
    bytes,
  });
  assert.equal(answer.kind, 'decision');
  // This device's own position 2 is taken now, by the other copy's writing. The letter this copy
  // prepared still never arrived.
  await step('another copy took the position', 73, actors.new, {}, 'trial-hold', 'B!_');
  const reader = doc(b);
  await send('existing', 1, () => reader.getText('master').delete(0, 1), reader);
  await step('reply lost, asked the service', 74, actors.existing, {}, 'progress', '!_');
}
