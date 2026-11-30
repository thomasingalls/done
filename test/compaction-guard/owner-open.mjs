import assert from 'node:assert/strict';
import test from 'node:test';
import { writeFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { build } from 'vite';
import { native, selected as selectLegacy } from '../account-editing/fixtures.mjs';
import { selected, args } from '../account-receive/fixtures.mjs';
import { fixtureAcceptance, head, response, signBytes } from '../account-decisions/oracle.mjs';
const pairs = Number(process.env.OPEN_PAIRS ?? 4096);
async function fixture(t) {
  const b = await build({
    configFile: false,
    logLevel: 'error',
    define: {
      'import.meta.env.VITE_ACCOUNT_LEDGER_PROFILE': JSON.stringify('1'),
      'import.meta.env.VITE_ACCOUNT_LEDGER': JSON.stringify('incremental'),
      'import.meta.env.VITE_ACCOUNT_HISTORY_AUTO': JSON.stringify('0'),
    },
    build: {
      write: false,
      minify: false,
      lib: {
        entry: resolve('test/compaction-guard/owner-entry.ts'),
        name: 'Harness',
        formats: ['iife'],
      },
    },
  });
  const script = (Array.isArray(b) ? b[0] : b).output.find((f) => f.type === 'chunk').code;
  const f = await native(t, script);
  // A fake factory lives in one document. Genesis, promotion and repeated cold owners all use it.
  f.page = f.context.pages()[0];
  await f.setup(f.page);
  assert.equal(await f.page.evaluate(() => Harness.usesFakeStorage()), true);
  return f;
}
test('older Account editor keeps every content row during ordinary maintenance', async (t) => {
  const f = await fixture(t);
  const item = await selectLegacy(f, 'old-editor');
  await f.page.evaluate(async (item) => {
    const owner = await Harness.openOwnedAccountWorkspace(optionsFor(item));
    try {
      await owner.workspace.whenDurable();
      const before = await Harness.sizes(item.scope.principalId, item.scope.workspaceId);
      if (before.content < 2) throw Error('Need a compactable Account');
      await Harness.measureRetained(() => owner.compactContent());
      const after = await Harness.sizes(item.scope.principalId, item.scope.workspaceId);
      if (JSON.stringify(before) !== JSON.stringify(after)) throw Error('Account rows changed');
    } finally {
      await owner.workspace.close();
    }
  }, args(item));
});
test('a receiving Account retains content on trim and reopens with identical writing', async (t) => {
  const f = await fixture(t);
  const item = await selected(f, 'open-proof'),
    page = f.page;
  await page.evaluate(async (item) => {
    const o = await Harness.openOwnedReceivingAccountWorkspace(optionsFor(item));
    await o.workspace.whenDurable();
    await o.workspace.close();
  }, args(item));
  const key = fixtureAcceptance(f, item.scope.workspaceId);
  await page.exposeFunction('answerFixture', ({ subject, previous, queryHash, wire }) => {
    const accepted = head(subject, previous, subject.epoch, key),
      proof = response({ kind: 'accepted', head: accepted, leaf: subject });
    const body = [
      'done/private-read-page/v2',
      2,
      queryHash,
      subject.position,
      subject.position,
      [[wire, Buffer.from(proof).toString('hex')]],
    ];
    return {
      proof: [...proof],
      page: [
        ...Buffer.from(
          JSON.stringify([...body, signBytes(Buffer.from(JSON.stringify(body)), key)]),
        ),
      ],
      link: accepted.link,
    };
  });
  await page.evaluate(
    async ({ item, pairs }) => Harness.addPositions(item.slotId, item.code, pairs),
    { item: args(item), pairs },
  );
  const open = () =>
    page.evaluate(async (item) => {
      const counts = await Harness.sizes(item.scope.principalId, item.scope.workspaceId);
      const m = globalThis.__doneLedgerMetrics(),
        at = performance.now(),
        o = await Harness.openOwnedReceivingAccountWorkspace(optionsFor(item));
      const status = o.workspace.status.state,
        writing = o.workspace.read().master,
        ms = performance.now() - at;
      const end = globalThis.__doneLedgerMetrics(),
        work = Object.fromEntries(
          [
            'coverageDirectProofs',
            'coverageBaselines',
            'startupValidations',
            'loads',
            'loadedRows',
            'inboundVerifications',
          ].map((k) => [k, end.work[k] - m.work[k]]),
        );
      await o.workspace.whenDurable();
      const retainedMs = await Harness.measureRetained(() => o.compactContent());
      const snap = o.workspace.snapshot();
      const hash = Array.from(new Uint8Array(await crypto.subtle.digest('SHA-256', snap))).join(
        ',',
      );
      await o.workspace.close();
      return {
        counts,
        retainedMs,
        ms,
        status,
        charCount: writing.length,
        fullChecks: end.full - m.full,
        work,
        hash,
      };
    }, args(item));
  const before = await open();
  assert.equal(before.status, 'active');
  assert.ok(before.charCount >= pairs);
  const trim = await page.evaluate((item) => Harness.trim(item.slotId, item.code), args(item));
  assert.deepEqual([trim.status, trim.removed], ['retained', []]);
  const after = await open();
  assert.equal(after.hash, before.hash);
  assert.equal(after.status, 'active');
  assert.equal(after.counts.content, before.counts.content);
  assert.equal(after.counts.heads, before.counts.heads);
  assert.equal(after.counts.outbound, before.counts.outbound);
  const report = { pairs, before, after, removed: trim.removed.length };
  delete before.hash;
  delete after.hash;
  console.log(report);
  if (process.env.OPEN_RESULT)
    writeFileSync(process.env.OPEN_RESULT, JSON.stringify(report, null, 2) + '\n');
});
