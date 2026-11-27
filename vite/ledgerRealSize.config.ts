/** Phase 567: the long-running real-size ledger case only, with the application's own Vite
 * configuration (defines, plugins) and the unit suite's setup. Never part of `pnpm test`; run it
 * through `node --test test/ledger-real-size/real-size.test.mjs`. */
import { defineConfig, type UserConfig } from 'vite';
import application from '../vite.config';

export default defineConfig((env) => {
  const base = (typeof application === 'function' ? application(env) : application) as UserConfig;
  return {
    ...base,
    test: {
      include: ['test/ledger-real-size/*.real-size.ts'],
      environment: 'node',
      setupFiles: ['./test/setup.ts'],
      maxWorkers: 1,
      fileParallelism: false,
      testTimeout: 900_000,
    },
  } as UserConfig;
});
