import assert from 'node:assert/strict';
import { cuts, online } from '../continuity/cuts.mjs';
import { position } from '../precommit/cases.mjs';
import { setup, kinds } from './setup.mjs';
import { writer, drain } from './order-cases.mjs';

// A survives only inside a signed snapshot. Its own position has been pruned.
export async function check(env) {
  const { page, actors } = env;
  const write = writer(env);
  const { initial, d, root } = await cuts(env);
  const r = await setup(env, d);
  const S = await write('new', 1, 80, [], (m) => m.insert(m.length, 'S'));
  await write('new', 2, 81, [root, S], (m) => {
    m.delete(0, 1);
    m.insert(m.length, 'T');
  });
  await write('new', 3, 82, [S], (m) => m.insert(m.length, 'U'));
  const kept = 'B!' + initial;
  for (const kind of kinds) {
    await r.save(kind, kind === 'reduced');
    await d.restore(kind, 92);
    const zero = await r.cut();
    // The catalog answers and the snapshot does not. Phase 871 lost B on the next turn here.
    await r.arm({ rule: 'scoped', stop: false, fail: 'latest' });
    assert.equal((await r.step()).kind, 'unknown');
    assert.equal((await r.step()).kind, 'trial-wait');
    assert.equal(await page.evaluate(() => trial.seen.kind), 'no-snapshot');
    assert.deepEqual(await r.cut(), zero);
    await r.check(kept);
    const third = (await r.step()).kind;

    assert.equal(third, 'progress');
    const s = await page.evaluate(() => trial.seen);
    assert.equal(s.snapshot, true);
    assert.deepEqual(s.disputed, ['73:0']);
    assert.deepEqual(s.ceilings, { snapshot: 0, [actors.new]: 1 });
    await r.check(kept + 'S');
    const one = await r.cut();
    position(one, 0, 1);
    assert.equal(await drain(r.step), 'trial-hold');
    assert.deepEqual(await r.cut(), one);
    await online(page, false);
    await r.cold(kept + 'S', one);
    await r.arm({ rule: 'scoped', stop: false });
    assert.equal((await r.step()).kind, 'trial-hold');
    await r.check(kept + 'S');
    assert.deepEqual(await r.cut(), one);
    await d.close();
    console.log(
      kind,
      'pruned A, failed snapshot read: waited, then admitted S only. B!_S at 0/1, same after cold reopen',
    );
  }
}
