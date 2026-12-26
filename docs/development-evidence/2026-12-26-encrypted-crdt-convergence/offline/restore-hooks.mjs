// This adapter extends the existing generated Account suite in memory only.
import { registerHooks } from 'node:module';
import { readFileSync } from 'node:fs';
import assert from 'node:assert/strict';

const suite = new URL(
  '../../../../test/account-ceremony/content-transfer.test.mjs',
  import.meta.url,
).href;
const fixture = new URL('../../../../test/account-membership/retired-device.mjs', import.meta.url)
  .href;
const bundle = new URL('./retired-device-build.mjs', fixture).href;
const probe = new URL('./restore.mjs', import.meta.url).href;
function once(s, key, replacement) {
  assert.equal(s.split(key).length, 2, key);
  return s.replace(key, () => replacement);
}
registerHooks({
  load(url, context, next) {
    if (![suite, fixture, bundle].includes(url)) return next(url, context);
    let s = readFileSync(new URL(url), 'utf8');
    if (url === suite)
      s += `
   test('offline creation and restored captures', async (t) => {
     const { reducedDeviceInstall } = await import('../account-membership/retired-device.mjs');
     const { check } = await import('${probe}');
     await reducedDeviceInstall(t,membershipReadingFixture,check);
   });`;
    if (url === fixture) {
      // No conflict bypass, scheduler, History or peer transport.
      s = once(
        s,
        'retiredDeviceBundle(checkOrdinaryConflict, hintBeforeRead)',
        "retiredDeviceBundle(typeof checkOrdinaryConflict === 'function' ? false : checkOrdinaryConflict, hintBeforeRead)",
      );
      const site = '  await open();\n  const hub =';
      s = once(
        s,
        site,
        `  await open();
      if (typeof checkOrdinaryConflict === 'function')
        return checkOrdinaryConflict({page,Y,open,source,x});
      const hub =`,
      );
    }
    if (url === bundle) {
      const marker = 'transform(source, id) {';
      s = once(
        s,
        marker,
        marker +
          `
      if (id.endsWith('/src/crdt/admissionDocument.ts')) {
        const site = 'id = doc.clientID;';
        if (source.split(site).length !== 2) throw Error('Writer draw moved');
        return source.replace(site, 'id = globalThis.fixtureWriter ?? doc.clientID;');
      }`,
      );
      const entry = "import 'fake-indexeddb/auto';";
      s = once(
        s,
        entry,
        `export { snapshot as copyDB, restore as loadDB } from '../ordinary-replay/storage.mjs'; ${entry}`,
      );
    }
    return { format: 'module', source: s, shortCircuit: true };
  },
});
