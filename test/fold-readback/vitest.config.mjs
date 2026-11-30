import { defineConfig } from 'vitest/config';
import { foldReadbackPlugin } from './plugin.mjs';
export default defineConfig({
  plugins: [foldReadbackPlugin()],
  test: { environment: 'node', maxWorkers: 1 },
});
