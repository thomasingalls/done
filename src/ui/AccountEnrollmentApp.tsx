import { openingCoverageNotice } from '../account/coverageIdentityNotice';
import { WorkspaceUiProvider } from './workspaceUi';
import { RemoveFromDeviceButton } from './DeviceDataRemoval';
import { App } from './App';
import { useCallback, useEffect, useRef, useState } from 'react';
import { rememberedAccounts, type SetupConfig } from '../account/setupProgress';
import { createUiAccountEnrollment } from './accountEnrollmentRuntime';
import { isConnectionSlot, pendingDeviceSlot } from '../account/deviceConnectionRoutes';
import { inspectWorkerStartup, preparePendingDeviceInWorker } from './pendingDeviceWorker';
import type { WorkerEnrollmentView } from './accountEnrollmentWorker';
import { newConnectionHref } from '../account/connectionNavigation';
import type { LocalGenesisEnrollment } from '../crdt/localGenesis';
import { WorkspaceBackdrop } from './WorkspaceBackdrop';
import { parseCeremonyInvitation } from '../../account-protocol/ceremonyRelay';
import { parseMembershipInvitation } from '../../account-protocol/membershipLocator';
import type { RememberedAccount } from '../account/accountIdentity';
import { AccountIdentity } from './AccountIdentity';
import { AccountDevices } from './AccountDevices';
import { useCeremonyNavigation } from './ceremonyNavigation';
import { newRecoveryHref } from '../account/lostRecoveryRoutes';
import { enrollmentProgressMessage, type EnrollmentProgress } from '../lib/enrollmentProgress';
export function AccountEnrollmentApp({
  config,
  workspace,
  selectedSlot,
  invitation,
  begin,
  onNavigate,
}: {
  config: SetupConfig;
  workspace: string | null;
  selectedSlot: string | null;
  invitation: string | null;
  begin?: string | null;
  onNavigate: (href: string) => void;
}) {
  const [accounts, setAccounts] = useState<RememberedAccount[]>([]);
  const [accountsStatus, setAccountsStatus] = useState<'loading' | 'ready' | 'failed'>('loading');
  const [slot, setSlot] = useState(() =>
    workspace
      ? (pendingDeviceSlot(workspace) ?? '')
      : isConnectionSlot(selectedSlot)
        ? selectedSlot
        : '',
  );
  const [stage, setStage] = useState<'choose' | 'save' | 'unlock' | 'open'>(
    (workspace && pendingDeviceSlot(workspace)) || isConnectionSlot(selectedSlot)
      ? 'unlock'
      : 'choose',
  );
  const [generated, setGenerated] = useState(''),
    [code, setCode] = useState(''),
    [typed, setTyped] = useState('');
  const [invitationLink, setInvitationLink] = useState('');
  const [screen, setScreen] = useState<'editing' | 'devices'>('editing');
  const [state, setState] = useState<WorkerEnrollmentView | null>(null),
    [progress, setProgress] = useState<EnrollmentProgress | null>(null),
    [error, setError] = useState(''),
    [busy, setBusy] = useState(false);
  const owner = useRef<Awaited<ReturnType<typeof createUiAccountEnrollment>> | null>(null),
    genesis = useRef<LocalGenesisEnrollment | null>(null),
    life = useRef(new AbortController()),
    operating = useRef<Promise<void> | null>(null),
    foreground = useRef(false);
  const pendingRefresh = useRef(false),
    backgroundRefresh = useRef<(() => void) | undefined>(undefined);
  const preparation = useRef<Awaited<ReturnType<typeof preparePendingDeviceInWorker>> | null>(null);
  const ownerSubscription = useRef<() => void>(() => {});
  const navigate = useRef(onNavigate);
  navigate.current = onNavigate;
  const close = useCallback(async () => {
    life.current.abort();
    ownerSubscription.current();
    const closing = owner.current?.close();
    genesis.current?.cancel();
    genesis.current = null;
    const preparationClosing = preparation.current?.close();
    preparation.current = null;
    setGenerated('');
    setCode('');
    setTyped('');
    setState(null);
    setProgress(null);
    await operating.current;
    await closing;
    await preparationClosing;
    await owner.current?.close();
  }, []);
  const step =
    stage === 'choose'
      ? workspace
        ? 'prepare'
        : 'choose'
      : stage === 'unlock' && genesis.current
        ? 'confirm-code'
        : stage === 'open'
          ? state?.kind === 'editing'
            ? screen
            : (state?.kind ?? 'unlock')
          : stage;
  const navigation = useCeremonyNavigation({
    base: '/connect',
    step: busy || life.current.signal.aborted ? null : step,
    parent:
      stage === 'choose' && !workspace
        ? '/accounts'
        : stage !== 'open' || state?.kind === 'invite'
          ? '/connect/choose'
          : '/accounts',
    visit: (target) => {
      if (state?.kind === 'editing' && (target === 'editing' || target === 'devices')) {
        setScreen(target);
        return true;
      }
      if (busy || !genesis.current?.displayCode || !['choose', 'save', 'unlock'].includes(stage))
        return false;
      if (target === 'prepare') setStage('choose');
      else if (target === 'save') {
        setGenerated(genesis.current.displayCode);
        setStage('save');
      } else if (target === 'confirm-code') setStage('unlock');
      else return false;
      setCode('');
      return true;
    },
    close,
  });
  useEffect(() => {
    const savedSlot = workspace ? pendingDeviceSlot(workspace) : null;
    if (savedSlot)
      void inspectWorkerStartup(savedSlot, life.current.signal)
        .then((s) => {
          if (life.current.signal.aborted) return;
          if (s.kind === 'fresh') setStage('choose');
        })
        .catch(() => {
          if (!life.current.signal.aborted) setError('Saved enrollment could not be inspected.');
        });
    if (!workspace)
      void rememberedAccounts(config.pin)
        .then((values) => {
          if (life.current.signal.aborted) return;
          setAccounts(values.filter((a) => a.connected));
          setAccountsStatus('ready');
        })
        .catch(() => {
          if (!life.current.signal.aborted) setAccountsStatus('failed');
        });
    const retire = () => {
      void close();
    };
    const restore = (event: PageTransitionEvent) => {
      if (event.persisted) void close().then(() => navigate.current('/accounts'));
    };
    window.addEventListener('pagehide', retire);
    window.addEventListener('pageshow', restore);
    return () => {
      window.removeEventListener('pagehide', retire);
      window.removeEventListener('pageshow', restore);
      retire();
    };
  }, [config, workspace, close]);
  const publish = useCallback((next: WorkerEnrollmentView) => {
    if (life.current.signal.aborted) return;
    if (next.kind === 'locked') setStage('unlock');
    setState((previous) =>
      previous?.kind === next.kind &&
      previous.message === next.message &&
      previous.link === next.link &&
      previous.code === next.code &&
      previous.canCancel === next.canCancel &&
      previous.canOpenWriting === next.canOpenWriting &&
      previous.canReconnect === next.canReconnect &&
      previous.editor === next.editor
        ? previous
        : next,
    );
  }, []);
  const publishProgress = useCallback((next: EnrollmentProgress | null) => {
    if (!life.current.signal.aborted) setProgress(next);
  }, []);
  const run = useCallback(async (action: () => Promise<void>, background = false) => {
    if (life.current.signal.aborted) return;
    if (foreground.current || (background && operating.current)) {
      if (background) pendingRefresh.current = true;
      return;
    }
    const previous = operating.current;
    if (!background) {
      foreground.current = true;
      setBusy(true);
    }
    // A user action waits for the poll already in flight. Further polls/clicks cannot
    // overtake it, and the owner still rechecks authority before taking that action.
    const task = (async () => {
      if (previous) await previous;
      if (life.current.signal.aborted) return;
      if (!background) setError('');
      try {
        await action();
      } catch (cause) {
        pendingRefresh.current = false;
        backgroundRefresh.current = undefined;
        if (!life.current.signal.aborted)
          setError(
            openingCoverageNotice(cause) ??
              (cause instanceof Error
                ? cause.message
                : 'This step did not complete. Resume with your saved code.'),
          );
      }
    })();
    operating.current = task;
    try {
      await task;
    } finally {
      if (operating.current === task) operating.current = null;
      if (!background) {
        foreground.current = false;
        if (!life.current.signal.aborted) setBusy(false);
      }
      if (pendingRefresh.current && !operating.current && !foreground.current) {
        pendingRefresh.current = false;
        queueMicrotask(() => backgroundRefresh.current?.());
      }
    }
  }, []);
  const refresh = useCallback(
    (background = false) =>
      run(async () => {
        if (owner.current) publish(await owner.current.refresh());
      }, background),
    [publish, run],
  );
  const stateKind = state?.kind;
  const retryPending = state?.retryPending === true;
  // The sync owner already receives and retries. Refresh only its local verified progress.
  useEffect(() => {
    if (stateKind !== 'catching-up' || error) return;
    const timer = setInterval(() => void refresh(true), 2000);
    return () => clearInterval(timer);
  }, [stateKind, error, refresh]);
  useEffect(() => {
    if (
      error ||
      !stateKind ||
      !['invite', 'waiting', 'display', 'compare', 'approved'].includes(stateKind)
    )
      return;
    let healthy = false;
    let timer: ReturnType<typeof setTimeout>;
    const wake = () => {
      void refresh(true);
    };
    const poll = () => {
      clearTimeout(timer);
      timer = setTimeout(
        () => {
          wake();
          poll();
        },
        healthy && !retryPending ? 60000 + Math.random() * 5000 : 2500,
      );
    };
    backgroundRefresh.current = wake;
    const notifications =
      config.networkSessions && owner.current
        ? owner.current.startNotifications({
            signal: life.current.signal,
            wake,
            health: (connected) => {
              healthy = connected;
              poll();
            },
          })
        : undefined;
    poll();
    return () => {
      notifications?.close();
      clearTimeout(timer);
      backgroundRefresh.current = undefined;
      pendingRefresh.current = false;
    };
  }, [config.networkSessions, error, stateKind, retryPending, refresh]);
  useEffect(() => {
    if (!state?.editor) return;
    return state.editor.workspace.onStatus((status) => {
      // Explicit navigation has already chosen its destination. Closing the old owner must
      // not race that route with this fallback for an unexpected storage closure.
      if (life.current.signal.aborted) return;
      if (
        ['active', 'blocked'].includes(status.state) &&
        status.pressure?.code !== 'repair-required'
      )
        return;
      void close().then(() => navigate.current('/accounts'));
    });
  }, [state?.editor, close]);
  if (navigation.leaving)
    return <p role="status">{navigation.error || 'Closing and finishing storage operations…'}</p>;
  if (state?.kind === 'editing' && state.editor && owner.current)
    return (
      <WorkspaceUiProvider
        slotId={slot}
        workspace={state.editor.workspace}
        sync={state.editor.sync}
        actorId={state.editor.actorId}
        devices={state.editor.devices}
        onShowDevices={() => setScreen('devices')}
        accountWorkspace
        accountId={state.editor.accountId}
        {...(state.editor.networkLogin ? { networkLogin: state.editor.networkLogin } : {})}
        registerEditor={owner.current.registerEditor}
        onLock={() => {
          void close().then(() => onNavigate('/accounts'));
        }}
        onSwitchAccount={() => {
          void close().then(() => onNavigate('/accounts'));
        }}
      >
        {screen === 'devices' ? (
          <AccountDevices
            continuationAvailable={config.membershipContinuation === true}
            onBack={() => (navigation.enabled ? navigation.back() : setScreen('editing'))}
            onConnect={() => {
              void close().then(() => onNavigate(newConnectionHref(slot)));
            }}
          />
        ) : (
          <App />
        )}
      </WorkspaceUiProvider>
    );
  return (
    <main
      className="local-startup workspace-gate account-setup"
      data-enrollment-state={state?.kind ?? stage}
    >
      <WorkspaceBackdrop />
      <section className="local-startup-panel workspace-gate-panel setup-panel enrollment-panel">
        <p className="setup-eyebrow">done</p>
        <button className="local-secondary" onClick={navigation.back}>
          Back
        </button>
        <h1>{workspace ? 'Connect this device' : 'Connect devices'}</h1>
        <p>
          Connect devices, approve content access, and open your writing. Existing writing on either
          device is kept.
        </p>
        {stage === 'choose' &&
          (workspace ? (
            <button
              disabled={busy}
              onClick={() => {
                void run(async () => {
                  if (genesis.current?.displayCode) {
                    setGenerated(genesis.current.displayCode);
                    setStage('save');
                    return;
                  }
                  const next = await preparePendingDeviceInWorker(workspace, life.current.signal);
                  if (life.current.signal.aborted) {
                    next.enrollment.cancel();
                    await next.close();
                    return;
                  }
                  setSlot(next.slot);
                  preparation.current = next;
                  genesis.current = next.enrollment;
                  setGenerated(next.enrollment.displayCode!);
                  setStage('save');
                });
              }}
            >
              Prepare this device
            </button>
          ) : (
            <>
              {config.networkSessions && (
                <section className="account-choice-section">
                  <button className="setup-primary" onClick={() => onNavigate(newRecoveryHref())}>
                    Recover with a saved recovery code
                  </button>
                  <p className="setup-note">
                    Use your existing account passkey and recovery code if you no longer have a
                    connected device.
                  </p>
                </section>
              )}
              <h2>Use an invitation</h2>
              <p>
                On the device with the account you want to use, open Use another account and invite
                this device. Paste its invitation link here, or open the link directly.
              </p>
              <form
                className="local-form"
                onSubmit={(event) => {
                  event.preventDefault();
                  setError('');
                  try {
                    if (invitationLink.length > 4096) throw Error('Invalid invitation');
                    const url = new URL(invitationLink.trim());
                    if (
                      url.origin !== location.origin ||
                      url.pathname !== '/private/account-enrollment.html' ||
                      url.username ||
                      url.password
                    )
                      throw Error('Invalid invitation');
                    const encoded = url.searchParams.get('invitation') ?? '';
                    const raw = JSON.parse(atob(encoded));
                    const invitation =
                      raw?.v === 2 ? parseMembershipInvitation(raw) : parseCeremonyInvitation(raw);
                    if (url.searchParams.get('workspace') !== invitation.workspaceId)
                      throw Error('Invalid invitation');
                    const query = new URLSearchParams({
                      workspace: invitation.workspaceId,
                      invitation: encoded,
                    });
                    onNavigate('/connect/prepare?' + query);
                  } catch {
                    setError('Paste the complete device invitation link from your other device.');
                  }
                }}
              >
                <label htmlFor="received-invitation">Invitation from your other device</label>
                <input
                  id="received-invitation"
                  value={invitationLink}
                  onChange={(event) => setInvitationLink(event.target.value)}
                  autoComplete="off"
                  spellCheck={false}
                  maxLength={4096}
                  required
                />
                <button>Connect this device</button>
              </form>
              <h2>Invite another device</h2>
              <p>
                Create an invitation from a connected account below. Enter its unlock code to get a
                link, or resume an invitation already in progress.
              </p>
              {accountsStatus === 'loading' && <p role="status">Loading connected accounts…</p>}
              {accountsStatus === 'failed' && (
                <p role="alert">Saved accounts could not be read. Reload this page to try again.</p>
              )}
              {accounts.map((a) => (
                <div className="account-invitation" key={a.slotId}>
                  <button
                    className="setup-primary"
                    onClick={() => {
                      onNavigate('/connect/unlock?slot=' + a.slotId);
                    }}
                  >
                    Create invitation for {a.name ?? 'saved account'}
                  </button>
                  {a.id && <AccountIdentity id={a.id} />}
                </div>
              ))}
              {accountsStatus === 'ready' && !accounts.length && (
                <>
                  <p>
                    No connected account is saved in this browser yet. A local-only workspace needs
                    account setup before it can invite a device: open that workspace, choose{' '}
                    <strong>Connect this workspace</strong>, and finish the passkey and
                    recovery-code steps. You can also create a new account.
                  </p>
                  <p>
                    <a
                      href="/accounts"
                      onClick={(event) => {
                        event.preventDefault();
                        onNavigate('/accounts');
                      }}
                    >
                      Open your workspace or set up an account
                    </a>
                  </p>
                </>
              )}
            </>
          ))}
        {stage === 'save' && (
          <>
            <h2>Save this device’s lock code</h2>
            <p>
              Save this code in a separate password-manager entry named for this device, such as
              “done — phone”. Keep your other device’s code; do not overwrite it. Both devices use
              the same account, but have different unlock codes.
            </p>
            <p>Keep this code to unlock this device again. The comparison code is temporary.</p>
            <pre className="local-generated-code" aria-label="Generated unlock code">
              {generated}
            </pre>
            <button
              onClick={() => {
                setStage('unlock');
              }}
            >
              I saved my unlock code
            </button>
          </>
        )}
        {stage === 'unlock' && (
          <>
            <form
              className="local-form"
              onSubmit={(event) => {
                event.preventDefault();
                const entered = code;
                setCode('');
                void run(async () => {
                  if (genesis.current) {
                    await genesis.current.confirm(entered);
                    genesis.current = null;
                    await preparation.current?.close();
                    preparation.current = null;
                    setGenerated('');
                  }
                  ownerSubscription.current();
                  await owner.current?.close();
                  owner.current = await createUiAccountEnrollment(
                    config,
                    slot,
                    entered,
                    {
                      role: workspace ? 'new' : 'existing',
                      ...(workspace ? { workspaceId: workspace } : {}),
                      ...(workspace && invitation
                        ? { invitation: JSON.parse(atob(invitation)) }
                        : {}),
                      ...(begin !== undefined && begin !== null ? { begin } : {}),
                    },
                    life.current.signal,
                    publishProgress,
                  );
                  const active = owner.current;
                  ownerSubscription.current = active.subscribe(() => publish(active.getSnapshot()));
                  const next = await active.refresh();
                  publish(next);
                  if (!life.current.signal.aborted)
                    setStage(next.kind === 'locked' || active.requiresUnlock ? 'unlock' : 'open');
                });
              }}
            >
              <label htmlFor="device-code">Unlock code</label>
              <input
                id="device-code"
                type="password"
                value={code}
                onChange={(e) => setCode(e.target.value)}
                autoComplete="off"
                required
              />
              <button disabled={busy}>
                {workspace ? 'Unlock enrollment' : 'Unlock and get invitation'}
              </button>
            </form>
            <RemoveFromDeviceButton slotId={slot} />
          </>
        )}
        {stage === 'open' && state && (
          <>
            <h2>
              {state.kind === 'catching-up'
                ? 'Loading your writing'
                : ['approved', 'certified'].includes(state.kind)
                  ? 'Device approved'
                  : state.kind === 'mismatch'
                    ? 'Codes did not match'
                    : state.kind === 'display'
                      ? 'Your comparison code'
                      : state.kind === 'compare'
                        ? 'Compare the devices'
                        : state.kind === 'invite'
                          ? 'Invite your other device'
                          : state.kind === 'enroll'
                            ? 'Verify your account'
                            : state.kind === 'reconnect'
                              ? 'Reconnect sync'
                              : state.kind === 'waiting'
                                ? 'Waiting for the other device'
                                : 'Attempt stopped'}
            </h2>
            <p role="status">{state.message}</p>
            {state.kind === 'certified' && state.canOpenWriting !== false && (
              <button
                disabled={busy}
                onClick={() => {
                  void run(async () => publish(await owner.current!.openWriting()));
                }}
              >
                {workspace ? 'Open your writing' : 'Make writing available'}
              </button>
            )}
            {state.link && (
              <>
                <label htmlFor="invitation">Device invitation link</label>
                <input id="invitation" readOnly value={state.link} />
                <button
                  onClick={() => {
                    void navigator.clipboard.writeText(state.link!);
                  }}
                >
                  Copy link
                </button>
              </>
            )}
            {(state.kind === 'reconnect' || state.canReconnect) && (
              <button
                disabled={busy}
                onClick={() => {
                  void run(async () => publish(await owner.current!.reconnect()));
                }}
              >
                Reconnect sync
              </button>
            )}
            {state.kind === 'enroll' && (
              <button
                disabled={busy}
                onClick={() => {
                  void run(async () => publish(await owner.current!.enroll()));
                }}
              >
                Use account passkey
              </button>
            )}
            {state.code && (
              <pre className="local-generated-code" aria-label="Comparison code">
                {state.code}
              </pre>
            )}
            {state.kind === 'compare' && (
              <form
                className="local-form"
                onSubmit={(event) => {
                  event.preventDefault();
                  const input = typed;
                  setTyped('');
                  void run(async () => publish(await owner.current!.compare(input)));
                }}
              >
                <label htmlFor="comparison">Code on the new device</label>
                <input
                  id="comparison"
                  value={typed}
                  onChange={(e) => setTyped(e.target.value)}
                  autoComplete="off"
                  spellCheck={false}
                  maxLength={64}
                  required
                />
                <button disabled={busy}>Compare and approve</button>
              </form>
            )}
            {![
              'certified',
              'catching-up',
              'mismatch',
              'expired',
              'restart-required',
              'cancelled',
            ].includes(state.kind) && (
              <>
                <button
                  disabled={busy}
                  onClick={() => {
                    void refresh();
                  }}
                >
                  Check again
                </button>
              </>
            )}
            {(state.canCancel === true ||
              (state.canCancel !== false && ['compare', 'display'].includes(state.kind))) && (
              <button
                disabled={busy}
                onClick={() => {
                  void run(async () => publish(await owner.current!.cancel()));
                }}
              >
                Cancel connection
              </button>
            )}
          </>
        )}
        {progress ? (
          <div className="enrollment-progress" role="status">
            <p>{enrollmentProgressMessage(progress)}</p>
            <progress
              aria-label="Current connection step"
              {...((progress.stage === 'sources' || progress.stage === 'history') &&
              progress.total !== null &&
              progress.total > 0
                ? { max: progress.total, value: progress.completed }
                : {})}
            />
            <p className="setup-note">Keep both devices open until the connection finishes.</p>
          </div>
        ) : (
          busy && <p role="status">Saving and checking this step…</p>
        )}
        {error && <p role="alert">{error}</p>}
        <p>
          <a
            href="/accounts"
            onClick={(event) => {
              event.preventDefault();
              onNavigate('/accounts');
            }}
          >
            Close and return to accounts
          </a>
        </p>
      </section>
    </main>
  );
}
