import { defineConfig } from 'vitest/config';
const controls = {
  'fork-identity': ['ordinaryIdentity.ts', 'if (fresh) {', "if (fresh && kind !== 'fork') {"],
  'exempt-admitted': [
    'identityCoverage.ts',
    'return compareFrames(saved, admitted, forks, checkpoint, true);',
    'return compareFrames(saved, [], [...admitted, ...forks], checkpoint, true);',
  ],
};
const control = controls[process.env.ORDINARY_CONTROL];
if (!control) throw Error('Choose a named ordinary-replay control');
export default defineConfig({
  plugins: [
    {
      name: 'remove-one-ordinary-check',
      enforce: 'pre',
      transform(code, id) {
        const [file, needle, mutation] = control;
        if (!id.endsWith('/src/crdt/' + file)) return;
        if (code.split(needle).length !== 2) throw Error('Unexpected ordinary coverage boundary');
        return code.replace(needle, mutation);
      },
    },
  ],
  test: { environment: 'node', maxWorkers: 1 },
});
