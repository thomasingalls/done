// Disposable Worker builds only. Do not add a queue turn, promise or status read.
// The driver calls api.status synchronously. Capture that invocation only, then
// bind the wrapped task in the actual callback so unrelated loads cannot contribute.
export function instrumentStatus(id, replace) {
  const before = (anchor, insert) => replace(anchor, insert + '\n' + anchor);
  const after = (anchor, insert) => replace(anchor, anchor + '\n' + insert);
  const slot = 'globalThis.__labStatusCall';
  const tasks = 'globalThis.__labStatusTasks';
  const clock = '(performance.timeOrigin+performance.now())';
  if (id.endsWith('/src/crdt/accountReceiveDriver.ts')) {
    for (const side of ['before', 'after']) {
      const key = 'status' + side;
      replace(
        'const ' + side + ' = await ops.receiveStatus();',
        `
        const ${key} = { side:'${side}', marks:[], blockers:[],
          mark(label){ this.marks.push([label,${clock}]); } };
        ${key}.mark('request');
        ${slot} = ${key};
        let ${key}Promise;
        try { ${key}Promise = ops.receiveStatus(); }
        finally { ${slot} = undefined; }
        const ${side} = await ${key}Promise;
        ${key}.mark('done');
        labEvent('statusRead',${key}.side,${key}.marks,${key}.blockers);
      `,
      );
    }
    return true;
  }
  if (id.endsWith('/src/crdt/accountCapture.ts')) {
    before('const run = <T>(', 'const labJobs = new Set();');
    after(
      "kind: 'foreground' | 'warm-audit' = 'foreground',",
      "labKind = preparation ? 'maintenance' : kind,",
    );
    replace(
      'run((task) => operation(task, owner!, route))',
      "run((task) => operation(task, owner!, route),false,'foreground','capture')",
    );
    after(
      'owner!.journal.flush(task, entries, (t, values) => persist(t, values)),\n        ),',
      "false,'foreground','flush',",
    );
    after(
      'const enqueued = ledgerWorkStart();',
      `
      const labCall = ${slot};
      if (labCall) {
        labCall.mark('queue');
        labCall.blockers = [...labJobs];
      }
      const labJob = { kind:labKind };
      labJobs.add(labJob);
    `,
    );
    after(
      "measureLedgerWork('storageQueueWait', enqueued);",
      `
      labJob.start = ${clock};
      labCall?.mark('grant');
    `,
    );
    after("measureLedgerWork('storageOperation', began);", "labCall?.mark('settle');");
    after(
      'settleForeground?.();',
      `
      labJob.end = ${clock};
      labJobs.delete(labJob);
    `,
    );
    return true;
  }
  if (id.endsWith('/src/crdt/accountReceive.ts')) {
    const status = `status: () =>
      runCaptureTask(async (task, owner) =>
        Object.freeze(await readState(task, owner, (v) => describe(v.inbound))),
      ),`;
    replace(
      status,
      `status: () => {
      const call = ${slot};
      return runCaptureTask(async (task,owner) => {
        if(call) (${tasks} ??= new WeakMap()).set(task,call);
        try {
          call?.mark('authority');
          return Object.freeze(await readState(task,owner,(v)=>describe(v.inbound)));
        } finally { if(call) ${tasks}.delete(task); }
      });
    },`,
    );
    before('return selectState(task, owner, select);', `${tasks}?.get(task)?.mark('select');`);
  }
  if (id.endsWith('/src/crdt/contentStore.ts')) {
    // All hooks follow the same SessionTask through the authenticated load.
    const mark = (k) => `${tasks}?.get(task)?.mark('${k}');`;
    before(
      "if (select && !canSelect) throw Error('Content selection requires the private Account owner');",
      mark('load'),
    );
    before('const result = withContentSelection(', mark('project'));
    before(
      'const checked = await warm.check(db!, task);\n        measureLedgerWork',
      mark('shape'),
    );
    after("measureLedgerWork('warmShapeCheck', at);", mark('counter'));
    before('await warm.audit(db!, task);\n          if (baselineReuse)', mark('audit'));
    before('// Only the opted-in private validator borrows retained input.', mark('validate'));
    before(
      "const allowExactBaselineReuse = !forceFullRead && (!readback || readback === 'fold');",
      mark('full'),
    );
  }
  return false;
}
