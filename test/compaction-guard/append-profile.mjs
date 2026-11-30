import { execFileSync } from 'node:child_process';
// Test-only placement experiment on a generated ordinary Account with normal storage validation.
// Use one additional edit at comparator entry to observe whether the page's input actually waits.
export function appendProfile() {
  return {
    name: 'ordinary-append-profile',
    enforce: 'pre',
    transform(source, id) {
      if (!id.endsWith('/src/crdt/accountReceive.ts')) return;
      const slot = '                  const result = { ...next, inbound };';
      if (source.split(slot).length !== 2) throw Error('Incremental validation boundary changed');
      return source.replace(
        slot,
        `if (globalThis.profileAppend && globalThis.atComparison) {
        const start = performance.now();
        const kick=globalThis.atComparison;
        globalThis.atComparison=undefined;
        kick();
        const newFrames = replayObservations();
        const step=cpuCheckpoint(task) ?? (()=>{task.step(()=>{});});
        try {
          const capsules=[];
          for(const [id,bytes] of next.census.delivery.spool.sources)
            if (!previous.census.delivery.spool.sources.has(id)) capsules.push(bytes);
          // This specific measurement appends one locally journalled text edit, with no receive.
          if (next.census.entries.length!==previous.census.entries.length ||
              next.census.installations.length!==previous.census.installations.length) throw Error('Unexpected peer input in append measurement');
          await newFrames.sources(capsules,route,step);
          const additions=newFrames.evidence(records);
          const verdict=await compareIdentityCoverage(additions.saved,[...globalThis.profileOriginals,...additions.originals],step);
          globalThis.appendReport.comparisonMs=performance.now()-start;
          globalThis.appendReport.verdict=verdict;
          globalThis.appendReport.capsules=capsules.length;
          globalThis.appendReport.added=records.length-before.length;
        } finally {newFrames.clear();}
      }
` + slot,
      );
    },
  };
}
// Fourth argument to actual compareIdentityCoverage is not changed. Sample the live V8 heap
// during a separate cold check at named points. CDP round trips do not run in the timed append.
export function heapProfile() {
  return {
    name: 'ordinary-coverage-heap',
    enforce: 'pre',
    transform(code, id) {
      if (!id.endsWith('/src/crdt/identityCoverage.ts')) return;
      code = execFileSync('git', ['show', 'd08d378fa:src/crdt/identityCoverage.ts'], {
        encoding: 'utf8',
      });
      // The current owner's unused transitive modules still import the observation primitives.
      code += '\nexport { decode as decodeIdentityFrame, overlap as identityOverlap };\n';
      for (const [before, name] of [
        ['    const saved = await read(savedRows),', 'begin'],
        ['    const agreement = await compareClaims', 'decoded'],
        ['    const deletions = rangesByClient([...savedDeletes', 'replayed'],
        ['      if (equalBase && provesIntegratedCoverage', 'clone'],
      ]) {
        if (code.split(before).length !== 2) throw Error('Missing heap boundary ' + name);
        code = code.replace(
          before,
          `if (globalThis.captureComparisonHeap && !globalThis.heapSeen.has('${name}')) {
          globalThis.heapSeen.add('${name}'); await globalThis.sampleLiveHeap('${name}');
        }
` + before,
        );
      }
      return code;
    },
  };
}
