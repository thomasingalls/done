import assert from 'node:assert/strict';
import { cuts, online } from '../continuity/cuts.mjs';
import { reader, position } from './cases.mjs';

export const check = (env) => exercise(env, false);
export async function exercise(env, embedded) {
  const { actors, page, readPeer, source, send } = env;
  const { initial, d, install } = await cuts(
    env,
    async ({ d, initial }) => {
      for (const kind of ['observed', 'recreated', 'collision', 'distinct']) {
        await d.restore('empty', kind === 'distinct' ? 74 : kind === 'observed' ? 91 : 73);
        await online(page, kind === 'observed');
        if (kind === 'observed') {
          assert.equal((await readPeer(actors.existing)).recorded, true);
          await online(page, false);
        } else {
          await d.edit(kind === 'recreated' ? 'A' : 'B', 0);
          await d.reopen(91);
          await online(page, false);
        }
        await d.edit('!', 1);
        await d.save(kind);
      }
    },
    embedded,
  );
  const r = reader(env, d);
  if (!embedded) await send('new', 1, () => source.getText('master').delete(0, 1));
  for (const reduced of [false, true])
    for (const kind of ['collision', 'observed', 'recreated', 'distinct']) {
      await d.restore(kind);
      await online(page, false);
      const bad = kind === 'collision',
        distinct = kind === 'distinct';
      const before = (bad || distinct ? 'B!' : 'A!') + initial;
      await r.check(before);
      if (reduced) {
        await d.reduce();
        await d.reopen();
      }
      const orig = await r.cut();
      position(orig, kind === 'observed' ? 1 : 0);
      assert.equal(!!orig.anchor, reduced);
      const db = await r.disk();
      for (let i = 0; i < (bad ? 2 : 1); i++) {
        await r.reset();
        const res = await install();
        const log = await r.inspect();
        assert.equal(log.results.length, 1, JSON.stringify(log));
        const v = log.results[0];
        assert.equal(v.base, reduced ? 1 : 0);
        assert.equal(v.prior, 'covered');
        assert.equal(v.pair, bad ? 'coverage-identity-conflict' : 'covered');
        assert.equal(v.indexed, reduced ? null : bad);
        assert.equal(res.installed, !bad);
        assert.equal(log.committed, !bad);
        assert.equal(log.promoted, !bad);
        if (bad) {
          assert.deepEqual(log.decisions, ['trial-withheld']);
          if (reduced) assert(v.carried >= 2);
          await r.check(before);
          assert.deepEqual(await r.cut(), orig);
          await r.unchanged(db);
          await r.cold(before, orig);
        } else {
          const next = await r.cut();
          position(next, 2, 0, 2);
          const final = (distinct ? 'B!' : '!') + initial + '.';
          const text = embedded ? final : (distinct ? 'AB!' : 'A!') + initial + '.';
          await r.check(text);
          await r.cold(text, next);
          if (!embedded) {
            await online(page);
            assert.equal((await readPeer(actors.new)).recorded, true);
            await r.check(final);
            const last = await r.cut();
            position(last, 2, 1, 2);
            await r.cold(final, last);
          }
        }
        console.log(
          [
            reduced ? 'reduced' : 'ordinary',
            kind,
            i ? 'retry' : 'first',
            v.pair,
            'index ' + (v.indexed ?? '-'),
            'saved ' + v.saved,
            'originals ' + v.originals,
            'peer ' + (await r.cut()).prefixes.map((p) => p.position).join('/'),
            bad ? 'unchanged disk, cold B! and export' : 'installed, cold text and export exact',
          ].join(' | '),
        );
      }
      await d.close();
    }
}
