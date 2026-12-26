// The application as it was before phase 884: its History commands replay a contradiction without
// looking. Changed in memory only, so that phases 879 to 883 can still be repeated.
import { registerHooks } from 'node:module';
import assert from 'node:assert/strict';
import './refuse-load.mjs';
import './unpruned-load.mjs';
function before(source, id) {
  if (!id.endsWith('/src/crdt/historySource.ts')) return source;
  const site = 'input.acceptContradictions ? undefined : replayIdentity(doc)';
  if (source.split(site).length !== 2) throw Error('Missing replay comparison');
  return source.replace(site, 'undefined');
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
    const plugin = "{name:'before-phase-884',enforce:'pre',transform:" + before.toString() + '},';
    out.source = s.replace(from, () => from + plugin);
    return out;
  },
});
