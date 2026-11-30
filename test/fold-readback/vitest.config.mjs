import { defineConfig } from 'vitest/config';
import { foldReadbackPlugin } from './plugin.mjs';
import { omitFoldGuard } from './guard-controls.mjs';
export default defineConfig({
  plugins: [
    foldReadbackPlugin(),
    ...(process.env.FOLD_GUARD_CONTROL ? [omitFoldGuard(process.env.FOLD_GUARD_CONTROL)] : []),
  ],
  test: { environment: 'node', maxWorkers: 1 },
});
