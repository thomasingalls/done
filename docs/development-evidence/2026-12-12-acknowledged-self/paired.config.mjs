import { defineConfig } from '@playwright/test';
export default defineConfig({
  testDir: '.',
  testMatch: 'after-reuse.mjs',
  workers: 1,
  retries: 0,
  timeout: 90000,
  expect: { timeout: 20000 },
});
