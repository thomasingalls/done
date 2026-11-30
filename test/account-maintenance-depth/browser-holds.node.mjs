// A fresh Chromium profile and a generated single-device promotion per run.
import test from 'node:test';
import assert from 'node:assert/strict';
import { writeFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { build } from 'vite';
import { native } from '../account-editing/fixtures.mjs';
import { args, selected } from '../account-receive/fixtures.mjs';
import { fixtureAcceptance, head, response, signBytes } from '../account-decisions/oracle.mjs';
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
    const seeded = await lib('test/ordinary-replay/bench-entry.mjs', 'Harness', {
      plugins: [
        {
          name: 'ephemeral-native-profile',
          enforce: 'pre',
          transform(s, id) {
            if (!id.endsWith('/compaction-guard/owner-entry.ts')) return;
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
    await page.evaluate(
      async ({ item, size }) => {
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
      },
      { item: args(item), size },
    );
    const mark = 'performance.timeOrigin+performance.now()';
    const instrumentation = {
      name: 'held-reduction-effects',
      enforce: 'pre',
      transform(s, id) {
        if (id.endsWith('/retentionPreparationStorage.ts')) {
          const points = [
            ['    fresh = await owner.capture(task);', 'capture'],
            ['    const prefix = await capturePreparationPrefix(fresh.inventory, fresh.counter);', 'matched-prefix'],
            ['    const proof = await authenticatePreparationReceipts(', 'authenticate-delta'],
            ['    const reservation = await owner.reserve(task, n + 1);', 'reserve', 'delta.payload.length, n'],
            ['    const digest = await hash(delta.payload);', 'seal'],
            ['    const db = await openForWrite(task, preparationStoreName(owner.name));', 'open-auxiliary'],
            ["          ['head', 'chunks'],", 'transaction'],
            ['    const observed = await owner.capture(task),', 'readback'],
            ['      task.step(() => {});\n      return Object.freeze({', 'verified'],
          ];
          for (const [at, name, extra] of points) {
            const marker = `(globalThis.saveTiming ??= []).push([globalThis.effectIds?.at(-1)?.[0], '${name}', ${mark}${extra ? ', ' + extra : ''}]);\n`;
            if (name === 'transaction') {
              const anchor = '    try {\n      await task.wait(() =>\n        contentTransaction<void>(';
              s = once(s, anchor, marker + anchor);
            } else s = once(s, at, marker + at);
          }
          return s;
        }
        if (id.endsWith('/admissionQueue.ts'))
          return once(s, '      // Input can be admitted after an earlier external barrier',
            '      globalThis.measuredDrainStart=' + mark + ';\n      // Input can be admitted after an earlier external barrier');
        if (id.endsWith('/localRetentionStorage.ts')) {
          return once(
            s,
            '      cut?.last();',
            "      cut?.last(); if(cut){const ch=new BroadcastChannel('generated-reduction-measure');ch.postMessage([globalThis.effectIds?.at(-1)?.[0],'exchange']);ch.close();}",
          );
        }
        if (id.endsWith('/windowWorkspaceQueues.ts'))
          return once(
            once(
              s,
              '        f.fence = fence;',
              '        const measurement={id:f.id,drainStart:globalThis.measuredDrainStart,start:' +
                mark +
                '};(globalThis.heldWindows??=[]).push(measurement);globalThis.onHeld?.(); f.fence = fence;',
            ),
            '      return undefined;',
            '      const m=globalThis.heldWindows?.at(-1);if(m?.id===f.id)m.end=' +
              mark +
              ';return undefined;',
          );
        if (id.endsWith('/accountReceive.ts'))
          return once(
            once(
              s,
              'enterRetentionFence(() => contextQueue.run(persist))',
              "(globalThis.reductionEffect='save',enterRetentionFence(() => contextQueue.run(persist)))",
            ),
            'enterRetentionFence(() =>\n                                  fencedReductionCommit',
            "(globalThis.reductionEffect='commit',0) || enterRetentionFence(() =>\n                                  fencedReductionCommit",
          );
        if (id.endsWith('/workerWorkspaceQueues.ts'))
          return once(
            s,
            "    const { state: f, input } = begin(bytes, 'fenced');",
            "    const { state: f, input } = begin(bytes, 'fenced'); (globalThis.effectIds??=[]).push([f.id,globalThis.reductionEffect]); if(globalThis.reductionEffect){const ch=new BroadcastChannel('generated-reduction-measure'); ch.postMessage([f.id,globalThis.reductionEffect]);ch.close();} globalThis.reductionEffect=undefined;",
          );
      },
    };
    const built = await lib('test/account-sync/worker-receive-browser.ts', null, {
      plugins: [instrumentation],
      worker: { format: 'es', plugins: () => [instrumentation] },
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
      async ({ count, follow, collision, targeted }) => {
        const w = s.composedWorkspace,
          keys = [],
          ticket = [];
        const clock = () => performance.timeOrigin + performance.now();
        const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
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
        if (collision === 'commit' || collision === 'exchange') {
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
          const st = s.session.devices.localHistory.status;
          if (st.phase === 'halted' || st.reduction?.finishedAt !== undefined) break;
        }
        delete globalThis.onHeld;
        effects?.close();
        await Promise.all(ticket);
        return {
          keys,
          afterTyping,
          windows: globalThis.heldWindows ?? [],
          status: s.session.devices.localHistory.status,
        };
      },
      {
        count,
        targeted: process.env.REDUCTION_TARGET_SAVE === '1',
        follow: Number(process.env.REDUCTION_FOLLOW_MS ?? 120000),
        collision: process.env.REDUCTION_COLLISION ?? '',
      },
    );
    const ids = await worker.evaluate(() => globalThis.effectIds ?? []);
    const timing = await worker.evaluate(() => globalThis.saveTiming ?? []);
    const record = { size, count, ...result, ids, timing };
    writeFileSync(process.env.REDUCTION_OUTPUT, JSON.stringify(record));
    console.log(JSON.stringify({ size, windows: result.windows.length, status: result.status }));
    await page.evaluate(() => s.close());
  },
);
