// @vitest-environment node
import { expect, it } from 'vitest';
import { Y, hasPendingUpdates } from '../src/crdt/yjs';
import { verifyStoredInbound } from '../src/crdt/accountInbound';
import { A, entry, packet } from './account-inbound/fixtures';
import { context, eventWire, live, prior } from './account-inbound-codecs/oracle';

function text(value: string) {
  const doc = new Y.Doc({ gc: false });
  try {
    doc.clientID = 73;
    doc.getText('master').insert(0, value);
    return Y.encodeStateAsUpdate(doc).slice();
  } finally {
    doc.destroy();
  }
}
it('replaying legacy admitted signing evidence preserves AX! and leaves no edit pending', async () => {
  const first = entry({ publisher: A, updates: [text('A')] }, 1);
  const second = entry({ publisher: A, updates: [text('BX')] }, 2, first.link);
  const c = context(A);
  const prefix = prior(c, first);
  const old = new Y.Doc({ gc: false }),
    reopened = new Y.Doc({ gc: false });
  try {
    for (const e of [first, second]) Y.applyUpdate(old, e.updates[0]!);
    const start = Y.encodeStateVector(old);
    old.clientID = 94;
    old.getText('master').insert(2, '!');
    const local = Y.encodeStateAsUpdate(old, start);
    for (const [scope, e] of [
      [c, first],
      [prefix, second],
    ] as const) {
      const result = await verifyStoredInbound(scope, eventWire(e, scope), live);
      if (result.kind !== 'received') throw Error('Expected an admitted original');
      for (const original of result.updates) Y.applyUpdate(reopened, original);
    }
    Y.applyUpdate(reopened, local);
    expect(reopened.getText('master').toString()).toBe('AX!');
    expect(hasPendingUpdates(reopened)).toBe(false);
    await expect(
      verifyStoredInbound(prefix, eventWire(second, prefix, packet(second), 'conflict'), live),
    ).rejects.toMatchObject({ reason: 'record' });
  } finally {
    old.destroy();
    reopened.destroy();
  }
});
