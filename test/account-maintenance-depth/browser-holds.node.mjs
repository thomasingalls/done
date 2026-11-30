// A fresh Chromium profile and a generated single-device promotion per run.
import test from 'node:test';
import assert from 'node:assert/strict';
import { writeFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { build } from 'vite';
import { native } from '../account-editing/fixtures.mjs';
import { args, selected } from '../account-receive/fixtures.mjs';
import { fixtureAcceptance, head, response, signBytes } from '../account-decisions/oracle.mjs';
import { prepareRepeatReduction, checkRepeatReduction } from './repeat-reduction.mjs';
import { smallSwitchPlugin } from './small-switch-plugin.mjs';
const smallReader = process.env.SMALL_SWITCH_READER;
const repeatReduction = process.env.REDUCTION_ALREADY_REDUCED === '1';
const predecessorPositions = Number(process.env.REDUCTION_PREDECESSOR_POSITIONS ?? 128);
const size = Number(process.env.REDUCTION_DEPTH),
  count = Number(process.env.REDUCTION_KEYS ?? 600);
const once = (s, a, b) => {
  assert.equal(s.split(a).length, 2, a);
  return s.split(a).join(b);
};
const define = Object.fromEntries(
  [
    'BASELINE_READ',
    'BASELINE_INSTALL',
    'RETENTION',
    'RETENTION_RESUME',
    'RETENTION_AUTO',
    'HISTORY_AUTO',
  ].map((k) => ['import.meta.env.VITE_ACCOUNT_' + k, '"1"']),
);
define.__ACCOUNT_PREPARATION_VERIFIER__ = JSON.stringify('75'.repeat(32));
const lib = async (entry, name, opts) => {
  const r = await build({
    configFile: false,
    logLevel: 'error',
    define,
    ...opts,
    build: {
      write: false,
      minify: false,
      lib: { entry: resolve(entry), formats: [name ? 'iife' : 'es'], ...(name ? { name } : {}) },
    },
  });
  return (Array.isArray(r) ? r[0] : r).output;
};
test(
  'scheduled typing and automatic local reduction in native IndexedDB',
  { skip: !size, timeout: 900000 },
  async (t) => {
    if (repeatReduction) {
      assert.ok(!smallReader && process.env.REDUCTION_COLLISION === 'exchange');
      assert.ok(process.env.REDUCTION_TARGET_SAVE === '1' && size >= 1024);
      assert.ok(Number.isSafeInteger(predecessorPositions) && predecessorPositions > 0);
    }
    const seeded = await lib('test/ordinary-replay/bench-entry.mjs', 'Harness', {
      plugins: [
        {
          name: 'ephemeral-native-profile',
          enforce: 'pre',
          transform(s, id) {
            if (!id.endsWith('/compaction-guard/owner-entry.ts')) return;
            if (smallReader || repeatReduction) s += '\nexport {deriveStoreName as measuredName};';
            return once(
              once(s, "import 'fake-indexeddb/auto';", ''),
              "if (!usesFakeStorage()) throw Error('Expected disposable database');",
              "if (usesFakeStorage() || !globalThis.disposableDepthSeed || !['localhost','127.0.0.1'].includes(location.hostname)) throw Error('Expected native test profile');",
            );
          },
        },
      ],
    });
    const f = await native(t, seeded.find((c) => c.type === 'chunk').code);
    await f.context.unroute(f.server.origin + '/');
    await f.context.route(f.server.origin + '/', (r) =>
      r.fulfill({
        contentType: 'text/html',
        headers: {
          'Content-Security-Policy':
            "default-src 'none'; script-src 'self' 'wasm-unsafe-eval'; worker-src 'self'; connect-src 'self'",
        },
        body: '<!doctype html><title>Disposable history depth</title>',
      }),
    );
    const page = (f.page = f.context.pages()[0]);
    await f.setup(page);
    const item = await selected(f, 'native-reduction'),
      key = fixtureAcceptance(f, item.scope.workspaceId);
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
    const setup = await page.evaluate(
      repeatReduction ? prepareRepeatReduction : async ({ item, size, smallReader }) => {
        const o = await Harness.openOwnedReceivingAccountWorkspace(optionsFor(item));
        await o.workspace.whenDurable();
        await o.workspace.close();
        globalThis.disposableDepthSeed = true;
        const counts = () => Harness.sizes(item.scope.principalId, item.scope.workspaceId);
        const total = (x) => Object.values(x).reduce((a, b) => a + b, 0);
        const n = size - total(await counts());
        await Harness.addPositions(item.slotId, item.code, Math.floor(n / 9), n % 9);
        delete globalThis.disposableDepthSeed;
        if (total(await counts()) !== size) throw Error('Incorrect native fixture depth');
        if (smallReader) {
          const name = await Harness.measuredName(item.scope.principalId, item.scope.workspaceId);
          await new Promise((ok, fail) => {
            const request = indexedDB.open(name, 2);
            request.onblocked = () => fail(Error('Disposable schema upgrade blocked'));
            request.onupgradeneeded = () => request.result.createObjectStore('measured-retirement');
            request.onerror = () => fail(request.error);
            request.onsuccess = () => {
              request.result.close();
              ok();
            };
          });
        }
      },
      { item: args(item), size, smallReader, predecessorPositions },
    );
    const mark = 'performance.timeOrigin+performance.now()';
    const instrumentation = {
      name: 'held-reduction-effects',
      enforce: 'pre',
      transform(s, id) {
        if (id.endsWith('/accountLedgerMetrics.ts')) {
          s = once(s, 'ledgerProfiling ? performance.now() : 0', '(ledgerProfiling || globalThis.finalMeasurements) ? performance.now() : 0');
          const entry = 'export const measureLedgerWork = (name: WorkTiming, since: number) => {';
          return once(s, entry, entry + "if(globalThis.finalMeasurements && since > 0 && name.startsWith('retention')) globalThis.finalMeasurements.push([name,performance.timeOrigin+since,performance.timeOrigin+performance.now()]);");
        }
        if (id.endsWith('/contentStore.ts')) {
          const cleanup = 'await removePreparationCache(currentTask, db!.name);';
          s = once(s, cleanup, "const cacheStart=ledgerWorkStart();"+cleanup+"measureLedgerWork('retentionAuxCleanup',cacheStart);");
          const call = 'return operation(task, preparationStorage(implementation, fresh, journal));';
          return once(s, call, "const step=[phase,performance.timeOrigin+performance.now()];(globalThis.nativeSteps??=[]).push(step);return operation(task, preparationStorage(implementation, fresh, journal)).then(v=>{step.push('ok', performance.timeOrigin+performance.now());return v},e=>{step.push(e.name,e.message,performance.timeOrigin+performance.now());throw e});");
        }
        if (id.endsWith('/retentionFence.ts')) {
          return once(
            s,
            '    const reply = await enterRetentionFence(',
            '    globalThis.reductionEffect=phase; const reply = await enterRetentionFence(',
          );
        }
        if (id.endsWith('/retentionPreparationStorage.ts')) {
          const reserve = "const r = await owner.reserve(task, n + 1, expected);";
          s = once(s, reserve, "(globalThis.saveSizes??=[]).push({bytes:delta.payload.length,chunks:n});" + reserve);
          const start = "return await turn('readback', async (task, owner) => {";
          const end = '        budget?.reset();';
          const put = "tx.objectStore('head').put(header!, 'current');";
          s = once(s, put, put + " {const ch=new BroadcastChannel('generated-reduction-measure');ch.postMessage([globalThis.effectIds.at(-1)[0],'publish-commit']);ch.close();}");
          return once(
            once(
              s,
              start,
              start +
                ` const ch=new BroadcastChannel('generated-reduction-measure');ch.postMessage([0,'readback']);ch.close();(globalThis.saveTiming??=[]).push(['readback',${mark}]);`,
            ),
            end,
            `(globalThis.saveTiming??=[]).push(['verified',${mark}]);` + end,
          );
        }
        if (id.endsWith('/admissionQueue.ts'))
          return once(
            s,
            '      // Input can be admitted after an earlier external barrier',
            '      globalThis.measuredDrainStart=' +
              mark +
              ';globalThis.onDrain?.(globalThis.measuredWindowId,globalThis.measuredDrainStart);\n      // Input can be admitted after an earlier external barrier',
          );
        if (id.endsWith('/localRetentionStorage.ts')) {
          if (repeatReduction) {
            // The first real replacement chunk put has been enqueued in the strict transaction.
            const site = "                      tx.objectStore('meta').put(row, baselineChunkKey(i)),\n                    );";
            return once(s, site, site + `\n                    globalThis.repeatSwitchWrite=${mark};
              const ch=new BroadcastChannel('generated-reduction-measure');
              ch.postMessage([globalThis.effectIds.at(-1)[0],'exchange']); ch.close();`);
          }
          const reading = '        let remaining = CONTENT_STORES.length;';
          s = once(s, reading, reading + "if(replacement){const ch=new BroadcastChannel('generated-reduction-measure');ch.postMessage([globalThis.effectIds.at(-1)[0],'replacement-census']);ch.close();}");
          const erase = '                eraseVerified(actual);';
          s = once(s, erase, "                const erasing=ledgerWorkStart();"+erase+"measureLedgerWork(replacement?'retentionReplaceErase':'retentionReserveErase',erasing);");
          return once(
            s,
            '      cut?.last();',
            "      cut?.last(); if(cut){const ch=new BroadcastChannel('generated-reduction-measure');ch.postMessage([globalThis.effectIds?.at(-1)?.[0],'exchange']);ch.close();}",
          );
        }
        if (id.endsWith('/windowWorkspaceQueues.ts')) {
          s = once(
            s,
            '      await controller.journalFence(',
            '      globalThis.measuredWindowId=f.id; await controller.journalFence(',
          );
          s = once(
            s,
            '        f.fence = fence;',
            '        const measurement={id:f.id,drainStart:globalThis.measuredDrainStart,start:' +
              mark +
              '};(globalThis.heldWindows??=[]).push(measurement);globalThis.onHeld?.(); f.fence = fence;',
          );
          return once(
            s,
            '      return undefined;',
            '      globalThis.measuredWindowId=undefined;const m=globalThis.heldWindows?.at(-1);if(m?.id===f.id)m.end=' +
              mark +
              ';return undefined;',
          );
        }
        if (id.endsWith('/accountReceive.ts')) {
          const begin = 'commit: (cut?: ReductionInputCut) =>';
          const opened = begin+'\n        runBaselineShadow(async (task, _owner, _route, checkJournal) => {';
          s = once(s, opened, opened+'globalThis.finalMeasurements=[["commit-start",performance.timeOrigin+performance.now(),performance.timeOrigin+performance.now()]];');
          s = once(
            s,
            "const writing = phase === 'reserve' || phase === 'publish';",
            "const event=[phase,performance.timeOrigin+performance.now()]; (globalThis.steps??=[]).push(event); const writing = phase === 'reserve' || phase === 'publish';",
          );
          return once(
            s,
            'enterRetentionFence(() =>\n                                  fencedReductionCommit',
            "(globalThis.reductionEffect='commit',0) || enterRetentionFence(() =>\n                                  fencedReductionCommit",
          );
        }
        if (id.endsWith('/workerWorkspaceQueues.ts'))
          return once(
            s,
            "    const { state: f, input } = begin(bytes, 'fenced');",
            "    const { state: f, input } = begin(bytes, 'fenced'); (globalThis.effectIds??=[]).push([f.id,globalThis.reductionEffect]); if(globalThis.reductionEffect){const ch=new BroadcastChannel('generated-reduction-measure'); ch.postMessage([f.id,globalThis.reductionEffect]);ch.close();} globalThis.reductionEffect=undefined;",
          );
      },
    };
    const probes = smallReader ? [instrumentation, smallSwitchPlugin(smallReader)] : [instrumentation];
    const built = await lib('test/account-sync/worker-receive-browser.ts', null, {
      plugins: probes,
      worker: { format: 'es', plugins: () => probes },
    });
    for (const c of built)
      await f.context.route(f.server.origin + '/' + c.fileName, (r) =>
        r.fulfill({ contentType: 'text/javascript', body: c.type === 'chunk' ? c.code : c.source }),
      );
    await page.addScriptTag({
      url: f.server.origin + '/' + built.find((c) => c.isEntry).fileName,
      type: 'module',
    });
    const spawned = page.waitForEvent('worker');
    await page.evaluate(async (item) => {
      const o = optionsFor(item);
      globalThis.s = await WorkerReceiveHarness.openAccountWorkerSession(o, false, {
        networkSessions: true,
        composed: true,
      });
      await s.ready();
      if (!s.session.devices.localHistory) throw Error('Automatic reduction absent');
    }, args(item));
    const worker = await spawned;
    const result = await page.evaluate(
      async ({ count, follow, collision, targeted, checkText }) => {
        const w = s.composedWorkspace,
          keys = [],
          ticket = [];
        const clock = () => performance.timeOrigin + performance.now();
        const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
        const originalText = checkText ? w.read().master : undefined;
        const type = (due, arm) => {
          document.dispatchEvent(new KeyboardEvent('keydown', { key: 'k', bubbles: true }));
          const handler = clock(),
            off = w.read().master.length;
          const r = { due, handler, arm };
          keys.push(r);
          ticket.push(
            w
              .text({ kind: 'master' })
              .input(
                { name: 'insert', text: 'k' },
                { ranges: [{ anchor: off, head: off }], main: 0 },
              )
              .accepted.then(() => {
                r.accepted = clock();
              }),
          );
        };
        const burst = async (arm) => {
          const at = clock();
          for (let i = 0; i < count; i++) {
            const due = at + 100 * i;
            await sleep(Math.max(0, due - clock()));
            type(due, arm);
          }
          await sleep(Math.max(0, at + 100 * count - clock()));
        };
        let effects;
        if (collision === 'turns' || collision === 'commit-key') {
          effects = new BroadcastChannel('generated-reduction-measure');
          const labels = new Map(),
            sent = new Set();
          const offer = () => {
            const id = globalThis.measuredWindowId,
              label = labels.get(id);
            if (collision !== 'turns' || !['reserve', 'publish'].includes(label) || sent.has(label)) return;
            sent.add(label);
            const due = clock();
            setTimeout(() => type(due, label), 0);
          };
          globalThis.onDrain = offer;
          effects.onmessage = ({ data: [id, label] }) => {
            labels.set(id, label);
            if ((label === 'readback' && collision === 'turns' || label === 'publish-commit' && collision === 'commit-key') && !sent.has(label)) {
              sent.add(label);
              type(clock(), label);
            } else offer();
          };
        } else if (collision === 'commit' || collision === 'exchange' || collision === 'replacement-census') {
          effects = new BroadcastChannel('generated-reduction-measure');
          const commits = new Set();
          let submitted = false;
          const offer = () => {
            const hold = globalThis.heldWindows?.at(-1);
            if (submitted || !hold || hold.end || !commits.has(hold.id)) return;
            submitted = true;
            const due = clock();
            setTimeout(() => type(due, 'boundary'), 0);
          };
          effects.onmessage = ({ data: [id, effect] }) => {
            if (effect === collision) {
              commits.add(id);
              offer();
            }
          };
          globalThis.onHeld = offer;
        } else if (collision === '1') {
          let remaining = 2;
          globalThis.onHeld = () => {
            if (remaining-- > 0) {
              const at = clock();
              setTimeout(() => type(at, 'boundary'), 0);
            }
          };
        }
        if (targeted) {
          // A human retry after quiet uses the same real owner and scheduler. Keep the
          // Window's queue idle except for the deliberately placed boundary key.
          await s.session.devices.localHistory.retry();
        } else {
          await burst('before');
          await sleep(15000);
          await burst('during');
        }
        await Promise.all(ticket);
        const afterTyping = clock(),
          end = clock() + follow;
        // Wait out cut attempts. The natural run never manufactures a commit.
        while (clock() < end) {
          await sleep(250);
          // The focused committed-publication control ends after acceptance and fence
          // release. The separate readback and ten-second-cut arms cover resumption.
          if (targeted && collision === 'replacement-census' &&
              keys.some(key => key.arm === 'boundary' && key.accepted) && globalThis.heldWindows?.at(-1)?.end) break;
          if (targeted && collision === 'commit-key' &&
              keys.some(key => key.arm === 'publish-commit' && key.accepted) &&
              globalThis.heldWindows?.at(-1)?.end) break;
          const st = s.session.devices.localHistory.status;
          if (st.phase === 'halted' || st.reduction?.finishedAt !== undefined) break;
        }
        delete globalThis.onHeld;
        delete globalThis.onDrain;
        effects?.close();
        await Promise.all(ticket);
        return {
          keys,
          afterTyping,
          ...(checkText && { boundaryTextPreserved: w.read().master === originalText + 'k' }),
          windows: globalThis.heldWindows ?? [],
          status: s.session.devices.localHistory.status,
        };
      },
      {
        count,
        checkText: repeatReduction || process.env.SMALL_SWITCH_DETAIL === '1',
        targeted: process.env.REDUCTION_TARGET_SAVE === '1',
        follow: Number(process.env.REDUCTION_FOLLOW_MS ?? 120000),
        collision: process.env.REDUCTION_COLLISION ?? '',
      },
    );
    const ids = await worker.evaluate(() => globalThis.effectIds ?? []);
    const timing = await worker.evaluate(() => globalThis.saveTiming ?? []);
    const steps = await worker.evaluate(() => globalThis.steps ?? []);
    const nativeSteps = await worker.evaluate(() => globalThis.nativeSteps ?? []);
    const saveSizes = await worker.evaluate(() => globalThis.saveSizes ?? []);
    const finalMeasurements = await worker.evaluate(() => globalThis.finalMeasurements ?? []);
    const record = { size, count, finalMeasurements, ...result, ids, timing, steps, nativeSteps, saveSizes };
    if (smallReader) {
      record.reader = smallReader;
      record.switch = await worker.evaluate(() => globalThis.smallSwitch);
      record.physical = await page.evaluate(async (item) => {
        const name = await Harness.measuredName(item.scope.principalId, item.scope.workspaceId);
        const db = await new Promise((ok, fail) => {
          const request = indexedDB.open(name);
          request.onsuccess = () => ok(request.result);
          request.onerror = () => fail(request.error);
        });
        try {
          const stores = ['heads', 'content', 'outbound'];
          return await new Promise((ok, fail) => {
            const tx = db.transaction([...stores, 'meta', 'measured-retirement']);
            const head = tx.objectStore('measured-retirement').get('active');
            const counter = tx.objectStore('meta').get('counter');
            const counts = [];
            counter.onsuccess = () => {
              const retired = IDBKeyRange.upperBound(counter.result.baseline.firstSequence, true);
              for (const name of stores) counts.push(tx.objectStore(name).count(retired));
            };
            tx.onabort = () => fail(tx.error);
            tx.oncomplete = () => ok({
              retired: counts.reduce((sum, request) => sum + request.result, 0),
              revision: counter.result.baseline.revision,
              headBytes: head.result?.mac.length,
            });
          });
        } finally {
          db.close();
        }
      }, args(item));
    }
    if (repeatReduction) {
      const firstWrite = await worker.evaluate(() => globalThis.repeatSwitchWrite);
      const [window] = result.windows.filter(w => ids.some(([id, phase]) => id === w.id && phase === 'commit'));
      const [key] = result.keys;
      assert.equal(result.keys.length, 1);
      assert.ok(window?.drainStart <= firstWrite && firstWrite <= key.handler && key.handler < window.end);
      assert.ok(window.end <= key.accepted && result.boundaryTextPreserved);
      const after = await page.evaluate(checkRepeatReduction, args(item));
      assert.equal(after.revision, setup.revision + 1);
      assert.ok(after.coldTextPreserved && after.retired === 0);
      record.repeat = { ...setup, firstWrite, after };
    }
    writeFileSync(process.env.REDUCTION_OUTPUT, JSON.stringify(record));
    console.log(JSON.stringify({ size, windows: result.windows.length, status: result.status }));
    if (process.env.REDUCTION_TARGET_SAVE === '1') {
      if (['exchange','replacement-census'].includes(process.env.REDUCTION_COLLISION)) {
        const window = result.windows.find(w => ids.some(([id,phase]) => id === w.id && phase === 'commit'));
        const key = result.keys.find(k => k.arm === 'boundary');
        assert.ok(window && key?.accepted && window.drainStart <= key.handler && key.handler <= window.end);
        const installed = process.env.REDUCTION_COLLISION === 'exchange';
        if (smallReader) {
          const stat = record.switch;
          assert.equal(stat.rows, size);
          assert.equal(record.physical.retired, size);
          assert.equal(record.physical.headBytes, 32);
          assert.ok(stat.write <= key.handler && key.handler < window.end && key.accepted >= window.end);
          assert.ok(window.rebindStart < window.rebindEnd && window.rebindEnd <= window.end);
          assert.ok(stat.reopened && stat.fullReplays === 1);
          if (process.env.SMALL_SWITCH_DETAIL === '1') {
            assert.equal(result.boundaryTextPreserved, true);
            assert.equal(window.boundRevision, record.physical.revision);
          }
          if (smallReader === 'fold') assert.equal(stat.foldEligible, false);
        } else assert.equal(finalMeasurements.some(([name]) => name === 'retentionReplaceWrites'), installed);
        if (installed) assert.equal(result.status.reduction?.stage, 'complete');
      }
      if (process.env.REDUCTION_COLLISION === 'turns') {
        assert.ok(timing.some(([stage]) => stage === 'verified'), 'Expected independent readback');
        assert.equal(result.status.reduction?.stage, 'complete');
      }
      if (process.env.REDUCTION_COLLISION === 'commit-key') {
        const key = result.keys.find(k => k.arm === 'publish-commit');
        assert.ok(key?.accepted, 'Expected an accepted key during the strict publication');
        assert.ok(result.windows.some(w => w.drainStart <= key.handler && key.handler <= w.end &&
          ids.some(([id, phase]) => id === w.id && phase === 'publish') &&
          nativeSteps.some(([phase, start, outcome]) => phase === 'publish' && outcome === 'ok' &&
            start >= w.drainStart && start <= w.end)), 'Key missed successful publication');
      }
    }
    if (!repeatReduction) await page.evaluate(() => s.close());
  },
);
