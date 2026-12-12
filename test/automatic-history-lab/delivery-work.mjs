// Supplemental generated-account build only. Emit stage names, never bytes or identifiers.
export function instrumentSendWork(id, replace) {
  const before = (anchor, name) => replace(anchor, `labEvent('deliveryWork','${name}'); ` + anchor);
  const after = (anchor, name) => replace(anchor, anchor + ` labEvent('deliveryWork','${name}');`);
  if (id.endsWith('/src/crdt/accountDelivery.ts')) {
    before('const selected = await context.loadState(task, owner);', 'ownedLoad');
    after('const selected = await context.loadState(task, owner);', 'checkCurrent');
    before(
      'return operation(task, owner, route, selected.census, selected.state);',
      'checkPosition',
    );
    before('const chainAt = ledgerWorkStart();', 'expected');
    after("measureLedgerWork('expectedChain', chainAt);", 'decision');
    before(
      "await persist(task, owner, route, { type: 'response', position, wire: bytes });",
      'witness',
    );
    before("await persist(task, owner, route, { type: 'submission', position, wire });", 'witness');
    before('await owner.carrier.appendSpool(', 'append');
    after('beforeCommit: async (sealed) => {', 'beforeCommit');
    before('const proposalAt = ledgerWorkStart();', 'proposal');
    after("measureLedgerWork('proposalCheck', proposalAt);", 'commit');
    after(
      "await persist(task, owner, route, { type: 'response', position, wire: bytes });",
      'readback',
    );
    after("await persist(task, owner, route, { type: 'submission', position, wire });", 'readback');
  } else if (id.endsWith('/src/crdt/accountReceive.ts')) {
    const marker = 'census: verified.select(lease, (v) => v.census.delivery),';
    replace(
      marker,
      "census: (labEvent('deliveryWork','project'), verified.select(lease, (v) => v.census.delivery)),",
    );
  }
}
