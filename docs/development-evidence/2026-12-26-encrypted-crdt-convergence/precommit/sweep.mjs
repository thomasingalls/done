import assert from 'node:assert/strict';
import { cuts, online } from '../continuity/cuts.mjs';
import { reader, position } from './cases.mjs';
export const check = (env) => exercise(env, false);
export async function exercise(env, batch) {
  const { page, source, send, actors } = env;
  const { initial, d } = await cuts(env);
  const r = reader(env, d);
  if (batch) await batch(env);
  else
    // Reuse the fixture's single read path on an absent optional aggregate route.
    await page.evaluate(() => {
      const old = window.fetch;
      window.fetch = async (input, init) =>
        new URL(input).pathname === '/account/delivery/read-v2-batch'
          ? new Response(null, { status: 404 })
          : old(input, init);
    });
  await send('new', 1, () => source.getText('master').delete(0, 1));
  const step = async () =>
    page.evaluate((id) => {
      globalThis.fixturePublisher = id;
      return trialSweep();
    }, actors.new);
  for (const reduced of [false, true])
    for (const writer of [73, 74]) {
      await d.restore('empty', writer);
      await online(page, false);
      await d.edit('B!', 0);
      if (reduced) await d.reduce();
      await d.save('branch');
      for (const stop of [false, true]) {
        await d.restore('branch', 92);
        await r.check('B!' + initial);
        const old = await r.cut();
        position(old, 0);
        await r.reset({ mode: 'fenced', stop, sweeps: 0 });
        await online(page);
        let result = await step();
        if (batch && result.kind === 'unknown') {
          assert.equal(writer, 73);
          assert(!stop);
          assert.deepEqual(await r.cut(), old);
          await r.check('B!' + initial);
          console.log(
            'initial batch refused',
            await page.evaluate(() => trial.reply),
            'positions and text unchanged. Driving another turn.',
          );
          result = await step();
        }
        const log = await r.inspect();
        const next = await r.cut();
        const now = await d.view();
        const sweeps = await page.evaluate(() => trial.sweeps);
        console.log(
          reduced ? 'reduced' : 'ordinary',
          writer,
          stop ? 'stop' : 'pass',
          log.results[0]?.pair,
          'result',
          result.kind,
          'sweeps',
          sweeps,
          now.text.replace(initial, '_'),
          next.prefixes.map((p) => p.position).join('/'),
        );
        assert.equal(log.results.length, 1);
        const conflict = writer === 73;
        assert.equal(log.committed, !conflict);
        assert.equal(log.results[0].pair, conflict ? 'coverage-identity-conflict' : 'covered');
        if (conflict && stop) {
          assert.equal(result.kind, 'trial-hold');
          assert.equal(sweeps, 0);
          assert.equal((await step()).kind, 'trial-hold');
          assert.deepEqual(next, old);
          await r.cold('B!' + initial, old);
          await r.reset({ mode: 'fenced', stop, sweeps: 0 });
          await online(page);
          assert.equal((await step()).kind, 'trial-hold');
          assert.equal((await r.inspect()).results[0].pair, 'coverage-identity-conflict');
          assert.deepEqual(await r.cut(), old);
          await r.check('B!' + initial);
        } else if (conflict) {
          assert(sweeps >= 1);
          assert.equal(result.kind, 'progress');
          position(next, 0, 1);
          await r.cold('!' + initial, next);
        } else {
          assert.equal(sweeps, 0);
          position(next, 2, 0, 2);
          assert.equal((await step()).kind, 'progress');
          const end = await r.cut();
          position(end, 2, 1, 2);
          await r.cold('B!' + initial + '.', end);
        }
        await d.close();
      }
      // A stale basis must lead to a new comparison before delivery, too.
      await d.restore('empty', 92);
      await online(page, false);
      if (reduced) await d.reduce();
      await d.reopen(writer);
      const zero = await r.cut();
      await r.reset({ mode: 'fenced', stop: true, sweeps: 0 });
      await online(page);
      await page.evaluate(() => {
        trial.enter = async (point) => {
          if (point !== 'queued') return;
          delete trial.enter;
          await retiredDevice.workspace
            .text({ kind: 'master' })
            .input({ name: 'insert', text: 'B!' }, { ranges: [{ anchor: 0, head: 0 }], main: 0 })
            .accepted;
        };
      });
      assert.equal((await step()).kind, 'trial-recheck');
      assert.deepEqual(await r.cut(), zero);
      await r.check('B!' + initial);
      const fresh = await step();
      assert.equal(fresh.kind, writer === 73 ? 'trial-hold' : 'progress');
      const log = await r.inspect();
      assert.deepEqual(
        log.results.map((r) => r.pair),
        ['covered', writer === 73 ? 'coverage-identity-conflict' : 'covered'],
      );
      assert.equal(await page.evaluate(() => trial.sweeps), 0);
      const end = await r.cut();
      if (writer === 73) assert.deepEqual(end, zero);
      else position(end, 2, 0, 2);
      await r.cold(writer === 73 ? 'B!' + initial : 'AB!' + initial + '.', end);
      console.log(
        'late edit',
        reduced ? 'reduced' : 'ordinary',
        writer,
        'rechecked before sweep',
        fresh.kind,
      );
      await d.close();
    }
}
