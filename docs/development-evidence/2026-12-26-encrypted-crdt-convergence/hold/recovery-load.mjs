// Run one more case inside the ceremony suite, with its own removal, rotation and recovery
// helpers. Generated credentials only. No application source is changed.
import { registerHooks } from 'node:module';
import { readFileSync } from 'node:fs';
const suite = new URL(
  '../../../../test/account-ceremony/content-transfer.test.mjs',
  import.meta.url,
).href;
const probe = new URL('./recovery.mjs', import.meta.url).href;
registerHooks({
  load(url, context, next) {
    if (url !== suite) return next(url, context);
    const source =
      readFileSync(new URL(url), 'utf8') +
      `
test('recovery over a contradiction', async (t) => {
  const { check } = await import('${probe}');
  await check({ t, removalFixture, rotationRequest, decision, lp, signed, randomBytes });
});`;
    return { format: 'module', source, shortCircuit: true };
  },
});
