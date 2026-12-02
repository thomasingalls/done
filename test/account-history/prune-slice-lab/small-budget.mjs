// Test preload: force several committed prefixes on a small signed ledger. The product
// has one fixed bound and reads no environment override.
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { registerHooks } from 'node:module';
const service = new URL('../../../account-service/historyCheckpoint.ts', import.meta.url).href;
registerHooks({
  load(url, context, next) {
    if (url !== service) return next(url, context);
    const source = readFileSync(new URL(url), 'utf8');
    const anchor = 'const PRUNE_SLICE_MAX_ROWS = 2048;';
    assert.equal(source.split(anchor).length, 2);
    return {
      format: 'module-typescript',
      shortCircuit: true,
      source: source.replace(anchor, 'const PRUNE_SLICE_MAX_ROWS = 20;'),
    };
  },
});
