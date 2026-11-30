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
        const marker = '        await state(task, owner, route);';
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
      if (process.env.FOLD_READBACK !== 'suffix') return source;
      // The experiment must read actual persistent bytes even when the write-through view is warm.
      if (id.endsWith('/src/crdt/accountReceive.ts')) {
        const at = source.indexOf('  const installHistory =');
        const end = source.indexOf('  const api =', at);
        const part = source.slice(at, end);
        const marker = '        await state(task, owner, route);';
        if (part.split(marker).length !== 2) throw Error('Commit/readback boundary changed');
        return (
          source.slice(0, at) +
          part.replace(
            marker,
            `        globalThis.candidateReadbackDue=true;
        try { ${marker.trim()} }
        catch {
          globalThis.candidateReadbackDue=false;
          globalThis.fullFoldRetry=true;
          globalThis.foldFallbacks=(globalThis.foldFallbacks??0)+1;
          try { ${marker.trim()} } finally {globalThis.fullFoldRetry=false;}
        }`,
          ) +
          source.slice(end)
        );
      }
      if (id.endsWith('/src/crdt/contentStore.ts')) {
        const warm = 'if (crypt.warmLoads && openedView && warm && !forceFullRead) {';
        const full =
          'logical = await verifyCompleteLocalBaseline(\n                { records: opened, counter },';
        if (source.split(warm).length !== 2 || source.split(full).length !== 2)
          throw Error('Physical readback boundary changed');
        return (
          'import {canReadFoldSuffix} from ' +
          JSON.stringify(resolve('test/fold-readback/eligibility.mjs')) +
          ';\n' +
          source
            .replace(
              warm,
              'if(globalThis.fullFoldRetry){forceFullRead=true; globalThis.fullFoldRetry=false;} if (!globalThis.candidateReadbackDue && crypt.warmLoads && openedView && warm && !forceFullRead) {',
            )
            .replace(
              full,
              `const tryFold=globalThis.candidateReadbackDue; globalThis.candidateReadbackDue=false;
        const canExtend=tryFold && canReadFoldSuffix(reuse,held,forceFullRead,baselineReuse,openedView,context,snapshot.chunks,equalStoredRecord);
        if(canExtend) logical=await baselineReuse.advance(task,opened,context,counter, {});
        if(logical && ${!!process.env.FOLD_FORCE_DECLINE}) throw Error("Test-only suffix refusal");
        if(logical && ${!!process.env.FOLD_COMPARE}){
          const fullResult=await verifyCompleteLocalBaseline({records:opened,counter},context,baselineAuth(task),held,crypt.readBaseline===true,held.counter.v===5);
          if(!fullResult || logical.kind!==fullResult.kind || logical.firstSuffix!==fullResult.firstSuffix || logical.authorityEpoch!==fullResult.authorityEpoch || JSON.stringify(logical.anchor)!==JSON.stringify(fullResult.anchor)) throw Error('Fold reader headers disagree');
          baselineReuse.compare(fullResult);
          globalThis.foldCompared=(globalThis.foldCompared??0)+1;
        }
        if(!logical) logical = await verifyCompleteLocalBaseline(\n                { records: opened, counter },`,
            )
        );
      }
      if (!id.endsWith('/src/crdt/localBaselineReuse.ts')) return;
      const anchor = 'const next = await extendAccountLedger(';
      if (source.split(anchor).length !== 2) throw Error('Fold continuation boundary changed');
      return (
        'import {installExtension} from ' +
        JSON.stringify(resolve('test/fold-readback/install-extension.ts')) +
        ';\n' +
        source.replace(
          anchor,
          `const extension=await installExtension(previous,candidate,suffix,c,allocation,guardedSubtle(check));
        if(extension) globalThis.foldExtensionCount=(globalThis.foldExtensionCount??0)+1;
        const next=extension ?? await extendAccountLedger(`,
        )
      );
    },
  };
}
