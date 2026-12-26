// Let the device's own History commands reach the generated service. The fixture has no login
// session, so a command uses the same direct transport as the reads and is not paced. The
// application's own checks are left alone (phase 884).
import { registerHooks } from 'node:module';
import assert from 'node:assert/strict';
import './effects-load.mjs';
function manual(source, id) {
  if (!id.endsWith('/src/crdt/accountReceive.ts')) return source;
  const site = 'historyAccess.forManualCommand()';
  if (source.split(site).length !== 2) throw Error('Missing manual command access');
  return source.replace(site, '(historyAccess.forManualCommand?.() ?? historyAccess)');
}
const bundle = new URL(
  '../../../../test/account-membership/retired-device-build.mjs',
  import.meta.url,
).href;
registerHooks({
  load(url, c, next) {
    const out = next(url, c);
    if (url === bundle) {
      const marker = 'if(id.endsWith("/src/crdt/contentStore.ts")) return source;';
      const s = String(out.source);
      assert.equal(s.split(marker).length, 2);
      out.source = s.replace(
        marker,
        () => marker + '\nsource=(' + manual.toString() + ')(source,id);',
      );
    }
    return out;
  },
});
