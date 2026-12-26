import assert from 'node:assert/strict';
import { cuts, online } from '../continuity/cuts.mjs';
import { reader, position } from './cases.mjs';
export async function check(env) {
  const { page } = env;
  const { initial, d, install } = await cuts(env, async ({ d, afterFirst }) => {
    const r = reader(env, d);
    await d.restore('empty', 92);
    await online(page);
    await r.reset({ mode: 'fenced' });
    assert.equal(await page.evaluate(() => retiredReceive()), true);
    await r.check(afterFirst);
    const one = await r.cut();
    position(one, 1, 0, 1);
    await d.save('one');
    for (const arm of ['ordinary', 'carried', 'suffix']) {
      for (const writer of [74, 75]) {
        await d.restore('one', writer);
        await online(page, false);
        if (arm === 'suffix') {
          await d.reduce();
          await d.reopen(writer);
          await online(page, false);
        }
        await d.edit('B!', afterFirst.length);
        if (arm === 'carried') await d.reduce();
        await d.save(arm + writer);
      }
    }
  });
  const r = reader(env, d);
  const before = 'A' + initial + 'B!';
  for (const arm of ['ordinary', 'carried', 'suffix'])
    for (const writer of [74, 75]) {
      const conflict = writer === 75;
      await d.restore(arm + writer, 92);
      await r.check(before);
      const one = await r.cut();
      position(one, 1, 0, 1);
      if (arm !== 'ordinary') {
        const b = await d.base();
        assert.equal(b.history, true);
        assert.equal(b.revision, 1);
      }
      const db = await r.disk();
      await r.reset({ mode: 'fenced' });
      const outcome = await install();
      const log = await r.inspect();
      assert.equal(log.results.length, 1, JSON.stringify(log));
      const v = log.results[0];
      assert.equal(v.installed, arm === 'ordinary' ? 1 : 0);
      assert.equal(v.older, arm !== 'ordinary');
      assert.equal(v.prior, 'covered');
      assert.equal(v.pair, conflict ? 'coverage-identity-conflict' : 'covered');
      assert.equal(outcome.installed, !conflict);
      assert.equal(log.committed, !conflict);
      assert.equal(log.promoted, !conflict);
      const state = await r.cut();
      if (conflict) {
        assert.deepEqual(state, one);
        await r.unchanged(db);
      } else {
        position(state, 2, 0, 2);
        assert.notEqual(state.installed.hash, one.installed.hash);
      }
      const expect = before + (conflict ? '' : '.');
      await r.check(expect);
      await r.cold(expect, state);
      console.log(
        arm,
        writer,
        v.pair,
        'snapshot',
        state.installed.sequence,
        'peer',
        state.prefixes[0].position,
        'saved',
        v.saved,
        'originals',
        v.originals,
        'cold master.md exact',
      );
      await d.close();
    }
}
