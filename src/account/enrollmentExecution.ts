import { receiveHaltMessage } from './receiveHaltMessage';
/** UI effect boundaries only. Original native enrollment owners still verify every transition. */
import type { AccountWorkspaceOptions } from '../crdt/accountWorkspace';
import type { AccountAccess } from './accountHttp';
import type { DeviceRoster } from './deviceRoster';
import type { SyncRuntime } from '../crdt/accountSyncDriver';
import type { SetupWorkspacePort } from './setupWorkspace';
import type { AdmittedWorkspace } from '../crdt/admittedWorkspace';
import type { CeremonyBrowser } from '../crdt/ceremonyBrowser';
import { openOwnedSyncingAccountWorkspace } from '../crdt/accountReceive';
import { assertSlotPasskey } from './assertSlotPasskey';
import { authenticationResponse } from './passkeyResponse';
export interface EnrollmentWorkspaceOpened<W extends SetupWorkspacePort> {
  workspace: W;
  devices: DeviceRoster;
  sync?: SyncRuntime | undefined;
  accountId: string;
  initialJoin?: (() => Promise<import('../crdt/initialJoin').InitialJoinWait | null>) | undefined;
}
export interface EnrollmentWorkspaceExecution<W extends SetupWorkspacePort> {
  open(
    options: AccountWorkspaceOptions,
    access: AccountAccess,
    joined: boolean,
  ): Promise<EnrollmentWorkspaceOpened<W>>;
}
export type EnrollmentBrowser = Pick<CeremonyBrowser, 'authenticate' | 'assertSlot'>;
export type EnrollmentBrowserFactory = (
  signal: AbortSignal,
  guard: () => void,
) => EnrollmentBrowser;
export const pageEnrollmentWorkspace: EnrollmentWorkspaceExecution<AdmittedWorkspace> =
  Object.freeze({ open: openOwnedSyncingAccountWorkspace });
function pageBrowser(cancelled: string): EnrollmentBrowserFactory {
  return (signal, guard) => ({
    async authenticate(options, _scope) {
      const credential = (await navigator.credentials.get({
        publicKey: PublicKeyCredential.parseRequestOptionsFromJSON(
          options as PublicKeyCredentialRequestOptionsJSON,
        ),
        signal,
      })) as PublicKeyCredential | null;
      guard();
      if (!credential) throw Error(cancelled);
      return authenticationResponse(credential);
    },
    assertSlot: assertSlotPasskey(signal),
  });
}
export const createPageDeviceEnrollmentBrowser = pageBrowser('Passkey cancelled');
export const createPageMembershipEnrollmentBrowser = pageBrowser('Passkey request cancelled');

/** The native owner decides progress. Sync lane state supplies an explanation only. */
export async function joinedEditorView<W extends SetupWorkspacePort>(
  opened: EnrollmentWorkspaceOpened<W>,
  principalId: string,
  networkLogin: import('./networkLogin').NetworkLogin | undefined,
  guard: () => void,
): Promise<import('./deviceEnrollment').EnrollmentView<W>> {
  const wait = await opened.initialJoin?.();
  guard();
  if (wait) {
    const lane = opened.sync?.status.receive;
    const signIn = lane?.reason === 'sign-in-required';
    const message =
      (lane && receiveHaltMessage(lane)) ??
      (signIn
        ? 'Reconnect sync to continue.'
        : !lane || lane.phase === 'closed' || lane.phase === 'blocked'
          ? 'Receiving is stopped (' + (lane?.reason ?? 'unavailable') + ').'
          : lane.phase === 'offline'
            ? 'Connect to the network to continue.'
            : lane.reason
              ? 'Waiting to receive (' + lane.reason + ').'
              : wait.completed === wait.total
                ? 'Waiting for writing that earlier edits depend on.'
                : 'Receiving your writing…');
    return {
      kind: 'catching-up',
      message: message + ' ' + wait.completed + ' of ' + wait.total + ' changes checked.',
      ...(signIn ? { canReconnect: true } : {}),
    };
  }
  return {
    kind: 'editing',
    message: 'Your account workspace is open.',
    editor: {
      workspace: opened.workspace,
      sync: opened.sync,
      devices: opened.devices,
      actorId: principalId,
      accountId: opened.accountId,
      ...(networkLogin ? { networkLogin } : {}),
    },
  };
}
