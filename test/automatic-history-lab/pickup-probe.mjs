import { instrumentSendWork } from './delivery-work.mjs';

// Extra boundaries for disposable steady-writing Workers. Observe the existing
// decision and original fetch. Never call a gate, read storage or decode a message.
export function instrumentPickup(id, replace) {
  if (process.env.LAB_SEND_DETAIL === '1') instrumentSendWork(id, replace);
  const before = (anchor, code) => replace(anchor, code + ' ' + anchor);
  const after = (anchor, code) => replace(anchor, anchor + ' ' + code);
  if (id.endsWith('/src/crdt/accountSyncDriver.ts')) {
    after(
      'const pending = eligible();',
      `labEvent('alarm', !pending.includes('receive') ? (lanes.receive.due === undefined ? 'none' : 'held') : dueAt('receive') - clock.now());`,
    );
    // At the scheduler's choice, before it clears either deadline.
    before('active = name;', "labEvent('grant',name,due.includes('receive'));");
    before(
      'return run().finally(() => measureLedgerWork(name, at));',
      "labEvent('operation',name);",
    );
  } else if (id.endsWith('/src/crdt/accountDelivery.ts')) {
    after('const networkAt = ledgerWorkStart();', "labEvent('operation','sendNetwork');");
    after("measureLedgerWork('sendNetwork', networkAt);", "labEvent('operation','recordReply');");
  } else if (id.endsWith('/src/crdt/accountReceive.ts')) {
    after('const revision = discoveryRevision;', "labEvent('discovery');");
    before(
      "if (event !== 'content') automaticHistory?.hint();",
      "if(event==='content') labEvent('content');",
    );
    before(
      "const authority = await refreshAuthority(operatorToken ?? '').catch((cause) => {",
      "labEvent('authority');",
    );
    before('if (await receiveHistory()) {', "labEvent('history');");
    before('return receiveSweep.run(', "labEvent('sweep');");
    before(
      'const { request, page, requests, pages, oversized, quiet } = await fetchPage(operatorToken);',
      "labEvent('prepare');",
    );
    before(
      'let offset = 0;',
      "if(grouped) labEvent('selection',publisher===base.publisher.id?'self':'peer',pendingSelf,cursor,s.prefix.observedThrough-cursor,quietHit||previous?null:widths.reduce((sum,n)=>sum+n,0));",
    );
    before('const collected = await receivePages(', "labEvent('transport');");
    before('pages = collected.pages;', "labEvent('collected');");
    after('labFetched = labClock();', "labChannel.postMessage([labFetched,'page']);");
  }
}
