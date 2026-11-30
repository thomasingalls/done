// @vitest-environment node
import { expect, it } from 'vitest';
import { memberFixture } from './fixtures.mjs';
import { inspectInbound, verifyInboundLedger } from '../../src/crdt/inboundLedger';
import { retentionEvidence, eraseOriginals } from '../../src/crdt/retentionCoverage';
import { compareIdentityCoverage } from '../../src/crdt/identityCoverage';
import { replayObservations } from '../../src/crdt/replayObservations';
import { Y } from '../../src/crdt/yjs';

function text(id, value) {
  const d = new Y.Doc({ gc: false });
  try {
    d.clientID = id;
    d.getText('test').insert(0, value);
    return Y.encodeStateAsUpdate(d);
  } finally {
    d.destroy();
  }
}
it.each([
  [78, 'missing'],
  [77, 'coverage-identity-conflict'],
])('a signed second digest at one position, with Yjs client %i', async (otherId, expected) => {
  const a = await memberFixture(),
    b = await memberFixture(),
    o = replayObservations();
  try {
    await a.appendPeer(false, '', text(77, 'A'));
    const other = await b.appendPeer(false, '', text(otherId, 'B'));
    const fields = JSON.parse(new TextDecoder().decode(other.record));
    fields[7] = 'conflict';
    // The receiver writes only the authenticated event in this case. Both nested service
    // signatures, request signatures, sealed envelopes and their linkage stay intact.
    a.rows.push({
      seq: a.rows.length + 1,
      gen: 1,
      kind: 'heads',
      bytes: new TextEncoder().encode(JSON.stringify(fields)),
    });
    const c = inspectInbound(a.rows, a.ctx.route, a.ctx.inbound);
    const state = await verifyInboundLedger(
      c,
      a.rows,
      a.ctx.inbound,
      a.ctx,
      undefined,
      undefined,
      undefined,
      o.observe,
    );
    expect([...state.peers.values()].some((p) => p.conflict)).toBe(true);
    const ordinary = o.evidence(a.rows);
    expect(await compareIdentityCoverage(ordinary.saved, ordinary.originals, () => undefined)).toBe(
      'covered',
    );
    const deletion = await retentionEvidence(a.rows, c, a.ctx, () => undefined);
    try {
      expect(deletion.originals.length).toBe(2);
      expect(
        await compareIdentityCoverage(deletion.saved, deletion.originals, () => undefined),
      ).toBe(expected);
    } finally {
      eraseOriginals(deletion);
    }
  } finally {
    a.clear();
    b.clear();
    o.clear();
  }
});
