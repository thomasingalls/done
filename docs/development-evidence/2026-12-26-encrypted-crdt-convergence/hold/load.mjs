// Extend the earlier experiments in memory, leaving their source and
// negative controls untouched. Test cases use generated data only.
import { registerHooks } from 'node:module';
import assert from 'node:assert/strict';
import '../precommit/sweep-load.mjs';
import './unchecked-load.mjs';
const role = process.env.CUT_CASE;
const bundle = new URL(
  '../../../../test/account-membership/retired-device-build.mjs',
  import.meta.url,
).href;
const suite = new URL(
  '../../../../test/account-ceremony/content-transfer.test.mjs',
  import.meta.url,
).href;
function once(s, key, next) {
  assert.equal(s.split(key).length, 2, key);
  return s.replace(key, () => next);
}
function experiment(s, id) {
  if (!id.endsWith('/src/crdt/accountReceive.ts')) return s;
  // Optional positive control in the deletion-first case. Leave every
  // refusal except the missing predecessor resolved by this pair unchanged.
  const prior = "verdict.prior !== 'covered'";
  if (s.split(prior).length !== 2) throw Error('Missing prior verdict');
  s = s.replace(
    prior,
    () =>
      "(verdict.prior !== 'covered' && !(trial.resolve && verdict.prior === 'pending' && verdict.pair === 'covered'))",
  );
  const check =
    'if (cause instanceof HistoryTransportUnavailable) laneRefusals.receive.note(cause.code);';
  if (s.split(check).length !== 2) throw Error('Missing history failure hook');
  return s.replace(
    check,
    () =>
      check +
      '\n if(cause instanceof HistoryTransportUnavailable && globalThis.trial?.recheck)retryHistoryRead();',
  );
}
registerHooks({
  load(url, c, next) {
    const out = next(url, c);
    if (url === suite)
      out.source = once(
        String(out.source),
        new URL('../precommit/' + role + '.mjs', import.meta.url).href,
        new URL('./' + role + '.mjs', import.meta.url).href,
      );
    if (url === bundle) {
      const site = 'if(id.endsWith("/src/crdt/contentStore.ts")) return source;';
      out.source = once(
        String(out.source),
        site,
        site + '\nsource=(' + experiment.toString() + ')(source,id);',
      );
    }
    return out;
  },
});
