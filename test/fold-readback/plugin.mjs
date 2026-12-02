import { resolve } from 'node:path';
export function foldReadbackPlugin() {
  return {
    name: 'test-only-fold-suffix-reader',
    enforce: 'pre',
    transform(source, id) {
      if (process.env.FOLD_FAULT && id.endsWith('/src/crdt/accountReceive.ts')) {
        const at = source.indexOf('  const installHistory ='),
          end = source.indexOf('  const api =', at);
        // Seed the legal state row via the regular authenticated storage writer. The
        // inbound batch itself permits only update/heads. An empty Yjs state adds no edit.
        let part = source.slice(at, end);
        if (process.env.FOLD_FAULT === 'state') {
          const atWitness = '        const before = await owner.carrier.spoolWitness(task)';
          if (part.split(atWitness).length !== 2) throw Error('Missing fixture setup point');
          part = part.replace(
            atWitness,
            "        await owner.carrier.append(task, [{kind:'state',bytes:Uint8Array.of(0,0)}]);\n" +
              atWitness,
          );
        }
        const marker = '          await owner.carrier.readInstalledFold(task);';
        if (part.split(marker).length !== 2) throw Error('Fault missed readback');
        source =
          'import {damageFold} from ' +
          JSON.stringify(resolve('test/fold-readback/faults.mjs')) +
          ';\n' +
          source.slice(0, at) +
          part.replace(
            marker,
            '        await damageFold(' +
              JSON.stringify(process.env.FOLD_FAULT) +
              '); globalThis.injectedFoldFault=true;\n' +
              marker,
          ) +
          source.slice(end);
      }
      if (id.endsWith('/src/crdt/contentStore.ts')) {
        if (process.env.FOLD_READBACK === 'full')
          return source.replace(
            "await load(task, undefined, 'fold')",
            "await load(task, undefined, 'full')",
          );
        const at = '              if (!logical) {';
        if (source.split(at).length !== 2) throw Error('Missing product fold comparison');
        if (process.env.FOLD_COMPARE || process.env.FOLD_FORCE_DECLINE)
          source = source.replace(
            at,
            `              if (foldReadback && logical) {
            if (${!!process.env.FOLD_FORCE_DECLINE}) throw Error('Fixture suffix decline');
            const full=await verifyCompleteLocalBaseline({records:opened,counter},context,baselineAuth(task),held,crypt.readBaseline===true,held.counter.v===5);
            if (!full || logical.kind!==full.kind || logical.firstSuffix!==full.firstSuffix || logical.authorityEpoch!==full.authorityEpoch || JSON.stringify(logical.anchor)!==JSON.stringify(full.anchor)) throw Error('Fold reader headers disagree');
            baselineReuse.compare(full);
            globalThis.foldCompared=(globalThis.foldCompared??0)+1;
          }
` + at,
          );
        return source.replace(
          "eraseVerified(await load(task, undefined, 'full'));",
          "globalThis.foldFallbacks=(globalThis.foldFallbacks??0)+1; eraseVerified(await load(task, undefined, 'full'));",
        );
      }
      if (id.endsWith('/src/crdt/localBaselineReuse.ts')) {
        const marker = 'const next =';
        return source.replace(
          marker,
          'if(extension) globalThis.foldExtensionCount=(globalThis.foldExtensionCount??0)+1; ' +
            marker,
        );
      }
      return source;
    },
  };
}
