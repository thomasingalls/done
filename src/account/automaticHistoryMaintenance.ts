/** Scheduling only. Every command still belongs to the authenticated, serial history owner. */
import { HistoryTransportUnavailable } from './historyHttp';
import { automaticDiscardEligible } from './automaticHistoryDiscard';
import { CoverageIdentityConflict } from '../crdt/localBaselineError';
import type {
  AutomaticHistoryRequest,
  HistoryMaintenanceCommand,
  HistoryMaintenanceStatus,
} from './historyMaintenance';
import type { LocalRetentionStatus } from '../crdt/automaticLocalRetention';

export const SERVICE_HISTORY_QUIET_MS = 10000;
/** Phase 584: a Create is due once an inspection shows at least this many uploads the service
 * accepted since the latest verified snapshot (since the account began, before the first): the
 * answer's `positions.since`, counted from the signed catalog, so a reduced device sees it too. The
 * operator retained 1,024 for this release on 2026-11-30. This device's local
 * record growth and an hour per session no longer decide it (they did from phase 126). */
const SERVICE_HISTORY_PRUNE_STEP_DELAY_MS = 1000;
export const SERVICE_HISTORY_MIN_UPLOADS = 1024;
/** Phase 584: a Create decided on waits a random 0 to 30 s, then looks again (an inspection), so that
 * two devices that see the threshold together rarely both build a snapshot. The look decides: a
 * snapshot of another device pending or admitted meanwhile means no Create. */
export const SERVICE_HISTORY_CREATE_DELAY_MS = 30000;
export const SERVICE_HISTORY_RETRY_MS = 60000;
/** Phase 580: the longest a due command waits for ten quiet seconds before it starts anyway, under
 * input that never pauses that long. Counted from when the command became due (for the first of a
 * sequence, the first look that found work due; for each later one, the end of the one before),
 * never from the last input, so input cannot push it out. One minute is the builder's proposal for
 * the operator to confirm (phase 580 record): most typing pauses for ten seconds well within it, and
 * the work it delays is due at most hourly; a command waiting longer would rarely finish inside a
 * short session. Since phases 575 and 578 a command runs beside sync and takes only what sync
 * leaves of the request allowance, so starting under input slows the command, not the input. */
export const SERVICE_HISTORY_BUSY_WAIT_MS = 60000;
/** Phase 580: no automatic command in an owner's first ten seconds, whatever the input. The request
 * allowance's estimate starts empty, so a command started at opening goes at one request a second
 * until it fills (3.8 s with no sync, longer while sync's opening requests use the refill; phase
 * 578). */
export const SERVICE_HISTORY_OPENING_MS = 10000;
/** Phase 580: the owner's conditions for starting an automatic command, by name. `sync` (both sync
 * lanes quiet) is waived once the bounded wait is over; every other one is kept. */
export const AUTOMATIC_HISTORY_CONDITIONS = Object.freeze([
  'sync',
  'visible',
  'gate',
  'login',
  'durable',
  'history',
  'removal',
  'retention',
] as const);
export type AutomaticHistoryCondition = (typeof AUTOMATIC_HISTORY_CONDITIONS)[number];
const RELAXED: readonly AutomaticHistoryCondition[] = ['sync'];
/** The owner's readiness for an automatic command as accountReceive.ts composes it, moved here
 * unchanged in meaning (phase 580): the names of the conditions that do not hold. */
export function automaticHistoryUnmet(owner: {
  /** Both sync lanes idle, offline, blocked or closed. */
  readonly synchronizationQuiet: boolean;
  /** History commands in flight, the page's or the scheduler's. */
  readonly historyFlights: number;
  /** A local-history removal (automatic or by hand) is preparing or committing. */
  readonly removingLocalHistory: boolean;
  readonly retention: LocalRetentionStatus['phase'] | undefined;
  readonly gate: string;
  readonly passkeyNeeded: boolean;
  readonly workspace: { readonly durable: boolean; readonly pendingItems: number };
  readonly visibility: string;
}): readonly AutomaticHistoryCondition[] {
  const holds: Record<AutomaticHistoryCondition, boolean> = {
    sync: owner.synchronizationQuiet,
    visible: owner.visibility !== 'hidden',
    gate: owner.gate === 'ready',
    login: !owner.passkeyNeeded,
    // A durable workspace has an empty admission queue, so `pendingItems === 0` adds nothing to it
    // (admissionQueue.ts); both stay, as composed before.
    durable: owner.workspace.durable && owner.workspace.pendingItems === 0,
    history: owner.historyFlights === 0,
    removal: !owner.removingLocalHistory,
    retention: owner.retention !== 'running',
  };
  return Object.freeze(AUTOMATIC_HISTORY_CONDITIONS.filter((name) => !holds[name]));
}
/** Experimental until heavy preparation can pause without occupying the storage tail. */
export const hasAutomaticServiceHistory = () =>
  import.meta.env?.['VITE_ACCOUNT_HISTORY_AUTO'] === '1';
export interface AutomaticHistoryStatus {
  readonly phase: 'idle' | 'waiting' | 'running' | 'halted' | 'closed';
  /** `raced`: one of this device's own refusals said the account changed while it worked, so it
   * looks again on a later event, under the same backoff as `connection` (phase 568). `refused`:
   * this device refused to verify the pending snapshot because it holds writing the service did not
   * accept; only the device that made it can discard it, so it is not verified again until the
   * catalog's sequence or pending state changes (phase 571). `coverage-identity-conflict`: two
   * edits claim one identifier, so no snapshot is made or verified this session (phase 884). */
  readonly reason:
    | 'peer'
    | 'stale'
    | 'connection'
    | 'ledger-integrity'
    | 'raced'
    | 'refused'
    | 'coverage-identity-conflict'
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
/** Phase 590: Discard too, for this device's own saved snapshot that can never be sent. */
type AutomaticCommand = HistoryMaintenanceCommand;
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
  /** `unmet`: the owner's conditions that do not hold (`automaticHistoryUnmet`); none, ready. */
  observe(): { unmet: readonly AutomaticHistoryCondition[] };
  run(operation: AutomaticHistoryRequest): Promise<HistoryMaintenanceStatus>;
  /** A number in [0, 1) that draws the delay before a Create (phase 584). `Math.random` if absent;
   * tests pass their own so that the delay is exact. */
  random?(): number;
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
  // Phase 580: quiet from opening until the first input; the opening floor keeps the first seconds.
  const openedUntil = Date.now() + SERVICE_HISTORY_OPENING_MS;
  let quietUntil = Date.now(),
    notBefore = 0;
  /** Phase 580: when the next command became due (see SERVICE_HISTORY_BUSY_WAIT_MS). Input never
   * moves it; it is cleared while nothing is due. */
  let dueSince: number | undefined;
  /** Phase 580: a sequence paused between two of its commands, by input or busy sync: its next
   * command and how many have run. Phase 592: also the catalog as the answer that chose that
   * command showed it (`basis`), and, once a hint has come since, the recheck that must come
   * first: an inspection, then that command if it shows the same catalog. */
  let turn:
    | {
        command: AutomaticCommand;
        steps: number;
        basis?: string;
        discardTarget?: string;
        pruneTarget?: string;
        recheck?: { command: AutomaticCommand; basis: string };
      }
    | undefined;
  /** Phase 592: put a recheck before a paused sequence's next command, once. */
  const recheckFirst = (t: NonNullable<typeof turn>) => {
    if (t.recheck || t.basis === undefined) return;
    t.recheck = { command: t.command, basis: t.basis };
    t.command = 'inspect';
  };
  /** Phase 584: the uploads since the latest verified snapshot from the last inspection's answer,
   * the catalog sequence it was read at, and when it arrived. Used only while answers show that
   * sequence, and for one Create at most. */
  let uploads: { sequence: number; since: number; at: number } | undefined;
  /** Phase 584: a Create decided on at this catalog sequence, whose look may start at `at` (the
   * decision plus its random delay). Dropped as soon as an answer no longer shows the threshold. */
  let decided: { sequence: number; at: number } | undefined;
  const random = options.random ?? Math.random;
  const delay = () => {
    const r = random(),
      most = SERVICE_HISTORY_CREATE_DELAY_MS;
    return Number.isFinite(r) && r > 0 ? Math.min(most, Math.floor(r * (most + 1))) : 0;
  };
  /** A hint (or a failure) asks for an inspection; an inspection clears it as it starts. Phase 592:
   * so it also says whether a hint is still waiting for its look (the event count it replaced). */
  let needsInspect = true,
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
          : timer !== undefined || reason === 'ledger-integrity'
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
    const value = options.observe();
    return {
      ready: value.unmet.length === 0,
      /** Every kept condition holds: enough once the bounded wait is over (phase 580). */
      kept: value.unmet.every((name) => RELAXED.includes(name)),
    };
  };
  /** Whether this command met its outcome at exactly the catalog state of this answer. */
  const parks = (command: AutomaticCommand, answer: Readonly<HistoryMaintenanceStatus>) =>
    parked?.command === command &&
    parked.sequence === answer.sequence &&
    parked.pending === answer.pending;
  /** Phase 584: the last inspection, at the catalog state of the last answer, showed the threshold,
   * and nothing is pending and Create is not parked there. The count never grants proof or
   * authority: Create reads and checks the catalog itself. */
  const threshold = () =>
    history?.pending === 'none' &&
    uploads?.sequence === history.sequence &&
    uploads.since >= SERVICE_HISTORY_MIN_UPLOADS &&
    !parks('create', history);
  const due = () =>
    !closed &&
    !halted &&
    !waitForEvent &&
    (turn !== undefined || needsInspect || (decided !== undefined && threshold()));
  /** Phase 580: when the next command may start, or undefined while a kept condition does not
   * hold. After ten quiet seconds with every condition holding, as before; at the latest once it
   * has been due for the bounded wait, with the kept conditions only. Never before the opening
   * floor or the retry clock. Phase 584: the look after a decided Create's delay becomes due when
   * the delay ends, and from then the same rule applies, so input cannot push it out either. */
  const startAt = (observation: { ready: boolean; kept: boolean }) => {
    if (!observation.kept) return undefined;
    const delayed = turn === undefined && !needsInspect && decided ? decided.at : 0;
    const latest =
      Math.max(dueSince ?? Date.now(), notBefore, delayed) + SERVICE_HISTORY_BUSY_WAIT_MS;
    return Math.max(
      openedUntil,
      notBefore,
      delayed,
      observation.ready ? Math.min(quietUntil, latest) : latest,
    );
  };
  const schedule = () => {
    clear();
    const observation = observe();
    if (closed || halted || running) {
      publish();
      return;
    }
    if (!due()) {
      dueSince = undefined;
      publish();
      return;
    }
    dueSince ??= Date.now();
    const at = startAt(observation);
    // No timer while a kept condition does not hold: the event that changes it calls back here.
    if (at !== undefined)
      timer = setTimeout(
        () => {
          timer = undefined;
          void attempt();
        },
        Math.max(0, at - Date.now()),
      );
    publish();
  };
  const capture = (value: HistoryMaintenanceStatus, observedOwn: string | undefined) => {
    const { sequence, pending, canDiscard, pruned, saved, positions } = value;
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
      replay === null ||
      (positions !== undefined &&
        (!positions ||
          !count(positions.since) ||
          (positions.allowed !== undefined && !count(positions.allowed))))
    )
      throw Error('Invalid history scheduling result');
    const unsendable = automaticDiscardEligible(value);
    if (unsendable && !observedOwn) throw Error('Missing automatic history discard target');
    // Only the bounded public fields go into status. The target stays in this scheduler turn.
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
      /** Phase 590: this device's own saved snapshot can never be sent or verified as it stands.
       * Only the owner's word for this device's own saved attempt (one with no admission, whose
       * producer the owner checked is this credential) decides: `saved`; a saved snapshot too large
       * to install, which only Resume reports, and only for that attempt; a pending snapshot stale
       * or too large to install only when `saved` says it is that attempt. `canDiscard` is never
       * read: it is true for another device's stale proposal too. */
      unsendable,
      /** Phase 584: uploads since the latest verified snapshot, kept as a number only, outside the
       * published status. */
      since: positions?.since,
      /** Phase 592: the catalog as this answer shows it, which a recheck is compared with: the
       * latest verified snapshot's sequence (the catalog's latest and previous follow from it, as
       * the owner refuses a catalog that forks), the pending state, how this device's own saved
       * snapshot stands, and a pending or saved snapshot too large to install, with its size. Left
       * out: uploads since (at one sequence they only grow, and a Create due at a count stays due
       * at a larger one), the latest snapshot's size (fixed by its sequence), `canDiscard` (never
       * read), and outcomes of a command itself (`new` too large, replay bound, raced, pruned).
       * Every other field the next command is chosen from is in it. */
      basis: JSON.stringify([
        sequence,
        pending,
        saved ?? null,
        unsendable ? observedOwn : null,
        tooLarge && (tooLarge.snapshot === 'pending' || tooLarge.snapshot === 'saved')
          ? [tooLarge.snapshot, tooLarge.needed, tooLarge.allowed]
          : null,
      ]),
    };
  };
  /** Keeps a parked command's outcome until the catalog changes, and what `waiting` meant. */
  const note = (
    command: AutomaticCommand,
    answer: Readonly<HistoryMaintenanceStatus>,
    own: boolean,
    unsendable: boolean,
  ) => {
    if (parked && (parked.sequence !== answer.sequence || parked.pending !== answer.pending))
      parked = undefined;
    // Inspection never parks: it is how a changed catalog is seen. An unconfirmed prune halts.
    // Phase 590: nor does this device's own saved snapshot too large to send, which is discarded
    // instead; parked, a failed discard would leave Resume, and so the size, unseen.
    if (command !== 'inspect' && !unsendable && (answer.tooLarge || answer.replay))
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
  // An unconfirmed request can already have committed. Keep rechecking only while this
  // exact saved admission is outstanding; every turn reauthorizes against the current pair.
  let outstandingAdmission: string | undefined;
  // A signed zero can also announce another proposal. Retry its inspection independently until
  // a fresh catalog answers; it grants no permission to prune the previously confirmed pair.
  let pendingAfterPrune = false;
  const attempt = async () => {
    if (running) return;
    const at = due() ? startAt(observe()) : undefined;
    if (at === undefined || Date.now() < at) {
      if (!closed) schedule();
      return;
    }
    running = true;
    // A new sequence starts with an inspection; a paused one goes on with its next command, or
    // with the recheck a hint put before it (phase 592).
    const current = (turn ??= { command: 'inspect', steps: 0 });
    reason = undefined;
    publish();
    let command = current.command;
    try {
      // One inspection plus at most three existing owner actions. Never manufacture admission,
      // cancel a saved proposal, or interpret a scheduling hint as permission to prune. Nothing
      // here stops a command once it has started (phase 126, kept by phase 580). Phase 590 amends
      // the second: this device's own saved snapshot that can never be sent is discarded; never
      // one that waits for another device or can be resumed, never another device's.
      for (;;) {
        // Phase 584: a Create uses the count it was decided on once, whatever its outcome; another
        // needs another inspection.
        if (command === 'create') uploads = decided = undefined;
        // Phase 592: an inspection answers every hint that came before it; one during it does not.
        if (command === 'inspect') needsInspect = false;
        let observedOwn: string | undefined, admission: string | undefined;
        if (command === 'prune' && current.pruneTarget) outstandingAdmission = current.pruneTarget;
        const value = await options.run({
          command,
          ...(command === 'prune' && current.pruneTarget
            ? { pruneTarget: current.pruneTarget }
            : {}),
          observedAdmission: (hash) => {
            if (!/^[a-f0-9]{64}$/.test(hash)) throw Error('Invalid automatic prune target');
            admission = hash;
          },
          discardTarget: command === 'discard' ? current.discardTarget : undefined,
          observedOwn: (hash) => {
            observedOwn = hash;
          },
        });
        const { answer, own, since, unsendable, basis } = capture(value, observedOwn);
        // The owner performed a fresh inspection if the intended cancellation no longer applied.
        if ((command === 'discard' || command === 'prune') && value.raced) command = 'inspect';
        if (closed) return;
        if (command === 'inspect') {
          pendingAfterPrune = false;
          if (admission !== outstandingAdmission) outstandingAdmission = undefined;
        }
        if (value.prunePending !== undefined) {
          if (
            command !== 'prune' ||
            !current.pruneTarget ||
            value.prunePending !== current.pruneTarget ||
            value.pruned ||
            value.raced
          )
            throw Error('Prune progress has the wrong target');
          if (needsInspect) recheckFirst(current);
          notBefore = Date.now() + SERVICE_HISTORY_PRUNE_STEP_DELAY_MS;
          dueSince = Date.now();
          break;
        }
        if (value.pruned || value.raced) outstandingAdmission = undefined;
        if (command === 'prune' && !answer.pruned) throw Error('History prune was not confirmed');
        // Phase 590: a discard drops that snapshot or keeps its cancellation for later; an answer
        // still showing it is the owner's fault, never a reason to discard again.
        if (command === 'discard' && unsendable) throw Error('History discard was not confirmed');
        note(command, answer, own, unsendable);
        const answeredAt = Date.now();
        // Phase 584: only an inspection says how many uploads the service accepted since the latest
        // verified snapshot. A decision lasts while answers show its catalog state and threshold.
        if (command === 'inspect')
          uploads =
            since === undefined ? undefined : { sequence: answer.sequence, since, at: answeredAt };
        if (decided && (decided.sequence !== answer.sequence || !threshold())) decided = undefined;
        if (command === 'prune' && answer.pruned) prunedSequence = answer.sequence;
        publish();
        if (command === 'prune' && answer.pruned && value.inspectAfterPrune) {
          pendingAfterPrune = true;
          needsInspect = true;
          turn = undefined;
          break;
        }
        // Phase 592: a recheck showing the catalog the paused command was chosen from lets that
        // command follow at once, in its place among the three actions and after the wait it had
        // already done; only the kept conditions are asked again. A recheck showing anything else
        // is the first inspection of a new sequence, and the next command waits as after any.
        const recheck = current.recheck;
        delete current.recheck;
        if (
          recheck &&
          basis === recheck.basis &&
          (recheck.command !== 'prune' || (admission && admission === current.pruneTarget))
        ) {
          current.command = command = recheck.command;
          const goesOn = startAt(observe());
          if (goesOn !== undefined && goesOn <= Date.now()) continue;
          if (needsInspect) recheckFirst(current);
          break;
        }
        if (recheck) current.steps = 0;
        // The owner already said this device's own pending proposal waits for another device.
        // Resuming it would only send the whole snapshot again; a proposal the service does not
        // hold, or one another device has verified, is not `own` and is still resumed.
        const pending = waitingAt === answer.sequence ? 'waiting' : answer.pending;
        let next: AutomaticCommand | undefined;
        // Phase 590: before anything else, since it is what stands in the way. The owner's Discard
        // classifies this device's own snapshot again against a fresh catalog: one blocked keeps its
        // cancellation until the other snapshot is verified or discarded (phase 547).
        if (unsendable) next = 'discard';
        else if (admission && answer.sequence >= 2 && answer.sequence > prunedSequence)
          next = 'prune';
        else if (pending === 'waiting' || pending === 'stale')
          reason = pending === 'waiting' ? 'peer' : 'stale';
        else if (pending === 'resume' || pending === 'verify') {
          if (!parks(pending, answer)) next = pending;
          else if (parked?.refused) reason = 'refused';
        } else if (threshold()) {
          // Phase 584: decided once, with a random delay; only a look that arrived at or after the
          // delay's end goes on to Create. With no delay, the deciding inspection is that look.
          decided ??= { sequence: answer.sequence, at: answeredAt + delay() };
          if (uploads!.at >= decided.at) next = 'create';
        }
        if (!next || ++current.steps >= 4) {
          turn = undefined;
          break;
        }
        current.command = command = next;
        current.basis = basis;
        if (next === 'prune' && admission) current.pruneTarget = admission;
        else delete current.pruneTarget;
        if (next === 'discard' && observedOwn) current.discardTarget = observedOwn;
        else delete current.discardTarget;
        // Phase 592: a hint since the last inspection began (newer control evidence, phases 126
        // and 580) no longer ends the sequence by itself: a recheck comes before the next command.
        if (needsInspect) {
          recheckFirst(current);
          command = current.command;
        }
        // Phase 580: input, busy sync or a kept condition between two commands pauses the
        // sequence; it no longer ends it. The next command waits as the first did, from now.
        dueSince = Date.now();
        const goesOn = startAt(observe());
        if (goesOn === undefined || Date.now() < goesOn) break;
      }
      failures = 0;
    } catch (cause) {
      turn = undefined;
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
        // Phase 592, at review: whether a hint is still waiting for its look (one during this
        // command, or during the recheck before it), read before it is set for the retry.
        const unanswered = needsInspect;
        needsInspect = true;
        const retryable = options.retryable(cause);
        if (
          cause instanceof HistoryTransportUnavailable &&
          cause.code === 'history-ledger-integrity'
        ) {
          // A definite service refusal changes scheduling only. Keep the saved admission and
          // resume at inspection on the next control hint or manual check, even after a lost reply.
          reason = 'ledger-integrity';
          waitForEvent = true;
          failures = 0;
        } else if (retryable || options.raced(cause)) {
          // A race is not a fault: the next event's inspection starts from the moved catalog.
          reason = retryable ? 'connection' : 'raced';
          failures = Math.min(failures + 1, 5);
          notBefore = Date.now() + SERVICE_HISTORY_RETRY_MS * 2 ** (failures - 1);
          // Events, not a periodic retry scan, re-arm failed work. Hints never reset this clock.
          // Phase 592: a hint an inspection has answered does not re-arm it; one no inspection has
          // answered yet does, wherever it arrived (fixed at review: a hint during a recheck).
          waitForEvent = !unanswered && !outstandingAdmission && !pendingAfterPrune;
        } else {
          halted = true;
          reason = cause instanceof CoverageIdentityConflict ? cause.code : 'owner-error';
        }
      }
    } finally {
      running = false;
      // Whatever is due next became due as this command ended. Phase 592: a paused sequence keeps
      // the moment its next command became due, set above (after a recheck, the earlier one).
      if (!turn) dueSince = Date.now();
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
      needsInspect = true;
      waitForEvent = false;
      // Phase 592: a hint does not say what changed (a session renewal, a re-subscription and this
      // device's own change hint as another device's does), so it asks for a look, never misses
      // one, and decides nothing itself. A paused sequence keeps its place and the time it has
      // waited; a recheck before its next command decides whether it goes on. A running one does
      // the same once it settles.
      if (!running && turn) recheckFirst(turn);
      schedule();
    },
    dispose,
  });
}
