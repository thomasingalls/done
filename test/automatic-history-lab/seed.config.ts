import { defineConfig } from '@playwright/test';
export default defineConfig({ testDir: '.', testMatch: 'admit-seed.spec.ts', workers: 1,
  retries: 0, timeout: 180000, expect: { timeout: 30000 }, ...(process.env['LAB_ARTIFACTS'] ? { outputDir: process.env['LAB_ARTIFACTS'] } : {}) });
