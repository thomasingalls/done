// Load only under the focused Node test command. Keep the existing live Account
// fixture, its admission rules and the test inventory on disk unchanged.
import assert from 'node:assert/strict';
import { registerHooks } from 'node:module';
import { readFileSync } from 'node:fs';

const suite = new URL('../../../test/account-ceremony/content-transfer.test.mjs', import.meta.url)
  .href;
const fixture = new URL('../../../test/account-membership/retired-device.mjs', import.meta.url)
  .href;
const bundle = new URL('./retired-device-build.mjs', fixture).href;
const probe = new URL('./signed-cases.mjs', import.meta.url).href;
assert(!process.env.IDENTITY_QUARANTINE_CONTROL);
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
   for (const kind of ['insert','delete','delete-first','distinct']) test('dependent edit ' + kind, async (t) => {
     const { reducedDeviceInstall } = await import('../account-membership/retired-device.mjs');
     const { check } = await import('${probe}');
     await reducedDeviceInstall(t,membershipReadingFixture,env=>check(kind,env));
   });`;
    if (url === fixture) {
      // Use the ordinary live scenario's existing cursor observations.
      s = once(
        s,
        'retiredDeviceBundle(checkOrdinaryConflict, hintBeforeRead)',
        "retiredDeviceBundle(typeof checkOrdinaryConflict==='function'?'live':checkOrdinaryConflict, hintBeforeRead)",
      );
      const site = 'if (checkOrdinaryConflict) {';
      s = once(
        s,
        site,
        `if (typeof checkOrdinaryConflict === 'function')
      return checkOrdinaryConflict({page,Y,source,actors,send,readPeer,open});
      ${site}`,
      );
    }
    if (url === bundle) {
      const marker = 'globalThis.identityPending=';
      s = once(
        s,
        marker,
        'globalThis.firstID=()=>accepted.history.doc.getText("master")._start.id; ' + marker,
      );
    }
    return { format: 'module', source: s, shortCircuit: true };
  },
});
