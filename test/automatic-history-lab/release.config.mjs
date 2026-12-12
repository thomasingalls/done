import { defineConfig } from '@playwright/test';
export default defineConfig({
  testDir: '.',
  testMatch:
    process.env.LAB_STEADY_WRITING === '1' ? 'steady-writing.spec.mjs' : 'release-cycle.spec.mjs',
  workers: 1,
  retries: 0,
  timeout: 720000,
  expect: { timeout: 60000 },
});
