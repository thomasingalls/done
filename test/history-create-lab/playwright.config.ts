import { defineConfig } from '@playwright/test';
export default defineConfig({
  testDir: '.',
  testMatch: process.env['LAB_CARD_DEPTH']
    ? 'compose-depth.spec.ts'
    : process.env['LAB_DENSE_URL']
      ? 'dense.spec.ts'
      : process.env['LAB_COMPOSE']
        ? 'compose.spec.ts'
        : process.env['LAB_SEED_OUTPUT']
          ? 'seed.spec.ts'
          : process.env['LAB_LIFECYCLE']
            ? 'lifecycle.spec.ts'
            : 'boundary.spec.ts',
  ...(process.env['LAB_DENSE_URL']
    ? {
        webServer: {
          command: 'python3 -m http.server 54687 --bind 127.0.0.1',
          cwd: process.env['LAB_BUILD']!,
          url: process.env['LAB_DENSE_URL']!,
          reuseExistingServer: false,
        },
      }
    : {}),
  workers: 1,
  retries: 0,
  timeout: 420000,
  expect: { timeout: 60000 },
  ...(process.env['LAB_ARTIFACTS'] ? { outputDir: process.env['LAB_ARTIFACTS'] } : {}),
});
