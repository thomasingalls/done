/** Phase 579: which step a history command is on and about how long it has left, from what the
 * command itself measured. Presentation only. Nothing here is stored, sent to the service or read
 * to decide anything: a command runs, sends, saves and waits exactly as it would with no observer.
 * Pure and dependency-light, so the page can import it (as reductionProgress.ts is).
 *
 * The command tells an observer what it does (`HistoryCommandEvent`, historyCommand.ts). The
 * Account Worker folds those events into facts (`trackHistoryCommand`) and publishes the latest at
 * most once every `HISTORY_COMMAND_PUBLISH_MS` (`createHistoryCommandProgress`). The session bridge
 * admits them (`copyHistoryCommandFacts`) and the page estimates from them at its own clock
 * (`estimateHistoryCommand`) and words that (AccountHistory.tsx). Both the page's own commands and
 * the automatic scheduler's run through the same entry, so a later view of the scheduler's status
 * can show the same facts with the same estimate and sentences. */
import type { HistoryMaintenanceCommand } from '../account/historyMaintenance';
import type { HistoryReplayProgress } from '../lib/enrollmentProgress';
import { SESSION_ALLOWANCE } from '../account/requestPacing';

/** What a command is doing, in the order a command's plan lists them:
 * - `check`: reading the service's catalog (and, for Prune, the two latest verified snapshots);
 * - `prepare`: the baseline read and the replay of accepted uploads that makes a snapshot, and
 *   building it;
 * - `send`: the pending read, saving the snapshot and publishing it;
 * - `verify`: the baseline read and the replay that verifies a snapshot, and signing the
 *   verification; for Prune, reading the uploads the two snapshots cover and comparing them
 *   (phase 887);
 * - `record`: saving the verification and sending it (admit);
 * - `send-saved`: publishing a snapshot saved earlier (Resume);
 * - `discard`: cancelling an unfinished snapshot on the service;
 * - `prune`: removing covered history from the service. */
export const HISTORY_COMMAND_ACTIVITIES = [
  'check',
  'prepare',
  'send',
  'verify',
  'record',
  'send-saved',
  'discard',
  'prune',
] as const;
export type HistoryCommandActivity = (typeof HISTORY_COMMAND_ACTIVITIES)[number];
const COMMANDS: readonly HistoryMaintenanceCommand[] = [
  'inspect',
  'create',
  'resume',
  'verify',
  'discard',
  'prune',
];
/** The two activities that replay accepted uploads. */
const replays = (a: HistoryCommandActivity) => a === 'prepare' || a === 'verify';

/** The steps a command takes on its usual path, for an account with one device or several (from
 * the membership the command opened with; it decides there too whether a snapshot this device made
 * is verified here or waits for another device). A command that takes another path (a cancellation
 * saved earlier, a reply lost after the service applied it) leaves the plan, and from then on its
 * steps are named and not numbered. */
export function historyCommandPlan(
  command: HistoryMaintenanceCommand,
  devices: 'one' | 'several',
): readonly HistoryCommandActivity[] {
  switch (command) {
    case 'create':
      return devices === 'one'
        ? ['check', 'prepare', 'send', 'verify', 'record']
        : ['check', 'prepare', 'send'];
    case 'verify':
      return ['check', 'verify', 'record'];
    case 'resume':
      return devices === 'one' ? ['send-saved', 'verify', 'record'] : ['send-saved'];
    case 'prune':
      return ['check', 'verify', 'prune'];
    case 'discard':
      return ['check', 'discard'];
    case 'inspect':
      return ['check'];
  }
}
/** Requests an activity sends besides a replay's pages, on the plan's path through
 * runHistoryMaintenance and runHistoryCommand: the latest and pending catalog reads (Prune also
 * reads the latest and previous snapshots); the baseline read before a replay; the pending read
 * and the publish; one admit, publish, discard or prune. */
function requestsOf(activity: HistoryCommandActivity, command: HistoryMaintenanceCommand) {
  switch (activity) {
    case 'check':
      return command === 'prune' ? 5 : 2;
    case 'send':
      return 2;
    default:
      return 1;
  }
}
/** The activity an exchange starts, before the command has prepared or verified anything. */
function exchangeActivity(action: string): HistoryCommandActivity | undefined {
  switch (action) {
    case 'read':
      return 'check';
    case 'publish':
      return 'send-saved';
    case 'discard':
      return 'discard';
    case 'prune':
    case 'prune-step':
      return 'prune';
    case 'admit':
      return 'record';
    default:
      return undefined;
  }
}

/** What runHistoryCommand tells its observer, in order. `begin` once the source is open (`devices`
 * is the opened membership's device count); `exchange` before each history exchange is handed to
 * the transport (each attempt), with its action; `answered` when an exchange or a replay read has
 * its reply; `replay` for each report of the replay's own progress hook; `prepare`/`prepared` and
 * `admit`/`admitted` around making and verifying a snapshot, and `compare` before
 * comparing the uploads a prune would remove; `save` as a progress save begins;
 * `waiting` when a paced request begins (or after a refusal, begins again) to wait for the
 * session's allowance, and `sending` when its attempt starts; `end` when the command ends, however
 * it ends. */
export type HistoryCommandEvent =
  | { readonly kind: 'begin'; readonly devices: number }
  | { readonly kind: 'exchange'; readonly action: string }
  | { readonly kind: 'replay'; readonly progress: HistoryReplayProgress }
  | {
      readonly kind:
        | 'answered'
        | 'prepare'
        | 'prepared'
        | 'admit'
        | 'admitted'
        | 'compare'
        | 'save'
        | 'waiting'
        | 'sending'
        | 'end';
    };
export type HistoryCommandObserver = (event: HistoryCommandEvent) => void;

/** The pace is measured over the requests answered in the last five seconds, and over at least the
 * last three: five seconds averages a run at the allowance's refill (about 80 requests) or at the
 * one-a-second floor (five), and lets a change of pace show within five seconds; three is the
 * fewest that measures a pace rather than one gap at the one-in-ten-seconds floor (thirty
 * seconds). No time is shown before three requests have been answered. */
export const HISTORY_PACE_WINDOW_MS = 5_000;
export const HISTORY_PACE_MIN_REQUESTS = 3;
/** The pace is never taken as faster than the session's allowance refills: a paced command cannot
 * keep up more than `SESSION_ALLOWANCE.perSecond` requests a second (phase 578), so a burst at its
 * start, while the allowance is full, is not promised for the rest of it. */
export const HISTORY_FASTEST_REQUEST_MS = 1000 / SESSION_ALLOWANCE.perSecond;
/** The facts cross to the page at most this often: four times a second, as local reduction's
 * progress is published (phase 565), whatever the replay's own rate. */
export const HISTORY_COMMAND_PUBLISH_MS = 250;
/** From one hour, the text says "more than an hour" rather than a figure. */
export const HISTORY_LONG_MS = 3_600_000;

/** What the running command has done and measured, kept in the Account Worker's memory while it
 * runs and published to the page. Times are wall clock (`Date.now()`, shared by the Worker and the
 * page) milliseconds; counts are requests or uploads (accepted positions). */
export interface HistoryCommandFacts {
  readonly command: HistoryMaintenanceCommand;
  /** The opened membership has one device or several: which plan the command follows. */
  readonly devices: 'one' | 'several';
  /** When the command began (its source opened). */
  readonly since: number;
  readonly activity: HistoryCommandActivity;
  readonly activitySince: number;
  /** The active step's place in the plan, from 1; absent once the command has left the plan. */
  readonly step?: number;
  readonly steps: number;
  /** Requests answered in the active step. */
  readonly stepAnswered: number;
  /** The active step's replay: uploads to check, and checked so far. */
  readonly total?: number;
  readonly checked?: number;
  /** Uploads the command's first replay checks; a later replay of the same command (a sole
   * device verifying its own snapshot) checks the same ones. */
  readonly replayTotal?: number;
  /** Replay pages read in this command, and the uploads they carried. */
  readonly pages?: number;
  readonly pagePositions?: number;
  /** Requests answered in this command. */
  readonly answered: number;
  /** The pace window: from `windowSince` to `lastAt` (the latest reply), `windowCount` requests
   * were answered, and their paced waits (with the current request's finished wait) took
   * `waitedMs`. Absent before `HISTORY_PACE_MIN_REQUESTS` were answered. */
  readonly windowSince?: number;
  readonly windowCount?: number;
  readonly lastAt?: number;
  readonly waitedMs?: number;
  /** A paced request has been waiting for the session's allowance since then. */
  readonly waitingSince?: number;
}

/** Folds one command's events into its facts. In memory only; the window's replies are kept only
 * as far back as the window reaches. */
export function trackHistoryCommand(
  command: HistoryMaintenanceCommand,
  devices: number,
  began: number,
) {
  const shape = devices > 1 ? ('several' as const) : ('one' as const),
    plan = historyCommandPlan(command, shape);
  let activity = plan[0]!,
    activitySince = began,
    index = 0,
    offPlan = false,
    phase: 'start' | 'prepare' | 'built' | 'admit' | 'admitted' | 'after' = 'start',
    stepAnswered = 0,
    total: number | undefined,
    checked: number | undefined,
    replayTotal: number | undefined,
    pages = 0,
    pagePositions = 0,
    answered = 0,
    lastAt: number | undefined,
    pendingWait = 0,
    waitingSince: number | undefined;
  // The window's anchor first (the command's start until a reply is older than the window), then
  // each later reply with the paced wait of its request.
  const replies: { at: number; wait: number }[] = [{ at: began, wait: 0 }];
  const enter = (next: HistoryCommandActivity, at: number) => {
    if (next === activity) return;
    const i = plan.indexOf(next);
    // A step outside the plan, or one the plan has already passed: no more step numbers.
    if (offPlan || i < index) offPlan = true;
    else index = i;
    activity = next;
    activitySince = at;
    stepAnswered = 0;
    total = checked = undefined;
  };
  const record = (event: HistoryCommandEvent, at: number) => {
    switch (event.kind) {
      case 'exchange':
      case 'save': {
        if (phase === 'built') {
          enter('send', at);
          phase = 'after';
        } else if (phase === 'admitted') {
          enter('record', at);
          phase = 'after';
        } else if (phase === 'start' && event.kind === 'exchange') {
          const next = exchangeActivity(event.action);
          if (next) enter(next, at);
        }
        return;
      }
      case 'prepare':
        enter('prepare', at);
        phase = 'prepare';
        return;
      case 'prepared':
        phase = 'built';
        return;
      case 'admit':
        enter('verify', at);
        phase = 'admit';
        return;
      case 'admitted':
        phase = 'admitted';
        return;
      case 'compare':
        enter('verify', at);
        return;
      case 'replay': {
        const p = event.progress;
        if (p.stage !== 'history' || p.total === null || !replays(activity)) return;
        if (p.completed === 0 || checked === undefined) {
          replayTotal ??= p.total;
        } else if (p.completed > checked) {
          pages++;
          pagePositions += p.completed - checked;
        }
        total = p.total;
        checked = Math.min(p.completed, p.total);
        return;
      }
      case 'answered': {
        answered++;
        stepAnswered++;
        lastAt = at;
        replies.push({ at, wait: pendingWait });
        pendingWait = 0;
        // The anchor: at least the last HISTORY_PACE_MIN_REQUESTS replies, and back to the latest
        // reply at least HISTORY_PACE_WINDOW_MS old. Earlier ones are never needed again.
        const byCount = replies.length - 1 - HISTORY_PACE_MIN_REQUESTS;
        if (byCount < 0) return;
        let byTime = -1;
        for (let i = 0; i < replies.length && replies[i]!.at <= at - HISTORY_PACE_WINDOW_MS; i++)
          byTime = i;
        const anchor = Math.min(byTime < 0 ? 0 : byTime, byCount);
        if (anchor > 0) replies.splice(0, anchor);
        return;
      }
      case 'waiting':
        waitingSince ??= at;
        return;
      case 'sending':
        if (waitingSince !== undefined) pendingWait += Math.max(0, at - waitingSince);
        waitingSince = undefined;
        return;
      default:
        return;
    }
  };
  const facts = (): HistoryCommandFacts => {
    const measured = replies.length - 1 >= HISTORY_PACE_MIN_REQUESTS && lastAt !== undefined;
    let waited = pendingWait;
    for (let i = 1; i < replies.length; i++) waited += replies[i]!.wait;
    return Object.freeze({
      command,
      devices: shape,
      since: began,
      activity,
      activitySince,
      ...(offPlan ? {} : { step: index + 1 }),
      steps: plan.length,
      stepAnswered,
      ...(total !== undefined && checked !== undefined ? { total, checked } : {}),
      ...(replayTotal !== undefined ? { replayTotal } : {}),
      ...(pages ? { pages, pagePositions } : {}),
      answered,
      ...(measured
        ? {
            windowSince: replies[0]!.at,
            windowCount: replies.length - 1,
            lastAt: lastAt!,
            waitedMs: waited,
          }
        : {}),
      ...(waitingSince !== undefined ? { waitingSince } : {}),
    });
  };
  return { record, facts };
}

const whole = (v: unknown): v is number =>
  typeof v === 'number' && Number.isSafeInteger(v) && v >= 0;
const numberFields = [
  'since',
  'activitySince',
  'step',
  'steps',
  'stepAnswered',
  'total',
  'checked',
  'replayTotal',
  'pages',
  'pagePositions',
  'answered',
  'windowSince',
  'windowCount',
  'lastAt',
  'waitedMs',
  'waitingSince',
] as const;
const requiredNumbers = ['since', 'activitySince', 'steps', 'stepAnswered', 'answered'] as const;
const windowFields = ['windowSince', 'windowCount', 'lastAt', 'waitedMs'] as const;
/** Presentation only: a frozen copy of well-formed facts, or undefined. They cross from the Worker
 * to the page; anything else is dropped and the page keeps its general sentence. */
export function copyHistoryCommandFacts(input: unknown): HistoryCommandFacts | undefined {
  try {
    if (!input || typeof input !== 'object' || Object.getPrototypeOf(input) !== Object.prototype)
      return;
    const d = Object.getOwnPropertyDescriptors(input);
    const known = new Set<string>([...numberFields, 'command', 'devices', 'activity']);
    for (const key of Reflect.ownKeys(input))
      if (typeof key !== 'string' || !known.has(key) || !('value' in d[key]!)) return;
    const value = (k: string): unknown => d[k]?.value;
    const out: Record<string, unknown> = {};
    for (const k of numberFields) {
      const v = value(k);
      if (v === undefined) continue;
      if (!whole(v)) return;
      out[k] = v;
    }
    if (requiredNumbers.some((k) => out[k] === undefined)) return;
    const command = value('command'),
      devices = value('devices'),
      activity = value('activity');
    if (
      !COMMANDS.includes(command as HistoryMaintenanceCommand) ||
      (devices !== 'one' && devices !== 'several') ||
      !HISTORY_COMMAND_ACTIVITIES.includes(activity as HistoryCommandActivity)
    )
      return;
    const plan = historyCommandPlan(command as HistoryMaintenanceCommand, devices);
    const n = (k: string) => out[k] as number | undefined;
    if (n('steps') !== plan.length) return;
    if (n('step') !== undefined && plan[n('step')! - 1] !== activity) return;
    if ((n('total') === undefined) !== (n('checked') === undefined)) return;
    if (n('checked') !== undefined && n('checked')! > n('total')!) return;
    if ((n('pages') === undefined) !== (n('pagePositions') === undefined)) return;
    if (n('pages') === 0) return;
    const windowed = windowFields.filter((k) => out[k] !== undefined).length;
    if (windowed !== 0 && windowed !== windowFields.length) return;
    if (windowed && (n('windowCount')! < 1 || n('lastAt')! < n('windowSince')!)) return;
    return Object.freeze({ ...out, command, devices, activity }) as unknown as HistoryCommandFacts;
  } catch {
    return;
  }
}

export interface HistoryCommandEstimate {
  readonly activity: HistoryCommandActivity;
  /** The active step's place in the plan and the plan's length; no place once off the plan. */
  readonly step?: number;
  readonly steps: number;
  /** The active step's replay: uploads checked of the total. */
  readonly checked?: number;
  readonly total?: number;
  /** Milliseconds left in the active step and in the whole command, at the measured pace. Absent:
   * estimating (no pace measured yet, or a replay ahead whose size is not known yet). */
  readonly stepLeft?: number;
  readonly allLeft?: number;
  /** The active step is the last the plan has. */
  readonly last: boolean;
  /** Over the pace window, until now, the command's requests spent at least half the time waiting
   * for the session's allowance. */
  readonly slowed: boolean;
}

/** The estimate at `now`, from facts the command measured.
 *
 * Work is counted in requests: what each step has left on the plan (the replay's pages from the
 * uploads left and the uploads each page has carried in this command), and one more for each
 * step's work that sends nothing (verifying replies, building or signing a snapshot, saving
 * progress), counted at the time of one request. A later replay of a known size is counted as
 * large as the first. The pace is the time between replies over the window, and never less than
 * `HISTORY_FASTEST_REQUEST_MS`, the allowance's refill. If the request in
 * progress has taken longer than that, it counts as if answered now, so the pace slows as soon as
 * replies are late; the request in progress counts as what the pace leaves of it, or half the time
 * it has already taken, whichever is more. So at a steady pace a figure is never below the time
 * left at that pace, and while no reply comes it falls by at most two thirds of one request's
 * measured time and then rises. After the pace slows it can be below the time left at the new pace
 * until the window holds only the new pace: five seconds of it and three replies. */
export function estimateHistoryCommand(
  f: HistoryCommandFacts,
  now: number,
): HistoryCommandEstimate {
  const plan = historyCommandPlan(f.command, f.devices);
  const perPage = f.pages && f.pagePositions ? f.pagePositions / f.pages : undefined;
  const pagesFor = (uploads: number) =>
    perPage === undefined ? undefined : Math.ceil(uploads / perPage);
  let stepUnits: number | undefined;
  if (!replays(f.activity))
    stepUnits = Math.max(0, requestsOf(f.activity, f.command) - f.stepAnswered) + 1;
  else if (f.total !== undefined && f.checked !== undefined) {
    const left = pagesFor(f.total - f.checked);
    stepUnits = left === undefined ? undefined : left + 1;
  } else if (f.replayTotal !== undefined) {
    const left = pagesFor(f.replayTotal);
    stepUnits = left === undefined ? undefined : Math.max(0, 1 - f.stepAnswered) + left + 1;
  }
  let laterUnits: number | undefined = f.step === undefined ? undefined : 0;
  if (laterUnits !== undefined)
    for (const a of plan.slice(f.step)) {
      if (!replays(a)) {
        laterUnits += requestsOf(a, f.command) + 1;
        continue;
      }
      const pages = f.replayTotal === undefined ? undefined : pagesFor(f.replayTotal);
      if (pages === undefined) {
        laterUnits = undefined;
        break;
      }
      laterUnits += requestsOf(a, f.command) + pages + 1;
    }
  const last = f.step !== undefined && f.step === plan.length;
  const base = {
    activity: f.activity,
    ...(f.step !== undefined ? { step: f.step } : {}),
    steps: f.steps,
    ...(f.total !== undefined && f.checked !== undefined
      ? { checked: f.checked, total: f.total }
      : {}),
    last,
  };
  if (
    f.windowSince === undefined ||
    f.windowCount === undefined ||
    f.lastAt === undefined ||
    f.waitedMs === undefined
  )
    return Object.freeze({ ...base, slowed: false });
  const span = Math.max(0, f.lastAt - f.windowSince),
    closed = Math.max(HISTORY_FASTEST_REQUEST_MS, span / f.windowCount),
    late = Math.max(0, now - f.lastAt);
  const pace = late > closed ? Math.max(closed, (span + late) / (f.windowCount + 1)) : closed;
  const current = Math.max(pace - late, late / 2);
  const time = (units: number) => Math.max(0, units - 1) * pace + current;
  const waiting =
    f.waitedMs + (f.waitingSince !== undefined ? Math.max(0, now - f.waitingSince) : 0);
  const elapsed = Math.max(0, now - f.windowSince);
  return Object.freeze({
    ...base,
    ...(stepUnits !== undefined ? { stepLeft: time(stepUnits) } : {}),
    ...(stepUnits !== undefined && laterUnits !== undefined
      ? { allLeft: time(stepUnits + laterUnits) }
      : {}),
    slowed: elapsed > 0 && waiting * 2 >= elapsed,
  });
}

/** What the page and, later, a view of the automatic scheduler read. */
export interface HistoryCommandView {
  readonly status: HistoryCommandFacts | undefined;
  onStatus(listener: () => void): () => void;
}

/** The owner's record of the history command running on this device, whoever started it. Each
 * command's observer (`observer`) folds its events; listeners are told at most once every
 * `publishMs`, always from a timer of their own, never inside the command, and the status they
 * read is the facts as they were then. A command's facts are cleared when it ends. Stops on
 * `signal`. */
export function createHistoryCommandProgress(
  signal: AbortSignal,
  publishMs = HISTORY_COMMAND_PUBLISH_MS,
) {
  const listeners = new Set<() => void>();
  let current: ReturnType<typeof trackHistoryCommand> | undefined,
    published: HistoryCommandFacts | undefined,
    lastPublished = -Infinity,
    timer: ReturnType<typeof setTimeout> | undefined;
  const publish = () => {
    timer = undefined;
    if (signal.aborted) return;
    lastPublished = Date.now();
    published = current?.facts();
    for (const listener of [...listeners])
      try {
        listener();
      } catch {
        /* listeners own their errors */
      }
  };
  const changed = () => {
    if (signal.aborted || timer !== undefined) return;
    timer = setTimeout(publish, Math.max(0, lastPublished + publishMs - Date.now()));
  };
  signal.addEventListener(
    'abort',
    () => {
      clearTimeout(timer);
      timer = undefined;
      current = published = undefined;
      listeners.clear();
    },
    { once: true },
  );
  const view: HistoryCommandView = Object.freeze({
    get status() {
      return published;
    },
    onStatus(listener: () => void) {
      if (!signal.aborted) listeners.add(listener);
      return () => {
        listeners.delete(listener);
      };
    },
  });
  return Object.freeze({
    view,
    /** The observer for one command. Its facts start at its `begin` and are cleared at its `end`. */
    observer(command: HistoryMaintenanceCommand): HistoryCommandObserver {
      let mine: ReturnType<typeof trackHistoryCommand> | undefined;
      return (event) => {
        if (signal.aborted) return;
        const at = Date.now();
        if (event.kind === 'begin') {
          mine = trackHistoryCommand(command, event.devices, at);
          current = mine;
        } else if (!mine || current !== mine) return;
        else if (event.kind === 'end') {
          current = mine = undefined;
        } else mine.record(event, at);
        changed();
      };
    },
  });
}
