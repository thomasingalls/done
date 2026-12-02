// Test process only. Count aggregate time for the targeted call; never collect arguments or rows.
import { registerHooks } from 'node:module';
import assert from 'node:assert/strict';

const symbol = Symbol.for('done.test.historyMutationTiming');
export function measureNextMutation() {
  const sums = {};
  let segment = 'request',
    since = performance.now(),
    calls = 0;
  const mark = (next) => {
    const now = performance.now();
    sums[segment] = (sums[segment] ?? 0) + now - since;
    segment = next;
    since = now;
  };
  globalThis[symbol] = () => {
    calls++;
    delete globalThis[symbol];
    return mark;
  };
  return () => {
    assert.equal(calls, 1, 'profiled one exchange');
    mark('finished');
    return Object.fromEntries(Object.entries(sums).map(([k, v]) => [k, Math.round(v)]));
  };
}
registerHooks({
  load(url, context, next) {
    const result = next(url, context);
    if (!url.endsWith('/account-service/historyCheckpoint.ts')) return result;
    let code = Buffer.from(result.source).toString();
    const insert = (anchor, statement) => {
      assert.equal(code.split(anchor).length, 2, 'unique timing boundary: ' + anchor);
      code = code.replace(anchor, statement + '\n' + anchor);
    };
    insert(
      '  if (!membershipEnabled(db))',
      "  const mark = globalThis[Symbol.for('done.test.historyMutationTiming')]?.() ?? (() => {});",
    );
    for (const [anchor, name] of [
      ['      let before = capture(catalogRead);', 'capture'],
      ["      if (!before) return no('unavailable');", 'authorityAndCatalog'],
      [
        '        const publisherAuthority = selectPublisher(auth, head.credentialId);',
        'ledgerCensus',
      ],
      ['        ledgers.set(head.credentialId, ledger);', 'checkpointAndCuts'],
      ["      if (r.action === 'prune') {", 'retirement'],
      ['            const bytes = await preparePrunedDecision(', 'prepareTombstones'],
      ['            await verifyPrunedDecision(', 'verifyTombstones'],
      ['            pruned.push({ publisher:', 'retirement'],
      ['      const signedCatalog = changed', 'signPage'],
      ["      hook('after-verify', 'history-checkpoint');", 'compareCapture'],
      ['            await view.prove(seen);', 'proveAppends'],
      ['\n          }\n        if (!held) continue;', 'compareCapture'],
      ['      issuer.check(auth.seal', 'authorizeWriteCommit'],
    ])
      insert(anchor, "mark('" + name + "');");
    return { ...result, source: code };
  },
});
