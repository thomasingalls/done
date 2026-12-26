// Let the existing three-device ceremony helpers admit one more device after the reader. The
// handoff is built by the application's own function instead of the suite's placeholder bytes.
import { registerHooks } from 'node:module';
import assert from 'node:assert/strict';
import './order-load.mjs';
const suite = new URL(
  '../../../../test/account-ceremony/content-transfer.test.mjs',
  import.meta.url,
).href;
registerHooks({
  load(url, c, next) {
    const out = next(url, c);
    if (url !== suite) return out;
    let s = String(out.source);
    for (const [from, to] of [
      [
        'const replacement = x.admission.epoch.generation > 1;',
        'const replacement = x.admission.epoch.generation > 1 || !!x.realHandoff;',
      ],
      [
        '    checkpointHash = await replacementCheckpointHash(checkpoint);\n    if (publishCheckpoint) {',
        '    if (x.realHandoff) checkpoint = await x.realHandoff(e, continuations);\n    checkpointHash = await replacementCheckpointHash(checkpoint);\n    if (publishCheckpoint) {',
      ],
      [
        "test('creation across cuts', async t=>{",
        "test('creation across cuts', async t=>{\n     globalThis.ceremony = { admitNext, continuationExchange, continuationDelivery, signed };",
      ],
    ]) {
      assert.equal(s.split(from).length, 2, from);
      s = s.replace(from, () => to);
    }
    out.source = s;
    return out;
  },
});
