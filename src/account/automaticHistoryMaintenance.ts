/** Scheduling only. Every command still belongs to the authenticated, serial history owner. */
import type { HistoryMaintenanceCommand, HistoryMaintenanceStatus } from './historyMaintenance';
import type { LocalRetentionHint } from '../crdt/automaticLocalRetention';

export const SERVICE_HISTORY_QUIET_MS = 10000;
export const SERVICE_HISTORY_MIN_RECORDS = 1024;
export const SERVICE_HISTORY_INTERVAL_MS = 60 * 60000;
export const SERVICE_HISTORY_RETRY_MS = 60000;
/** Experimental until heavy preparation can pause without occupying the storage tail. */
export const hasAutomaticServiceHistory = () =>
  import.meta.env?.['VITE_ACCOUNT_HISTORY_AUTO'] === '1';
export interface AutomaticHistoryStatus {
  readonly phase: 'idle' | 'waiting' | 'running' | 'halted' | 'closed';
  /** `raced`: one of this device's own refusals said the account changed while it worked, so it
   * looks again on a later event, under the same backoff as `connection` (phase 568). `refused`:
   * this device refused to verify the pending snapshot because it holds writing the service did not
   * accept; only the device that made it can discard it, so it is not verified again until the
   * catalog's sequence or pending state changes (phase 571). */
  readonly reason:
    | 'peer'
    | 'stale'
    | 'connection'
    | 'raced'
    | 'refused'
    | 'owner-error'
    | undefined;
  /** The last owner answer. While a command is parked (phase 568), the snapshot too large to
   * install or the replay bound that parked it stays here until the catalog changes. */
  readonly history?: Readonly<HistoryMaintenanceStatus>;
}
export interface AutomaticHistoryRuntime {
  readonly status: AutomaticHistoryStatus;
  onStatus(listener: () => void): () => void;
}
type AutomaticCommand = Exclude<HistoryMaintenanceCommand, 'discard'>;
type Pending = HistoryMaintenanceStatus['pending'];
const SAVED = ['sendable', 'waiting', 'blocked', 'superseded', 'stale', 'cancelling'];
const count = (v: unknown) => typeof v === 'number' && Number.isSafeInteger(v) && v >= 0;
/** A too-large or replay-bound outcome, copied as its role and two counts, or invalid. */
function bound<T extends { snapshot: string; needed: number; allowed: number }>(
  value: T | undefined,
  roles: readonly string[],
): Readonly<T> | undefined | null {
  if (value === undefined) return undefined;
  if (!value || !roles.includes(value.snapshot) || !count(value.needed) || !count(value.allowed))
    return null;
  return Object.freeze({
    snapshot: value.snapshot,
    needed: value.needed,
    allowed: value.allowed,
  }) as T;
}
export function createAutomaticServiceHistory(options: {
  signal: AbortSignal;
  observe(): { ready: boolean; hint: LocalRetentionHint | undefined };
  run(command: AutomaticCommand): Promise<HistoryMaintenanceStatus>;
  retryable(cause: unknown): boolean;
  /** One of this device's own refusals meaning the account changed while it worked (phase 568). */
  raced(cause: unknown): boolean;
  /** This device's refusal to admit the pending snapshot because it holds writing the service did
   * not accept (phase 571). The same snapshot would be refused again; only its producer can
   * discard it. */
  refused(cause: unknown): boolean;
}) {
  let timer: ReturnType<typeof setTimeout> | undefined;
  let closed = false,
    running = false,
    halted = false;
  let quietUntil = Date.now() + SERVICE_HISTORY_QUIET_MS,
    notBefore = 0;
  let lastCreate = -Infinity,
    observed: LocalRetentionHint | undefined;
  let growthRecords = 0,
    createdGrowth = 0;
  let needsInspect = true,
    event = 0,
    prunedSequence = 0;
  let failures = 0,
    waitForEvent = false;
  let history: Readonly<HistoryMaintenanceStatus> | undefined;
  /** A command whose own answer was a snapshot too large to install or past the replay bound, and
   * the catalog state it met. It is not run again until an answer shows another sequence or
   * pending state, since until then the same outcome would recur (phase 568). A Verify or Resume
   * refused because the pending snapshot holds writing the service did not accept is parked the
   * same way, at the state of the answer that started it (`refused`, phase 571). Its answer cannot
   * tell one pending snapshot from the next at the same sequence, so a snapshot made again after a
   * discard this device did not see is verified only once the state changes or the scheduler
   * reopens. */
  let parked:
    | {
        command: AutomaticCommand;
        sequence: number;
        pending: Pending;
        outcome: Pick<HistoryMaintenanceStatus, 'tooLarge' | 'replay'>;
        refused?: true;
      }
    | undefined;
  /** The sequence at which the owner answered `waiting`: this device's own proposal is pending and
   * waits for another device. Later checks say `resume` for that same proposal, because on a
   * single-device account resuming admits it; here that would only send it again (phase 568). */
  let waitingAt: number | undefined;
  let reason: AutomaticHistoryStatus['reason'];
  let status: AutomaticHistoryStatus = Object.freeze({ phase: 'idle', reason: undefined });
  const listeners = new Set<() => void>();
  const publish = () => {
    const phase = closed
      ? 'closed'
      : halted
        ? 'halted'
        : running
          ? 'running'
          : timer !== undefined
            ? 'waiting'
            : 'idle';
    if (status.phase === phase && status.reason === reason && status.history === history) return;
    status = Object.freeze({ phase, reason, ...(history ? { history } : {}) });
    for (const listener of [...listeners]) {
      try {
        listener();
      } catch {
        /* presentation cannot affect the owner */
      }
    }
  };
  const clear = () => {
    if (timer !== undefined) clearTimeout(timer);
    timer = undefined;
  };
  const observe = () => {
    const value = options.observe(),
      h = value.hint;
    const hint =
      h &&
      Number.isSafeInteger(h.revision) &&
      h.revision >= 0 &&
      Number.isSafeInteger(h.records) &&
      h.records >= 0
        ? { revision: h.revision, records: h.records }
        : undefined;
    if (hint) {
      const added =
        observed?.revision === hint.revision
          ? Math.max(0, hint.records - observed.records)
          : hint.records;
      growthRecords = Math.min(Number.MAX_SAFE_INTEGER, growthRecords + added);
      observed = hint;
    }
    return {
      ready: value.ready,
      hint,
    };
  };
  /** Whether this command met its outcome at exactly the catalog state of this answer. */
  const parks = (command: AutomaticCommand, answer: Readonly<HistoryMaintenanceStatus>) =>
    parked?.command === command &&
    parked.sequence === answer.sequence &&
    parked.pending === answer.pending;
  const canCreate = () => {
    observe();
    // History inspection refreshes custody and invalidates the live ledger hint. Previously
    // observed growth still schedules a fresh owner command; it never grants proof or authority.
    return (
      growthRecords - createdGrowth >= SERVICE_HISTORY_MIN_RECORDS &&
      Date.now() >= lastCreate + SERVICE_HISTORY_INTERVAL_MS &&
      !(history && parks('create', history))
    );
  };
  const eligible = () => !closed && !halted && !waitForEvent && observe().ready;
  const schedule = () => {
    clear();
    const observation = observe();
    if (
      closed ||
      halted ||
      running ||
      waitForEvent ||
      !observation.ready ||
      (!needsInspect && (history?.pending !== 'none' || !canCreate()))
    ) {
      publish();
      return;
    }
    timer = setTimeout(
      () => {
        timer = undefined;
        void attempt();
      },
      Math.max(0, quietUntil - Date.now(), notBefore - Date.now()),
    );
    publish();
  };
  const capture = (value: HistoryMaintenanceStatus) => {
    const { sequence, pending, canDiscard, pruned, saved } = value;
    const tooLarge = bound(value.tooLarge, ['new', 'saved', 'pending', 'latest']),
      replay = bound(value.replay, ['new', 'pending']);
    if (
      !Number.isSafeInteger(sequence) ||
      sequence < 0 ||
      !['none', 'resume', 'verify', 'waiting', 'stale'].includes(pending) ||
      typeof canDiscard !== 'boolean' ||
      (pruned !== undefined && pruned !== true) ||
      (saved !== undefined && !SAVED.includes(saved)) ||
      tooLarge === null ||
      replay === null
    )
      throw Error('Invalid history scheduling result');
    // No object, writing, identifier, error message or authority capability is retained. A
    // refused snapshot is kept as the closed-list role the session bridge checks and two counts.
    return {
      answer: Object.freeze({
        sequence,
        pending,
        canDiscard,
        ...(pruned ? { pruned: true as const } : {}),
        ...(tooLarge ? { tooLarge } : {}),
        ...(replay ? { replay } : {}),
      }),
      /** This device's own saved proposal is the one the service holds as pending. */
      own: saved === 'waiting',
    };
  };
  /** Keeps a parked command's outcome until the catalog changes, and what `waiting` meant. */
  const note = (
    command: AutomaticCommand,
    answer: Readonly<HistoryMaintenanceStatus>,
    own: boolean,
  ) => {
    if (parked && (parked.sequence !== answer.sequence || parked.pending !== answer.pending))
      parked = undefined;
    // Inspection never parks: it is how a changed catalog is seen. An unconfirmed prune halts.
    if (command !== 'inspect' && (answer.tooLarge || answer.replay))
      parked = {
        command,
        sequence: answer.sequence,
        pending: answer.pending,
        outcome: {
          ...(answer.tooLarge ? { tooLarge: answer.tooLarge } : {}),
          ...(answer.replay ? { replay: answer.replay } : {}),
        },
      };
    waitingAt =
      answer.pending === 'waiting' ||
      (answer.pending === 'resume' && own && waitingAt === answer.sequence)
        ? answer.sequence
        : undefined;
    history =
      parked && !answer.tooLarge && !answer.replay
        ? Object.freeze({ ...answer, ...parked.outcome })
        : answer;
  };
  const attempt = async () => {
    if (running || !eligible()) return;
    if (Date.now() < Math.max(quietUntil, notBefore)) {
      schedule();
      return;
    }
    running = true;
    const began = event;
    needsInspect = false;
    reason = undefined;
    publish();
    let command: AutomaticCommand = 'inspect';
    try {
      // One inspection plus at most three existing owner actions. Never manufacture admission,
      // cancel a saved proposal, or interpret a scheduling hint as permission to prune.
      for (let steps = 0; steps < 4; steps++) {
        if (!eligible() || Date.now() < quietUntil || event !== began) {
          needsInspect = true;
          break;
        }
        observe();
        const growthAtStart = growthRecords;
        const { answer, own } = capture(await options.run(command));
        if (closed) return;
        if (command === 'prune' && (!answer.pruned || answer.pending !== 'none'))
          throw Error('History prune was not confirmed');
        note(command, answer, own);
        if (command === 'create') {
          createdGrowth = growthAtStart;
          lastCreate = Date.now();
        }
        if (command === 'prune' && answer.pruned) prunedSequence = answer.sequence;
        publish();
        // The owner already said this device's own pending proposal waits for another device.
        // Resuming it would only send the whole snapshot again; a proposal the service does not
        // hold, or one another device has verified, is not `own` and is still resumed.
        const pending = waitingAt === answer.sequence ? 'waiting' : answer.pending;
        if (pending === 'waiting' || pending === 'stale') {
          reason = pending === 'waiting' ? 'peer' : 'stale';
          break;
        }
        if (pending === 'resume' || pending === 'verify') {
          if (parks(pending, answer)) {
            if (parked?.refused) reason = 'refused';
            break;
          }
          command = pending;
        } else if (answer.sequence >= 2 && answer.sequence > prunedSequence) command = 'prune';
        else if (canCreate()) command = 'create';
        else break;
      }
      failures = 0;
    } catch (cause) {
      if (
        !closed &&
        (command === 'verify' || command === 'resume') &&
        history?.pending === command &&
        options.refused(cause)
      ) {
        // The answer that started this command named the pending snapshot it refused. Nothing was
        // admitted or saved; another check would refuse it again (phase 571).
        parked = {
          command,
          sequence: history.sequence,
          pending: history.pending,
          outcome: {},
          refused: true,
        };
        reason = 'refused';
        failures = 0;
      } else if (!closed) {
        needsInspect = true;
        const retryable = options.retryable(cause);
        if (retryable || options.raced(cause)) {
          // A race is not a fault: the next event's inspection starts from the moved catalog.
          reason = retryable ? 'connection' : 'raced';
          failures = Math.min(failures + 1, 5);
          notBefore = Date.now() + SERVICE_HISTORY_RETRY_MS * 2 ** (failures - 1);
          // Events, not a periodic retry scan, re-arm failed work. Hints never reset this clock.
          waitForEvent = event === began;
        } else {
          halted = true;
          reason = 'owner-error';
        }
      }
    } finally {
      running = false;
      if (!closed) schedule();
      publish();
    }
  };
  const dispose = () => {
    closed = true;
    clear();
    options.signal.removeEventListener('abort', dispose);
    publish();
    listeners.clear();
  };
  options.signal.addEventListener('abort', dispose, { once: true });
  if (options.signal.aborted) dispose();
  return Object.freeze({
    get status() {
      return status;
    },
    onStatus(listener: () => void) {
      if (closed) return () => {};
      listeners.add(listener);
      return () => {
        listeners.delete(listener);
      };
    },
    activity() {
      if (closed || halted) return;
      quietUntil = Date.now() + SERVICE_HISTORY_QUIET_MS;
      schedule();
    },
    refresh() {
      if (!closed && !halted) schedule();
    },
    hint() {
      if (closed || halted) return;
      event++;
      needsInspect = true;
      waitForEvent = false;
      schedule();
    },
    dispose,
  });
}
