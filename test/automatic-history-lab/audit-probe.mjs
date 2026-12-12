// Worker-only observation for the generated pair. The owner has one background audit
// turn at a time. Attribute nested storage work by the exact maintenance task.
function observeAudit(emit, clock) {
  let turn, task;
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
    bind(current, physical, semantic, positions) {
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
      task = undefined;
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
        '?.bind(auditTask,owner!.carrier.pendingWarmAuditRows(),extension?.audit?.pendingRows() ?? 0,extension?.audit?.pendingPositions() ?? 0);',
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
  if (id.endsWith('/src/crdt/contentMaintenance.ts')) {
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
    after('if (!semanticAuditDue()) return true;', step('authority'));
    after('owner.carrier.requestReferenceRead();', step('reference'));
    after("countLedger('audits');", step('copy', ',records.length'));
    before('oracle = await checkFull(auditRows, true);', step('verify'));
    after('oracle = await checkFull(auditRows, true);', step('compare'));
    after("countLedger('auditCompletions');", step('equal'));
  }
}
