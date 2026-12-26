// Stack a test-only Vite transform on phase 864. Keep its credentials, service,
// forced writer draw, manual scheduling and real native owner entry points.
import { registerHooks } from 'node:module';
import assert from 'node:assert/strict';
import '../continuity/hooks.mjs';
import { amend } from './probe.mjs';
const role = process.env.CUT_CASE;
const bundle = new URL(
  '../../../../test/account-membership/retired-device-build.mjs',
  import.meta.url,
).href;
const suite = new URL(
  '../../../../test/account-ceremony/content-transfer.test.mjs',
  import.meta.url,
).href;
function replace(s, site, value) {
  assert.equal(s.split(site).length, 2, site);
  return s.replace(site, () => value);
}
registerHooks({
  load(url, c, next) {
    const out = next(url, c);
    if (url === suite)
      out.source = replace(
        String(out.source),
        new URL('../continuity/' + role + '.mjs', import.meta.url).href,
        new URL('./' + role + '.mjs', import.meta.url).href,
      );
    if (url === bundle) {
      const site = 'transform(source, id) {';
      out.source = replace(
        String(out.source),
        site,
        site +
          '\nsource=(' +
          amend.toString() +
          ')(source,id); if(id.endsWith("/src/crdt/contentStore.ts")) return source;',
      );
    }
    return out;
  },
});
