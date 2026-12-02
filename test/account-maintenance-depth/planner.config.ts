import { execFileSync } from 'node:child_process';
import { defineConfig } from 'vitest/config';
const before = process.env['PLANNER_VERSION'] === 'before';
export default defineConfig({
  // Separate identities for the disposable preparation databases. No previously signed
  // checkpoint is imported across arms. Use the actual parent of phase 610 for the old code.
  define: {
    __ACCOUNT_PREPARATION_VERIFIER__: JSON.stringify(
      (before ? 'b0' : process.env['PLANNER_VERSION'] === 'resumable' ? 'c2' : 'a1').repeat(32),
    ),
  },
  plugins: [
    ...(before
      ? [
          {
            name: 'planner-before-610',
            enforce: 'pre' as const,
            transform(_source: string, id: string) {
              if (id.endsWith('/src/crdt/localRetentionPlan.ts'))
                return execFileSync('git', ['show', '5cee59172^:src/crdt/localRetentionPlan.ts'], {
                  encoding: 'utf8',
                });
              return undefined;
            },
          },
        ]
      : []),
    ...(process.env['PLANNER_CUT_PROFILE']
      ? [
          {
            name: 'generated-planner-cut-profile',
            enforce: 'pre' as const,
            transform(source: string, id: string) {
              if (!id.endsWith('/src/crdt/contentStore.ts')) return;
              const insert = (anchor: string, code: string) => {
                if (source.split(anchor).length !== 2)
                  throw Error('Missing unique planner probe site: ' + anchor);
                source = source.replace(anchor, code);
              };
              const read = 'const inventory = await retentionInventory(task);\n    let plan:';
              insert(
                read,
                'const trace = globalThis.plannerTrace; const reading=performance.now();' +
                  read.replace(
                    '\n    let plan:',
                    'if(trace) trace.inventory=performance.now()-reading;\n    let plan:',
                  ),
              );
              const load = 'read = await loadPreparationCheckpoint(task, storage, {';
              insert(load, 'const restoring=performance.now();' + load);
              const end = 'counter,\n                });\n              } catch (cause)';
              insert(
                end,
                end.replace(
                  '\n              } catch',
                  'if(trace) trace.authenticate=performance.now()-restoring;\n              } catch',
                ),
              );
              const imp =
                "if (read.status === 'ready') importPreparationCheckpoint(read.checkpoint, journal);";
              insert(
                imp,
                'const importing=performance.now();' +
                  imp +
                  'if(trace) trace.import=performance.now()-importing;',
              );
              if (process.env['PLANNER_CUT_PROFILE'] === 'short-retry') {
                // Recreate the historical two-second control before switching to the shorter retry.
                const retry = '...(preparationInterrupted\n                  ? ';
                const target = source.includes(retry + '{ sliceMs: 500 }')
                  ? '{ sliceMs: 500 }'
                  : '{}';
                insert(
                  retry + target,
                  retry + '(globalThis.plannerShortRetry ? {sliceMs: 500} : {})',
                );
              }
              return source;
            },
          },
        ]
      : []),
  ],
  test: { environment: 'node', maxWorkers: 1, testTimeout: 3600000 },
});
