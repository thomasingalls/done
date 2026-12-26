// Test-only, private page composition. Take the actual journal fence when the
// installer would have committed through prepared receive without one.
export function amendFence(source, id) {
  if (!id.endsWith('/src/crdt/accountReceive.ts')) return source;
  function change(from, to) {
    if (source.split(from).length !== 2) throw Error('Missing turn site ' + from);
    source = source.replace(from, () => to);
  }
  const body = (fn) => fn.toString().slice(fn.toString().indexOf('{') + 1, -1);
  change(
    'const { workspace, enqueue, prepare, tryFold } =',
    'const { workspace, enqueue, prepare, tryFold, journalFence } =',
  );
  change('if (fencedFold && proof) {', 'if ((fencedFold || proof?.trial) && proof) {');
  async function finish() {
    const trial = globalThis.trial;
    // The existing one-shot verifier bound the exact bytes, predecessor,
    // lifetime and authority. Recheck the local basis before any reservation.
    const prior = proof.trial;
    prior.fence.check();
    const rows = await owner.carrier.load(task);
    try {
      const anchor = verified.read(rows, (v) => v.baseline?.anchor);
      const { sameRecords } = await import('./verifiedRecords');
      const match =
        prior.anchor?.revision === anchor?.revision &&
        prior.anchor?.hash === anchor?.hash &&
        sameRecords(rows, prior.rows);
      trial.match = match;
      if (!match && !trial.omit) {
        promote([]);
        return { kind: 'trial-stale' };
      }
      await assertCurrent(task);
      prior.fence.check();
      checkHistoryPermission();
      check();
      if (retentionAuthority !== prior.token) throw new ReceiveAuthorityChanged();
    } finally {
      for (const r of rows) r.bytes.fill(0);
    }
  }
  async function start() {
    if (trial && prepared) {
      // The journal can change while the storage task is still running.
      await trial.enter?.('prepared');
      if (trial.mode === 'fenced') {
        proof.keep(
          bytes,
          proof.trial.token,
          current.installedHistory,
          hasBaselineVerifier(),
          result,
        );
        result = undefined;
        promote([]);
        return { kind: 'trial-turn' };
      }
    }
  }
  // Copy exactly the input used for the comparison, before it yields.
  change(
    'verified.read(records, (v) => ({ census: v.census, anchor: v.baseline?.anchor }))',
    `
   verified.read(records, v=>{
      if(trial.mode==='fenced'&&prepared) proof.trial={rows:structuredClone(records),token,anchor:structuredClone(v.baseline?.anchor)};
      return {census:v.census, anchor:v.baseline?.anchor};
   })`,
  );
  const from = source.indexOf('const trial = globalThis.trial;');
  const end = source.indexOf(
    '        const before = await owner.carrier.spoolWitness(task),',
    from,
  );
  if (from < 0 || end <= from) throw Error('Missing instrumentation');
  const block = source.slice(from, end);
  change(block, 'if(proof?.trial){' + body(finish) + '}else{' + block + body(start) + '}\n');
  async function turn() {
    if (result.kind === 'trial-turn') {
      await globalThis.trial.enter?.('queued');
      return await journalFence(async (fence, publish) => {
        proof.trial.fence = fence;
        fence.check();
        const r = await installFenced(bytes, publish);
        fence.check();
        globalThis.trial.final = r.kind;
        return r.kind === 'installed';
      });
    }
  }
  const site = "if (result.kind === 'prepare-again') {";
  change(site, body(turn) + '\n' + site);
  change(
    '        proof.clear();\n        bytes?.fill(0);',
    '        if(proof.trial) for(const r of proof.trial.rows) r.bytes.fill(0);\n        proof.clear();\n        bytes?.fill(0);',
  );
  return source;
}
