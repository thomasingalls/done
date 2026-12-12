// Loaded only in the disposable service child. No request capture. The fixture has exactly
// one original (A) and one joined publisher (B). Report only *committed* accepted positions.
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { registerHooks } from 'node:module';

const delivery = new URL('../../account-service/delivery.ts', import.meta.url);
registerHooks({
  load(url, context, next) {
    if (url !== delivery.href) return next(url, context);
    const original = readFileSync(delivery, 'utf8');
    const anchor = 'if (proposed) reuse?.tips?.committed(s);';
    assert.equal(original.split(anchor).length, 2);
    return {
      format: 'module-typescript',
      shortCircuit: true,
      source: original.replace(
        anchor,
        "if (proposed?.kind === 'accepted') process.send([s.publisher ? 'B' : 'A', e.seq, Date.now()]); " +
          anchor,
      ),
    };
  },
});
