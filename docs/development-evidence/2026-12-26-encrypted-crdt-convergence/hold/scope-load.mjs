// A deliberately privileged observer knows the disputed clock for this
// fixture. It can only withhold an entire verified entry before persistence.
import { registerHooks } from 'node:module';
import assert from 'node:assert/strict';
import './load.mjs';
function observe(source, id) {
  if (!id.endsWith('/src/crdt/accountReceive.ts')) return source;
  const site = '          const evidence = result.record;';
  if (source.split(site).length !== 2) throw Error('Missing receipt point');
  async function barrier() {
    const clock = globalThis.trial?.oracle;
    if (clock && result.kind === 'received') {
      const { Y } = await import('./yjs');
      const hit = result.updates.some((bytes) =>
        Y.decodeUpdate(bytes)
          .ds.clients.get(clock.writer)
          ?.some((range) => range.clock <= clock.at && clock.at < range.clock + range.len),
      );
      if (hit) {
        promote([]);
        return { kind: 'trial-dependent', recorded: false, status: describe(s) };
      }
    }
  }
  const code = barrier.toString();
  return source.replace(site, () => code.slice(code.indexOf('{') + 1, -1) + '\n' + site);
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
        () => marker + '\nsource=(' + observe.toString() + ')(source,id);',
      );
    }
    return out;
  },
});
