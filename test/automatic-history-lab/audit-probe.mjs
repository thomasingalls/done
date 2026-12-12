// Worker-only observation for the generated pair. The owner has one background audit
// turn at a time. Attribute nested storage work by the exact maintenance task.
function observeAudit(emit, clock) {
  let turn,
    task,
    outer,
    inner,
    timing,
    lastYield = 0;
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
      lastYield = 0;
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
    last(current) {
      return task && (current === task || current === inner || current === outer) ? lastYield : 0;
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
      lastYield = performance.now();
      if (!timing) return;
      timing[slot][0]++;
      timing[slot][1] += lastYield - start;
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

export function instrumentAudit(id, replace, share = false) {
  const before = (anchor, insert) => replace(anchor, insert + '\n' + anchor);
  const after = (anchor, insert) => replace(anchor, anchor + '\n' + insert);
  const rec = 'globalThis.__labAudit';
  const step = (name, more = '') => rec + "?.step(task, '" + name + "'" + more + ');';
  if (id.endsWith('/src/crdt/warmAuditScheduler.ts')) {
    after('active = true;', rec + '?.start(rows, positions, continuing);');
    after('const result = await options.run(mayStart);', rec + '?.finish(result);');
    after('} catch {', rec + "?.finish('interrupted');");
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
    // Diagnostic arm only. Keep the three original task wrappers, polling points, live
    // guards and deadlines. Do not count one layer's completed pause as another's CPU.
    if (share) {
      before('): CpuCheckpoint {', '  siblingYield = () => 0,');
      replace('if (now() - began < 8)', 'if (now() - Math.max(began,siblingYield()) < 8)');
      replace(
        'const checkpoint = createCpuBudget(() => parent.step(() => {}));',
        'const checkpoint = createCpuBudget(() => parent.step(() => {}), undefined, undefined, () => ' +
          rec +
          '?.last(task) ?? 0);',
      );
    }
    replace(
      'if (pause) await pause;',
      `if (pause) {
      const t=performance.now();
      try { await pause; } finally { ${rec}?.pause(task,t); }
    }`,
    );
  }
  if (id.endsWith('/src/crdt/contentMaintenance.ts')) {
    if (share)
      replace(
        'performance.now() - yieldedAt >= 8',
        'performance.now() - Math.max(yieldedAt, ' + rec + '?.last(task) ?? 0) >= 8',
      );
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
    before('let cursor = 0,', 'let labPass;');
    after(
      'const start = cursor;',
      `
      if (!labPass) labPass = { slices: 0, rows: 0, backgroundRows: 0, attempts: 0, bytes: 0 };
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
    after('owner.carrier.requestReferenceRead();', step('reference'));
    after("countLedger('audits');", step('copy', ',records.length'));
    before('oracle = await checkFull(auditRows, true);', step('verify'));
    after('oracle = await checkFull(auditRows, true);', step('compare'));
    after("countLedger('auditCompletions');", step('equal'));
  }
}
