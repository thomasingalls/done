// Optional test-build omissions. Each is exercised by one negative eligibility case.
const omissions = {
  seal: ['!!reuse &&', ''],
  reduced: ['held.counter.v === 5 &&', ''],
  rescan: ['!forceFullRead &&', ''],
  authority: ['!!baselineReuse?.matches(context) &&', ''],
  anchor: ['prior?.baseline?.anchor.hash === held.anchor.hash &&', ''],
  revision: ['prior.baseline.anchor.revision === held.anchor.revision &&', ''],
  chunks: ['prior.baselineChunks?.length === chunks.length &&', ''],
  ciphertext: ['chunks.every((row, i) => equal(row, prior.baselineChunks[i]))', 'true'],
  indexes: ['!previous.indexes ||', ''],
  allocation: ['allocation.v !== 2 ||', ''],
  pair: ['suffix.length !== 2 ||', ''],
  content: ["(suffix[0]!.kind !== 'update' && suffix[0]!.kind !== 'state') ||", ''],
  head: ["suffix[1]!.kind !== 'heads'", 'false'],
  framing: ['} catch {\n    return;', '} catch {\n    throw Error("No parsed installation");'],
  epoch: ['event.epoch !== context.route.epoch ||', ''],
  regression: [' || event.epoch < previous.indexes.epoch', ''],
  witness: ['if (!sameSpoolWitness(witness, allocation.spool))', 'if (false)'],
};
export const foldGuardNames = Object.keys(omissions);
export function omitFoldGuard(name) {
  if (!omissions[name]) throw Error('Unknown fold guard');
  return {
    name: 'omit-one-fold-guard',
    enforce: 'pre',
    transform(source, id) {
      if (
        !id.endsWith(
          '/test/fold-readback/' +
            (foldGuardNames.indexOf(name) < 8 ? 'eligibility.mjs' : 'install-extension.ts'),
        )
      )
        return;
      const [from, to] = omissions[name];
      if (source.split(from).length !== 2) throw Error('Missing fold guard ' + name);
      return source.replace(from, to);
    },
  };
}
