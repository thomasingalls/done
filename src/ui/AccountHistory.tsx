import { useRef, useState, useSyncExternalStore } from 'react';
import type { DeviceRoster } from '../account/deviceRoster';
import type {
  HistoryMaintenanceCommand,
  HistoryMaintenanceStatus,
  HistoryPositions,
  HistoryReplayRefused,
  HistorySnapshotSize,
  HistorySnapshotTooLarge,
} from '../account/historyMaintenance';
import {
  estimateHistoryCommand,
  HISTORY_LONG_MS,
  type HistoryCommandActivity,
  type HistoryCommandFacts,
  type HistoryCommandView,
} from '../crdt/historyCommandProgress';
import type { AutomaticHistoryRuntime } from '../account/automaticHistoryMaintenance';
import { HISTORY_FAILURE_MESSAGES, historyFailureMessage } from './historyFailureMessages';
import {
  aboutTime,
  capital,
  ESTIMATING_TIME_LEFT,
  useDisplayClock,
} from './LocalHistoryMaintenance';

const mib = (bytes: number) => `${(bytes / (1024 * 1024)).toFixed(1)} MiB`;
const count = (n: number) => n.toLocaleString('en-US');
const UNCHANGED = 'Your writing is unchanged.';
/** Plain sentence for a snapshot devices running this version cannot install (phase 544). */
export function historyTooLargeMessage(t: HistorySnapshotTooLarge, canDiscard: boolean) {
  const needed = mib(t.needed) === mib(t.allowed) ? `just over ${mib(t.allowed)}` : mib(t.needed);
  const sizes = `${needed}; this version installs snapshots of up to ${mib(t.allowed)}`;
  const unchanged = UNCHANGED;
  switch (t.snapshot) {
    case 'new':
      return `This workspace is too large for a history snapshot. Installing one on your other devices would take ${needed}, and this version installs snapshots of up to ${mib(t.allowed)}. Nothing was saved or sent. ${unchanged}`;
    case 'saved':
      return `The saved snapshot is too large for your other devices to install (${sizes}), so it was not sent. Discard it. ${unchanged}`;
    case 'pending':
      return `The snapshot waiting for verification is too large for devices to install (${sizes}), so it was not verified. ${canDiscard ? 'Discard it.' : 'It can be discarded from the device that made it.'} ${unchanged}`;
    case 'latest':
      return `The latest verified snapshot is too large for devices to install (${sizes}). Covered service history cannot be removed while it is the latest snapshot. ${unchanged}`;
  }
}

/** What discarding does and does not affect, shown wherever Discard is offered (phase 547). */
export const HISTORY_DISCARD_EFFECT =
  'Discarding removes only this unfinished snapshot. Your writing, verified snapshots and other devices’ snapshots are not affected.';
export const HISTORY_RACED_MESSAGE = `Another device made a snapshot while this one was being prepared, so this one was not saved or sent. ${UNCHANGED}`;

/** Positions accepted since the latest verified snapshot, against the replay bound (phase 547).
 * Phase 579: while a snapshot is waiting for verification (`waiting`), past three quarters of the
 * bound it says what verifying that snapshot does to the count, and nothing that would read as
 * "make another one". */
export function historyPositionsMessage(p: HistoryPositions, verified: boolean, waiting = false) {
  const accepted = `The service has accepted ${count(p.since)} positions (uploads from your devices) ${verified ? 'since the last verified snapshot' : 'since this account began'}`;
  if (p.allowed === undefined) return `${accepted}.`;
  if (waiting && p.since * 4 > p.allowed * 3)
    return p.since > p.allowed
      ? `${accepted}, more than the ${count(p.allowed)} a new snapshot can cover. ${WAITING_COUNT}`
      : `${accepted}. A snapshot can cover at most ${count(p.allowed)}. ${WAITING_COUNT}`;
  if (p.since > p.allowed)
    return `${accepted}, more than the ${count(p.allowed)} a snapshot can cover. No snapshot can be made, so older service history cannot be removed. ${UNCHANGED}`;
  // Past three quarters of the bound.
  if (p.since * 4 > p.allowed * 3)
    return `${accepted}. A snapshot can cover at most ${count(p.allowed)}, so make one soon: past that, no snapshot can be made and older service history can never be removed.`;
  return `${accepted}.`;
}

/** The latest verified snapshot's install size against what this version installs, while it is
 * within that limit (phase 566). One too large keeps its refusal sentence instead. */
export function historySnapshotSizeMessage(s: HistorySnapshotSize) {
  // Sizes that round alike still read as within the limit; a tiny one never reads as nothing.
  const needed =
    s.needed === s.allowed
      ? `exactly ${mib(s.allowed)}`
      : mib(s.needed) === mib(s.allowed)
        ? `just under ${mib(s.allowed)}`
        : mib(s.needed) === mib(0)
          ? 'less than 0.1 MiB'
          : mib(s.needed);
  const size = `The latest verified snapshot needs ${needed} to install on a device; this version installs snapshots of up to ${mib(s.allowed)}.`;
  // Past three quarters of the limit, as for positions; only what would happen, nothing to do.
  return s.needed * 4 > s.allowed * 3
    ? `${size} Past that size, no new snapshot could be made, so older service history could not be removed. Your writing would not be affected.`
    : size;
}

/** A snapshot this device would have to replay past the bound to make or verify (phase 547). */
export function historyReplayMessage(r: HistoryReplayRefused, canDiscard: boolean) {
  const limit = `a snapshot can replay at most ${count(r.allowed)}`;
  return r.snapshot === 'new'
    ? `Making a snapshot on this device would replay ${count(r.needed)} positions, and ${limit}. Nothing was saved or sent. ${UNCHANGED}`
    : `Verifying this snapshot on this device would replay ${count(r.needed)} positions, and ${limit}, so it was not verified. ${canDiscard ? 'Discard it.' : 'It can be discarded from the device that made it.'} ${UNCHANGED}`;
}

/** This device's own saved snapshot that no device has admitted (phase 547). One waiting for
 * verification keeps the earlier sentences: resuming it admits it on a single-device account. */
const savedMessages = {
  sendable:
    'This device has a saved snapshot that is not on the service. Resume to send it, or discard it.',
  blocked:
    'This device has a saved snapshot it cannot send, because another device’s snapshot is waiting for verification. Discard it here, then verify the other snapshot.',
  superseded:
    'This device has a saved snapshot that can no longer be sent, because the service has verified another snapshot since it was made. Discard it.',
  stale:
    'This device has a saved snapshot that can no longer be sent, because the account changed after it was made. Discard it.',
} as const;
const CANCELLING = `A snapshot discarded on this device still has to be cancelled on the service. Finish discarding. ${UNCHANGED}`;
const CANCEL_LATER =
  'A snapshot discarded on this device will be cancelled on the service once the other device’s snapshot is verified or discarded.';
/** Phase 579: a snapshot waiting for another device. How to verify it there, and what it does not
 * do until then (HIST-SECOND-DEVICE-NOTICE). Awaiting the operator. */
const WAITING_HOW =
  'On that device, choose History maintenance under Data in the menu, then Check history, then Verify history snapshot.';
const WAITING_UNTIL =
  'Until it is verified, no device installs it, and it does not count toward the two verified snapshots that removing older history needs.';
const WAITING_COUNT =
  'Once the waiting snapshot is verified, only uploads after it count toward that.';
/** Right after Create or Resume on an account with more than one device. The first two sentences
 * are the earlier ones, which browser specs read. */
export const HISTORY_WAITING_MESSAGE = `Snapshot saved. Verify it from another approved device. ${WAITING_HOW} ${WAITING_UNTIL}`;
/** After Check history on the device that made it: this device's saved snapshot is the one waiting
 * on the service. On a sole device, resuming verifies it here; on any other, it re-sends it. */
export const HISTORY_SAVED_WAITING_MESSAGE = `This device’s snapshot is on the service, waiting for verification. Verify it from another approved device. ${WAITING_HOW} If this is the account’s only device, choose Resume history snapshot to verify it here. ${WAITING_UNTIL}`;

function pendingMessage(status: HistoryMaintenanceStatus) {
  return status.pruned
    ? 'Covered service history removed. Two verified snapshots and their remaining updates are kept.'
    : status.pending === 'none'
      ? status.sequence
        ? `Verified snapshot ${status.sequence} is saved.`
        : 'No verified history snapshot yet.'
      : status.pending === 'waiting'
        ? HISTORY_WAITING_MESSAGE
        : status.pending === 'verify'
          ? 'A snapshot is ready for this device to verify.'
          : status.pending === 'stale'
            ? 'The account changed. Discard this unfinished snapshot before preparing another.'
            : status.saved === 'waiting'
              ? HISTORY_SAVED_WAITING_MESSAGE
              : 'Saved snapshot progress is ready to resume.';
}

/** Everything the view says about one status, in reading order. */
export function historyStatusMessage(status: HistoryMaintenanceStatus) {
  const parts: string[] = [];
  if (status.raced) parts.push(HISTORY_RACED_MESSAGE);
  const saved = status.saved;
  if (status.tooLarge) parts.push(historyTooLargeMessage(status.tooLarge, status.canDiscard));
  else if (status.replay) parts.push(historyReplayMessage(status.replay, status.canDiscard));
  else if (saved && saved !== 'cancelling' && saved !== 'waiting') parts.push(savedMessages[saved]);
  else if (saved === 'cancelling' && status.canDiscard) parts.push(CANCELLING);
  else {
    parts.push(pendingMessage(status));
    if (saved === 'cancelling') parts.push(CANCEL_LATER);
  }
  if (status.canDiscard && saved !== 'cancelling') parts.push(HISTORY_DISCARD_EFFECT);
  if (status.positions && !status.replay)
    parts.push(
      historyPositionsMessage(
        status.positions,
        status.sequence > 0,
        // Phase 579: a snapshot of this device's is waiting for verification.
        status.pending === 'waiting' || (status.pending === 'resume' && saved === 'waiting'),
      ),
    );
  // Never beside a refusal of a snapshot too large to install (phase 566).
  if (status.latestSize && !status.tooLarge)
    parts.push(historySnapshotSizeMessage(status.latestSize));
  return parts.join(' ');
}

/** A saved snapshot of this device's own that resuming cannot send. */
const noResume = new Set(['blocked', 'superseded', 'stale', 'cancelling']);

/** Phase 579: what each step of a history command is called. Awaiting the operator. */
const HISTORY_STEP_NAMES: Record<HistoryCommandActivity, string> = {
  check: 'checking history on the service',
  prepare: 'reading uploads to make a snapshot',
  send: 'saving and sending the snapshot',
  verify: 'reading uploads to verify the snapshot',
  record: 'saving and sending the verification',
  'send-saved': 'sending the saved snapshot',
  discard: 'discarding the unfinished snapshot',
  prune: 'removing covered history from the service',
};
/** Shown beside the estimate while most of the measured time went to waiting for the session's
 * allowance: true whenever it shows, since that wait is how a history command stays within what
 * the service allows and leaves sync its share (phase 578). */
export const HISTORY_SLOWED_MESSAGE =
  'Going slower to stay within the service’s limits and leave room for syncing.';
const timeWords = (milliseconds: number) =>
  milliseconds >= HISTORY_LONG_MS ? 'more than an hour' : aboutTime(milliseconds);
/** Phase 579: the sentences for a running history command, from facts it measured, at `now`. */
export function historyCommandMessages(facts: HistoryCommandFacts, now: number) {
  const e = estimateHistoryCommand(facts, now);
  const name = HISTORY_STEP_NAMES[e.activity];
  const headline =
    e.step !== undefined && e.steps > 1
      ? `Step ${e.step} of ${e.steps}: ${name}.`
      : `${capital(name)}.`;
  const checked =
    e.total !== undefined && e.checked !== undefined
      ? `${count(e.checked)} of ${count(e.total)} uploads checked. `
      : '';
  const step = e.stepLeft === undefined ? undefined : timeWords(e.stepLeft),
    all = e.allLeft === undefined ? undefined : timeWords(e.allLeft);
  const time =
    step === undefined
      ? ESTIMATING_TIME_LEFT
      : e.last || all === step
        ? `At the current pace, ${step} left.`
        : all === undefined
          ? `At the current pace, ${step} left in this step; estimating the rest…`
          : `At the current pace, ${step} left in this step and ${all} in all.`;
  return {
    headline,
    detail: checked + time,
    ...(e.slowed ? { slowed: HISTORY_SLOWED_MESSAGE } : {}),
    ...(e.total !== undefined && e.checked !== undefined && e.total > 0
      ? { uploads: { value: e.checked, max: e.total } }
      : {}),
  };
}
const noFacts = () => () => {};
const absentFacts = () => undefined;
/** The page's own command: the facts of a command of the kind it asked for that began once it
 * asked (wall clock, shared with the Worker). The facts of any other command are not shown. */
function ownFacts(
  facts: HistoryCommandFacts | undefined,
  asked: { command: HistoryMaintenanceCommand; at: number } | null,
) {
  return facts && asked && facts.command === asked.command && facts.since >= asked.at
    ? facts
    : undefined;
}

/** Local snapshots of the selected owner. Mounting this panel never inspects the service. */
function AutomaticStatus({
  owner,
  facts,
  manual,
}: {
  owner: AutomaticHistoryRuntime;
  facts?: HistoryCommandFacts | undefined;
  manual: boolean;
}) {
  const state = useSyncExternalStore(owner.onStatus, () => owner.status);

  const running = !manual && state.phase === 'running' && facts;
  useDisplayClock(!!running);
  if (state.phase === 'closed') return null;
  const h = state.history;
  const stage = running ? historyCommandMessages(running, Date.now()) : undefined;
  const summary =
    state.phase === 'halted'
      ? 'Automatic history is stopped.'
      : state.phase === 'running'
        ? 'Automatic history is running.'
        : state.reason === 'peer'
          ? 'Waiting for another of your devices to verify the snapshot. Open the app on it.'
          : state.reason === 'connection' || state.reason === 'raced'
            ? 'Automatic history is waiting to check again.'
            : state.phase === 'waiting'
              ? 'Automatic history is waiting.'
              : 'Automatic history is idle.';
  const detail =
    state.reason === 'ledger-integrity'
      ? HISTORY_FAILURE_MESSAGES['history-ledger-integrity']
      : state.reason === 'coverage-identity-conflict'
        ? HISTORY_FAILURE_MESSAGES['history-identity-conflict']
        : h?.tooLarge
          ? historyTooLargeMessage(h.tooLarge, h.canDiscard)
          : h?.replay
            ? historyReplayMessage(h.replay, h.canDiscard)
            : state.reason === 'refused'
              ? HISTORY_FAILURE_MESSAGES['history-unaccepted-writing']
              : state.reason === 'peer'
                ? WAITING_HOW
                : state.reason === 'stale'
                  ? 'Check history to see which device can discard the unfinished snapshot.'
                  : state.phase === 'halted'
                    ? 'Check history for details.'
                    : undefined;
  return (
    <div aria-label="Automatic history">
      <p className="menu-note">{summary}</p>
      {stage && (
        <p className="menu-note">
          {stage.headline} {stage.detail} {stage.slowed}
        </p>
      )}
      {h?.pruned && <p className="menu-note">{pendingMessage(h)}</p>}
      {detail && <p className="menu-note">{detail}</p>}
    </div>
  );
}

/** Explicit admitted snapshots and covered service-history pruning. Phase 579: while a command
 * runs, `progress` (the running command's facts, from the Worker) says which step it is on and
 * about how long it has left. */
export function AccountHistory({
  run,
  progress,
  automatic,
  availability,
}: {
  availability?: DeviceRoster['historyAvailability'];
  automatic?: AutomaticHistoryRuntime | undefined;
  run: NonNullable<DeviceRoster['history']>;
  progress?: HistoryCommandView | undefined;
}) {
  const [open, setOpen] = useState(false);
  const [busy, setBusy] = useState(false);
  const [status, setStatus] = useState<HistoryMaintenanceStatus | null>(null);
  const [error, setError] = useState('');
  const [asked, setAsked] = useState<{ command: HistoryMaintenanceCommand; at: number } | null>(
    null,
  );
  const flight = useRef(false);
  const facts = useSyncExternalStore(
    open && progress ? progress.onStatus : noFacts,
    open && progress ? () => progress.status : absentFacts,
  );
  const ready = useSyncExternalStore(
    open && availability ? availability.subscribe : noFacts,
    availability?.ready ?? (() => true),
  );
  const disabled = busy || !ready;
  const running = busy ? ownFacts(facts, asked) : undefined;
  useDisplayClock(running !== undefined);
  const act = async (command: HistoryMaintenanceCommand) => {
    if (flight.current) return;
    flight.current = true;
    setAsked({ command, at: Date.now() });
    setBusy(true);
    setError('');
    try {
      setStatus(await run(command));
    } catch (cause) {
      setError(historyFailureMessage(cause));
    } finally {
      flight.current = false;
      setBusy(false);
    }
  };
  const pastBound =
    status?.positions?.allowed !== undefined && status.positions.since > status.positions.allowed;
  const said = running ? historyCommandMessages(running, Date.now()) : undefined;
  return (
    <>
      <button className="menu-button" aria-expanded={open} onClick={() => setOpen(!open)}>
        History maintenance
      </button>
      {open && (
        <section aria-label="History maintenance">
          {automatic && <AutomaticStatus owner={automatic} facts={facts} manual={busy} />}
          <p className="menu-note">
            Save a verified encrypted snapshot of your account’s writing. If this account has
            another approved device, a snapshot made here is verified there: on that device, choose
            Check history, then Verify history snapshot.
          </p>
          <p className="menu-note">
            After two snapshots are verified, you can remove older covered encrypted history from
            the service. The two latest snapshots and their remaining updates are kept.
          </p>
          {error && (
            <p className="menu-note" role="alert">
              {error}
            </p>
          )}
          {busy ? (
            said ? (
              <>
                {/* Only the step is announced; the count and the time change too often. */}
                <p className="menu-note" role="status">
                  {said.headline}
                </p>
                <p className="menu-note">{said.detail}</p>
                {said.slowed && <p className="menu-note">{said.slowed}</p>}
                {said.uploads && (
                  <progress
                    className="menu-history-progress"
                    aria-label="Uploads checked"
                    value={said.uploads.value}
                    max={said.uploads.max}
                  />
                )}
              </>
            ) : (
              <p className="menu-note" role="status">
                Checking and saving history…
              </p>
            )
          ) : (
            status && (
              <p className="menu-note" role="status">
                {historyStatusMessage(status)}
              </p>
            )
          )}
          <button className="menu-button" disabled={disabled} onClick={() => void act('inspect')}>
            Check history
          </button>
          {status?.pending === 'none' &&
            !status.tooLarge &&
            status.replay?.snapshot !== 'new' &&
            !pastBound && (
              <button
                className="menu-button"
                disabled={disabled}
                onClick={() => void act('create')}
              >
                Create history snapshot
              </button>
            )}
          {status?.pending === 'none' && status.sequence >= 2 && !status.tooLarge && (
            <button className="menu-button" disabled={disabled} onClick={() => void act('prune')}>
              Prune covered history
            </button>
          )}
          {status?.pending === 'verify' &&
            !status.tooLarge &&
            status.replay?.snapshot !== 'pending' && (
              <button
                className="menu-button"
                disabled={disabled}
                onClick={() => void act('verify')}
              >
                Verify history snapshot
              </button>
            )}
          {status?.pending === 'resume' &&
            status.tooLarge?.snapshot !== 'saved' &&
            !noResume.has(status.saved ?? '') && (
              <button
                className="menu-button"
                disabled={disabled}
                onClick={() => void act('resume')}
              >
                Resume history snapshot
              </button>
            )}
          {status?.canDiscard && (
            <button className="menu-button" disabled={disabled} onClick={() => void act('discard')}>
              {status.saved === 'cancelling' ? 'Finish discarding' : 'Discard unfinished snapshot'}
            </button>
          )}
        </section>
      )}
    </>
  );
}
