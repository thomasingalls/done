import { registerHooks } from 'node:module';
import assert from 'node:assert/strict';
import './load.mjs';
import { amendFence } from './turn.mjs';
const bundle = new URL(
  '../../../../test/account-membership/retired-device-build.mjs',
  import.meta.url,
).href;
registerHooks({
  load(url, c, next) {
    const out = next(url, c);
    if (url === bundle) {
      const site = 'if(id.endsWith("/src/crdt/contentStore.ts")) return source;';
      assert.equal(String(out.source).split(site).length, 2);
      out.source = String(out.source).replace(
        site,
        () => site + '\nsource=(' + amendFence.toString() + ')(source,id);',
      );
    }
    return out;
  },
});
