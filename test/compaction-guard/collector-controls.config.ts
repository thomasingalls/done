import { defineConfig } from 'vitest/config';
const cases = {
  envelope: [
    'inboundLedger.ts',
    'observeOriginals?.(result.updates, record.seq);',
    'observeOriginals?.(result.updates.slice(0, 1), record.seq);',
  ],
  installation: ['inboundLedger.ts', 'observeOriginals?.([result.update], entry.record.seq);', ''],
  carried: [
    'replayObservations.ts',
    'for (const source of capsule.sources) observe([source.bytes]);',
    'for (const source of capsule.sources.slice(0, 1)) observe([source.bytes]);',
  ],
} as const;
const name = process.env['OBSERVATION_CONTROL'] as keyof typeof cases;
if (!Object.hasOwn(cases, name)) throw Error('Choose an observation removal');
const [file, before, after] = cases[name];
let applied = false;
export default defineConfig({
  plugins: [
    {
      name: 'remove-one-replay-observation',
      enforce: 'pre',
      transform(code, id) {
        if (!id.endsWith('/src/crdt/' + file)) return;
        if (code.split(before).length !== 2) throw Error('Unexpected observation boundary');
        applied = true;
        return code.replace(before, after);
      },
      buildEnd() {
        if (!applied) throw Error('Control did not instrument the target');
      },
    },
  ],
  test: { environment: 'node', setupFiles: ['./test/setup.ts'] },
});
