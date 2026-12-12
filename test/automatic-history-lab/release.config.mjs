import { defineConfig } from '@playwright/test';
export default defineConfig({
  testDir: '.',
  testMatch: 'release-cycle.spec.mjs',
  workers: 1,
  retries: 0,
  timeout: 720000,
  expect: { timeout: 60000 },
});
