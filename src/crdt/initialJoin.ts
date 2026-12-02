import { Y, hasPendingUpdates } from './yjs';
import type { AccountLedgerView } from './incrementalAccountLedger';
import { inboundEntryExtent } from './inboundLedger';

export interface InitialJoinTarget {
  publisher: string;
  through: number;
}
export interface InitialJoinWait {
  completed: number;
  total: number;
}

/** Called only with the authenticated joined marker and the live owner's verified ledger.
 * Null proves the publisher reached the fixed target with dependency-complete durable writing.
 * Once proved, a later unrelated pending update must not make a completed join new again. */
export function initialJoinWait(
  view: Readonly<AccountLedgerView>,
  target: InitialJoinTarget,
): InitialJoinWait | null {
  const peer = view.inbound.peers?.get(target.publisher);
  const completed = Math.min(peer?.prefix.position ?? 0, target.through);
  const waiting = { completed, total: target.through };
  if (completed < target.through) return waiting;

  // Locate the first verified durable receipt (or checkpoint) which established the cut.
  let boundary = view.baseline && (peer?.retiredThrough ?? 0) >= target.through ? 0 : Infinity;
  for (const entry of view.census.entries) {
    if (
      entry.event.kind === 'received' &&
      entry.event.publisher === target.publisher &&
      entry.event.position + inboundEntryExtent(entry).count - 1 >= target.through
    ) {
      boundary = Math.min(boundary, entry.record.seq);
      break;
    }
  }
  for (const install of view.census.installations) {
    if (
      install.event.version === 2 &&
      install.event.checkpoint.heads.some(
        (h) => h.credentialId === target.publisher && h.position >= target.through,
      )
    )
      boundary = Math.min(boundary, install.record.seq);
  }
  if (!Number.isFinite(boundary))
    throw Error('The saved join target has no verified receipt or checkpoint.');
  const doc = new Y.Doc({ gc: false });
  try {
    let haveContent = false;
    for (const record of view.census.delivery.spool.sourceRecords) {
      if (record.kind !== 'update' && record.kind !== 'state') continue;
      if (record.seq > boundary && haveContent && !hasPendingUpdates(doc)) return null;
      Y.applyUpdate(doc, record.bytes);
      haveContent = true;
    }
    return haveContent && !hasPendingUpdates(doc) ? null : waiting;
  } finally {
    doc.destroy();
  }
}
