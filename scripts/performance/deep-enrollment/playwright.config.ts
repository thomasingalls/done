import { defineConfig } from '@playwright/test';
export default defineConfig({
  testDir: '.',
  testMatch: process.env['LAB_JOIN_FLOOR']
    ? 'prune-during-join.spec.ts'
    : process.env['LAB_JOIN_CHECK']
      ? 'reopen.spec.ts'
      : process.env['LAB_JOIN_PROVISION']
        ? 'provisioned.spec.ts'
        : 'first-join.spec.ts',
  workers: 1,
  retries: 0,
  ...(process.env['LAB_ARTIFACTS'] ? { outputDir: process.env['LAB_ARTIFACTS'] } : {}),
  reporter: [['list']],
  timeout: 8 * 60 * 60 * 1000,
  use: {
    baseURL: 'http://localhost:53221',
    headless: true,
    trace: 'off',
    screenshot: 'off',
    video: 'off',
  },
  expect: { timeout: 30000 },
});
