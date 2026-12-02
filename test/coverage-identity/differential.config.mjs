import { defineConfig } from 'vitest/config';
export default defineConfig({
  test: {
    environment: 'node',
    maxWorkers: 1,
    testTimeout: 600000,
    setupFiles: ['./test/coverage-identity/differential-setup.mjs'],
  },
});
