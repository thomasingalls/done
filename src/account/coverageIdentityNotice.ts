import { CoverageIdentityConflict } from '../crdt/localBaselineError';
import { WorkerChannelError } from '../crdt/workerChannel';

export const coverageIdentityNotice =
  'Two saved records disagree about the same edit. Keep this copy and open another device to check your writing.';

export function openingCoverageNotice(error: unknown) {
  if (
    error instanceof CoverageIdentityConflict ||
    (error instanceof WorkerChannelError && error.code === 'coverage-identity-conflict')
  )
    return coverageIdentityNotice;
  return undefined;
}
