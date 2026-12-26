// The application as it is. Only gives the case the suite's helper that admits another device,
// and the name of the vault slot that the application's own handoff command opens.
import { registerHooks } from 'node:module';
import assert from 'node:assert/strict';
import './refuse-load.mjs';
const at = (path) => new URL('../../../../test/' + path, import.meta.url).href;
const changes = {
  [at('account-ceremony/content-transfer.test.mjs')]: [
    "test('creation across cuts', async t=>{",
    "test('creation across cuts', async t=>{\n globalThis.ceremony = { admitNext };",
  ],
  [at('account-membership/retired-device.mjs')]: [
    'return checkOrdinaryConflict({t,f,',
    'return checkOrdinaryConflict({pending,t,f,',
  ],
};
registerHooks({
  load(url, c, next) {
    const out = next(url, c),
      change = changes[url];
    if (!change) return out;
    const s = String(out.source);
    assert.equal(s.split(change[0]).length, 2, change[0]);
    out.source = s.replace(change[0], () => change[1]);
    return out;
  },
});
