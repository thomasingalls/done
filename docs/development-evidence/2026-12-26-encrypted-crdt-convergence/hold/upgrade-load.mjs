// The application as it is, with one switch: while `olderBuild` is set in the page, a History
// command replays without the comparison, as every build did before phase 884. Turning it off and
// reopening stands for the update. Nothing else about the older build is reproduced.
import { registerHooks } from 'node:module';
import assert from 'node:assert/strict';
import './refuse-load.mjs';
function older(source, id) {
  if (!id.endsWith('/src/crdt/historySource.ts')) return source;
  const site = 'input.acceptContradictions ? undefined';
  if (source.split(site).length !== 2) throw Error('Missing replay comparison');
  return source.replace(site, 'input.acceptContradictions || globalThis.olderBuild ? undefined');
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
    const plugin = "{name:'older-build',enforce:'pre',transform:" + older.toString() + '},';
    out.source = s.replace(from, () => from + plugin);
    return out;
  },
});
