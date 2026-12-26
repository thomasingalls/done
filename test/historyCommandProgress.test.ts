// @vitest-environment node
// Phase 579: which step a history command is on and about how long it has left. The tracker, the
// estimate and the store as pure functions, on explicit times or on vitest's fake clock. The real
// command reports these events through test/historyCommandSteps.test.ts; the page's sentences are
// in test/accountHistoryProgress.test.tsx.
import { afterEach, expect, it, vi } from 'vitest';
import {
  copyHistoryCommandFacts,
  createHistoryCommandProgress,
  estimateHistoryCommand,
  historyCommandPlan,
  trackHistoryCommand,
  HISTORY_COMMAND_PUBLISH_MS,
  HISTORY_FASTEST_REQUEST_MS,
  HISTORY_PACE_MIN_REQUESTS,
  HISTORY_PACE_WINDOW_MS,
  type HistoryCommandEvent,
  type HistoryCommandFacts,
} from '../src/crdt/historyCommandProgress';
import type { HistoryMaintenanceCommand } from '../src/account/historyMaintenance';

afterEach(() => {
  vi.useRealTimers();
});

const PAGE = 8;
const POSITIONS = 2207;
const PAGES = Math.ceil(POSITIONS / PAGE);

it('names the steps of each command, for an account with one device and with several', () => {
  const plans = Object.fromEntries(
    (
      ['create', 'verify', 'resume', 'prune', 'discard', 'inspect'] as HistoryMaintenanceCommand[]
    ).flatMap((c) => [
      [`${c}/one`, historyCommandPlan(c, 'one')],
      [`${c}/several`, historyCommandPlan(c, 'several')],
    ]),
  );
  expect(plans).toEqual({
    // A sole device verifies its own snapshot, so its Create replays twice.
    'create/one': ['check', 'prepare', 'send', 'verify', 'record'],
    'create/several': ['check', 'prepare', 'send'],
    'verify/one': ['check', 'verify', 'record'],
    'verify/several': ['check', 'verify', 'record'],
    'resume/one': ['send-saved', 'verify', 'record'],
    'resume/several': ['send-saved'],
    // Phase 887: a prune first reads what it would remove.
    'prune/one': ['check', 'verify', 'prune'],
    'prune/several': ['check', 'verify', 'prune'],
    'discard/one': ['check', 'discard'],
    'discard/several': ['check', 'discard'],
    'inspect/one': ['check'],
    'inspect/several': ['check'],
  });
});

/** Feeds `events` (each at its time) to a tracker and returns the facts after each. */
function feed(
  command: HistoryMaintenanceCommand,
  devices: number,
  events: [number, HistoryCommandEvent][],
) {
  const t = trackHistoryCommand(command, devices, events[0]![0]);
  const out: HistoryCommandFacts[] = [];
  for (const [at, e] of events.slice(1)) {
    t.record(e, at);
    out.push(t.facts());
  }
  return { tracker: t, after: out };
}
const ex = (action: string): HistoryCommandEvent => ({ kind: 'exchange', action });
const answered: HistoryCommandEvent = { kind: 'answered' };
const replay = (completed: number, total = POSITIONS): HistoryCommandEvent => ({
  kind: 'replay',
  progress: { stage: 'history', completed, total },
});
const k = (kind: 'prepare' | 'prepared' | 'admit' | 'admitted' | 'save' | 'end') =>
  ({ kind }) as HistoryCommandEvent;

/** The events of a Create on a sole device as runHistoryCommand reports them (two replays). */
function soleCreate(positions: number): HistoryCommandEvent[] {
  const pages: HistoryCommandEvent[] = [];
  for (let done = 0; done < positions;) {
    done = Math.min(positions, done + PAGE);
    pages.push(answered, replay(done, positions));
  }
  return [
    ex('read'),
    answered,
    ex('read'),
    answered,
    k('prepare'),
    ex('read'),
    answered,
    { kind: 'replay', progress: { stage: 'baseline' } },
    { kind: 'replay', progress: { stage: 'sources', completed: 0, total: 0 } },
    replay(0, positions),
    ...pages,
    k('prepared'),
    ex('read'),
    answered,
    k('save'),
    ex('publish'),
    answered,
    k('admit'),
    ex('read'),
    answered,
    replay(0, positions),
    ...pages,
    k('admitted'),
    k('save'),
    ex('admit'),
    answered,
    k('save'),
  ];
}

it('follows a sole device’s Create through its five steps, counting each replay’s uploads and pages', () => {
  const events = soleCreate(POSITIONS);
  const { after } = feed('create', 1, [
    [0, { kind: 'begin', devices: 1 }],
    ...events.map((e, i) => [i + 1, e] as [number, HistoryCommandEvent]),
  ]);
  // Steps in order, each entered once, numbered from the plan.
  const steps: string[] = [];
  for (const f of after) {
    const s = `${f.step}/${f.steps} ${f.activity}`;
    if (steps.at(-1) !== s) steps.push(s);
  }
  expect(steps).toEqual(['1/5 check', '2/5 prepare', '3/5 send', '4/5 verify', '5/5 record']);
  // Counts only go up within a replay and end at the total; the second replay starts again.
  const counts = after.filter((f) => f.checked !== undefined).map((f) => [f.step, f.checked]);
  for (let i = 1; i < counts.length; i++)
    if (counts[i]![0] === counts[i - 1]![0])
      expect(counts[i]![1]).toBeGreaterThanOrEqual(counts[i - 1]![1]!);
  expect(after.find((f) => f.step === 2 && f.checked === POSITIONS)).toBeDefined();
  expect(after.find((f) => f.step === 4 && f.checked === 0)).toBeDefined();
  const last = after.at(-1)!;
  expect(last).toMatchObject({
    answered: 7 + 2 * PAGES,
    replayTotal: POSITIONS,
    pages: 2 * PAGES,
    pagePositions: 2 * POSITIONS,
  });
  // The verifying step's replay, before its first report, is sized by the first replay.
  const verifying = after.find((f) => f.activity === 'verify')!;
  expect(verifying.total).toBeUndefined();
  expect(estimateHistoryCommand(verifying, verifying.lastAt!).stepLeft).toBeDefined();
});

it('leaves the plan, and stops numbering, when the command takes another path', () => {
  // A Create that first finishes a cancellation saved earlier: it reads the catalog, then discards.
  const create = feed('create', 2, [
    [0, { kind: 'begin', devices: 2 }],
    [1, ex('read')],
    [2, answered],
    [3, ex('discard')],
    [4, answered],
  ]).after;
  expect(create[0]).toMatchObject({ activity: 'check', step: 1, steps: 3 });
  expect(create.at(-1)).toMatchObject({ activity: 'discard', steps: 3 });
  expect(create.at(-1)!.step).toBeUndefined();
  // Once off the plan it never numbers again, even on an activity the plan has.
  const back = feed('create', 2, [
    [0, { kind: 'begin', devices: 2 }],
    [1, ex('discard')],
    [2, k('prepare')],
  ]).after;
  expect(back.at(-1)).toMatchObject({ activity: 'prepare' });
  expect(back.at(-1)!.step).toBeUndefined();
  // A Discard that reconciles a lost publication sends it and leaves the plan.
  const discard = feed('discard', 2, [
    [0, { kind: 'begin', devices: 2 }],
    [1, ex('read')],
    [2, ex('publish')],
  ]).after;
  expect(discard.at(-1)!.step).toBeUndefined();
  // A sole device's Resume whose verification was saved earlier skips the replay: step 1, then 3.
  const resume = feed('resume', 1, [
    [0, { kind: 'begin', devices: 1 }],
    [1, ex('publish')],
    [2, answered],
    [3, ex('admit')],
  ]).after;
  expect(resume.map((f) => f.step)).toEqual([1, 1, 3]);
  // On an account with several devices the same Resume is one step, then off the plan.
  const several = feed('resume', 2, [
    [0, { kind: 'begin', devices: 2 }],
    [1, ex('publish')],
    [2, answered],
    [3, ex('admit')],
  ]).after;
  expect(several.map((f) => f.step)).toEqual([1, 1, undefined]);
  // A refused replay (past the bound) ends after building: nothing moves it on to sending.
  const refused = feed('create', 2, [
    [0, { kind: 'begin', devices: 2 }],
    [1, k('prepare')],
    [2, k('prepared')],
  ]).after;
  expect(refused.at(-1)).toMatchObject({ activity: 'prepare', step: 2 });
});

/** The sole device's Create, grouped by request: each group ends with that request's reply and
 * the replay report that follows it; the closing save joins the last. 559 requests at 2,207. */
function byRequest(events: HistoryCommandEvent[]) {
  const groups: HistoryCommandEvent[][] = [[]];
  for (const e of events) {
    const open = groups.at(-1)!;
    if (
      open.some((x) => x.kind === 'answered') &&
      !(e.kind === 'replay' && open.at(-1)!.kind === 'answered')
    )
      groups.push([e]);
    else open.push(e);
  }
  const tail = groups.at(-1)!;
  if (!tail.some((x) => x.kind === 'answered')) groups.at(-2)!.push(...groups.pop()!);
  return groups;
}
/** Phase 578's request pattern, by request: a burst at the allowance's full balance, then the
 * refill's pace, then the one-a-second floor, then the last-place floor's one in ten seconds, then
 * fast again: a burst (the allowance refilled meanwhile), then 80 ms a request with nothing waiting,
 * as at a 50 ms round trip. `wait` is how much of each interval the request spent waiting for its
 * turn. */
const SEGMENTS = [
  { from: 0, interval: 20, wait: 0 },
  { from: 60, interval: 62.5, wait: 40 },
  { from: 200, interval: 1000, wait: 990 },
  { from: 240, interval: 10_000, wait: 9_990 },
  { from: 260, interval: 20, wait: 0 },
  { from: 320, interval: 80, wait: 0 },
];
const segmentOf = (request: number) => [...SEGMENTS].reverse().find((s) => request >= s.from)!;

/** Runs the pattern and samples the estimate every `step` ms, with the truth beside it. */
function pattern(step = 250) {
  const groups = byRequest(soleCreate(POSITIONS));
  const t0 = 1_000_000;
  // When each request began waiting and was answered, and its segment.
  const times: { answer: number; segment: (typeof SEGMENTS)[number]; start: number }[] = [];
  let at = t0;
  for (let r = 0; r < groups.length; r++) {
    const s = segmentOf(r);
    times.push({ start: at, answer: at + s.interval, segment: s });
    at += s.interval;
  }
  const end = at;
  const tracker = trackHistoryCommand('create', 1, t0);
  const samples: {
    t: number;
    request: number;
    facts: HistoryCommandFacts;
    e: ReturnType<typeof estimateHistoryCommand>;
    leftAtPace: number;
    actualLeft: number;
    settled: boolean;
  }[] = [];
  let next = 0,
    waited = -1,
    sent = -1;
  // Each request begins waiting at its start, starts sending once its wait is over, and is
  // answered at its end; each of these is told once.
  const upTo = (r: number, t: number) => {
    const at = times[r]!;
    if (waited < r && t >= at.start) {
      waited = r;
      tracker.record({ kind: 'waiting' }, at.start);
    }
    if (sent < r && t >= at.start + at.segment.wait) {
      sent = r;
      tracker.record({ kind: 'sending' }, at.start + at.segment.wait);
    }
  };
  for (let t = t0; t < end; t += step) {
    while (next < groups.length && times[next]!.answer <= t) {
      upTo(next, t);
      for (const e of groups[next]!) tracker.record(e, times[next]!.answer);
      next++;
    }
    upTo(next, t);
    const current = times[next]!;
    const facts = tracker.facts();
    const remaining = groups.length - next;
    // What is left if every request still to come takes the current segment's interval.
    const p = current.segment.interval;
    const leftAtPace = (remaining - 1) * p + Math.max(0, current.answer - t);
    // The window has filled with the current pace: five seconds of it, and three replies.
    const segStart = times[current.segment.from]!.start;
    const settled =
      t - segStart >= Math.max(HISTORY_PACE_WINDOW_MS + p, (HISTORY_PACE_MIN_REQUESTS + 1) * p) + p;
    samples.push({
      t,
      request: next,
      facts,
      e: estimateHistoryCommand(facts, t),
      leftAtPace,
      actualLeft: end - t,
      settled,
    });
  }
  return { samples, end, t0, requests: groups.length };
}

it('under phase 578’s changing pace, never shows less than is left at a pace it has measured, follows each change, and never counts down without replies', () => {
  const { samples, end, t0, requests } = pattern();
  expect(requests).toBe(7 + 2 * PAGES);
  // The whole run is over four minutes; it is sampled every quarter second.
  expect((end - t0) / 1000).toBeGreaterThan(250);
  const measured = samples.filter((s) => s.e.allLeft !== undefined);
  expect(measured.length).toBeGreaterThan(samples.length * 0.9);
  // Once the window holds only the current pace, the figure is never below the time left at it,
  // and above it by no more than a request at that pace for each step left.
  const settled = measured.filter((s) => s.settled);
  expect(settled.length).toBeGreaterThan(700);
  for (const s of settled) {
    const p = segmentOf(s.request).interval;
    expect(s.e.allLeft!, `at ${s.t - t0} ms`).toBeGreaterThanOrEqual(s.leftAtPace - 1);
    expect(s.e.allLeft!, `at ${s.t - t0} ms`).toBeLessThanOrEqual(s.leftAtPace + 6 * p + 1);
  }
  const at = (ms: number) => samples.find((s) => s.t - t0 >= ms)!;
  // Each slowdown is followed within seconds: from two seconds into the floor on, the figure is
  // above what the refill's pace would leave.
  const floorStart = samples.find((s) => s.request === 200)!.t;
  for (const s of samples.filter((x) => x.t >= floorStart + 2000 && x.request < 240))
    expect(s.e.allLeft!, `at ${s.t - t0} ms`).toBeGreaterThan((requests - s.request) * 62.5);
  // At the last-place floor it is at that pace within three replies and the window's five seconds.
  const lastPlace = samples.find((s) => s.request === 240)!.t;
  const caught = samples.find((s) => s.t >= lastPlace + 45_000)!;
  expect(caught.e.allLeft!).toBeGreaterThanOrEqual(caught.leftAtPace - 1);
  // While no reply comes it falls by at most two thirds of the measured pace, then rises.
  let gap = samples[0]!;
  for (const s of samples) {
    if (s.facts.answered !== gap.facts.answered) gap = s;
    if (gap.e.allLeft === undefined || s.e.allLeft === undefined) continue;
    const pace = (gap.facts.lastAt! - gap.facts.windowSince!) / gap.facts.windowCount!;
    expect(s.e.allLeft, `at ${s.t - t0} ms`).toBeGreaterThanOrEqual(
      gap.e.allLeft - (2 / 3) * pace - 1,
    );
  }
  // A ten-second gap: by its end the figure is higher than at its start.
  const first = at(lastPlace - t0 + 20_250),
    later = at(lastPlace - t0 + 29_750);
  expect(later.facts.answered).toBe(first.facts.answered);
  expect(later.e.allLeft!).toBeGreaterThan(first.e.allLeft!);
  // A burst while the allowance is full is not promised for the rest: no figure counts a request
  // left as quicker than the allowance refills.
  const bursts = samples.filter(
    (s) => s.e.allLeft !== undefined && (s.request < 60 || (s.request >= 260 && s.request < 320)),
  );
  expect(bursts.length).toBeGreaterThan(5);
  for (const s of bursts)
    expect(s.e.allLeft!, `at ${s.t - t0} ms`).toBeGreaterThanOrEqual(
      (requests - s.request - 1) * HISTORY_FASTEST_REQUEST_MS,
    );
  // It says the command is going slower at the floors once measured, and not once fast again.
  const floors = samples.filter((s) => s.settled && s.request >= 200 && s.request < 260);
  expect(floors.length).toBeGreaterThan(500);
  expect(floors.every((s) => s.e.slowed)).toBe(true);
  const fast = samples.filter((s) => s.settled && s.request >= 320);
  expect(fast.length).toBeGreaterThan(10);
  expect(fast.every((s) => !s.e.slowed)).toBe(true);
  console.log(
    'phase 579 pattern',
    JSON.stringify(
      [2, 5, 9, 12, 30, 50, 60, 100, 150, 200, 240, 252, 256].map((sec) => {
        const s = at(sec * 1000);
        return {
          sec,
          request: s.request,
          step: s.e.step,
          allLeft: s.e.allLeft === undefined ? null : Math.round(s.e.allLeft / 1000),
          stepLeft: s.e.stepLeft === undefined ? null : Math.round(s.e.stepLeft / 1000),
          leftAtPace: Math.round(s.leftAtPace / 1000),
          actual: Math.round(s.actualLeft / 1000),
          slowed: s.e.slowed,
        };
      }),
    ),
  );
});

it('measures over five seconds, so a steady pace with bursts does not swing the figure with each burst', () => {
  // A replay at a steady average pace that comes in bursts: nine replies 50 ms apart, then one a
  // second later (a reply held behind a save, or the floor between bursts): 145 ms a request.
  const groups = byRequest(soleCreate(POSITIONS));
  const t0 = 2_000_000,
    interval = (r: number) => (r % 10 === 9 ? 1000 : 50);
  const answers: number[] = [];
  let at = t0;
  for (let r = 0; r < groups.length; r++) answers.push((at += interval(r)));
  const tracker = trackHistoryCommand('create', 1, t0);
  const ratios: number[] = [];
  let next = 0;
  for (let t = t0; t < at; t += 100) {
    while (next < groups.length && answers[next]! <= t) {
      for (const e of groups[next]!) tracker.record(e, answers[next]!);
      next++;
    }
    // Once five seconds of the pattern are behind it, against the time left at its average pace.
    if (t - t0 < HISTORY_PACE_WINDOW_MS + 1000 || groups.length - next < 40) continue;
    const e = estimateHistoryCommand(tracker.facts(), t);
    ratios.push(e.allLeft! / ((groups.length - next) * 145));
  }
  expect(ratios.length).toBeGreaterThan(500);
  // Within a fifth of it either way throughout; three replies alone would swing it threefold.
  expect(Math.min(...ratios)).toBeGreaterThan(0.8);
  expect(Math.max(...ratios)).toBeLessThan(1.25);
});

it('shows no figure before three replies, or for a replay whose pages it has not measured', () => {
  const { after } = feed('create', 2, [
    [0, { kind: 'begin', devices: 2 }],
    [100, ex('read')],
    [200, answered],
    [300, ex('read')],
    [400, answered],
    [500, k('prepare')],
    [600, ex('read')],
    [700, answered],
    [710, replay(0)],
    [800, answered],
    [810, replay(8)],
  ]);
  // Two replies: no pace yet.
  expect(after[3]!.windowCount).toBeUndefined();
  expect(estimateHistoryCommand(after[3]!, 450).stepLeft).toBeUndefined();
  // Three replies, but the replay has read no page: its size in requests is not known.
  const third = after[7]!;
  expect(third.windowCount).toBe(3);
  expect(estimateHistoryCommand(third, 750)).toMatchObject({ checked: 0, total: POSITIONS });
  expect(estimateHistoryCommand(third, 750).stepLeft).toBeUndefined();
  // One page read: now it has a figure for the step and for the whole command.
  const paged = estimateHistoryCommand(after.at(-1)!, 850);
  expect(paged.stepLeft).toBeDefined();
  expect(paged.allLeft).toBeGreaterThan(paged.stepLeft!);
});

it('never sits at its smallest figure while work goes on without replies, and never at zero', () => {
  const { tracker } = feed('verify', 2, [
    [0, { kind: 'begin', devices: 2 }],
    [10, ex('read')],
    [20, answered],
    [30, ex('read')],
    [40, answered],
    [50, k('admit')],
    [60, ex('read')],
    [70, answered],
    [80, replay(0, 16)],
    [90, answered],
    [91, replay(8, 16)],
    [100, answered],
    [101, replay(16, 16)],
    [110, k('admitted')],
    [120, k('save')],
    [130, ex('admit')],
    [140, answered],
    [150, k('save')],
  ]);
  const f = tracker.facts();
  // Every request of the plan has been answered; the last save is waiting its turn.
  expect(f).toMatchObject({ activity: 'record', step: 3, steps: 3 });
  const left = (ms: number) => estimateHistoryCommand(f, 140 + ms).allLeft!;
  expect(left(0)).toBeGreaterThan(0);
  // A minute later it says half of that minute, not the smallest figure.
  expect(left(60_000)).toBeGreaterThanOrEqual(30_000);
  expect(left(120_000)).toBeGreaterThan(left(60_000));
});

it('copies only well-formed facts across the Worker boundary', () => {
  const { tracker } = feed('create', 2, [
    [0, { kind: 'begin', devices: 2 }],
    [10, ex('read')],
    [20, answered],
    [30, ex('read')],
    [40, answered],
    [50, k('prepare')],
    [60, ex('read')],
    [70, answered],
    [80, replay(0)],
    [90, answered],
    [91, replay(8)],
    [95, { kind: 'waiting' }],
  ]);
  const good = tracker.facts();
  expect(copyHistoryCommandFacts(good)).toEqual(good);
  expect(Object.isFrozen(copyHistoryCommandFacts(good))).toBe(true);
  const bad: unknown[] = [
    null,
    [],
    'facts',
    Object.create(null),
    { ...good, extra: 1 },
    { ...good, command: 'rename' },
    { ...good, devices: 'two' },
    { ...good, activity: 'sleep' },
    { ...good, steps: 5 },
    { ...good, step: 3 },
    { ...good, step: 0 },
    { ...good, answered: -1 },
    { ...good, since: 1.5 },
    { ...good, checked: POSITIONS + 1 },
    { ...good, total: undefined },
    { ...good, pages: 0, pagePositions: 0 },
    { ...good, windowCount: undefined },
    { ...good, windowCount: 0 },
    { ...good, lastAt: good.windowSince! - 1 },
    { ...good, waitingSince: Number.MAX_SAFE_INTEGER + 2 },
  ];
  for (const b of bad) expect(copyHistoryCommandFacts(b), JSON.stringify(b)).toBeUndefined();
  const { since: _since, ...missing } = good;
  expect(copyHistoryCommandFacts(missing)).toBeUndefined();
  const getter = { ...good };
  Object.defineProperty(getter, 'answered', { get: () => 1, enumerable: true });
  expect(copyHistoryCommandFacts(getter)).toBeUndefined();
});

it('tells its listeners at most four times a second however fast the replay goes, never inside the command, and clears a command’s facts when it ends', async () => {
  vi.useFakeTimers({ now: 5_000_000 });
  const stop = new AbortController();
  const progress = createHistoryCommandProgress(stop.signal);
  const told: (HistoryCommandFacts | undefined)[] = [];
  progress.view.onStatus(() => told.push(progress.view.status));
  // A listener that throws harms neither the others nor the command.
  progress.view.onStatus(() => {
    throw Error('listener');
  });
  const observe = progress.observer('create');
  observe({ kind: 'begin', devices: 1 });
  // Nothing is told synchronously, inside the command's own events.
  expect(told).toHaveLength(0);
  // Ten thousand replies within one second, as fast as a replay could ever go.
  for (let i = 0; i < 10_000; i++) {
    observe({ kind: 'answered' });
    if (i % 10 === 0) vi.advanceTimersByTime(1);
  }
  vi.advanceTimersByTime(1);
  expect(told.length).toBeLessThanOrEqual(1000 / HISTORY_COMMAND_PUBLISH_MS + 1);
  expect(told.length).toBeGreaterThanOrEqual(3);
  // What was last told is the facts as they were then, and the latest catches up.
  await vi.advanceTimersByTimeAsync(HISTORY_COMMAND_PUBLISH_MS);
  expect(progress.view.status!.answered).toBe(10_000);
  observe({ kind: 'end' });
  await vi.advanceTimersByTimeAsync(HISTORY_COMMAND_PUBLISH_MS);
  expect(progress.view.status).toBeUndefined();
  expect(told.at(-1)).toBeUndefined();
  // Another command's observer is ignored until it begins; an ended observer is ignored after.
  const other = progress.observer('verify');
  other({ kind: 'answered' });
  observe({ kind: 'answered' });
  await vi.advanceTimersByTimeAsync(HISTORY_COMMAND_PUBLISH_MS);
  expect(progress.view.status).toBeUndefined();
  // Stopped with its owner: nothing is told after.
  other({ kind: 'begin', devices: 2 });
  stop.abort();
  const before = told.length;
  await vi.advanceTimersByTimeAsync(10 * HISTORY_COMMAND_PUBLISH_MS);
  expect(told).toHaveLength(before);
  expect(vi.getTimerCount()).toBe(0);
});

it('phase 887: a prune counts the uploads it compares, and one that needs no comparison goes straight on', () => {
  const read = (action: string): HistoryCommandEvent => ({ kind: 'exchange', action });
  const replay = (completed: number): HistoryCommandEvent => ({
    kind: 'replay',
    progress: { stage: 'history', completed, total: 24 },
  });
  const { after } = feed('prune', 2, [
    [0, { kind: 'begin', devices: 2 }],
    [1, read('read')],
    [2, { kind: 'compare' }],
    [3, replay(0)],
    [4, replay(8)],
    [5, read('prune-step')],
  ]);
  expect(after.map((f) => [f.activity, f.step, f.checked, f.total])).toEqual([
    ['check', 1, undefined, undefined],
    ['verify', 2, undefined, undefined],
    ['verify', 2, 0, 24],
    ['verify', 2, 8, 24],
    ['prune', 3, undefined, undefined],
  ]);
  const known = feed('prune', 2, [
    [0, { kind: 'begin', devices: 2 }],
    [1, read('read')],
    [2, read('prune')],
  ]).after.at(-1)!;
  expect([known.activity, known.step, known.steps]).toEqual(['prune', 3, 3]);
});
