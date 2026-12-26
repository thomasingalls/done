// This function is serialized into the generated fixture's Vite loader.
// Nested functions below are code fragments evaluated only inside that bundle.
export function amend(source, id) {
  const change = (from, to) => {
    if (source.split(from).length !== 2) throw Error('Probe target missing or ambiguous: ' + from);
    source = source.replace(from, () => to);
  };
  const before = (site, code) => change(site, code + '\n' + site);
  const body = (fn) => fn.toString().slice(fn.toString().indexOf('{') + 1, -1);
  if (id.endsWith('/src/crdt/contentStore.ts')) {
    // The baseline is read with its existing authenticator. Never use the
    // generated image, the pre-prune frames or the in-test observer for this check.
    async function trialInventory(task, fresh, project, update, step) {
      const { retentionEvidence, eraseOriginals } = await import('./retentionCoverage');
      const { compareOrdinaryCoverage } = await import('./identityCoverage');
      const { readEncryptedBaseline } = await import('./localBaselineStorage');
      const { decodeLocalBaseline } = await import('./localBaselineRecord');
      const records = await load(task);
      let held, b, claims, view;
      try {
        view = project(records);
        const ctx = await crypt.baseline(task, { ...scope }, await currentCounter(task));
        if (view.anchor) {
          held = await readEncryptedBaseline(
            task,
            baselineOwner(fresh, () => task.step(() => {})),
          );
          if (
            held.anchor.hash !== view.anchor.hash ||
            held.anchor.revision !== view.anchor.revision
          )
            throw Error('changed origin');
          b = decodeLocalBaseline(held.baseline.payload);
        }
        const rows = b ? records.filter((r) => r.seq >= b.cut.nextSequence) : records;
        claims = await retentionEvidence(rows, view.census, ctx, step, b);
        const prior = await compareOrdinaryCoverage(claims.saved, claims.originals, [], step);
        const pair = await compareOrdinaryCoverage(
          [...claims.saved, update],
          claims.originals,
          [],
          step,
        );
        return {
          prior,
          pair,
          base: b?.revision ?? 0,
          carried: b?.sources.length ?? 0,
          older: !!b?.history,
          installed: view.census.installations.length,
          saved: claims.saved.length,
          originals: claims.originals.length,
        };
      } finally {
        if (claims) eraseOriginals(claims);
        eraseVerified(records);
        eraseVerified(b);
        eraseVerified(held);
        eraseVerified(view);
      }
    }
    before(
      '    async checkRetainedCheckpoint(',
      trialInventory.toString().replace('async function ', 'async ') + ',',
    );
  }
  if (!id.endsWith('/src/crdt/accountReceive.ts')) return source;
  function observation() {
    globalThis.trialCut = (ids) =>
      runCaptureTask(async (task, owner) =>
        readState(task, owner, (v) => ({
          prefixes: ids.map((p) => publisherState(v.inbound, base, p).prefix),
          cuts: [...(v.inbound.checkpointCuts ?? [])],
          installed: v.inbound.installedHistory ?? null,
          anchor: v.baseline?.anchor ?? null,
        })),
      );
  }
  before('  const prepareRead = async (', body(observation));
  async function gate() {
    const trial = globalThis.trial;
    if (trial) {
      const token = retentionAuthority;
      const step = cpuCheckpoint(task) ?? (() => task.step(() => {}));
      const verdict = await owner.carrier.trialInventory(
        task,
        () => assertCurrent(task),
        (records) =>
          verified.read(records, (v) => ({ census: v.census, anchor: v.baseline?.anchor })),
        result.update,
        step,
      );
      const live = incomingIdentity(task, [result.update]);
      const indexed = live ? await live.conflict : null;
      live?.check();
      trial.results.push({ ...verdict, indexed, prepared });
      await assertCurrent(task);
      check();
      checkHistoryPermission();
      if (token !== retentionAuthority) throw new ReceiveAuthorityChanged();
      if (
        !trial.observe &&
        (verdict.prior !== 'covered' || verdict.pair !== 'covered' || indexed === true)
      ) {
        promote([]);
        return { kind: 'trial-withheld' };
      }
    }
  }
  const start = '  const installHistory = (';
  const end = '  const incomingIdentity = (';
  const point = '        const before = await owner.carrier.spoolWitness(task),';
  const i = source.indexOf(start),
    j = source.indexOf(end);
  if (i < 0 || j < i) throw Error('Missing installer');
  const block = source.slice(i, j);
  if (block.split(point).length !== 2) throw Error('Expected one history write');
  change(
    block,
    block.replace(point, () => body(gate) + '\n' + point),
  );
  return source;
}
