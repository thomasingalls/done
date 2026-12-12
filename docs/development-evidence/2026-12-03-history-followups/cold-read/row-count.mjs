// Test-only aggregate. Make the same one-line observation as phase 745 on the pinned source.
import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { registerHooks } from 'node:module';

globalThis.coldHistoryRowCount = 0;
registerHooks({
  load(url, context, next) {
    if (url !== 'file:///app/account-service/delivery.ts') return next(url, context);
    const original = readFileSync(new URL(url), 'utf8');
    assert.equal(
      createHash('sha256').update(original).digest('hex'),
      '1077a8be54b0e498c1eded8a87c23e62b2bf80dd891fade4a6838d3673572316',
    );
    const anchor = 'const verify = async () => {\n      const issuance =';
    assert.equal(original.split(anchor).length, 2);
    return {
      format: 'module-typescript',
      shortCircuit: true,
      source: original.replace(
        anchor,
        'const verify = async () => {\n      globalThis.coldHistoryRowCount++;\n      const issuance =',
      ),
    };
  },
});
