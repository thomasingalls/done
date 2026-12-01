import type { SyncLaneStatus } from '../crdt/accountSyncDriver';

const mib = (bytes: number) => `${(bytes / (1024 * 1024)).toFixed(1)} MiB`;
/** Named receive halt (phase 544) or standing condition; undefined keeps the general sentence. */
export function receiveHaltMessage(lane: SyncLaneStatus): string | undefined {
  if (lane.reason === 'history-key-unavailable')
    return 'This device cannot catch up using the current verified snapshot because it does not have the key to open it. Your writing on this device is kept.';
  if (lane.reason === 'history-waiting')
    return 'Changes from your other devices may stop arriving here until this device can finish history maintenance. A history snapshot saved on the service is checked and installs then. Your writing on this device is kept.';
  if (lane.reason === 'history-unverified')
    return 'This device could not check the current snapshot against the history it kept, so it cannot catch up with that snapshot. It can try again with a newer one. Your writing on this device is kept.';
  const d = lane.reason === 'inbound-size' ? lane.detail : undefined;
  if (d?.cause !== 'history-snapshot') return undefined;
  const needed = mib(d.needed) === mib(d.allowed) ? `just over ${mib(d.allowed)}` : mib(d.needed);
  return `Changes from your other devices are not arriving here, because a history snapshot saved on the service needs ${needed} to install and this version installs snapshots of up to ${mib(d.allowed)}. Your writing on this device is kept.`;
}
