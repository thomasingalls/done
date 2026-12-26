import assert from 'node:assert/strict';
import { cuts, online } from '../continuity/cuts.mjs';
import { reader, position } from './cases.mjs';
export async function check(env) {
  const { page } = env;
  const { initial, d, install } = await cuts(env, undefined, true);
  const r = reader(env, d);
  for (const reduced of [false, true]) {
    await d.restore('empty', 92);
    await online(page, false);
    if (reduced) await d.reduce();
    await d.save('ready');
    for (const [mode, when, writer, omit] of [
      ['fenced', 'never', 73, false],
      ['fenced', 'prepared', 73, false],
      ['fenced', 'queued', 73, false],
      ['fenced', 'prepared', 74, false],
      ['unfenced', 'prepared', 73, false],
      ['fenced', 'queued', 73, true],
    ]) {
      await d.restore('ready', writer);
      const original = await r.cut();
      position(original, 0);
      await r.reset({ mode, when, omit });
      await page.evaluate(() => {
        trial.enter = async (point) => {
          if (trial.when !== point) return;
          const w = retiredDevice.workspace;
          await w
            .text({ kind: 'master' })
            .input({ name: 'insert', text: 'B!' }, { ranges: [{ anchor: 0, head: 0 }], main: 0 })
            .accepted;
          trial.before = w.read().master;
        };
      });
      const label = [
        reduced ? 'reduced' : 'ordinary',
        mode,
        when,
        writer,
        omit ? 'removed' : 'checked',
      ].join(' ');
      let result;
      try {
        result = await install();
      } catch (err) {
        result = String(err).split('\n')[0];
      }
      const state = await page.evaluate(() => ({
        before: trial.before,
        match: trial.match,
        final: trial.final,
      }));
      const log = await r.inspect();
      assert.equal(log.results.length, 1);
      assert.equal(log.results[0].pair, 'covered');
      let now;
      try {
        now = await page.evaluate(() => retiredDevice.workspace.read().master);
      } catch {
        now = 'closed';
      }
      console.log(
        label,
        JSON.stringify(result),
        JSON.stringify(state).replace(initial, '_'),
        log.committed,
        log.promoted,
        now.replace(initial, '_'),
      );
      if (when !== 'never') assert.equal(state.before, 'B!' + initial);
      if (!omit && mode === 'fenced') {
        assert.equal(state.match, when === 'never');
        if (when === 'never') {
          assert.equal(result.installed, true);
          position(await r.cut(), 2, 0, 2);
          await r.cold(initial + '.', await r.cut());
        } else {
          assert.equal(state.final, 'trial-stale');
          assert(!result.installed && !log.committed && !log.promoted);
          await r.check('B!' + initial);
          await r.cold('B!' + initial, original);
          await r.reset({ mode });
          const next = await install();
          assert.equal(next.installed, writer === 74);
          const check = await r.inspect();
          assert.equal(
            check.results[0].pair,
            writer === 74 ? 'covered' : 'coverage-identity-conflict',
          );
          const cut = await r.cut();
          if (writer === 74) position(cut, 2, 0, 2);
          else assert.deepEqual(cut, original);
          await r.cold('B!' + initial + (writer === 74 ? '.' : ''), cut);
          console.log(
            'fresh retry',
            check.results[0].pair,
            'snapshot',
            cut.installed?.sequence ?? '-',
            'B! and export preserved',
          );
        }
      } else {
        // Negative controls for the prepared turn alone and the omitted
        // exact-input comparison after a real journal drain.
        assert.equal(log.committed, true);
        if (omit) assert.equal(state.match, false);
        if (omit && !reduced) {
          assert.match(result, /Admission closed/);
          assert.equal(log.promoted, false);
        } else {
          assert.equal(log.promoted, true);
          assert.equal(now, '!' + initial + '.');
        }
        await d.reopen();
        const cold = await page.evaluate(() => {
          const w = retiredDevice.workspace;
          return {
            readOnly: !!w.identityReadOnly,
            text: w.read().master,
            md: w.exportEntries().find((e) => e.path === 'master.md')?.content,
          };
        });
        console.log('control cold', cold.readOnly, cold.text.replace(initial, '_'));
        assert.equal(cold.text, cold.md);
        assert.equal(cold.text, '!' + initial + '.');
      }
      await d.close();
    }
  }
}
