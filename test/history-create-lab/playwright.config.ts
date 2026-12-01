import { defineConfig } from '@playwright/test';
export default defineConfig({
  testDir: '.',
  testMatch: process.env['LAB_COMPOSE']
    ? 'compose.spec.ts'
    : process.env.LAB_SEED_OUTPUT
      ? 'seed.spec.ts'
      : process.env.LAB_LIFECYCLE
        ? 'lifecycle.spec.ts'
        : 'boundary.spec.ts',
  workers: 1,
  retries: 0,
  timeout: 420000,
  expect: { timeout: 60000 },
  outputDir: process.env.LAB_ARTIFACTS,
});
