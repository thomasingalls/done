import type { HistoryMaintenanceStatus } from './historyMaintenance';

/** Applies only to the producer's own saved attempt. A size refusal for a saved attempt comes
 * from Resume; the size of a peer's pending snapshot says nothing about our saved one. */
export function automaticDiscardEligible(status: HistoryMaintenanceStatus): boolean {
  const { saved, pending, tooLarge } = status;
  return (
    saved === 'blocked' ||
    saved === 'superseded' ||
    saved === 'stale' ||
    tooLarge?.snapshot === 'saved' ||
    (saved === 'waiting' && (pending === 'stale' || tooLarge?.snapshot === 'pending'))
  );
}
