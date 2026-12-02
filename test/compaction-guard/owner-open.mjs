import assert from 'node:assert/strict';
import test from 'node:test';
import { writeFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { build } from 'vite';
import { execFileSync } from 'node:child_process';
import { appendProfile, heapProfile } from './append-profile.mjs';
import { native, selected as selectLegacy } from '../account-editing/fixtures.mjs';
import { selected, args } from '../account-receive/fixtures.mjs';
import { fixtureAcceptance, head, response, signBytes } from '../account-decisions/oracle.mjs';
const pairs = Number(process.env.OPEN_PAIRS ?? 4096);
async function fixture(t, retention = false) {
  const b = await build({
    configFile: false,
    logLevel: 'error',
    plugins: process.env.OPEN_TARGET
      ? [
          {
            name: 'time-ordinary-coverage-in-actual-owner',
            enforce: 'pre',
            transform(source, id) {
              if (!id.endsWith('/src/crdt/accountReceive.ts')) return;
              // Repeat the phase 621/623 experiments against their original owner.
              source = execFileSync('git', ['show', 'd08d378fa:src/crdt/accountReceive.ts'], {
                encoding: 'utf8',
              });
              const at =
                '          const result: AccountLedgerView = { delivery, inbound, census };';
              if (source.split(at).length !== 2) throw Error('Cold verification boundary changed');
              const recv = '            undefined,\n            syntaxTurn,\n          );';
              if (source.split(recv).length !== 2)
                throw Error('Authenticated replay boundary changed');
              return (
                `import {replayObservations} from './replayObservations';
import {compareIdentityCoverage} from './identityCoverage';\n` +
                source
                  .replace(
                    '        const syntaxTurn = createInboundReceiptTurn();\n        const began',
                    `        const observations = globalThis.measureOrdinaryCoverage ? replayObservations() : undefined;
        const syntaxTurn = createInboundReceiptTurn();
        const began`,
                  )
                  .replace(
                    recv,
                    '            undefined,\n            syntaxTurn,\n            observations?.observe,\n          );',
                  )
                  .replace(
                    at,
                    `if(observations) {
            const start = performance.now();
            const step=budget ?? (()=>{task.step(()=>{});});
            await observations.sources(census.delivery.spool.sources.values(), route, step);
            const evidence=observations.evidence(records);
            try {
              if(globalThis.captureComparisonHeap) globalThis.profileOriginals=evidence.originals.map((b)=>b.slice());
              const extracted = performance.now();
              const verdict = await compareIdentityCoverage(evidence.saved,evidence.originals,step);
              const end=performance.now();
              globalThis.ordinaryChecks.push({rows:records.length, sources:evidence.originals.length, verdict, extractMs:extracted-start,compareMs:end-extracted,ms:end-start, originalBytes:evidence.originals.reduce((s,b)=>s+b.length,0)});
            } finally {observations.clear();}
          }\n` + at,
                  )
              );
            },
          },
          ...(process.env.OPEN_APPEND ? [appendProfile(), heapProfile()] : []),
        ]
      : [],
    define: {
      ...(retention
        ? Object.fromEntries(
            ['BASELINE_READ', 'BASELINE_INSTALL', 'RETENTION'].map((k) => [
              'import.meta.env.VITE_ACCOUNT_' + k,
              JSON.stringify('1'),
            ]),
          )
        : {}),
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
    async ({ item, pairs, target }) => {
      const counts = await Harness.sizes(item.scope.principalId, item.scope.workspaceId);
      const n = Object.values(counts).reduce((s, n) => s + n, 0);
      if (target)
        return Harness.addPositions(
          item.slotId,
          item.code,
          Math.floor((target - n) / 9),
          (target - n) % 9,
        );
      return Harness.addPositions(item.slotId, item.code, pairs);
    },
    { item: args(item), pairs, target: Number(process.env.OPEN_TARGET) || 0 },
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
      if (globalThis.captureComparisonHeap) {
        globalThis.captureComparisonHeap = false;
        globalThis.profileAppend = true;
        globalThis.appendReport = {};
        const key = () => {
          const n = o.workspace.read().master.length;
          return o.workspace
            .text({ kind: 'master' })
            .input({ name: 'insert', text: 'k' }, { ranges: [{ anchor: n, head: n }], main: 0 })
            .accepted;
        };
        let ticket;
        globalThis.atComparison = () => {
          const at = performance.now();
          ticket = key().then(() => {
            globalThis.appendReport.keyWaitMs = performance.now() - at;
          });
        };
        await key();
        await o.workspace.whenDurable();
        await o.receiveStatus();
        if (!ticket) throw Error('Append comparison was never entered');
        await ticket;
        await o.workspace.whenDurable();
        for (const b of globalThis.profileOriginals) b.fill(0);
        globalThis.profileOriginals = undefined;
        globalThis.profileAppend = false;
      }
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
  if (process.env.OPEN_TARGET) {
    const rows = Number(process.env.OPEN_TARGET),
      arms = [];
    let heapReport = {};
    const extra = !!process.env.OPEN_APPEND;
    const metricsSession = await page.context().newCDPSession(page);
    if (extra)
      await page.exposeFunction('sampleLiveHeap', async (name) => {
        await metricsSession.send('HeapProfiler.collectGarbage');
        heapReport[name] = await metricsSession.send('Runtime.getHeapUsage');
      });
    for (const enabled of [false, true]) {
      await page.evaluate((v) => {
        globalThis.captureComparisonHeap = v;
        globalThis.heapSeen = new Set();
      }, enabled && extra);
      await page.evaluate((v) => {
        globalThis.measureOrdinaryCoverage = v;
        globalThis.ordinaryChecks = [];
      }, enabled);
      const session = await page.context().newCDPSession(page);
      await session.send('HeapProfiler.collectGarbage');
      const heap = [];
      let collecting = true;
      const sampler = (async () => {
        do {
          const h = await session.send('Runtime.getHeapUsage');
          heap.push(h.usedSize + (h.backingStorageSize ?? 0));
          await new Promise((r) => setTimeout(r, 20));
        } while (collecting);
      })();
      const o = await open();
      collecting = false;
      await sampler;
      await session.detach();
      assert.equal(
        Object.values(o.counts).reduce((s, n) => s + n, 0),
        rows,
      );
      assert.equal(o.status, 'active');
      const checks = await page.evaluate(() => globalThis.ordinaryChecks);
      assert.equal(checks.length, enabled ? 1 : 0);
      if (enabled) assert.equal(checks[0].verdict, 'covered');
      arms.push({
        enabled,
        ms: o.ms,
        checks,
        counts: o.counts,
        heapSamples: heap.length,
        peakHeap: Math.max(...heap),
        heapOverStart: Math.max(...heap) - heap[0],
        hash: o.hash,
      });
    }
    assert.equal(arms[0].hash, arms[1].hash);
    for (const arm of arms) delete arm.hash;
    const append = extra ? await page.evaluate(() => globalThis.appendReport) : undefined;
    if (extra) {
      assert.equal(append.verdict, 'covered');
      assert(append.added > 0);
      assert(append.capsules > 0);
      assert(Object.hasOwn(heapReport, 'clone'));
    }
    await metricsSession.detach();
    if (process.env.OPEN_RESULT)
      writeFileSync(
        process.env.OPEN_RESULT,
        JSON.stringify({ rows, arms, append, ...(extra ? { heapReport } : {}) }) + '\n',
      );
    return;
  }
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

test('an inconclusive historical state opens, accepts writing, keeps every row on trim and reopens', async (t) => {
  const f = await fixture(t, true),
    item = await selected(f, 'trimmed-emoji');
  await f.page.evaluate(async (item) => {
    const first = await Harness.openOwnedReceivingAccountWorkspace(optionsFor(item));
    await first.workspace.whenDurable();
    await first.workspace.close();
    await Harness.addPositions(item.slotId, item.code, 0, 0, true);
    const owner = await Harness.openOwnedReceivingAccountWorkspace(optionsFor(item)),
      ws = owner.workspace;
    try {
      const at = ws.read().master.length;
      await ws
        .text({ kind: 'master' })
        .input(
          { name: 'insert', text: 'still editable' },
          { ranges: [{ anchor: at, head: at }], main: 0 },
        ).accepted;
      await ws.whenDurable();
      const before = await Harness.sizes(item.scope.principalId, item.scope.workspaceId);
      await Harness.measureRetained(() => owner.compactContent());
      const after = await Harness.sizes(item.scope.principalId, item.scope.workspaceId);
      if (JSON.stringify(before) !== JSON.stringify(after))
        throw Error('Inconclusive evidence changed');
    } finally {
      await ws.close();
    }
    const fresh = await Harness.openOwnedReceivingAccountWorkspace(optionsFor(item));
    try {
      if (!fresh.workspace.read().master.endsWith('still editable'))
        throw Error('Accepted edit missing');
    } finally {
      await fresh.workspace.close();
    }
    Object.defineProperty(navigator, 'onLine', { configurable: true, get: () => false });
    const composed = await Harness.openOwnedSyncingAccountWorkspace(
      optionsFor(item),
      'a'.repeat(43),
    );
    try {
      const stages = [];
      const outcome = await composed.removeLocalHistory(0, (p) => stages.push(p.stage));
      if (
        outcome.reason !== 'ineligible' ||
        outcome.coverage?.verdict !== 'unresolved' ||
        stages.some((s) => s !== 'durability')
      )
        throw Error(
          'Ordinary history entered removal preparation: ' + JSON.stringify({ outcome, stages }),
        );
    } finally {
      await composed.workspace.close();
    }
  }, args(item));
});
