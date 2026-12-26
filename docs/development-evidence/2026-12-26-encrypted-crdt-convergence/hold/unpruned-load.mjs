// Takes the comparison before a prune out again, in memory only, so that the cases from before
// phase 887 can still be repeated.
import { registerHooks } from 'node:module';
import assert from 'node:assert/strict';
function before(source, id) {
  if (!id.endsWith('/src/crdt/historyCommand.ts')) return source;
  const site = 'if (steps.compared?.pair === pair) return;';
  if (source.split(site).length !== 2) throw Error('Missing comparison before a prune');
  return source.replace(site, 'return;');
}
const bundle = new URL(
  '../../../../test/account-membership/retired-device-build.mjs',
  import.meta.url,
).href;
registerHooks({
  load(url, c, next) {
    const out = next(url, c);
    if (url !== bundle) return out;
    const from = '    plugins: [\n',
      s = String(out.source);
    assert.equal(s.split(from).length, 2);
    const plugin = "{name:'before-phase-887',enforce:'pre',transform:" + before.toString() + '},';
    out.source = s.replace(from, () => from + plugin);
    return out;
  },
});
