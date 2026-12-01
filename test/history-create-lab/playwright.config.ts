import { defineConfig } from '@playwright/test';
export default defineConfig({
  testDir: '.',
  testMatch: 'boundary.spec.ts',
  workers: 1,
  retries: 0,
  timeout: 420000,
  expect: { timeout: 60000 },
  outputDir: process.env.LAB_ARTIFACTS,
});
