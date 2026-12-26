import assert from 'node:assert/strict';
import { device } from '../continuity/device.mjs';
import { online } from '../continuity/cuts.mjs';
import { position } from '../precommit/cases.mjs';
import { setup, kinds } from './setup.mjs';
import { writer, drain } from './order-cases.mjs';

// No snapshot exists. The deletion is offered first, between two independent insertions.
// Decisions come from the owner and ordinary signed replies. Nothing names the disputed clock.
export async function check(env) {
  const { page, actors, source, connectTransport } = env;
  const d = device(env),
    text = source.getText('master'),
    initial = text.toString();
  await d.save('empty');
  await connectTransport();
  const r = await setup(env, d);
  for (const kind of kinds)
    for (const writer of [73, 74]) await r.save(kind + writer, kind === 'reduced', writer);
  const write = writer(env);
  const A = await write('existing', 1, 73, [], (m) => m.insert(0, 'A'));
  const S = await write('new', 1, 80, [], (m) => m.insert(m.length, 'S'));
  await write('new', 2, 81, [A, S], (m) => {
    m.delete(0, 1);
    m.insert(m.length, 'T');
  });
  // U needs neither A nor T. Only its place in the signed stream comes after them.
  await write('new', 3, 82, [S], (m) => m.insert(m.length, 'U'));
  const kept = 'B!' + initial;
  const seen = () => page.evaluate(() => trial.seen);
  const turn = async (publisher) => (await r.step(publisher)).kind;
  for (const kind of kinds) {
    // Whole hold. Rediscovered by a new owner from the service, with no saved marker.
    await d.restore(kind + '73', 92);
    const zero = await r.cut();
    for (let i = 0; i < 2; i++) {
      await r.arm({ rule: 'whole' });
      assert.equal(await turn(), 'trial-hold');
      const s = await seen();
      assert.deepEqual(s.disputed, ['73:0']);
      assert.equal((await r.stats()).sweeps, 0);
      await online(page, false);
      await r.cold(kept, zero);
    }
    console.log(kind, 'whole hold, deletion first, twice from cold: B!_ at 0/0');
    // Same evidence, admitting what is proved independent of the dispute.
    await r.arm({ rule: 'scoped' });
    assert.equal(await turn(), 'progress');
    const s = await seen();
    assert.deepEqual(s.ceilings, { [actors.existing]: 0, [actors.new]: 1 });
    await r.check(kept + 'S');
    const one = await r.cut();
    position(one, 0, 1);
    assert.equal(await drain(r.step), 'trial-hold');
    assert.equal(await turn(actors.existing), 'trial-hold');
    assert.deepEqual(await r.cut(), one);
    await online(page, false);
    await r.cold(kept + 'S', one);
    await r.arm({ rule: 'scoped' });
    assert.equal(await turn(), 'trial-hold');
    await r.check(kept + 'S');
    assert.deepEqual(await r.cut(), one);
    console.log(
      kind,
      'computed scope: S admitted, B!_S at 0/1, unchanged after cold reopen. Held',
      s.held
        .map(
          (h) => (h.publisher === actors.new ? 'new ' : 'existing ') + h.position + ' ' + h.reason,
        )
        .join(', '),
    );
    await d.close();
    // Control. The same saved copy and service without the rule.
    await d.restore(kind + '73', 92);
    await r.arm();
    for (let i = 0; i < 12 && (await r.cut()).prefixes[1].position < 3; i++) await turn();
    await r.check('!' + initial + 'STU');
    position(await r.cut(), 0, 3);
    console.log(kind, 'without the rule: !_STU at 0/3');
    await d.close();
    // Liveness. No dispute, dependent stream first.
    await d.restore(kind + '74', 92);
    await r.arm({ rule: 'whole' });
    assert.equal(await drain(r.step), 'trial-current');
    position(await r.cut(), 0, 3);
    assert.equal(await drain(r.step, actors.existing), 'trial-current');
    assert.deepEqual((await seen()).disputed, []);
    await r.check(kept + 'STU');
    const all = await r.cut();
    position(all, 1, 3);
    await online(page, false);
    await r.cold(kept + 'STU', all);
    console.log(kind, 'distinct writers: B!_STU at 1/3, nothing pending');
    await d.close();
  }
}
