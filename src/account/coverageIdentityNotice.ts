import { CoverageIdentityConflict } from '../crdt/localBaselineError';
import { WorkerChannelError } from '../crdt/workerChannel';

export const coverageIdentityNotice =
  'Two saved records disagree about the same edit. Keep this copy and open another device to check your writing.';

export type DeviceNoticeNames = Pick<
  import('../crdt/admittedWorkspace').WorkspaceSnapshot,
  'deviceLabels' | 'deviceId' | 'deviceName'
>;
export function identityConflictNotice(
  status: import('../crdt/accountSyncDriver').IdentityConflictStatus,
  names?: DeviceNoticeNames,
) {
  if (status === true) return coverageIdentityNotice;
  if (status === 'signed-fork')
    return 'Two records for the same edit disagree. Syncing is stopped on this device. Your writing here is kept.';
  const id = status.refusedPublisher;
  const name =
    (names?.deviceId === id ? names.deviceName : names?.deviceLabels[id])?.trim() ||
    'another device';
  return (
    'Writing from ' +
    name +
    ' disagrees with an edit saved here. This device has stopped taking writing from ' +
    name +
    '. Your writing here is kept.'
  );
}

export function openingCoverageNotice(error: unknown) {
  if (
    error instanceof CoverageIdentityConflict ||
    (error instanceof WorkerChannelError && error.code === 'coverage-identity-conflict')
  )
    return coverageIdentityNotice;
  return undefined;
}
