// Optional generated-account Worker transform. receiveNext has one active flight.
// Keep counts and categorical observations only. Never copy a URL, identity,
// cursor, body or proof or invoke a scheduling/verification function a second time.
export function instrumentReceiveActivity(id, replace) {
  const before = (anchor, insert) => replace(anchor, insert + '\n' + anchor);
  const marker = 'globalThis.__labReceiveActivity';
  if (id.endsWith('/src/crdt/receiveSelection.ts')) {
    before(
      'return publisher;\n    },\n    completed(',
      `
      if (${marker} && own && publisher === own.publisher) {
        ${marker}.self = own.pending ? 'pending' :
          checkedOwn?.publisher !== own.publisher ? 'first' :
          at < checkedOwn.at ? 'rollback' :
          at-checkedOwn.at >= RECEIVE_POLL_MS ? 'due' :
          at-checkedOwn.at < RECEIVE_QUIET_MS ? 'recent' : 'fresh';
      }`,
    );
    return true;
  }
  if (
    id.endsWith('/src/account/scopedTransport.ts') ||
    id.endsWith('/src/account/privateAccess.ts')
  ) {
    before(
      id.endsWith('/scopedTransport.ts')
        ? 'response = await this.#fetch(new URL(path, this.#pin.origin), {'
        : 'const response = await fetch(url, {',
      `
      if (${marker}) {
        if(path === '/account/delivery/read-v2') ${marker}.singles++;
        if(path === '/account/delivery/read-v2-batch') ${marker}.batches++;
      }`,
    );
    return true;
  }
  if (id.endsWith('/src/crdt/accountReceive.ts')) {
    before(
      'const { request, page, requests, pages, oversized, quiet } = await fetchPage(operatorToken);',
      `
      ${marker} = {
        start:labClock(), source:'none', self:null, pending:false, results:[],
        singles:0,batches:0,planned:0,returned:0,stored:0,prepared:0,decisions:0,
      };`,
    );
    before(
      'let offset = 0;',
      `
      if(grouped && ${marker}){
        ${marker}.source = publisher === base.publisher.id ? 'self' :
          quietHit ? 'quiet' : previous ? 'tail' : 'peer';
        ${marker}.pending = pendingSelf;
      }`,
    );
    before(
      'const collected = await receivePages(',
      `
      ${marker}.planned = probes.length;
      ${marker}.prepared = requests.length;`,
    );
    before('pages = collected.pages;', `${marker}.returned=collected.quietPages?.length ?? 0;`);
    const remember = 'quietOriginals.remember(probe.request, page, probe.capture)';
    replace(remember + ';', `if (${remember}) ${marker}.stored++;`);
    before(
      'receiveRepair.completed(scheduling?.repair, kind);',
      `
      if(${marker}) ${marker}.results.push([kind==='empty'?'empty':kind==='received'?'received':'other',
        kind==='received' ? positions ?? 1 : 0]);`,
    );
    before(
      'const decision = await outbound.recordResponse(position, proof);',
      `${marker}.decisions++;`,
    );
    before(
      'if (flight === work) flight = undefined;',
      `
      labEvent('receiveActivity',${marker});
      delete ${marker};`,
    );
  }
  return false;
}
