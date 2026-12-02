import { createDoc } from './yjs';
import { replayRecovery } from './admissionDocument';
import {
  checkWorkspaceSchema,
  workspaceSnapshot,
  type AdmittedWorkspace,
} from './admittedWorkspace';
import { createArchiveProjection } from './archiveProjection';
import { exportEntries, exportArchive } from './export';
import { CoverageIdentityConflict } from './localBaselineError';
import type { AdmissionCarrier } from './admissionQueue';
import type { WorkspaceActorIdentity } from './actors';

export function refuseIdentityWrite(): never {
  throw new CoverageIdentityConflict();
}

/** Reproduce the same ordered content and journal replay as admission. Construct no writer. */
export async function readOnlyAccountWorkspace(
  owner: Pick<AdmissionCarrier, 'loadRecovery' | 'close' | 'signal'>,
  identity: WorkspaceActorIdentity,
  deviceId: string,
): Promise<AdmittedWorkspace> {
  const recovery = await owner.loadRecovery();
  const doc = createDoc();
  let closed = false;
  const dispose = () => {
    if (closed) return;
    closed = true;
    doc.destroy();
    owner.signal.removeEventListener('abort', dispose);
  };
  const live = () => {
    if (closed || owner.signal.aborted) throw Error('Read-only workspace closed');
  };
  try {
    live();
    replayRecovery(doc, recovery);
    checkWorkspaceSchema(doc);
  } catch (error) {
    dispose();
    throw error;
  } finally {
    for (const row of [...recovery.records, ...recovery.journal]) row.bytes.fill(0);
  }
  owner.signal.addEventListener('abort', dispose, { once: true });
  const archives = createArchiveProjection();
  const status = Object.freeze({
    state: 'active' as const,
    revision: 0,
    pendingItems: 0,
    pendingBytes: 0,
    reservedBytes: 0,
    durable: true,
    pressure: null,
  });
  return Object.freeze({
    identityReadOnly: true as const,
    get status() {
      return closed ? { ...status, state: 'closed' as const } : status;
    },
    read() {
      live();
      return workspaceSnapshot(doc, identity, deviceId, archives, 0, 0);
    },
    exportEntries() {
      live();
      return exportEntries(doc, doc.getText('master').toString());
    },
    exportArchive() {
      live();
      return new Uint8Array(exportArchive(doc, doc.getText('master').toString()));
    },
    command: refuseIdentityWrite,
    text: refuseIdentityWrite,
    receive: refuseIdentityWrite,
    discardPending: refuseIdentityWrite,
    retry: refuseIdentityWrite,
    snapshot: refuseIdentityWrite,
    whenDurable: async () => {
      live();
    },
    outgoing: () => () => {},
    subscribe: () => () => {},
    onStatus(listener) {
      live();
      const stop = () => listener({ ...status, state: 'closed' });
      owner.signal.addEventListener('abort', stop, { once: true });
      return () => owner.signal.removeEventListener('abort', stop);
    },
    close() {
      dispose();
      return owner.close();
    },
  } satisfies AdmittedWorkspace);
}
