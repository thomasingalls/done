// Test-only Vite substitutions. All anchors must match the measured product tree exactly.
import assert from 'node:assert/strict';
const replace = (s, a, b) => {
  assert.equal(s.split(a).length, 2, a);
  return s.replace(a, () => b);
};
export function smallSwitchPlugin(reader) {
  assert.ok(['full', 'fold'].includes(reader));
  const fixture = '../../test/account-maintenance-depth/small-switch-store.mjs';
  return {
    name: 'generated-small-switch',
    enforce: 'pre',
    transform(s, id) {
      if (id.endsWith('/contentDatabase.ts')) {
        s = replace(s, 'indexedDB.open(name, 1)', 'indexedDB.open(name, 2)');
        const begin = 'db.transaction(stores, mode, { durability })';
        s = replace(
          s,
          begin,
          "db.transaction(switched(db) && stores.includes('meta') && !stores.includes(aux) ? [...stores,aux] : stores, mode, { durability })",
        );
        s = "import {switched,aux} from '" + fixture + "';\n" + s;
        return replace(
          s,
          '[...CONTENT_STORES].sort().join(',
          "[...CONTENT_STORES,'measured-retirement'].sort().join(",
        );
      }
      if (id.endsWith('/startupStorage.ts')) {
        const site = '    db.version !== 1 ||';
        return replace(
          s,
          site,
          "    db.version !== (Object.hasOwn(expected,'measured-retirement') ? 2 : 1) ||",
        );
      }
      if (id.endsWith('/startupClassification.ts')) {
        const site = 'Object.fromEntries(CONTENT_STORES.map((name) => [name, null]))';
        return replace(
          s,
          site,
          "Object.fromEntries([...CONTENT_STORES,'measured-retirement'].map((name) => [name, null]))",
        );
      }
      if (id.endsWith('/localRetentionStorage.ts')) {
        // Keep the entire real predecessor check, allocator reservation, sealing and signing.
        const first = s.indexOf(
          '      await exchange(\n        task,\n        owner,\n        next,',
        );
        const last = s.indexOf('\n    } finally {\n      expected.dispose();', first);
        assert.ok(first > 0 && last > first);
        s =
          s.slice(0, first) +
          `      const census=await captureReserved();
          try {
            expected.verify(census);
            completeRemovalStores(census,evidence.deleteRows);
            return await stageSwitch(task,owner,reserved,next,chunks,census);
          } finally {eraseVerified(census);}` +
          s.slice(last);
        s = replace(
          s,
          '  beforeReservation?: () => void,',
          '  beforeReservation?: () => void,\n  captureReserved?: () => Promise<RetentionInventory>,',
        );
        return "import {stageSwitch} from '" + fixture + "';\n" + s;
      }
      if (id.endsWith('/localBaselineStorage.ts')) {
        const site = "const store = tx.objectStore('meta'),\n          count = store.count(),";
        s = replace(
          s,
          site,
          "const store = tx.objectStore('meta'), chunksOn=switched(owner.db)?tx.objectStore(aux):store,\n          extra=switched(owner.db)?chunksOn.count(chunkRange()):undefined, count = store.count(),",
        );
        s = replace(
          s,
          'if (count.result !== p.chunks + 1)',
          'if ((extra && count.result!==1) || count.result+(extra?.result??0) !== p.chunks + 1)',
        );
        s = replace(
          s,
          'const request = store.get(baselineChunkKey(i));',
          'const request = chunksOn.get(baselineChunkKey(i));',
        );
        return "import {switched,aux,chunkRange} from '" + fixture + "';\n" + s;
      }
      if (id.endsWith('/contentStore.ts')) {
        const prepare = '      const report = retentionPlanReport(prepared);';
        s = replace(
          s,
          prepare,
          prepare +
            `\n      const {removePlannedLocalHistory: stage}=await import('./localRetentionStorage');
          const staged=await stage(task,baselineOwner(assertCurrent,checkCommit),prepared,binding,
            undefined,undefined,()=>retentionInventory(task));
`,
        );
        const first = s.indexOf('          expected = await removePlannedLocalHistory(');
        const last = s.indexOf("          measureLedgerWork('retentionAdapter', phase);", first);
        assert.ok(first > 0 && last > first);
        s =
          s.slice(0, first) +
          `          expected=await selectSwitch(currentTask,baselineOwner(fresh,check),staged,cut,beforeMutation);
` +
          s.slice(last);
        const pair = /values = store\.getAll\(\),(\s+)keys = store\.getAllKeys\(\);/g;
        assert.equal([...s.matchAll(pair)].length, 2);
        s = s.replace(
          pair,
          'values = store.getAll(liveRange(db!,name)),$1keys = store.getAllKeys(liveRange(db!,name));',
        );
        const keyList = 'keys = meta.getAllKeys(undefined, BASELINE_MAX_CHUNKS + 2),';
        s = replace(
          s,
          keyList,
          'extra=switched(db!)?tx.objectStore(aux).getAllKeys(chunkRange(),BASELINE_MAX_CHUNKS+2):undefined, ' +
            keyList,
        );
        s = replace(
          s,
          'metadata.metadataKeys(keys.result);',
          'metadata.metadataKeys([...keys.result,...(extra?.result??[])]);',
        );
        s = replace(
          s,
          '          result(inventory);',
          '          result(inventory); if(switched(db!)) readStagedChunks(tx,inventory,guard);',
        );
        for (const [site, name] of [
          [
            'const snapshot = await readEncryptedBaselineSnapshot(task, owner);',
            'physical chunks and authority',
          ],
          [
            'held = await openEncryptedBaselineSnapshot(task, owner, snapshot);',
            'decrypt and authenticate carrier',
          ],
        ]) {
          const [lhs, expr] = site.split('await ');
          s = replace(
            s,
            site,
            lhs +
              'await timeReopenPart(' +
              JSON.stringify(name) +
              ',()=>' +
              expr.slice(0, -1) +
              ');',
          );
        }
        const from = '                logical = await verifyCompleteLocalBaseline(';
        s = replace(
          s,
          from,
          "                logical = await timeReopenPart('persisted semantic replay',()=>verifyCompleteLocalBaseline(",
        );
        s = replace(
          s,
          '                  held.counter.v === 5,\n                );',
          '                  held.counter.v === 5,\n                ));',
        );
        if (process.env.SMALL_SWITCH_DETAIL === '1') {
          // Nested durations inside load. The authority callback in read/decrypt is
          // deliberately timed by its outer operation, avoiding double counting.
          const detailed = [
            [
              "const snapshot = await read(task, true);\n      measureLedgerWork('physicalRead', at);",
              "const snapshot = await timeReopenPart('live suffix census',()=>read(task,true));\n      measureLedgerWork('physicalRead', at);",
            ],
            [
              'let context = await crypt.baseline!(task, { ...scope }, counter);\n          const owner',
              "let context = await timeReopenPart('initial authority context',()=>crypt.baseline!(task,{...scope},counter));\n          const owner",
            ],
            [
              'baselineContext = await crypt.baseline!(task, { ...scope }, counter);\n              // One-shot',
              "baselineContext = await timeReopenPart('final authority context',()=>crypt.baseline!(task,{...scope},counter));\n              // One-shot",
            ],
            [
              'crypt.validate!(opened, task, counter, id, logical, metadata?.revision() ?? 0),',
              "timeReopenPart('validate Account ledger',()=>crypt.validate!(opened,task,counter,id,logical,metadata?.revision()??0)),",
            ],
            [
              'baselineReuse = await createBaselineReuse(task, logical, baselineContext, counter, id);',
              "baselineReuse = await timeReopenPart('build verified continuation',()=>createBaselineReuse(task,logical,baselineContext,counter,id));",
            ],
            [
              '          clearView();\n          metadata.replaced();',
              "          const at=performance.timeOrigin+performance.now(); clearView(); globalThis.smallSwitch.parts=[['invalidate predecessor view',at,performance.timeOrigin+performance.now()]];\n          metadata.replaced();",
            ],
          ];
          for (const [before, after] of detailed) s = replace(s, before, after);
        }
        const read = '          opened = await load(currentTask);';
        s = replace(
          s,
          read,
          reader === 'full'
            ? "          opened = await load(currentTask, undefined, 'full');"
            : `          try {opened=await load(currentTask,undefined,'fold');}
          catch {globalThis.smallSwitch.fullRetries++;opened=await load(currentTask,undefined,'full');}`,
        );
        const predicate = '                canReadFoldSuffix(\n';
        s = replace(s, predicate, '                recordFoldDecision(canReadFoldSuffix(\n');
        s = replace(
          s,
          '                  equalStoredRecord,\n                )',
          '                  equalStoredRecord,\n                ))',
        );
        const full = "                countLedgerWork('baselineFullReplays');";
        s = replace(
          s,
          full,
          '                if(globalThis.smallSwitch && !globalThis.smallSwitch.reopened) globalThis.smallSwitch.fullReplays++;\n' +
            full,
        );
        s = replace(
          s,
          "          measureLedgerWork('retentionReload', phase);",
          "          globalThis.smallSwitch.reopened=true;\n          measureLedgerWork('retentionReload', phase);",
        );
        // Correct the warm reader's physical bounds independently below.
        return (
          "import {selectSwitch,liveRange,recordFoldDecision,switched,aux,chunkRange,readStagedChunks,timeReopenPart} from '" +
          fixture +
          "';\n" +
          s
        );
      }
      if (process.env.SMALL_SWITCH_DETAIL === '1' && id.endsWith('/verifiedRecords.ts')) {
        const site =
          '            eraseUnretained([value, retained], [result, candidate], (kept, dropped) => {';
        s = replace(
          s,
          site,
          '            const retiring=globalThis.smallSwitch; const at=retiring && !retiring.reopened && performance.timeOrigin+performance.now();\n' +
            site,
        );
        s = replace(
          s,
          '            value = result;\n            retained = candidate;',
          "            if(at) (retiring.parts??=[]).push(['erase superseded verified buffers',at,performance.timeOrigin+performance.now()]);\n            value = result;\n            retained = candidate;",
        );
        return s;
      }
      if (process.env.SMALL_SWITCH_DETAIL === '1' && id.endsWith('/accountReceive.ts')) {
        const first = s.indexOf('      if (baseline) {\n        clearOrdinary();');
        const last = s.indexOf('        } catch (cause) {', first);
        assert.ok(first > 0 && last > first);
        let reduced = s.slice(first, last);
        for (const [site, label] of [
          ['clearOrdinary();', 'release ordinary proof'],
          ['memo.clear();', 'clear memo'],
          ['coverage.clear();', 'clear inbound coverage'],
        ]) {
          reduced = replace(
            reduced,
            site,
            'markSwitchPart(' + JSON.stringify(label) + ',()=>{' + site + '});',
          );
        }
        reduced = replace(
          reduced,
          'await verified.verify(',
          "await timeReopenPart('adopt reduced receive ledger',()=>verified.verify(",
        );
        reduced = replace(
          reduced,
          '() => task.step(() => {}),\n          );',
          '() => task.step(() => {}),\n          ));',
        );
        return (
          "import {markSwitchPart,timeReopenPart} from '" +
          fixture +
          "';\n" +
          s.slice(0, first) +
          reduced +
          s.slice(last)
        );
      }
      if (id.endsWith('/warmContent.ts')) {
        s = replace(s, 'count = store.count(),', 'count = store.count(liveRange(db,name)),');
        s = replace(
          s,
          'first = store.openKeyCursor(),',
          'first = store.openKeyCursor(liveRange(db,name)),',
        );
        s = replace(
          s,
          "last = store.openKeyCursor(undefined, 'prev');",
          "last = store.openKeyCursor(liveRange(db,name), 'prev');",
        );
        const keys = 'const keys = metadata.getAllKeys(undefined, BASELINE_MAX_CHUNKS + 2);';
        s = replace(
          s,
          keys,
          'const extra=switched(db)?tx.objectStore(aux).getAllKeys(chunkRange(),BASELINE_MAX_CHUNKS+2):undefined; ' +
            keys,
        );
        s = replace(
          s,
          'baseline.metadataKeys(keys.result)',
          'baseline.metadataKeys([...keys.result,...(extra?.result??[])])',
        );
        s = replace(
          s,
          "tx.objectStore('meta').get(baselineChunkKey(i))",
          "tx.objectStore(switched(db)?aux:'meta').get(baselineChunkKey(i))",
        );
        return "import {liveRange,switched,aux,chunkRange} from '" + fixture + "';\n" + s;
      }
      if (process.env.SMALL_SWITCH_DETAIL === '1' && id.endsWith('/windowAccountMirror.ts')) {
        const site = '        previousJournal!.dispose();';
        return replace(
          s,
          site,
          site +
            '\n        if(globalThis.heldWindows?.at(-1)) globalThis.heldWindows.at(-1).boundRevision=binding?.era.revision;',
        );
      }
      if (id.endsWith('/windowWorkspaceQueues.ts')) {
        const op = '        await controller.rebind(f.fence, opening as AccountMirrorOpening);';
        return replace(
          s,
          op,
          `        const timed=globalThis.heldWindows?.at(-1); if(timed) timed.rebindStart=performance.timeOrigin+performance.now();
` +
            op +
            `
        if(timed) timed.rebindEnd=performance.timeOrigin+performance.now();`,
        );
      }
    },
  };
}
