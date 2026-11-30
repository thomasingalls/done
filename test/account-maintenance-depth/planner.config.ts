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
  plugins: before
    ? [
        {
          name: 'planner-before-610',
          enforce: 'pre',
          transform(_source, id) {
            if (id.endsWith('/src/crdt/localRetentionPlan.ts'))
              return execFileSync('git', ['show', '5cee59172^:src/crdt/localRetentionPlan.ts'], {
                encoding: 'utf8',
              });
            return undefined;
          },
        },
      ]
    : [],
  test: { environment: 'node', maxWorkers: 1, testTimeout: 3600000 },
});
