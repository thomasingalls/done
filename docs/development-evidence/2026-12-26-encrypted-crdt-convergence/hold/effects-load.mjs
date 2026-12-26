// Expose the ordinary background history path on the same generated
// service transport as the foreground catalog read. No session pacing.
import { registerHooks } from 'node:module';
import assert from 'node:assert/strict';
import './load.mjs';
function transport(source, id) {
  if (!id.endsWith('/src/crdt/accountReceive.ts')) return source;
  const site = '  });\n  const terminalAccess = scopedOwner?.bind({';
  if (source.split(site).length !== 2) throw Error('Missing fixture access');
  return source.replace(site, '  }) ?? access;\n  const terminalAccess = scopedOwner?.bind({');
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
        () => marker + '\nsource=(' + transport.toString() + ')(source,id);',
      );
    }
    return out;
  },
});
