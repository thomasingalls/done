// A reduced device from before phase 888, in memory only. It did not compare incoming uploads, and
// said nothing when a reduction found a contradiction. Import it after the loader of any case that
// describes such a device, including the signed ones in ../precommit.
import { registerHooks } from 'node:module';
import assert from 'node:assert/strict';
function before(source, id) {
  if (!id.endsWith('/src/crdt/accountReceive.ts')) return source;
  for (const [site, was] of [
    [
      '    if (baselineReading) return incomingToReduced(',
      '    if (baselineReading) return;\n    if (baselineReading) return incomingToReduced(',
    ],
    ['    savedConflict = true;', '    savedConflict = false;'],
  ]) {
    if (source.split(site).length !== 2) throw Error('Missing reduced comparison');
    source = source.replace(site, () => was);
  }
  return source;
}
const bundle = new URL(
  '../../../../test/account-membership/retired-device-build.mjs',
  import.meta.url,
).href;
// Every case in this folder but these.
if (!['noticed-now', 'retained-original'].includes(process.env.CUT_CASE))
  registerHooks({
    load(url, c, next) {
      const out = next(url, c);
      if (url !== bundle) return out;
      const from = '    plugins: [\n',
        s = String(out.source);
      assert.equal(s.split(from).length, 2);
      const plugin = "{name:'before-phase-888',enforce:'pre',transform:" + before.toString() + '},';
      out.source = s.replace(from, () => from + plugin);
      return out;
    },
  });
