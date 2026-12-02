import { expect, it } from 'vitest';
import { Y } from '../src/crdt/yjs';
import { initialJoinWait } from '../src/crdt/initialJoin';
import type { AccountLedgerView } from '../src/crdt/incrementalAccountLedger';
import { emptyInbound } from '../src/crdt/inboundLedger';

const target = { publisher: 'origin', through: 68 };
function ledger(position: number, receipt: number, updates: { seq: number; bytes: Uint8Array }[]) {
  // Project only fields consumed by the check, as on the verified owner's select path.
  const inbound = emptyInbound({ position: 200, observedThrough: 400, link: 'self' });
  inbound.peers = new Map([
    ['origin', emptyInbound({ position, observedThrough: 300, link: 'peer' })],
    ['other', emptyInbound({ position: 300, observedThrough: 300, link: 'other' })],
  ]);
  return {
    inbound,
    census: {
      delivery: { spool: { sourceRecords: updates.map((row) => ({ ...row, kind: 'update' })) } },
      entries: [
        {
          record: { seq: 5 },
          event: { kind: 'received', publisher: 'origin', position: receipt },
          extent: { firstEntry: 0, entryCount: 3 },
        },
      ],
      installations: [],
    },
  } as unknown as AccountLedgerView;
}
function edits() {
  const doc = new Y.Doc({ gc: false }),
    updates: Uint8Array[] = [];
  try {
    doc.on('update', (u: Uint8Array) => updates.push(u));
    doc.getText('test').insert(0, 'first');
    doc.getText('test').insert(5, ' second');
    return { first: updates[0]!, second: updates[1]! };
  } finally {
    doc.destroy();
  }
}
it('counts only the verified original publisher, ignoring advertised heads and all other streams', () => {
  expect(initialJoinWait(ledger(36, 34, []), target)).toEqual({ completed: 36, total: 68 });
});
it('requires a receipt or a verified checkpoint reaching the startup target', () => {
  const { first } = edits(),
    v = ledger(68, 65, [{ seq: 4, bytes: first }]);
  expect(() => initialJoinWait(v, target)).toThrow('no verified receipt');
  v.census.entries[0]!.event.position = 66;
  expect(initialJoinWait(v, target)).toBeNull();
});
it('waits for a missing dependency but preserves an already-complete first open across later pending edits', () => {
  const { first, second } = edits();
  const waiting = ledger(68, 66, [{ seq: 4, bytes: second }]);
  expect(initialJoinWait(waiting, target)).toEqual({ completed: 68, total: 68 });
  expect(
    initialJoinWait(
      ledger(68, 66, [
        { seq: 4, bytes: second },
        { seq: 6, bytes: first },
      ]),
      target,
    ),
  ).toBeNull();
  const unrelated = edits().second;
  expect(
    initialJoinWait(
      ledger(68, 66, [
        { seq: 4, bytes: first },
        { seq: 6, bytes: unrelated },
      ]),
      target,
    ),
  ).toBeNull();
});
it('accepts a dominating receive-cut installation or a retained baseline, never an additive install alone', () => {
  const v = ledger(70, 53, [{ seq: 1, bytes: edits().first }]);
  v.census.installations.push({
    record: { seq: 8 },
    event: { version: 1, checkpoint: { heads: [{ credentialId: 'origin', position: 70 }] } },
  } as (typeof v.census.installations)[number]);
  expect(() => initialJoinWait(v, target)).toThrow('no verified receipt');
  v.census.installations[0]!.event.version = 2;
  expect(initialJoinWait(v, target)).toBeNull();
  v.census.installations = [];
  v.inbound.peers!.get('origin')!.retiredThrough = 70;
  v.baseline = {} as NonNullable<AccountLedgerView['baseline']>;
  expect(initialJoinWait(v, target)).toBeNull();
});
