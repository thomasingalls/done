// Bundle the application's decoder, comparison and Yjs once for the frame experiments.
import { fileURLToPath } from 'node:url';
import { build } from 'vite';

const bundle = await build({
  configFile: false,
  logLevel: 'error',
  build: {
    write: false,
    minify: false,
    target: 'esnext',
    lib: {
      entry: fileURLToPath(new URL('./weigh-bindings.mjs', import.meta.url)),
      formats: ['es'],
    },
    rolldownOptions: { output: { codeSplitting: false } },
  },
});
const { output } = Array.isArray(bundle) ? bundle[0] : bundle;
export const lib = await import(
  'data:text/javascript;base64,' + Buffer.from(output[0].code).toString('base64')
);
export const idsOf = (bytes) => {
  const ids = new Set();
  for (const s of lib.decode(bytes).structs)
    for (let i = 0; i < s.length; i++) ids.add(s.id.client + ':' + (s.id.clock + i));
  return ids;
};
