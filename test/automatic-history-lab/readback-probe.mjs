// Diagnostic Worker builds only. The owner serializes validations. Observe why
// the incremental proof was unavailable and the existing full verifier it invokes.
export function instrumentReadback(id, replace) {
  const before = (anchor, insert) => replace(anchor, insert + '\n' + anchor);
  const after = (anchor, insert) => replace(anchor, anchor + '\n' + insert);
  if (id.endsWith('/src/crdt/accountCapture.ts')) {
    // The status probe supplies labKind. Carry it on the actual wrapped task.
    replace(
      `return await operation(
            extension?.version === 9 && import.meta.env?.['VITE_ACCOUNT_CPU_YIELD'] !== '0'
              ? budgetedTask(activity.wrap(task))
              : activity.wrap(task),
          );`,
      `const wrapped = extension?.version === 9 && import.meta.env?.['VITE_ACCOUNT_CPU_YIELD'] !== '0'
            ? budgetedTask(activity.wrap(task)) : activity.wrap(task);
       (globalThis.__labKinds ??= new WeakMap()).set(wrapped, labKind);
       return await operation(wrapped);`,
    );
  }
  if (id.endsWith('/src/crdt/contentStore.ts')) {
    after("measureLedgerWork('physicalRead', at);", "profile?.inner('physical', at);");
  }
  if (id.endsWith('/src/crdt/incrementalAccountLedger.ts')) {
    // Match the exact candidate array. A concurrent speculative operation
    // must not lend its reason to the foreground validation.
    for (const [site, category] of [
      [
        "previous.census.entries.some((entry) => entry.extent) &&\n    typeof reuse.memo.ownedBytes !== 'function'\n  )\n    return;",
        'old-extent',
      ],
      ['if (!added || !equivalentContent?.()) return;', 'replacement'],
      ['if (!old || !added || counter.v !== 2) return;', 'index-or-counter'],
      ["if (entry.extent && typeof reuse.memo.ownedBytes !== 'function') return;", 'new-extent'],
      ['if (request.publisher === base.publisher.id) return;', 'own-receipt'],
      ['fields(row)[0] as string,\n          )\n        )\n          return;', 'other-event'],
      ['if (delivery.conflict) return;', 'delivery-conflict'],
    ])
      replace(
        site,
        site.replace(
          'return;',
          "{ (globalThis.__labDeclines ??= new WeakMap()).set(records, '" +
            category +
            "'); return; }",
        ),
      );
    return true;
  }
  if (!id.endsWith('/src/crdt/accountReceive.ts')) return;

  before('const clearOrdinary = () => {', "let resetBy = 'opening', exactHits = 0;");
  after('const clearOrdinary = () => {', "resetBy = 'cleared'; exactHits = 0;");
  replace(
    'const invalidateAuthority = (checkedTransition = false) => {\n    clearOrdinary();',
    `const invalidateAuthority = (checkedTransition = false) => {
      const hadProof = !!identityProof;
      clearOrdinary();
      resetBy = 'authority';
      labEvent('proofCleared', 'authority', hadProof);`,
  );
  replace(
    'expectedRecord = record;\n      invalidateCustodyPermissions(true);',
    `const labPriorProof = identityProof;
      expectedRecord = record;
      invalidateCustodyPermissions(true);
      labEvent('historyRefresh', !!labPriorProof, !!labPriorProof && identityProof === labPriorProof);`,
  );
  before(
    'const checkFull = async (',
    "let labReason = 'no-extension', equalLength = false, prefixMatch = false;",
  );
  before(
    'if (!identityProof || checkedRows !== before.length || prefix !== before.length)',
    `equalLength = checkedRows === before.length;
     prefixMatch = prefix === before.length;
     labReason = !identityProof ? 'no-proof' : !equalLength ? 'length' :
       !prefixMatch ? 'prefix' : 'unsupported';`,
  );
  before(
    'if (!next) return;',
    "if(!next) labReason = globalThis.__labDeclines?.get(records) ?? 'unsupported';",
  );
  after('validationComplete = true;', 'if(!identityProof) exactHits++;');

  before(
    'const observations = observe(records, equalPrefix, audit);',
    `const labPrep = globalThis.__labPrep?.use(task);
     const labReplay = {
       reason:audit ? 'audit' : labReason, cleared:identityProof ? 'intact' : resetBy,
       hits:identityProof ? 0 : exactHits, equalLength, prefixMatch,
       job:labPrep?.stage() ?? (globalThis.__labStatusTasks?.has(task)
         ? 'status' : globalThis.__labKinds?.get(task) ?? 'other'),
       complete:false, marks:[],
     };
     const mark = (tag) => labReplay.marks.push([tag, labClock()]);
     mark('inspect');`,
  );
  for (const [label, anchor] of [
    ['witness', 'await verifySpoolWitness(census.delivery.spool, counter, subtle, reuse);'],
    [
      'spool',
      'await verifySpool(\n            census.delivery.spool,\n            route,\n            new Map([',
    ],
    ['delivery', 'const delivery = await verifyDelivery(\n            census.delivery,'],
    ['inbound', 'const inbound = await verifyInboundLedger(\n            census,'],
    ['self', 'if (composed) {\n            const check = (updates: readonly Bytes[])'],
    ['observations', 'const sourceCoverage = await observations.finish(census);'],
    [
      'index',
      'if (incremental && !audit) {\n            const indexes = await indexVerifiedLedger(',
    ],
  ])
    before(anchor, "mark('" + label + "');");
  before('if (!audit) resetSemanticAudit();', "labReplay.complete = true; mark('cleanup');");
  after("measureLedger('full', began);", "mark('end'); labEvent('semanticReplay', labReplay);");
}
