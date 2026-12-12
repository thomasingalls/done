// Worker-only observation for the generated pair. The owner has one background audit
// turn at a time. Attribute nested storage work by the exact maintenance task.
function observeAudit(emit, clock) {
  let turn, task, outer, inner, timing;
  const parents = new WeakMap();
  const mark = (name, value) => {
    if (turn) turn.marks.push([name, clock(), value]);
  };
  return {
    start(rows, positions, continuing) {
      turn = { rows, positions, continuing, marks: [], cause: '' };
      mark('start');
    },
    grant(pending) {
      mark('grant', pending);
    },
    link(current, parent) {
      parents.set(current, parent);
    },
    bind(current, physical, semantic, positions, queued) {
      outer = queued;
      inner = parents.get(current);
      task = current;
      mark('physical', [physical, semantic, positions]);
    },
    step(current, name, value) {
      if (current !== task) return;
      mark(name, value);
      if (
        (name === 'physicalEnd' && value) ||
        ['authority', 'disk', 'opened', 'validate', 'verify', 'compare', 'equal'].includes(name)
      )
        emit('auditProgress', turn);
    },
    inspecting(current) {
      if (current !== task) return;
      timing = turn.timers = {
        checkpoints: 0,
        triples: 0,
        longest: 0,
        streak: 0,
        mask: 0,
        elapsed: 0,
        outer: [0, 0],
        inner: [0, 0],
        maintenance: [0, 0],
      };
      turn.inspectAt = clock();
    },
    tick(current) {
      if (!timing || current !== task) return;
      if (timing.mask !== 7) timing.streak = 0;
      timing.mask = 0;
      timing.checkpoints++;
    },
    pause(current, start) {
      const slot =
        current === task
          ? 'maintenance'
          : current === outer
            ? 'outer'
            : current === inner
              ? 'inner'
              : undefined;
      if (!slot || !task) return;
      if (!timing) return;
      timing[slot][0]++;
      timing[slot][1] += performance.now() - start;
      timing.mask |= slot === 'outer' ? 1 : slot === 'inner' ? 2 : 4;
      if (timing.mask === 7) {
        timing.triples++;
        timing.longest = Math.max(timing.longest, ++timing.streak);
      }
      timing.elapsed = clock() - turn.inspectAt;
      if ((timing.outer[0] + timing.inner[0] + timing.maintenance[0]) % 128 === 0)
        emit('auditProgress', turn);
    },
    inspected(current) {
      if (current !== task || !timing) return;
      timing.elapsed = clock() - turn.inspectAt;
      timing.finished = true;
      timing = undefined;
    },
    interrupt(suspended, local, priority) {
      if (turn && !turn.cause)
        turn.cause = [suspended && 'suspended', local && 'activity', priority && 'queue']
          .filter(Boolean)
          .join('+');
    },
    arrival(kind) {
      if (task && !turn.arrival) turn.arrival = [clock(), kind];
    },
    input() {
      if (task && !turn.input) turn.input = clock();
    },
    release() {
      mark('release');
      task = outer = inner = timing = undefined;
    },
    finish(result) {
      emit('auditTurn', { ...turn, result });
      task = turn = undefined;
    },
    pass(current, data) {
      emit('auditPass', { ...data, background: current === task });
    },
    background: (current) => current === task,
  };
}

export function instrumentAudit(id, replace) {
  const before = (anchor, insert) => replace(anchor, insert + '\n' + anchor);
  const after = (anchor, insert) => replace(anchor, anchor + '\n' + insert);
  const rec = 'globalThis.__labAudit';
  const step = (name, more = '') => rec + "?.step(task, '" + name + "'" + more + ');';
  if (id.endsWith('/src/crdt/warmAuditScheduler.ts')) {
    after('active = true;', rec + '?.start(rows, positions, continuing);');
    after('const result = await options.run(mayStart);', rec + '?.finish(result);');
    after('} catch (cause) {', rec + "?.finish('interrupted');");
  }
  if (id.endsWith('/src/crdt/accountCapture.ts')) {
    before(
      'const maintenanceTurns = createMaintenanceTurns(live.signal);',
      rec + ' = (' + observeAudit.toString() + ')(labEvent, labClock);',
    );
    // labKind is supplied by the existing queue observer. Only real foreground requests
    // set foregroundPending. Capture the first one that arrives during a running slice.
    before(
      'const settleForeground =',
      "if (!preparation && kind === 'foreground') " +
        rec +
        "?.arrival(globalThis.__labStatusCall ? 'status' : labKind);",
    );
    before(
      'if (!mayStart()) return',
      rec + '?.grant(auditScheduler?.foregroundPending() ?? false);',
    );
    before(
      'const completed = await owner!.carrier.auditWarm(auditTask);',
      rec +
        '?.bind(auditTask,owner!.carrier.pendingWarmAuditRows(),extension?.audit?.pendingRows() ?? 0,extension?.audit?.pendingPositions() ?? 0,parent);',
    );
    after(
      'const completed = await owner!.carrier.auditWarm(auditTask);',
      rec + "?.step(auditTask, 'physicalEnd', completed);",
    );
    before(
      "measureLedgerWork('storageOperation', began);",
      "if(kind === 'warm-audit') " + rec + '?.release();',
    );
    after('appendLocal: (bytes: Bytes) =>\n      live.write(() => {', rec + '?.input();');
  }
  if (id.endsWith('/src/crdt/cpuBudget.ts')) {
    replace(
      'if (pause) await pause;',
      `if (pause) {
      const t=performance.now();
      try { await pause; } finally { ${rec}?.pause(task,t); }
    }`,
    );
  }
  if (id.endsWith('/src/crdt/contentMaintenance.ts')) {
    after('maintenanceTasks.add(task);', rec + '?.link(task,parent);');
    const wait = 'await new Promise<void>((resolve) => setTimeout(resolve, 0));';
    replace(wait, 'const started=performance.now(); ' + wait + rec + '?.pause(task,started);');
    const guard =
      'throw new MaintenanceInterrupted([{ suspended, shadowActivity, queuePriority }]);';
    replace(
      guard,
      '{ ' + rec + '?.interrupt(suspended,shadowActivity,queuePriority); ' + guard + ' }',
    );
  }
  if (id.endsWith('/src/crdt/warmContent.ts')) {
    before('export function createWarmContent(', 'let labViews = 0;');
    before('let cursor = 0,', 'let labPass; const labView = ++labViews;');
    // Callbacks on this transaction run in request order. Attribute the interval to
    // the next delivered callback, not to an inferred native execution time.
    before('let shapeMatches = true;', 'const labScan = ' + rec + '?.background(task);');
    for (const [anchor, label] of [
      ["if (count.result !== 1) corrupt('Warm content metadata changed.');", "'metaEnd'"],
      ['if (count.result !== expected.count) shapeMatches = false;', "name+'Count'"],
      ['if (last.result?.key !== expected.last) shapeMatches = false;', "name+'End'"],
    ])
      after(anchor, 'if(labScan) ' + rec + '?.step(task,' + label + ');');
    after(
      'const start = cursor;',
      `
      if (!labPass) labPass = { view: labView, slices: 0, rows: 0, backgroundRows: 0, attempts: 0, bytes: 0 };
      labPass.attempts++;
      ${step('slice', ', [start,target]')}`,
    );
    after(
      'cursor = end;',
      `
      labPass.slices++;
      labPass.rows += end-start;
      labPass.bytes += bytes;
      if (${rec}?.background(task)) labPass.backgroundRows += end-start;
      ${step('saved', ', end')}`,
    );
    after(
      'cursor = 0;\n        target = length();',
      rec + '?.pass(task, {...labPass,targetAtStart:end}); labPass=undefined;',
    );
  }
  if (id.endsWith('/src/crdt/contentStore.ts')) {
    // Unique to auditWarm. Observe the rolling deadline separately from the owner's
    // combined pressure. Nested foreground reads do not enter this arm.
    const check = 'const checked = await warm.check(db!, task);';
    const mac = 'await verify(task, counterPayload(scope, checked.counter), checked.counter.mac);';
    replace(
      check + '\n        ' + mac,
      step('shape', ', [warm.pendingRows(),warm.due(),!!baselineReuse]') +
        check +
        step('mac') +
        mac +
        step('checked'),
    );
    const snapshot = 'const snapshot = await read(task, true);';
    replace(
      snapshot + "\n      measureLedgerWork('physicalRead', at);",
      step('disk') +
        snapshot +
        step('opened', ',snapshot.rows.length') +
        "\n      measureLedgerWork('physicalRead', at);",
    );
    after('const reusedView = reuse ? openedView : undefined;', step('matched', ',!!reuse'));
    before('if (crypt.validate)\n          await task.wait(() =>', step('validate'));
  }
  if (id.endsWith('/src/crdt/accountReceive.ts')) {
    replace(
      '? () => task.wait(() => Promise.resolve())',
      '? () => { ' + rec + '?.tick(task); return task.wait(() => Promise.resolve()); }',
    );
    before('const census = checkpoint', 'if(audit) ' + rec + '?.inspecting(task);');
    before(
      'await verifySpoolWitness(census.delivery.spool, counter, subtle, reuse);',
      'if(audit) ' + rec + '?.inspected(task);',
    );
    after('if (!semanticAuditDue()) return true;', step('authority'));
    before('await owner.carrier.auditReference(task);', step('reference'));
    after("countLedger('audits');", step('copy', ',records.length'));
    before('oracle = await checkFull(auditRows, true);', step('verify'));
    after('oracle = await checkFull(auditRows, true);', step('compare'));
    after("countLedger('auditCompletions');", step('equal'));
  }
}
