/** Phase 591, test only: builds the application from the current source with named gates and seams
 * inserted into the Account Worker's history installation (accountReceive.ts) and its handoff
 * queues (workerWorkspaceQueues.ts) by a build transform. Product source is not changed and nothing
 * here ships: the bundle is written under test-results and served only to these tests.
 *
 * In the Worker, `globalThis.__t591` records marks and holds gates: `arm(name)` makes the next
 * arrival at that point wait until `release(name)`. Flags force a branch at its real code point
 * (`forceFold`, `forceNeeded`, `forceDuplicate`, `forceRequired`, `throwVerified`, `failCheckAt`,
 * `swapBase`). A transform whose anchor is missing is skipped and named in `missing`, so that a wrong
 * variant of the product code still builds and its test fails on behaviour, not on the build. */
import { build, type Plugin } from 'vite';
import { resolve } from 'node:path';

const FACTORY = `const T591: any = ((globalThis as any).__t591 ??= (() => {
  const s: any = { log: [], armed: new Map(), reached: [], flags: {}, checks: 0 };
  // Also on the console, so that a test keeps what a Worker recorded after its session closes.
  s.mark = (...a: unknown[]) => { const e = [Date.now(), ...a]; s.log.push(e); if (s.log.length > 4000) s.log.splice(0, 1000); console.log('t591 ' + JSON.stringify(e)); };
  s.arm = (name: string) => { let open!: () => void; const wait = new Promise<void>((r) => (open = r)); s.armed.set(name, { wait, open }); };
  s.release = (name: string) => { const g = s.armed.get(name); s.armed.delete(name); g?.open(); };
  s.heldCheck = (reason: unknown) => { s.mark('held-check', reason ?? null); return reason; };
  s.gate = async (name: string) => { const g = s.armed.get(name); if (!g) return; s.reached.push(name); s.mark('held', name); await g.wait; s.mark('released', name); };
  return s;
})());
`;
type Edit = [anchor: string, replacement: (anchor: string) => string];
const RECEIVE: Edit[] = [
  [
    '        if (catalog.latest === prepared.installed.hash && prepared.installed.receiveCuts) {',
    (a) => a + "\n          T591.mark('latest-installed', prepared.installed.sequence);",
  ],
  [
    '        if (!fetched) return false;',
    (a) =>
      a +
      `
        T591.mark('fetched');
        T591.checks = 0;
        {
          const real = fetched.check;
          (fetched as any).check = () => {
            T591.checks++;
            if (T591.flags.failCheckAt === T591.checks) {
              T591.flags.failCheckAt = 0;
              T591.mark('check-failed', T591.checks);
              throw new ReceiveAuthorityChanged();
            }
            real();
          };
        }
        await T591.gate('fetched');`,
  ],
  [
    "          if (result.kind !== 'history-required') return result.kind === 'installed';",
    (a) =>
      "          T591.mark('result', result.kind, (result as any).reason ?? null, T591.pending?.());\n" +
      a,
  ],
  [
    '      let result: Awaited<ReturnType<typeof verifyHistoryInstall>> | undefined,\n        committed = false;',
    (a) =>
      a +
      "\n      T591.mark('attempt', typeof prepared === 'undefined' ? 'fenced' : prepared ? 'prepared' : 'fenced');",
  ],
  [
    '          needed = needsSnapshot(current, result!.heads);',
    (a) =>
      a +
      `
          T591.mark('verified');
          await task.wait(() => T591.gate('verified'));
          if (T591.flags.forceNeeded || T591.flags.forceFold) needed = true;
          if (T591.flags.forceDuplicate) {
            T591.flags.forceDuplicate = false;
            (result as any).duplicate = true;
          }
          if (T591.flags.forceRequired) {
            T591.flags.forceRequired = false;
            throw new RetiredHistoryRequired();
          }
          if (T591.flags.throwVerified) {
            T591.flags.throwVerified = false;
            throw Error('t591 refusal');
          }`,
  ],
  [
    '            if (current.foldDue && !foldBefore) {',
    (a) =>
      `            if (T591.flags.forceFold) current.foldDue = true;
            await task.wait(() => T591.gate('fold-check'));
` + a,
  ],
  [
    '        committed = true;\n        await state(task, owner, route);',
    () =>
      `        committed = true;
        T591.mark('committed', typeof prepared === 'undefined' ? 'fenced' : prepared ? 'prepared' : 'fenced');
        await task.wait(() => T591.gate('committed'));
        await state(task, owner, route);`,
  ],
  [
    '                  evidence,\n                  (updates) => stage(updates, preparedPromotion()),',
    () => `                  evidence,
                  (updates) => {
                    T591.flags.staged = true;
                    stage(updates, preparedPromotion());
                    if (T591.flags.swapBase) {
                      T591.flags.swapBase = false;
                      T591.swapContext();
                      T591.mark('base-swapped');
                    }
                  },`,
  ],
  [
    "              if (prepared) {\n                promote([]);\n                return { kind: 'fence-required' as const };",
    (a) => a.replace('promote([]);', "promote([]);\n                T591.mark('fence-required');"),
  ],
  [
    '  let pendingPromotions = 0;',
    (a) =>
      a +
      // What an adoption does to the context a staged promotion captured (`base = nextBase`).
      '\n  T591.pending = () => pendingPromotions;\n  T591.swapContext = () => {\n    base = { ...base };\n  };',
  ],
  [
    '        (await runCaptureTask((task, owner, route) => foldBlocked(task, owner, route)))',
    () =>
      '        T591.heldCheck(await runCaptureTask((task, owner, route) => foldBlocked(task, owner, route)))',
  ],
  [
    "          if (result.kind === 'fence-required') {",
    (a) => "          T591.mark('returned', typeof result, (result as any)?.kind);\n" + a,
  ],
  [
    '        } catch (cause) {\n          receiveSweep.reset();\n          if (\n            cause instanceof HistoryInstallSizeError ||',
    (a) =>
      a.replace(
        '} catch (cause) {',
        "} catch (cause) {\n          T591.mark('receive-step-error', String(cause), String((cause as any)?.cause ?? ''));",
      ),
  ],
];
const QUEUES: Edit[] = [
  [
    '  let sequence = 0,\n    flight: Flight | undefined,\n    closed = false;',
    (a) => a + "\n  T591.flight = () => (flight ? flight.kind + ':' + flight.phase : null);",
  ],
  [
    "      f.phase = 'streaming';\n      await config.channel.request('workspacePrepare', { id: f.id, counts: f.stream.counts });",
    (a) =>
      `      if (T591.flags.staged) {
        T591.flags.staged = false;
        T591.mark('staged');
        await T591.gate('staged');
      }
` + a,
  ],
  [
    '        // Verification may already have committed. A lost reply must cold-replay, never retry in place.\n        config.failed();',
    (a) => "        T591.mark('flight-failed', String(cause));\n" + a,
  ],
  [
    "          live();\n          f.phase = 'settled';\n        } catch (cause) {\n          config.failed();",
    (a) =>
      a.replace(
        '} catch (cause) {',
        "} catch (cause) {\n          T591.mark('finish-failed', String(cause));",
      ),
  ],
  [
    '  return Object.freeze({\n    prepare,\n    enqueue,',
    (a) =>
      `  // A fenced flight with an empty handoff, as a reduction commit or baseline change starts one.
  T591.tryFenced = async () => {
    try {
      await enqueue(new Uint8Array([1]), async (_input, promote) => {
        promote([]);
      });
      return 'ran';
    } catch (cause) {
      return cause instanceof WorkspaceQueueBusy ? 'busy' : 'error: ' + String(cause);
    }
  };
` + a,
  ],
];

/** Page realm (after the application's Babel pass): why a handoff failed there, for diagnosis. */
const PAGE_MARK = (tag: string) =>
  `(globalThis as any).__t591page = [...((globalThis as any).__t591page ?? []), [Date.now(), '${tag}']];`;
const PAGE: Edit[] = [
  [
    "      const f = begin(input, ['id', 'counts'], 'prepared');",
    (a) => a + '\n      ' + PAGE_MARK('page-prepare'),
  ],
  [
    '              f.apply = apply;',
    (a) => a + '\n              ' + PAGE_MARK('page-finish-request'),
  ],
  ['      f.apply();', (a) => a + '\n      ' + PAGE_MARK('page-applied')],
  [
    '  const fail = (cause: unknown) => {',
    (a) =>
      a +
      '\n    (globalThis as any).__t591page = [...((globalThis as any).__t591page ?? []), [Date.now(), String(cause)]];',
  ],
];
const PAGE_ADMISSION: Edit[] = [
  [
    '  const block = (error: unknown) => {',
    (a) =>
      a +
      "\n    (globalThis as any).__t591page = [...((globalThis as any).__t591page ?? []), [Date.now(), 'block', String(error), String((error as any)?.cause ?? '')]];",
  ],
];
export const applied: string[] = [];
export const missing: string[] = [];
const seams = (realm: 'worker' | 'page'): Plugin => ({
  name: 'history-install-seams-' + realm,
  enforce: 'pre',
  transform(code, id) {
    const edits =
      realm === 'page'
        ? id.endsWith('/src/crdt/windowWorkspaceQueues.ts')
          ? PAGE
          : id.endsWith('/src/crdt/admissionQueue.ts')
            ? PAGE_ADMISSION
            : undefined
        : id.endsWith('/src/crdt/accountReceive.ts')
          ? RECEIVE
          : id.endsWith('/src/crdt/workerWorkspaceQueues.ts')
            ? QUEUES
            : undefined;
    if (!edits) return undefined;
    let c = code;
    for (const [anchor, replacement] of edits) {
      const n = c.split(anchor).length - 1;
      const name = id.split('/').pop() + ': ' + anchor.trim().split('\n')[0]!.slice(0, 70);
      if (n !== 1) {
        if (!missing.includes(name)) missing.push(name);
        continue;
      }
      if (!applied.includes(name)) applied.push(name);
      c = c.split(anchor).join(replacement(anchor));
    }
    return realm === 'page' ? c : FACTORY + c;
  },
});

/** The released flags of phase 583's lab (automatic local retention on, so the fold's readiness
 * exists); automatic service history stays off. */
const FLAGS: Record<string, string> = {
  VITE_ACCOUNT_LEDGER: 'incremental',
  VITE_ACCOUNT_BATCH: 'coordinated-2000',
  VITE_ACCOUNT_RETENTION_AUTO: '1',
  VITE_ACCOUNT_RETENTION_RESUME: '1',
  VITE_ACCOUNT_RANGE_RECEIVE: '1',
};
export async function buildWithSeams(outDir: string) {
  const saved = Object.fromEntries(Object.keys(FLAGS).map((k) => [k, process.env[k]]));
  Object.assign(process.env, FLAGS);
  try {
    await build({
      configFile: resolve('vite.config.ts'),
      logLevel: 'error',
      build: { outDir, emptyOutDir: true, minify: false },
      plugins: [seams('page')],
      worker: { plugins: () => [seams('worker')] },
    });
  } finally {
    for (const [k, v] of Object.entries(saved))
      if (v === undefined) delete process.env[k];
      else process.env[k] = v;
  }
  return { applied: [...applied], missing: [...missing] };
}
