import assert from 'node:assert/strict';
import { cuts, online } from '../continuity/cuts.mjs';
import { position } from '../precommit/cases.mjs';
import { setup } from './setup.mjs';
export const check = (env) => effects(env, false);
export async function effects(env, reduced) {
  const { page, source, send, Y } = env;
  const { initial, d } = await cuts(env);
  const r = await setup(env, d);
  await send('new', 1, () => source.getText('master').delete(0, 1));
  await d.restore('empty', 73);
  await online(page, false);
  await d.submit(1);
  const b = await d.edit('B!', 0);
  if (reduced) await d.reduce();
  await d.reopen(92);
  const kept = 'B!' + initial;
  const zero = await r.hold(kept);
  const held = async (text) => {
    assert.equal((await r.step()).kind, 'trial-hold');
    position(await r.cut(), 0);
    await r.check(text);
  };
  await d.submit(2);
  await d.edit('?', kept.length);
  await held(kept + '?');
  const last = await d.submit(3);
  await held(kept + '?');
  const inspect = await page.evaluate(async () => {
    const r = await retiredDevice.devices.history({
      command: 'inspect',
      discardTarget: undefined,
      observedOwn() {},
    });
    return { kind: r?.kind, conflict: !!retiredDevice.sync.status.identityConflict };
  });
  console.log('accepted own positions 2 and 3 while held. Inspect', inspect);
  assert.equal(inspect.conflict, false);
  await held(kept + '?');
  const trimmed = await d.reduce(reduced ? 1 : 0);
  console.log('reduction during hold', trimmed);
  await held(kept + '?');
  const after = await r.cut();
  assert.deepEqual(after.prefixes, zero.prefixes);
  await r.cold(kept + '?', after);
  const base = await d.base();
  assert.equal(base.revision, reduced ? 2 : 1);
  assert.equal(base.own, 3);
  assert.deepEqual(base.ownReceipt, last);
  assert(!base.sources.some((c) => c.id === b.id));
  assert(!base.tip.frames.some((f) => Buffer.from(f).equals(Buffer.from(b.sources[0].bytes))));
  const doc = new Y.Doc({ gc: false });
  try {
    Y.applyUpdate(doc, Uint8Array.from(base.snapshot));
    assert.equal(doc.getText('master').toString(), kept + '?');
    assert(doc.store.clients.has(73));
  } finally {
    doc.destroy();
  }
  console.log(
    'baseline after reopening: own 3, B! in merged state, original absent from carried sources and tip',
  );
  await r.hold(kept + '?');
  const [verdict] = (await r.inspect()).results;
  assert.equal(verdict.base, base.revision);
  console.log('rediscovered', verdict.prior, verdict.pair, 'positions 0/0');
  await d.close();
}
