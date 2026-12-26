import assert from 'node:assert/strict';
import { device } from '../continuity/device.mjs';
import { online } from '../continuity/cuts.mjs';
import { setup, kinds } from './setup.mjs';
import { drain } from './order-cases.mjs';
import { join } from './join.mjs';

export const check = (env) => handoff(env, true);
// A fourth device is certified while the reader is offline. Its handoff carries A, which the
// existing device has not uploaded. The new device then deletes A. `uploaded` says whether this
// reader had offered its own letter first, which is the case phase 874 could not detect.
export async function handoff(env, uploaded) {
  const { t, page, actors, source, Y, connectTransport } = env;
  const d = device(env),
    initial = source.getText('master').toString();
  const copy = (doc, writer) => {
    const next = new Y.Doc({ gc: false });
    t.after(() => next.destroy());
    Y.applyUpdate(next, Y.encodeStateAsUpdate(doc));
    if (writer) next.clientID = writer;
    return next;
  };
  await d.save('empty');
  await connectTransport();
  const r = await setup(env, d);
  if (uploaded) {
    await d.restore('empty', 73);
    await online(page, false);
    await d.submit(1);
    await d.edit('B!', 0);
    await d.submit(2);
    await d.save('ordinary73');
    await d.restore('ordinary73', 92);
    await d.reduce();
    await d.save('reduced73');
  } else
    for (const kind of kinds)
      for (const writer of [73, 74]) await r.save(kind + writer, kind === 'reduced', writer);

  const existing = copy(source, 73);
  existing.getText('master').insert(0, 'A');
  const fourth = await join(env, source, existing);
  const theirs = copy(existing);
  await fourth.send(1, theirs, () => theirs.getText('master').delete(0, 1));
  const kept = 'B!' + initial;
  const at = () =>
    page.evaluate(
      async (ids) => (await trialCut(ids)).prefixes.map((p) => p.position),
      [actors.existing, actors.new, fourth.id],
    );
  const seen = () => page.evaluate(() => trial.seen);
  const arrive = async (name) => {
    await d.restore(name, 92);
    await online(page, false);
    await page.evaluate(async (proofs) => {
      await retiredDevice.adoptMembership(proofs);
    }, fourth.proofs);
  };
  const cases = kinds.flatMap((kind) => [
    [kind + '73', { handoffs: false, hidden: false }, 'progress', '!'],
    // Judge by the handoff alone, without the rule about writing never offered.
    [kind + '73', { hidden: false }, 'trial-hold', 'B!'],
    ...(uploaded ? [] : [[kind + '74', {}, 'trial-current', 'B!']]),
  ]);
  for (const [name, options, kind, text] of cases) {
    await arrive(name);
    await r.arm({ rule: 'whole', ...options });
    const result = await r.step(fourth.id);
    const s = await seen();
    console.log(
      name,
      uploaded ? 'uploaded' : 'never offered',
      options.handoffs === false ? 'handoffs not read:' : 'handoffs read:',
      result.kind,
      (await d.view()).text.replace(initial, '_'),
      (await at()).join('/'),
      'disputed',
      s.disputed.join() || 'none',
    );
    assert.equal(result.kind, kind);
    await r.check(text + initial);
    assert.deepEqual(await at(), [0, 0, Number(kind === 'progress')]);
    assert.deepEqual(s.disputed, kind === 'trial-hold' ? ['73:0'] : []);
    if (kind === 'trial-hold') {
      await online(page, false);
      await d.reopen();
      await r.check(kept);
      assert.deepEqual(await at(), [0, 0, 0]);
      await r.arm({ rule: 'whole', ...options });
      assert.equal((await r.step(fourth.id)).kind, 'trial-hold');
      await r.check(kept);
    }
    if (kind === 'trial-current') {
      // The handoff explains the deletion. Only a stream or snapshot can supply what it needs.
      assert.deepEqual(
        s.held.map((v) => v.reason),
        ['unresolved'],
      );
      await online(page, false);
      await d.save(name + 'waiting');
    } else await d.close();
  }
  if (uploaded) return;
  const late = copy(source, 73);
  await fourth.sendAs('existing', 1, late, () => late.getText('master').insert(0, 'A'));
  for (const kind of kinds) {
    await d.restore(kind + '74waiting', 92);
    await r.arm({ rule: 'whole' });
    assert.equal(await drain(r.step, actors.existing), 'trial-current');
    assert.equal(await drain(r.step, fourth.id), 'trial-current');
    await r.check(kept);
    assert.deepEqual(await at(), [1, 0, 1]);
    console.log(kind, 'different identifiers, A uploaded later: wait ends at 1/0/1 with B!_');
    await d.close();
  }
}
