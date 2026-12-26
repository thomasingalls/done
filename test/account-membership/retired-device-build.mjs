// Keep the generated device in one document so its fake IndexedDB survives an owner restart.
// Expose the real read, delivery and installation entry points. The fixture chooses one
// publisher to leave the other behind. Each signed response and retired-cut proof still
// flows through the normal service and owner checks. No seam sets foldDue or delays the key.
import { build } from 'vite';
import { foldReadbackPlugin } from '../fold-readback/plugin.mjs';
import { execFileSync } from 'node:child_process';
import { resolve } from 'node:path';
export async function retiredDeviceBundle(conflictFixture = false, hintBeforeRead = false) {
  const built = await build({
    configFile: false,
    logLevel: 'error',
    define: Object.fromEntries(
      Object.entries({
        ACCOUNT_LEDGER: 'incremental',
        ACCOUNT_BASELINE_READ: '1',
        ACCOUNT_BASELINE_INSTALL: '1',
        ACCOUNT_RETENTION: '1',
        ACCOUNT_RETENTION_AUTO: '1',
        ACCOUNT_HISTORY_AUTO: '0',
        ...(hintBeforeRead ? { ACCOUNT_RANGE_RECEIVE: '1' } : {}),
      }).map(([key, value]) => ['import.meta.env.VITE_' + key, JSON.stringify(value)]),
    ),
    plugins: [
      {
        name: 'observe-real-retired-install',
        enforce: 'pre',
        transform(source, id) {
          if (conflictFixture === 'history-interrupted' && id.endsWith('/src/account/approvalVault.ts')) {
            const reserve = 'await commit({ ...record(), seal_reserved: record().seal_reserved + 1 }, check);';
            if (source.split(reserve).length !== 2) throw Error('Missing History reservation');
            return source.replace(reserve, reserve + `
              if (channel === 'history' && globalThis.interruptProgress) {
                globalThis.interruptProgress = false;
                throw Error('Interrupted after durable reservation');
              }`);
          }
          if (conflictFixture === 'unattributed' && id.endsWith('/src/crdt/contentStore.ts')) {
            const marker = 'async enableSpool(task: SessionTask) {';
            if (source.split(marker).length !== 2) throw Error('Missing writer activation marker');
            return source.replace(
              marker,
              marker + ' globalThis.writerActivations = (globalThis.writerActivations ?? 0) + 1;',
            );
          }
          if (conflictFixture && id.endsWith('/src/crdt/admittedWorkspace.ts')) {
            const marker = '  const read = (): WorkspaceSnapshot => {';
            if (source.split(marker).length !== 2) throw Error('Missing opened document fixture');
            return source.replace(
              marker,
              '  globalThis.identityPending=()=>Boolean(accepted.history.doc.store.pendingStructs || accepted.history.doc.store.pendingDs);\n' +
                marker,
            );
          }
          if (id.endsWith('/test/account-membership/activation-entry.ts'))
            return (
              (process.env.ORDINARY_PEER_ROWS
                ? "export {snapshot as ordinaryImage} from '../ordinary-replay/storage.mjs';"
                : '') +
              "import 'fake-indexeddb/auto'; import {IDBFactory as FixtureFactory} from 'fake-indexeddb';export const fakeStorage=()=>indexedDB instanceof FixtureFactory; export const finishFixtureSetup=(slot,code)=>withMembershipVault('joined',slot,code,signal(),o=>o.save(null));\n" +
              source
            );
          if (process.env.FOLD_MEASURE && id.endsWith('/src/crdt/admissionQueue.ts')) {
            const changes = [
              [
                '    queue.push(job);\n    recordQueue(job);\n    pump();\n    notify();\n    return Object.freeze({ id: job.id',
                '    if(globalThis.markFoldJob && kind==="remote") globalThis.foldJob=job;\n    queue.push(job);\n    recordQueue(job);\n    pump();\n    notify();\n    return Object.freeze({ id: job.id',
              ],
              [
                '        const result = processMeasured(queue[0]!);',
                '        const isFold = globalThis.foldJob === queue[0]; if(isFold) globalThis.foldStart?.();\n        const result = processMeasured(queue[0]!);',
              ],
              [
                '            busy = false;\n            inFlight = undefined;\n            pump();',
                '            busy = false;\n            if(isFold){globalThis.foldJob=undefined;globalThis.foldEnd?.();}\n            inFlight = undefined;\n            pump();',
              ],
            ];
            for (const [from, to] of changes) {
              if (source.split(from).length !== 2) throw Error('Queue marker: ' + from);
              source = source.replace(from, to);
            }
            return source;
          }
          if (!id.endsWith('/src/crdt/accountReceive.ts')) return;
          // Recreate a pre-quarantine admission, writing ordinary encrypted records. After
          // reopening no fixture flag changes the cold reader or its signed evidence.
          if (conflictFixture) {
            if (source.split('proof.contradicts(').length !== 2)
              throw Error('Missing receipt admission control');
            source = source.replace(
              'proof.contradicts(',
              '!globalThis.legacyAdmissionFixture && proof.contradicts(',
            );
            // Phase 888: the same for a store that was reduced first.
            const touches = 'if (!reduced.touches(updates)) return false;';
            if (source.split(touches).length !== 2) throw Error('Missing reduced admission control');
            source = source.replace(
              touches,
              'if (globalThis.legacyAdmissionFixture) return false;\n' + touches,
            );
            if (['batched', 'live', 'AB', 'BA'].includes(conflictFixture)) {
              // Read one authenticated publisher cursor from the current owner, including after
              // quarantine stops that owner from preparing another request for the publisher.
              const marker = '  const prepareRead = async (';
              if (source.split(marker).length !== 2) throw Error('Missing receive owner fixture');
              source = source.replace(
                marker,
                `  globalThis.savedPublisherPosition = (publisher) =>
    runCaptureTask((task, owner) => readState(task, owner, (view) =>
      publisherState(view.inbound, base, publisher).prefix.position));
${marker}`,
              );
            }
            if (typeof conflictFixture === 'string' && conflictFixture.startsWith('history-')) {
              // Exercise lifetime loss and an unexpected record difference after authentication.
              const current = 'const record = current.record;';
              if (source.split(current).length !== 2) throw Error('Missing History custody read');
              if (conflictFixture === 'history-invalidated')
                source = source.replace(current, current + ' invalidateAuthority(true);');
              if (conflictFixture === 'history-changed')
                source = source.replace(current, 'const record = { ...current.record, active_rotation: "e".repeat(64) };');
              // Observe owner-local identities without exporting the proof or the custody record.
              for (const [site, hook] of [
                ['let checkedRows = 0;', `
                  let full = 0, refreshed = 0;
                  globalThis.ownerRetired = () => handoff;
                  globalThis.observeHistory = () => {
                    const old = identityProof, stamp = retentionAuthority, checks = full, writes = refreshed;
                    if (!old) throw Error('Missing initial ordinary proof');
                    return () => ({
                      retained: identityProof === old, invalidated: stamp !== retentionAuthority,
                      replays: full - checks, refreshes: refreshed - writes,
                    });
                  };`],
                ["countLedger('full');", ' if (!audit) full++;'],
                ['expectedRecord = record;', ' refreshed++;'],
              ]) {
                if (source.split(site).length !== 2) throw Error('History observation: ' + site);
                source = source.replace(site, site + hook);
              }
            }
            if (conflictFixture === 'AB') {
              // Drop only the proof, leaving a byte-identical verified view and valid authority.
              for (const [site, hook] of [
                ['let baselineReading = false;', `globalThis.dropReceiptProof = () => {
                  if (!identityProof) throw Error('Expected a live ordinary proof');
                  globalThis.proofFault = undefined;
                  clearOrdinary();
                };`],
                ['const proof = identityProof;', "if (globalThis.proofFault === 'before-check') globalThis.dropReceiptProof();"],
                ['identity?.check();\n                if (r.expires', "if (globalThis.proofFault === 'before-commit') globalThis.dropReceiptProof();"],
              ]) {
                if (source.split(site).length !== 2) throw Error('Proof fault marker: ' + site);
                source = source.replace(site, hook + '\n' + site);
              }
            }
            if (conflictFixture === 'unattributed') {
              source = source.replace(
                '    if (identityReadOnly) return;',
                '    if (globalThis.legacyFixtureRead || identityReadOnly) return;',
              );
              source = source.replace(
                '  rangeTail = createReceiveRangeTail',
                `  globalThis.appendGeneratedContent = (frames) =>
                runCaptureTask((task, owner) => owner.carrier.append(task, frames.map(bytes => ({kind:'update',bytes:Uint8Array.from(bytes)}))));
                rangeTail = createReceiveRangeTail`,
              );
            }
            const control = process.env.IDENTITY_QUARANTINE_CONTROL;
            const omissions = {
              admission: [
                'proof.contradicts(',
                'false && proof.contradicts(',
              ],
              stop: ['    stoppedPublishers.add(publisher);', '    void publisher;'],
              maintenance: [
                'if (identityReadOnly || stoppedPublishers.size || hasSignedFork())',
                'if (identityReadOnly || hasSignedFork())',
              ],
              prefix: ['const isolated = results.length === 1;', 'const isolated = true;'],
            };
            if (control) {
              const omission = omissions[control];
              if (!omission || !source.includes(omission[0]))
                throw Error('Unknown or ineffective quarantine control');
              source = source.replaceAll(...omission);
            }
            const accessEnd = '  });\n  const terminalAccess = scopedOwner?.bind({';
            if (source.split(accessEnd).length !== 2)
              throw Error('Missing history fixture transport');
            // This local-conflict fixture has no session allowance. A manual command must
            // reach the real owner's integrity check and return its specific refusal.
            source = source.replace(
              accessEnd,
              `  }) ?? {
    kind: 'scoped-account',
    pin: options.pin,
    fetch: (path, init) => fetch(new URL(path, options.pin.origin), init),
    forManualCommand() {
      if (${conflictFixture === 'snapshot'}) return this;
      const unexpected = () => { throw Error('Quarantined History requested network access'); };
      return { kind: this.kind, pin: this.pin, admit: unexpected, fetch: unexpected };
    },
  };
  const terminalAccess = scopedOwner?.bind({`,
            );
            source = source.replace(
              'throw historyCommandFailure(cause);',
              'globalThis.lastHistoryRefusal=cause?.code; throw historyCommandFailure(cause);',
            );
          }
          if (process.env.FOLD_BASE === 'before') {
            source = execFileSync('git', ['show', '34f86cc1c:src/crdt/accountReceive.ts'], {
              encoding: 'utf8',
            });
          }
          if (
            process.env.FOLD_MEASURE &&
            source.includes('const proof = createPreparedHistoryFold')
          ) {
            const begin = source.indexOf('  const installHistory =');
            const end = source.indexOf('  const api =', begin);
            let part = source.slice(begin, end);
            for (const [needle, name] of [
              [
                '        if (fencedFold) {\n          const reason = await foldBlocked',
                'storage-task-entered',
              ],
              ['        const current = await state(task, owner, route);', 'readiness-checked'],
              ['        const foldBefore =', 'state-loaded'],
              ['          needed = needsSnapshot', 'verified-bytes-compared'],
              ['            const rows = await owner.carrier.load(task);', 'retired-cut-checked'],
              ['              const census = inspectCensus(rows,', 'rows-loaded'],
              ['            if (current.foldDue && !foldBefore) {', 'cuts-and-sync-checked'],
              [
                '        const before = await owner.carrier.spoolWitness',
                'write-readiness-checked',
              ],
              ['        await owner.carrier.appendInbound(', 'witness-prepared'],
              ['              check();', 'commit-callback-entered'],
              [
                '              if (!same(next.installedHistory',
                'commit-authority-and-state-checked',
              ],
              ['        committed = true;', 'append-completed'],
              [
                '          historyStanding = deferredHistory = undefined;\n          promote([result!.update]);',
                'durable-readback-completed',
              ],
            ]) {
              if (part.split(needle).length !== 2) throw Error('Fold step marker: ' + name);
              part = part.replace(
                needle,
                'globalThis.foldStep?.(' + JSON.stringify(name) + ');\n' + needle,
              );
            }
            source = source.slice(0, begin) + part + source.slice(end);
          }
          const edits = [
            [
              '          historyStanding = deferredHistory = undefined;\n          promote([result!.update]);',
              '          historyStanding = deferredHistory = undefined;\n          globalThis.retiredObservation.verifiedAt=performance.now();\n          promote([result!.update]);',
            ],
            [
              '  });\n  // Phase 578: history commands',
              "  }) ?? {kind:'scoped-account',pin:options.pin,fetch:(path,init)=>fetch(new URL(path,options.pin.origin),init)};\n  // Phase 578: history commands",
            ],
            [
              '        committed = true;\n        if (fencedFold) {',
              '        committed = true; globalThis.retiredObservation.committedAt=performance.now();\n        if (fencedFold) {',
            ],
            [
              'const publisher =\n      after === undefined',
              'const publisher = globalThis.fixturePublisher ?? (after === undefined',
            ],
            [
              ': base.publisher.id;\n    const s = publisherState',
              ': base.publisher.id);\n    const s = publisherState',
            ],
            [
              '    const receivePage = (bytes: Bytes, request?: Bytes) => {',
              '    globalThis.retiredReceive=receiveHistory;globalThis.retiredObservation={decisions:[]};\n    const receivePage = (bytes: Bytes, request?: Bytes) => {',
            ],
            [
              "          if (result.kind === 'fence-required') {",
              "          globalThis.retiredObservation.decisions.push(result.reason ?? result.kind);\n          if (result.kind === 'fence-required') {",
            ],
            [
              '              const blocked = await foldBlocked(task, owner, route);',
              '              globalThis.retiredObservation.onFenced?.();\n              const blocked = await foldBlocked(task, owner, route);',
            ],
            [
              '  clearAccountTransition(result.accountId);',
              "  globalThis.retiredDevice=result;globalThis.drainOne=()=>driveOutboundStep(result.outbound,operatorToken,()=> 'ready');\n  clearAccountTransition(result.accountId);",
            ],
          ];
          if (process.env.FOLD_MEASURE) {
            // Observe only the synchronous queue admission and preserve all original native arguments.
            const call = source.match(
              / {12}\? await enqueue\(bytes, \(evidence, promote\) =>\n +installHistory\(evidence, promote, fetched.check, verified(?:, false, foldKey)?\),\n +\)/,
            )?.[0];
            if (!call && !source.includes('tryFold(bytes, installFenced,'))
              throw Error('Missing actual fold enqueue');
            if (!call) {
              edits.push([
                '? tryFold(bytes, installFenced,',
                '? (function(...args){globalThis.markFoldJob=true;try{return tryFold(...args)}finally{globalThis.markFoldJob=false}})(bytes, installFenced,',
              ]);
            } else {
              const action = call.slice(call.indexOf('enqueue('));
              edits.push([
                call,
                '            ? await (()=>{globalThis.markFoldJob=true;try{return ' +
                  action +
                  ';}finally{globalThis.markFoldJob=false;}})()',
              ]);
            }
          }
          if (hintBeforeRead) {
            // The fixture manually drives receiveNext. Deliver the same owner hint that
            // the content notification handler supplies, even during single-entry isolation.
            const start = 'const receiveNext = (operatorToken: AccountAccess) => {';
            edits.push([start, start + '\n      receiveContentHint();']);
          }
          if (process.env.FOLD_MEASURE)
            edits.push([
              '      const scheduler = createSyncScheduler({\n        signal: carrier.signal,\n        gate: () => {',
              "      const scheduler = createSyncScheduler({\n        signal: carrier.signal,\n        gate: () => { return 'offline';",
            ]);
          // Phase 591 V11: discard the authenticated retired-cut evidence only on the second
          // prepared attempt. An unreduced device cannot distinguish this variant.
          if (process.env.RETIRED_DEVICE_DROP_PROOF === '1') {
            edits.push([
              '                  fetched.check,\n                  verified,\n                  true,',
              '                  fetched.check,\n                  undefined,\n                  true,',
            ]);
          }
          for (const [from, to] of edits) {
            if (source.split(from).length !== 2)
              throw Error('Fixture observation missing: ' + from);
            source = source.replace(from, to);
          }
          return source;
        },
      },
      ...(process.env.FOLD_READBACK === 'suffix' || process.env.FOLD_FAULT
        ? [foldReadbackPlugin()]
        : []),
    ],
    build: {
      write: false,
      minify: false,
      lib: {
        entry: resolve('test/account-membership/activation-entry.ts'),
        name: 'MembershipActivation',
        formats: ['iife'],
      },
    },
  });
  return (Array.isArray(built) ? built[0] : built).output.find((o) => o.type === 'chunk').code;
}
