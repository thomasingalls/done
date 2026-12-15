import { instrumentTurns, windowTurnProbe } from './card-turn-probe.mjs';
// Diagnostic builds for the generated steady-writing fixture only. No account data crosses the
// probe. Extract only its reserved synthetic markers after durable receipt, before byte erasure.
import { instrumentSendShape } from './send-shape-probe.mjs';
import { instrumentAudit } from './audit-probe.mjs';
import { instrumentReadback } from './readback-probe.mjs';
import { instrumentStatus } from './status-probe.mjs';
import { instrumentPreparation } from './preparation-probe.mjs';
import { instrumentReceiveActivity } from './receive-activity-probe.mjs';
import { instrumentPickup } from './pickup-probe.mjs';
import { defineConfig } from 'vite';
import application from '../../vite.config.ts';

const runtime = String.raw`
const labClock = () => performance.timeOrigin + performance.now();
const labChannel = new BroadcastChannel('generated-steady-writing');
function labEvent(...args) { labChannel.postMessage([labClock(), ...args]); }
function labDurable(results, fetched) {
  const at = labClock();
  for (const result of results) {
    if (result.kind !== 'received') continue;
    const ids = result.updates.flatMap(b => new TextDecoder().decode(b).match(/Timing [AB] [0-9]+/g) ?? []);
    if (ids.length) labChannel.postMessage([at, 'durable', result.position, ids, fetched]);
  }
}
`;
const turns = process.env.LAB_CARD_TURNS === '1';
const probe = () => ({
  name: 'arrival-timing',
  enforce: 'pre',
  transform(code, id) {
    const replace = (anchor, insert) => {
      if (code.split(anchor).length !== 2) throw Error('Arrival anchor drift: ' + anchor);
      code = code.replace(anchor, insert);
    };
    if (turns) {
      const hooks = instrumentTurns(id, replace);
      if (hooks) {
        code = hooks + code;
        if (id.endsWith('/src/crdt/workspaceBridge.ts')) return { code, map: null };
      }
    }
    if (process.env.LAB_SEND_SHAPES === '1') {
      const before = code;
      if (!process.env.LAB_FIXED_PROBE && process.env.LAB_AUDIT_PROBE !== '1')
        throw Error('Shape timings require the fixed or detailed audit build');
      instrumentSendShape(id, replace);
      if (
        code !== before &&
        process.env.LAB_FIXED_PROBE &&
        /\/(accountCapture|warmContent)\.ts$/.test(id)
      )
        return { code, map: null };
    }
    if (process.env.LAB_AUDIT_PROBE === '1') {
      if (process.env.LAB_READBACK_PROBE !== '1') throw Error('Audit timing needs readback mode');
      const original = code;
      instrumentAudit(id, replace);
      if (original !== code && !/\/(accountCapture|accountReceive|contentStore)\.ts$/.test(id))
        return { code, map: null };
    }
    if (process.env.LAB_READBACK_PROBE === '1') {
      if (process.env.LAB_STATUS_PROBE !== '1') throw Error('Readback timing requires status mode');
      if (instrumentReadback(id, replace)) return { code, map: null };
    }
    if (process.env.LAB_STATUS_PROBE === '1') {
      if (process.env.LAB_PICKUP !== '1' || process.env.LAB_PREPARATION !== '1')
        throw Error('Status timing needs the pickup and preparation harness');
      if (instrumentStatus(id, replace)) return { code: runtime + code, map: null };
    }
    const preparation = process.env.LAB_PREPARATION === '1';
    if (preparation && process.env.LAB_PICKUP !== '1')
      throw Error('Preparation timing requires pickup mode');
    if (
      preparation &&
      (id.endsWith('/src/crdt/accountEnvelopePreparation.ts') ||
        id.endsWith('/src/crdt/verifiedRecords.ts') ||
        (process.env.LAB_PREPARATION_DETAIL === '1' &&
          id.endsWith('/src/crdt/verificationOwnership.ts')) ||
        id.endsWith('/src/crdt/contentStore.ts'))
    ) {
      instrumentPreparation(id, replace);
      return { code, map: null };
    }
    if (process.env.LAB_RECEIVE_ACTIVITY === '1') {
      if (process.env.LAB_PICKUP !== '1') throw Error('Read activity requires pickup mode');
      if (instrumentReceiveActivity(id, replace)) return { code, map: null };
    }
    if (process.env.LAB_FIXED_PROBE && id.endsWith('/src/crdt/accountEnvelopePreparation.ts')) {
      const anchor = 'assertAdmittedEnvelope({ ...networkRoute(route), seq: number }, body);';
      // Compare only in memory on a disposable fixture. No hashes in the timing output.
      replace(
        anchor,
        anchor +
          " labEvent('batch',number,selected.map(s=>[s.hash,s.index]),body.updates.flatMap(b=>new TextDecoder().decode(b).match(/Timing [AB] [0-9]+/g)??[]));",
      );
    } else if (process.env.LAB_FIXED_PROBE && id.endsWith('/src/crdt/contentStore.ts')) {
      const observed = "countLedgerWork('loads');";
      replace(observed, observed + ' const labStart = performance.now();');
      const ended = "measureLedgerWork('loadElapsed', began);";
      replace(ended, ended + " labEvent('load', !!select, performance.now()-labStart);");
    } else if (id.endsWith('/src/crdt/accountReceive.ts')) {
      const fetch =
        'const { request, page, requests, pages, oversized, quiet } = await fetchPage(operatorToken);';
      // Each owner serializes receiveNext, including reads served from its authenticated tail.
      replace(fetch, fetch + ' labFetched = labClock();');
      for (const [spaces, group] of [
        [10, '[result]'],
        [8, 'results'],
      ]) {
        const bound =
          'committed = true;\n' +
          ' '.repeat(spaces) +
          'const saved = await state(task, owner, route);';
        replace(bound, 'labDurable(' + group + ', labFetched); ' + bound);
      }
      code = 'let labFetched;\n' + code;
    } else if (id.endsWith('/src/crdt/accountDelivery.ts')) {
      const anchor = 'const payload = encodeSubmit(context.authority().workspace, prepared.bytes);';
      replace(anchor, anchor + " labEvent('submit', prepared.position);");
    } else if (id.endsWith('/src/crdt/accountSyncDriver.ts')) {
      if (process.env.LAB_FIXED_PROBE) {
        const timer = 'return run().finally(() => measureLedgerWork(name, at));';
        replace(timer, "labEvent('operation',name); " + timer);
      }
      const end = "const position =\n          'acceptedThrough' in result";
      replace('last = name;', "last = name; labEvent('start', name, labCosts());");
      replace(end, "labEvent('end', name, result.kind, labCosts()); " + end);
      code =
        `
      function labCosts() {
        if (!globalThis.__doneLedgerMetrics) return;
        const {work, costs} = globalThis.__doneLedgerMetrics();
        return {
          ...Object.fromEntries(Object.entries(costs).map(([key,row]) => [key, row.totalMs])),
          loads: work.loads, warm:work.warmLoads,selected:work.selectedLoads,
          rowsAudited:work.warmAuditRows,compares:work.verifyCompares, prefixes:work.verifyPrefixes,
          authorityChecks: work.authorityChecks,
          prefixLinks: work.deliveryPrefixLinks,
          copiedBytes: work.recordCopyBytes,
        };
      }
      ` + code;
    } else return;
    if (process.env.LAB_PICKUP === '1') {
      if (process.env.LAB_FIXED_PROBE) throw Error('Use separate pickup and fixed probes');
      instrumentPickup(id, replace);
      if (preparation) instrumentPreparation(id, replace);
    }
    return { code: runtime + code, map: null };
  },
});
export default defineConfig(async (env) => {
  const base = await (typeof application === 'function' ? application(env) : application);
  const original = base.worker?.plugins;
  return {
    ...base,
    ...(turns ? { plugins: [...(base.plugins ?? []), windowTurnProbe()] } : {}),

    worker: {
      ...base.worker,
      plugins: () => [...(typeof original === 'function' ? original() : []), probe()],
    },
  };
});
