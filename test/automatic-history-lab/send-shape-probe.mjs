// Disposable Chromium Worker only. No account data, keys, IDs or task objects in the output.
export function observeSendShape(now) {
  const observations = [],
    tasks = new WeakSet(),
    tokens = new WeakMap();
  let label,
    turn = 0,
    token = 0,
    load,
    fresh = false,
    checks = 0;
  const ordinal = (object) => {
    if (!tokens.has(object)) tokens.set(object, ++token);
    return tokens.get(object);
  };
  return {
    grant() {
      turn++;
    },
    bind(task, name) {
      tasks.add(task);
      label = name;
    },
    stage(task, name) {
      if (!tasks.has(task)) return;
      label = name;
      if (name === 'allocation') fresh = true;
    },
    authority(task) {
      if (tasks.has(task)) checks++;
    },
    begin(task) {
      if (!tasks.has(task)) return;
      if (load) throw Error('Overlapping shape observations');
      load = { label, turn, checks, start: now(), marks: [], counts: [] };
    },
    mark(task, name, count) {
      if (!tasks.has(task) || !load) return;
      load.marks.push([name, now()]);
      if (count !== undefined) load.counts.push(count);
    },
    checked(task, view, counter) {
      if (!tasks.has(task)) return;
      load.view = ordinal(view);
      load.counter = ordinal(counter);
    },
    advanced(task, n) {
      if (tasks.has(task) && load) load.rows = n;
    },
    end(task) {
      if (!tasks.has(task)) return;
      observations.push({ ...load, end: now() });
      load = undefined;
    },
    report() {
      return fresh ? observations : undefined;
    },
  };
}

export function instrumentSendShape(id, replace) {
  const before = (anchor, insert) => replace(anchor, insert + '\n' + anchor);
  const after = (anchor, insert) => replace(anchor, anchor + '\n' + insert);
  const obs = 'globalThis.__labSendShape';
  const mark = (name) => obs + "?.mark(task,'" + name + "');";
  const stage = (name) => obs + "?.stage(task,'" + name + "');";
  // A separate control on the fixed fixture only. Pause the driver *outside*
  // the storage queue and resume after the owner adopts a real saved edit.
  if (process.env.LAB_SEND_SHAPE_GAP === '1') {
    if (!process.env.LAB_FIXED_PROBE) throw Error('Shape gap needs the fixed send');
    if (id.endsWith('/src/crdt/accountSyncDriver.ts'))
      after(
        "if (prepared.position !== position) throw Error('Unexpected delivery position');",
        `if (!globalThis.__labGapUsed) {
          globalThis.__labGapUsed = true;
          await new Promise(resolve => {
            globalThis.__labAfterSave = resolve;
            labEvent('shapeGap');
          });
        }`,
      );
    if (id.endsWith('/src/crdt/contentStore.ts'))
      after(
        'openedView!.id = {};',
        `if(globalThis.__labAfterSave && records.some(r=>r.kind==='update')) {
        globalThis.__labAfterSave();
        globalThis.__labAfterSave=undefined;
      }`,
      );
  }
  if (id.endsWith('/src/crdt/accountSyncDriver.ts')) {
    before(
      "let status = await timed('opDeliveryStatus', () => ops.deliveryStatus());",
      obs + ' = undefined;',
    );
    before(
      "const prepared = await timed('opPrepareEnvelope', () => ops.prepareNextEnvelope());",
      obs + ' = (' + observeSendShape.toString() + ')(() => performance.now());',
    );
    after(
      "const submission = await timed('opPrepareSubmission', () => ops.prepareSubmission(position));",
      'const shapeReport = ' +
        obs +
        '?.report(); ' +
        obs +
        "=undefined; if (shapeReport && submission.kind==='ready') labEvent('sendShapes',shapeReport);",
    );
  }
  if (id.endsWith('/src/crdt/accountCapture.ts')) {
    before("measureLedgerWork('storageQueueWait', enqueued);", obs + '?.grant();');
  }
  if (id.endsWith('/src/crdt/accountEnvelopePreparation.ts')) {
    before(
      'let { records, state } = await verified(task, owner, route);',
      obs + "?.bind(task,'sources');",
    );
    before('await context.checkPublication(task, owner, route, records);', stage('publication'));
    before(
      'const before = await owner.carrier.spoolWitness(task);',
      obs +
        "?.stage(task,entry.type==='attempt'?'grant':entry.type==='envelope'?'envelope':'allocation');",
    );
    after("countLedgerWork('positions');", stage('allocationReadback'));
    before(
      'for (const r of records ?? []) r.bytes.fill(0);\n          ({ records, state }',
      stage('envelopeReadback'),
    );
  }
  if (id.endsWith('/src/crdt/accountDelivery.ts')) {
    before(
      'const selected = await context.loadState(task, owner, request);',
      "if(request?.action==='prepare') " + obs + "?.bind(task,'signing');",
    );
    before('const proposalAt = ledgerWorkStart();', stage('proposal'));
    after(
      "await persist(task, owner, route, { type: 'submission', position, wire });",
      stage('submissionReadback'),
    );
  }
  if (id.endsWith('/src/crdt/accountReceive.ts')) {
    after("countLedgerWork('authorityChecks');", obs + '?.authority(task);');
  }
  if (id.endsWith('/src/crdt/contentStore.ts')) {
    before("countLedgerWork('loads');", obs + '?.begin(task);');
    before("measureLedgerWork('loadElapsed', began);", obs + '?.end(task);');
    after("measureLedgerWork('warmShapeCheck', at);", mark('complete'));
    after(
      'if (equalCounter(scope, checked.counter, openedView.counter) && !forceFullRead) {',
      obs + '?.checked(task,openedView.id,openedView.counter);',
    );
  }
  if (id.endsWith('/src/crdt/warmContent.ts')) {
    after('let shapeMatches = true;', mark('begin'));
    after("if (count.result !== 1) corrupt('Warm content metadata changed.');", mark('metadata'));
    after(
      'if (count.result !== expected.count) shapeMatches = false;',
      obs + "?.mark(task,name+'Count',count.result);",
    );
    after(
      'if (last.result?.key !== expected.last) shapeMatches = false;',
      obs + "?.mark(task,name+'Bounds');",
    );
    after('cursor = end;', obs + '?.advanced(task,end-start);');
    return true;
  }
}
