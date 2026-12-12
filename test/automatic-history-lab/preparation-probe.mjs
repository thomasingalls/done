// Diagnostic Vite transform. Only a single send lane runs on this generated
// Worker. Bind shared storage hooks to the precise task in that lane. Send one
// trace per preparation to the test page and retain aggregates only.
export function instrumentPreparation(id, replace) {
  const detail = process.env.LAB_PREPARATION_DETAIL === '1';
  const active = 'globalThis.__labPrep';
  const before = (anchor, insert) => replace(anchor, insert + ' ' + anchor);
  const after = (anchor, insert) => replace(anchor, anchor + ' ' + insert);
  const next = (label) => `${active}?.next('${label}');`;
  const use = `${active}?.use(task)`;
  const enter = (label) => `${active}?.bind(task, '${label}');`;
  if (id.endsWith('/src/crdt/accountSyncDriver.ts')) {
    replace(
      'return run().finally(() => measureLedgerWork(name, at));',
      `
      if (name !== 'opPrepareEnvelope' && name !== 'opPrepareSubmission')
        return run().finally(() => measureLedgerWork(name, at));
      if (${active}) throw Error('Overlapping send preparations');
      const trace = {name, steps:[], inner:[]};
      const refs = new WeakSet();
      const p = ${active} = {
        ${process.env.LAB_READBACK_PROBE === '1' ? 'stage(){ return trace.steps.at(-1)[0]; },' : ''}
        bind(task, label){ refs.add(task); this.next(label); },
        use(task){ return refs.has(task) ? this : undefined; },
        track(records){ refs.add(records); },
        next(label){ trace.steps.push([label,labClock()]); },
        inner(label, since){ trace.inner.push([label,performance.now()-since,trace.steps.at(-1)[0]]); }
      };
      p.next(name === 'opPrepareEnvelope' ? 'durable' : 'queue');
      return run().finally(() => {
        p.next('end');
        ${active}=undefined;
        measureLedgerWork(name,at);
        labEvent('prep',trace);
      });
    `,
    );
  } else if (id.endsWith('/src/crdt/accountEnvelopePreparation.ts')) {
    after('await context.whenDurable();', next('queue'));
    before('let { records, state } = await verified(task, owner, route);', enter('initialView'));
    before('await context.checkPublication(task, owner, route, records);', next('initialCheck'));
    before('let position = state.positions.find', next('selection'));
    before('if (!selected.length) return null;', next('originals'));
    after('if (allocate) {', next('allocation'));
    after("countLedgerWork('positions');", next('allocationReadback'));
    before('if (state.attempts + 1 >= NET_SEAL_LIMIT)', next('grant'));
    before('wire = await task.wait(() =>', next('networkSeal'));
    before("await append(task, owner, route, {\n            type: 'envelope',", next('envelope'));
    before(
      'for (const r of records ?? []) r.bytes.fill(0);\n          ({ records, state }',
      next('envelopeReadback'),
    );
    after(
      "if (!saved) captureError('Persisted envelope missing after commit');",
      next('returnWire'),
    );
    before('const before = await owner.carrier.spoolWitness(task);', next('witness'));
  } else if (id.endsWith('/src/crdt/accountDelivery.ts')) {
    before(
      'const selected = await context.loadState(task, owner, request);',
      enter('envelopeLoad'),
    );
    after('const selected = await context.loadState(task, owner, request);', next('postLoadCheck'));
    before('return await operation(task, owner, route, selected);', next('eligibility'));
    after('assertAdmittedEnvelopeWireSize(envelope.length);', next('preSignCheck'));
    before('const proof = closed ?', next('signature'));
    before(
      "await persist(task, owner, route, { type: 'submission', position, wire });",
      next('witness'),
    );
    after(
      "await persist(task, owner, route, { type: 'submission', position, wire });",
      next('submissionReadback'),
    );
    after('beforeCommit: async (sealed) => {', next('commitAuthority'));
    before('const proposalAt = ledgerWorkStart();', next('proposal'));
    after("measureLedgerWork('proposalCheck', proposalAt);", next('recheckWitness'));
    before("return { kind: 'ready' as const, position, bytes: saved };", next('returnSubmission'));
  } else if (id.endsWith('/src/crdt/contentStore.ts')) {
    before(
      'let before!: ContentCounter, reserved!: ContentCounter;',
      `const prep = spool && ${use};`,
    );
    before(
      'before = await currentCounter(task);\n        if (\n          spool',
      "prep?.next('reserveCounter');",
    );
    before(
      'let next = reserveCounter(before, input.length, generation);',
      "prep?.next('reserveSign');",
    );
    before('if (await compareAndWrite(task, before, next)) {', "prep?.next('reserveWrite');");
    before('const records: StoredRecord[] = [];', "prep?.next('localSeal');");
    before('if (spool?.beforeCommit)', "prep?.next('publication');");
    after(
      'if (spool?.beforeCommit) await task.wait(() => spool.beforeCommit!(records));',
      "prep?.next('commitCounter');",
    );
    before('let next: ContentCounter | null = null;', "prep?.next('commitSign');");
    before(
      'if (await compareAndWrite(task, current, next, records, spool?.checkCommit)) {',
      "prep?.next('commitWrite');",
    );
    before(
      'await warm.audit(db!, task);\n          if (baselineReuse)',
      'const auditAt = performance.now();',
    );
    after(
      'auditAt = performance.now(); await warm.audit(db!, task);',
      "profile?.inner('audit',auditAt);",
    );
    before(
      'if (crypt.validate)\n              await task.wait',
      'const validateAt = performance.now(); profile?.track(result);',
    );
    after(
      'metadata?.revision() ?? 0,\n                ),\n              );',
      "profile?.inner('validate',validateAt);",
    );
    before('const result = withContentSelection(', 'const projectAt = performance.now();');
    before("countLedgerWork('selectedLoads');", "profile?.inner('project',projectAt);");
    before(
      "countLedgerWork('loads');",
      `const profile = ${use}; const readAt = performance.now();`,
    );
    after("measureLedgerWork('loadElapsed', began);", "profile?.inner('load',readAt);");
    after("measureLedgerWork('warmShapeCheck', at);", "profile?.inner('shape',at);");
    before('const { counter } = await read(task, false);', 'const counterAt = performance.now();');
    before(
      'return counter;\n  };\n  // Crypto cannot await',
      `${use}?.inner('counter',counterAt);`,
    );
  } else if (detail && id.endsWith('/src/crdt/verificationOwnership.ts')) {
    before(
      'const protectedBuffers = new Set<ArrayBufferLike>(),',
      `const prepOwnership = ${active}?.use(retained?.[1]); const protectAt=performance.now();`,
    );
    before(
      'const erased = new Set<ArrayBufferLike>();',
      "prepOwnership?.inner('protect',protectAt); const retireAt=performance.now();",
    );
    before(
      'observe?.(retainedCount, seen.size - retainedCount);',
      "prepOwnership?.inner('retire',retireAt);",
    );
  } else if (id.endsWith('/src/crdt/verifiedRecords.ts')) {
    if (detail)
      before(
        'eraseUnretained([value, retained], [result, candidate],',
        'prepVerify?.track(candidate);',
      );
    before('const initialRevision = revision;', `const prepVerify = ${active}?.use(records);`);
    for (const [site, at] of [
      ['verifyCompare', 'compared'],
      ['verifyPrefix', 'prefixed'],
      ['installOwned', 'atClone'],
    ])
      after(`measureLedgerWork('${site}', ${at});`, `prepVerify?.inner('${site}',${at});`);
    before(
      'result =\n            previous !== undefined && before && extend',
      'const extensionAt = performance.now();',
    );
    before(
      'result ??= await check(candidate, prefix);',
      "if(result !== undefined) prepVerify?.inner('extended',extensionAt);",
    );
  } else if (id.endsWith('/src/crdt/accountReceive.ts')) {
    if (detail) {
      const read = 'const fold = foldDue.read?.() === true;';
      before(read, 'const hintAt=performance.now();');
      after(read, `${use}?.inner('flagRead',hintAt);`);
    }
    before('await authority.check(task);', 'const checkAt = performance.now();');
    after('await authority.check(task);', `${use}?.inner('authority',checkAt);`);
  }
}
