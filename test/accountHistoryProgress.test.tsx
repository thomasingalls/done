// Phase 579: what the History maintenance section says while a history command runs, and the
// notice for a snapshot waiting for another device. Every sentence here is the operator's to
// approve. The estimate itself is tested in test/historyCommandProgress.test.ts.
import { act } from 'react';
import { createRoot } from 'react-dom/client';
import { afterEach, expect, it, vi } from 'vitest';
import {
  AccountHistory,
  HISTORY_DISCARD_EFFECT,
  historyCommandMessages,
  historyPositionsMessage,
  historyStatusMessage,
} from '../src/ui/AccountHistory';
import type {
  HistoryMaintenanceCommand,
  HistoryMaintenanceStatus,
} from '../src/account/historyMaintenance';
import {
  copyHistoryCommandFacts,
  type HistoryCommandFacts,
  type HistoryCommandView,
} from '../src/crdt/historyCommandProgress';
import { HISTORY_FAILURES } from '../src/account/historyFailure';
import { HISTORY_FAILURE_MESSAGES } from '../src/ui/historyFailureMessages';
import { WorkerChannelError } from '../src/crdt/workerChannel';

afterEach(() => {
  vi.useRealTimers();
});

/** Well-formed facts (checked as the bridge checks them), with a pace of `pace` ms a request
 * measured over 100 replies ending at `lastAt`. */
type Fields = { [K in keyof HistoryCommandFacts]?: HistoryCommandFacts[K] | undefined };
function facts(fields: Fields & { pace?: number }): HistoryCommandFacts {
  const { pace, ...rest } = fields;
  const lastAt = rest.lastAt ?? 1_000_000_000_000;
  const base = {
    command: 'create',
    devices: 'one',
    since: 1,
    activity: 'check',
    activitySince: 1,
    step: 1,
    steps: 5,
    stepAnswered: 0,
    answered: 0,
    ...(pace !== undefined
      ? { windowSince: lastAt - 100 * pace, windowCount: 100, lastAt, waitedMs: 0 }
      : {}),
    ...rest,
  };
  const copied = copyHistoryCommandFacts(base);
  if (!copied) throw Error('malformed test facts ' + JSON.stringify(base));
  return copied;
}
const say = (f: HistoryCommandFacts, now = f.lastAt ?? 1_000_000_000_000) =>
  historyCommandMessages(f, now);
/** A sole device's Create in its first replay: 1,200 of 2,207 uploads checked, 8 a page. */
const reading = (pace: number, extra: Fields = {}) =>
  facts({
    activity: 'prepare',
    step: 2,
    total: 2207,
    checked: 1200,
    replayTotal: 2207,
    pages: 150,
    pagePositions: 1200,
    stepAnswered: 151,
    answered: 153,
    pace,
    ...extra,
  });

it('names each step, numbered from its plan, and only the step when a plan has one or the command left it', () => {
  const head = (f: Fields) => say(facts(f)).headline;
  // A sole device's Create.
  expect(head({ activity: 'check', step: 1 })).toBe(
    'Step 1 of 5: checking history on the service.',
  );
  expect(head({ activity: 'prepare', step: 2 })).toBe(
    'Step 2 of 5: reading uploads to make a snapshot.',
  );
  expect(head({ activity: 'send', step: 3 })).toBe('Step 3 of 5: saving and sending the snapshot.');
  expect(head({ activity: 'verify', step: 4 })).toBe(
    'Step 4 of 5: reading uploads to verify the snapshot.',
  );
  expect(head({ activity: 'record', step: 5 })).toBe(
    'Step 5 of 5: saving and sending the verification.',
  );
  // On an account with several devices, Create has three steps and Verify three.
  expect(head({ devices: 'several', steps: 3, activity: 'send', step: 3 })).toBe(
    'Step 3 of 3: saving and sending the snapshot.',
  );
  expect(
    head({ command: 'verify', devices: 'several', steps: 3, activity: 'verify', step: 2 }),
  ).toBe('Step 2 of 3: reading uploads to verify the snapshot.');
  // Resume, Prune and Discard.
  expect(head({ command: 'resume', steps: 3, activity: 'send-saved', step: 1 })).toBe(
    'Step 1 of 3: sending the saved snapshot.',
  );
  // Phase 887: a prune first reads what it would remove. No new sentence was written for it.
  expect(head({ command: 'prune', steps: 3, activity: 'verify', step: 2 })).toBe(
    'Step 2 of 3: reading uploads to verify the snapshot.',
  );
  expect(head({ command: 'prune', steps: 3, activity: 'prune', step: 3 })).toBe(
    'Step 3 of 3: removing covered history from the service.',
  );
  expect(head({ command: 'discard', steps: 2, activity: 'discard', step: 2 })).toBe(
    'Step 2 of 2: discarding the unfinished snapshot.',
  );
  // One step: no numbers. Check history, and Resume on an account with several devices.
  expect(head({ command: 'inspect', steps: 1, activity: 'check', step: 1 })).toBe(
    'Checking history on the service.',
  );
  expect(
    head({ command: 'resume', devices: 'several', steps: 1, activity: 'send-saved', step: 1 }),
  ).toBe('Sending the saved snapshot.');
  // Off the plan: the step is named and not numbered.
  expect(head({ command: 'discard', steps: 2, activity: 'send-saved', step: undefined })).toBe(
    'Sending the saved snapshot.',
  );
});

it('says how far a replay is and about how long is left, in rounded units, and never a figure before one is measured', () => {
  // Nothing measured: no figure.
  expect(say(facts({})).detail).toBe('Estimating the time left…');
  // A replay that has read no page yet: the count, and no figure.
  expect(say(reading(100, { checked: 0, pages: undefined, pagePositions: undefined })).detail).toBe(
    '0 of 2,207 uploads checked. Estimating the time left…',
  );
  // 100 ms a request: 127 requests left in this step (126 pages and the step's own work) and 283
  // after it (saving and sending 3, verifying 278, recording 2): about 13 s and 41 s.
  expect(say(reading(100)).detail).toBe(
    '1,200 of 2,207 uploads checked. At the current pace, about 20 seconds left in this step and about 50 seconds in all.',
  );
  // One a second: about 2 minutes 7 s and about 6 minutes 50 s, rounded up to whole minutes.
  expect(say(reading(1000)).detail).toBe(
    '1,200 of 2,207 uploads checked. At the current pace, about 3 minutes left in this step and about 7 minutes in all.',
  );
  // One in ten seconds: about 21 minutes in this step, more than an hour in all.
  expect(say(reading(10_000)).detail).toBe(
    '1,200 of 2,207 uploads checked. At the current pace, about 22 minutes left in this step and more than an hour in all.',
  );
  // Both past an hour read alike: one figure.
  expect(say(reading(30_000)).detail).toBe(
    '1,200 of 2,207 uploads checked. At the current pace, more than an hour left.',
  );
  // Seconds in tens, rounded up, never below ten; a minute; minutes rounded up.
  const left = (pace: number, activity: 'send' | 'record', step: number) =>
    say(
      facts({
        activity,
        step,
        stepAnswered: 2,
        answered: 300,
        replayTotal: 2207,
        pages: 552,
        pagePositions: 4414,
        pace,
      }),
    ).detail;
  // The last step, with its own work left: one figure.
  expect(left(1, 'record', 5)).toBe('At the current pace, about 10 seconds left.');
  expect(left(14_000, 'record', 5)).toBe('At the current pace, about 20 seconds left.');
  expect(left(30_000, 'record', 5)).toBe('At the current pace, about 30 seconds left.');
  expect(left(50_000, 'record', 5)).toBe('At the current pace, about 50 seconds left.');
  expect(left(50_001, 'record', 5)).toBe('At the current pace, about 1 minute left.');
  expect(left(60_000, 'record', 5)).toBe('At the current pace, about 1 minute left.');
  expect(left(60_001, 'record', 5)).toBe('At the current pace, about 2 minutes left.');
  expect(left(3_599_999, 'record', 5)).toBe('At the current pace, about 60 minutes left.');
  expect(left(3_600_000, 'record', 5)).toBe('At the current pace, more than an hour left.');
  // Two figures that read alike: one. A Verify with one page and its recording left, a second a
  // request: 2 s in this step, 4 s in all.
  expect(
    say(
      facts({
        command: 'verify',
        devices: 'several',
        steps: 3,
        activity: 'verify',
        step: 2,
        total: 2207,
        checked: 2200,
        replayTotal: 2207,
        pages: 275,
        pagePositions: 2200,
        stepAnswered: 276,
        answered: 278,
        pace: 1000,
      }),
    ).detail,
  ).toBe('2,200 of 2,207 uploads checked. At the current pace, about 10 seconds left.');
  // Never faster than the allowance refills: a request a millisecond reads as 62.5 ms a request.
  expect(left(1, 'send', 3)).toBe(
    'At the current pace, about 10 seconds left in this step and about 20 seconds in all.',
  );
  // The whole is not known (off the plan): the step only.
  expect(
    say(
      facts({
        command: 'discard',
        steps: 2,
        activity: 'send-saved',
        step: undefined,
        stepAnswered: 0,
        answered: 3,
        pace: 4000,
      }),
    ).detail,
  ).toBe('At the current pace, about 10 seconds left in this step; estimating the rest…');
});

it('says it is going slower only while most of the measured time went to waiting for the allowance', () => {
  const lastAt = 1_000_000;
  const busy = reading(1000, { waitedMs: 50_000, lastAt });
  expect(say(busy).slowed).toBe(
    'Going slower to stay within the service’s limits and leave room for syncing.',
  );
  expect(say(reading(1000, { waitedMs: 49_000, lastAt })).slowed).toBeUndefined();
  // A request waiting now counts too.
  expect(
    say(reading(1000, { waitedMs: 40_000, waitingSince: lastAt - 1000, lastAt }), lastAt + 30_000)
      .slowed,
  ).toBeDefined();
  // Nothing measured, nothing said.
  expect(say(facts({ waitingSince: 1 }), 100_000).slowed).toBeUndefined();
});

it('every sentence is a step, a count, an estimate or the reason it is slower, never a promise', () => {
  const samples: string[] = [];
  for (const pace of [1, 50, 500, 1000, 9000, 10_000, 60_000])
    for (const now of [0, 5000, 60_000, 600_000]) {
      const s = say(reading(pace, { waitedMs: pace * 90 }), 1_000_000_000_000 + now);
      samples.push(s.headline, s.detail, ...(s.slowed ? [s.slowed] : []));
    }
  for (const text of samples) {
    expect(text).not.toMatch(
      /\b(will|done in|finish(es|ed)? (at|by|in)|less than|only|at most|remaining:|0 seconds)\b/i,
    );
    expect(text).toMatch(
      /^(Step \d of \d: [a-z ]+\.|[0-9,]+ of [0-9,]+ uploads checked\. (At the current pace, (about \d+ (seconds?|minutes?)|more than an hour) left( in this step and (about \d+ (seconds?|minutes?)|more than an hour) in all)?\.|Estimating the time left…)|Going slower to stay within the service’s limits and leave room for syncing\.)$/,
    );
  }
});

/** A Worker view the test drives, as the session bridge's is. */
function view() {
  let status: HistoryCommandFacts | undefined;
  const listeners = new Set<() => void>();
  const v: HistoryCommandView = {
    get status() {
      return status;
    },
    onStatus(fn) {
      listeners.add(fn);
      return () => listeners.delete(fn);
    },
  };
  return {
    v,
    set(next: HistoryCommandFacts | undefined) {
      status = next;
      for (const fn of [...listeners]) fn();
    },
  };
}
async function mount(progress?: HistoryCommandView) {
  (globalThis as any).IS_REACT_ACT_ENVIRONMENT = true;
  const host = document.createElement('div');
  document.body.append(host);
  const root = createRoot(host);
  let answer!: (s: HistoryMaintenanceStatus) => void, refuse!: (e: unknown) => void;
  const run = vi.fn(
    (_command: HistoryMaintenanceCommand) =>
      new Promise<HistoryMaintenanceStatus>((yes, no) => {
        answer = yes;
        refuse = no;
      }),
  );
  await act(async () =>
    root.render(<AccountHistory run={run} {...(progress ? { progress } : {})} />),
  );
  await act(async () => host.querySelector('button')!.click());
  const press = async (label: string) => {
    const b = [...host.querySelectorAll('button')].find((x) => x.textContent === label)!;
    await act(async () => b.click());
  };
  return {
    host,
    run,
    press,
    answer: async (s: HistoryMaintenanceStatus) => act(async () => answer(s)),
    refuse: async (e: unknown) => act(async () => refuse(e)),
    status: () => host.querySelector('[role="status"]')?.textContent,
    alert: () => host.querySelector('[role="alert"]')?.textContent,
    notes: () => [...host.querySelectorAll('section > p.menu-note')].map((p) => p.textContent),
    bar: () => host.querySelector('progress'),
    unmount: async () => {
      await act(async () => root.unmount());
      host.remove();
    },
  };
}
const OPENING = [
  'Save a verified encrypted snapshot of your account’s writing. If this account has another approved device, a snapshot made here is verified there: on that device, choose Check history, then Verify history snapshot.',
  'After two snapshots are verified, you can remove older covered encrypted history from the service. The two latest snapshots and their remaining updates are kept.',
];

it('shows the running command’s step, count, estimate and bar, updates them each second, and after it the status exactly as before', async () => {
  vi.useFakeTimers({
    now: 2_000_000,
    toFake: ['Date', 'setInterval', 'clearInterval', 'setTimeout', 'clearTimeout'],
  });
  const w = view();
  const m = await mount(w.v);
  try {
    expect(m.notes().slice(0, 2)).toEqual(OPENING);
    await m.press('Check history');
    await m.answer({ sequence: 0, pending: 'none', canDiscard: false });
    expect(m.status()).toBe('No verified history snapshot yet.');
    await m.press('Create history snapshot');
    // Before any facts: the earlier sentence.
    expect(m.status()).toBe('Checking and saving history…');
    // Facts of another kind of command, or of one that began before the press, are not shown.
    await act(async () => w.set(facts({ command: 'verify', steps: 3, since: Date.now() + 5 })));
    expect(m.status()).toBe('Checking and saving history…');
    await act(async () => w.set(facts({ since: Date.now() - 10_000 })));
    expect(m.status()).toBe('Checking and saving history…');
    // The command's own.
    const began = Date.now() + 10;
    await act(async () => w.set(facts({ since: began })));
    expect(m.status()).toBe('Step 1 of 5: checking history on the service.');
    expect(m.notes()).toEqual([
      ...OPENING,
      'Step 1 of 5: checking history on the service.',
      'Estimating the time left…',
    ]);
    expect(m.bar()).toBeNull();
    const lastAt = Date.now() + 20;
    await act(async () => w.set(reading(1000, { since: began, lastAt })));
    expect(m.status()).toBe('Step 2 of 5: reading uploads to make a snapshot.');
    expect(m.notes().at(-1)).toBe(
      '1,200 of 2,207 uploads checked. At the current pace, about 3 minutes left in this step and about 7 minutes in all.',
    );
    expect(m.bar()).toMatchObject({ value: 1200, max: 2207 });
    expect(m.bar()!.getAttribute('aria-label')).toBe('Uploads checked');
    // No new facts for a long while: the clock alone moves the figure up, never down past it.
    await act(async () => vi.advanceTimersByTimeAsync(300_000));
    expect(m.notes().at(-1)).toMatch(
      /^1,200 of 2,207 uploads checked\. At the current pace, about \d+ minutes left in this step and about \d+ minutes in all\.$/,
    );
    const minutes = Number(
      m
        .notes()
        .at(-1)!
        .match(/about (\d+) minutes in all/)![1],
    );
    expect(minutes).toBeGreaterThan(7);
    // Slower for a reason it knows: said in a line of its own.
    await act(async () =>
      w.set(reading(1000, { since: began, lastAt: Date.now(), waitedMs: 90_000 })),
    );
    expect(m.notes().at(-1)).toBe(
      'Going slower to stay within the service’s limits and leave room for syncing.',
    );
    // The command ends: the status exactly as before, no progress, no bar.
    await m.answer({ sequence: 1, pending: 'none', canDiscard: false });
    expect(m.status()).toBe('Verified snapshot 1 is saved.');
    expect(m.notes()).toEqual([...OPENING, 'Verified snapshot 1 is saved.']);
    expect(m.bar()).toBeNull();
    // The facts still showing after the end change nothing.
    await act(async () => w.set(reading(10, { since: began })));
    expect(m.status()).toBe('Verified snapshot 1 is saved.');
  } finally {
    await m.unmount();
  }
});

it('without a progress view, or with none of its own, says what it said before', async () => {
  const m = await mount();
  try {
    await m.press('Check history');
    expect(m.status()).toBe('Checking and saving history…');
    await m.answer({ sequence: 2, pending: 'none', canDiscard: false });
    expect(m.status()).toBe('Verified snapshot 2 is saved.');
  } finally {
    await m.unmount();
  }
});

// Refusal sentences as they read before phase 579, word for word (test/accountHistory.test.tsx).
const allowed = 4 * 1024 * 1024,
  bound = 4096;
const REFUSALS: [HistoryMaintenanceStatus, string][] = [
  [
    {
      sequence: 2,
      pending: 'none',
      canDiscard: false,
      tooLarge: { snapshot: 'latest', needed: 4_800_000, allowed },
    },
    'The latest verified snapshot is too large for devices to install (4.6 MiB; this version installs snapshots of up to 4.0 MiB). Covered service history cannot be removed while it is the latest snapshot. Your writing is unchanged.',
  ],
  [
    {
      sequence: 0,
      pending: 'none',
      canDiscard: false,
      tooLarge: { snapshot: 'new', needed: 4_800_000, allowed },
    },
    'This workspace is too large for a history snapshot. Installing one on your other devices would take 4.6 MiB, and this version installs snapshots of up to 4.0 MiB. Nothing was saved or sent. Your writing is unchanged.',
  ],
  [
    {
      sequence: 0,
      pending: 'resume',
      canDiscard: true,
      tooLarge: { snapshot: 'saved', needed: 4_800_000, allowed },
    },
    `The saved snapshot is too large for your other devices to install (4.6 MiB; this version installs snapshots of up to 4.0 MiB), so it was not sent. Discard it. Your writing is unchanged. ${HISTORY_DISCARD_EFFECT}`,
  ],
  [
    {
      sequence: 0,
      pending: 'verify',
      canDiscard: false,
      tooLarge: { snapshot: 'pending', needed: 4_800_000, allowed },
    },
    'The snapshot waiting for verification is too large for devices to install (4.6 MiB; this version installs snapshots of up to 4.0 MiB), so it was not verified. It can be discarded from the device that made it. Your writing is unchanged.',
  ],
  [
    {
      sequence: 0,
      pending: 'none',
      canDiscard: false,
      replay: { snapshot: 'new', needed: 4097, allowed: bound },
    },
    'Making a snapshot on this device would replay 4,097 positions, and a snapshot can replay at most 4,096. Nothing was saved or sent. Your writing is unchanged.',
  ],
  [
    {
      sequence: 0,
      pending: 'verify',
      canDiscard: false,
      replay: { snapshot: 'pending', needed: 5000, allowed: bound },
    },
    'Verifying this snapshot on this device would replay 5,000 positions, and a snapshot can replay at most 4,096, so it was not verified. It can be discarded from the device that made it. Your writing is unchanged.',
  ],
  [
    { sequence: 1, pending: 'verify', canDiscard: false, raced: true },
    'Another device made a snapshot while this one was being prepared, so this one was not saved or sent. Your writing is unchanged. A snapshot is ready for this device to verify.',
  ],
  [
    { sequence: 1, pending: 'resume', canDiscard: true, saved: 'blocked' },
    `This device has a saved snapshot it cannot send, because another device’s snapshot is waiting for verification. Discard it here, then verify the other snapshot. ${HISTORY_DISCARD_EFFECT}`,
  ],
  [
    { sequence: 1, pending: 'resume', canDiscard: true, saved: 'superseded' },
    `This device has a saved snapshot that can no longer be sent, because the service has verified another snapshot since it was made. Discard it. ${HISTORY_DISCARD_EFFECT}`,
  ],
  [
    { sequence: 1, pending: 'resume', canDiscard: true, saved: 'stale' },
    `This device has a saved snapshot that can no longer be sent, because the account changed after it was made. Discard it. ${HISTORY_DISCARD_EFFECT}`,
  ],
  [
    { sequence: 1, pending: 'resume', canDiscard: true, saved: 'cancelling' },
    'A snapshot discarded on this device still has to be cancelled on the service. Finish discarding. Your writing is unchanged.',
  ],
  [
    { sequence: 1, pending: 'none', canDiscard: false, positions: { since: 4097, allowed: bound } },
    'Verified snapshot 1 is saved. The service has accepted 4,097 positions (uploads from your devices) since the last verified snapshot, more than the 4,096 a snapshot can cover. No snapshot can be made, so older service history cannot be removed. Your writing is unchanged.',
  ],
  [
    { sequence: 1, pending: 'none', canDiscard: false, positions: { since: 3073, allowed: bound } },
    'Verified snapshot 1 is saved. The service has accepted 3,073 positions (uploads from your devices) since the last verified snapshot. A snapshot can cover at most 4,096, so make one soon: past that, no snapshot can be made and older service history can never be removed.',
  ],
  [
    { sequence: 0, pending: 'stale', canDiscard: true },
    `The account changed. Discard this unfinished snapshot before preparing another. ${HISTORY_DISCARD_EFFECT}`,
  ],
];

it('every refusal and failure reads exactly as before, after a command whose progress was shown', async () => {
  const w = view();
  const m = await mount(w.v);
  try {
    for (const [status, sentence] of REFUSALS) {
      expect(historyStatusMessage(status)).toBe(sentence);
      await m.press('Check history');
      await act(async () => w.set(facts({ command: 'inspect', steps: 1, since: Date.now() + 1 })));
      expect(m.status()).toBe('Checking history on the service.');
      await m.answer(status);
      expect(m.status(), sentence).toBe(sentence);
    }
    const last = m.status();
    for (const code of HISTORY_FAILURES) {
      await m.press('Check history');
      await act(async () =>
        w.set(
          reading(100, {
            command: 'inspect',
            steps: 1,
            activity: 'check',
            step: 1,
            total: undefined,
            checked: undefined,
            since: Date.now() + 1,
          }),
        ),
      );
      expect(m.status()).toBe('Checking history on the service.');
      await m.refuse(new WorkerChannelError(code));
      expect(m.alert(), code).toBe(HISTORY_FAILURE_MESSAGES[code]);
      // A failure chooses a sentence only: the last status stays as it was.
      expect(m.status()).toBe(last);
    }
  } finally {
    await m.unmount();
  }
});

const how =
  'On that device, choose History maintenance under Data in the menu, then Check history, then Verify history snapshot.';
const until =
  'Until it is verified, no device installs it, and it does not count toward the two verified snapshots that removing older history needs.';
it('says a snapshot waits for another device in words a person can act on, and never beside a bound warning that contradicts it', () => {
  // Right after Create or Resume on an account with several devices.
  const waiting: HistoryMaintenanceStatus = {
    sequence: 1,
    pending: 'waiting',
    canDiscard: true,
    saved: 'waiting',
  };
  expect(historyStatusMessage(waiting)).toBe(
    `Snapshot saved. Verify it from another approved device. ${how} ${until} ${HISTORY_DISCARD_EFFECT}`,
  );
  // After Check history on the device that made it.
  const saved: HistoryMaintenanceStatus = {
    sequence: 1,
    pending: 'resume',
    canDiscard: true,
    saved: 'waiting',
  };
  expect(historyStatusMessage(saved)).toBe(
    `This device’s snapshot is on the service, waiting for verification. Verify it from another approved device. ${how} If this is the account’s only device, choose Resume history snapshot to verify it here. ${until} ${HISTORY_DISCARD_EFFECT}`,
  );
  const accepted = (n: string) =>
    `The service has accepted ${n} positions (uploads from your devices) since the last verified snapshot`;
  const after = 'Once the waiting snapshot is verified, only uploads after it count toward that.';
  for (const status of [waiting, saved]) {
    // Under three quarters of the bound: the count, as before.
    expect(
      historyStatusMessage({ ...status, positions: { since: 3072, allowed: bound } }).endsWith(
        `${HISTORY_DISCARD_EFFECT} ${accepted('3,072')}.`,
      ),
    ).toBe(true);
    // Near the bound: what verifying the waiting snapshot does, not "make one soon".
    const near = historyStatusMessage({ ...status, positions: { since: 3073, allowed: bound } });
    expect(
      near.endsWith(`${accepted('3,073')}. A snapshot can cover at most 4,096. ${after}`),
    ).toBe(true);
    // Past it: not "no snapshot can be made", since one is waiting.
    const past = historyStatusMessage({ ...status, positions: { since: 4097, allowed: bound } });
    expect(
      past.endsWith(`${accepted('4,097')}, more than the 4,096 a new snapshot can cover. ${after}`),
    ).toBe(true);
    for (const text of [near, past])
      expect(text).not.toMatch(/make one soon|No snapshot can be made/);
  }
  // Without a waiting snapshot the bound sentences are the earlier ones.
  expect(historyPositionsMessage({ since: 3073, allowed: bound }, true)).toContain(
    'so make one soon',
  );
  expect(historyPositionsMessage({ since: 4097, allowed: bound }, true)).toContain(
    'No snapshot can be made',
  );
  // Another device's snapshot that this device can verify keeps its earlier sentence.
  expect(historyStatusMessage({ sequence: 1, pending: 'verify', canDiscard: false })).toBe(
    'A snapshot is ready for this device to verify.',
  );
  // A saved snapshot that is not waiting (its reply was lost after the service verified it) too.
  expect(historyStatusMessage({ sequence: 1, pending: 'resume', canDiscard: false })).toBe(
    'Saved snapshot progress is ready to resume.',
  );
});
