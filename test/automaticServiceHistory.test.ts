// @vitest-environment node
import { afterEach, expect, it, vi } from 'vitest';
import { readFileSync } from 'node:fs';
import { CoverageIdentityConflict } from '../src/crdt/localBaselineError';
import {
  AUTOMATIC_HISTORY_CONDITIONS as CONDITIONS,
  automaticHistoryUnmet,
  createAutomaticServiceHistory,
  hasAutomaticServiceHistory,
  SERVICE_HISTORY_QUIET_MS as QUIET,
  SERVICE_HISTORY_MIN_UPLOADS as MIN,
  SERVICE_HISTORY_CREATE_DELAY_MS as DELAY,
  SERVICE_HISTORY_RETRY_MS as RETRY,
  SERVICE_HISTORY_BUSY_WAIT_MS as BUSY,
  SERVICE_HISTORY_OPENING_MS as OPENING,
  type AutomaticHistoryCondition,
} from '../src/account/automaticHistoryMaintenance';
import type {
  HistoryMaintenanceStatus,
  HistoryMaintenanceCommand,
} from '../src/account/historyMaintenance';

afterEach(() => {
  vi.useRealTimers();
  vi.unstubAllEnvs();
});
/** The hour phase 126 kept between two Creates in one session; phase 584 removed it. */
const INTERVAL = 60 * 60000;
const none = (sequence = 0): HistoryMaintenanceStatus => ({
  sequence,
  pending: 'none',
  canDiscard: false,
});
const pending = (value: HistoryMaintenanceStatus['pending']): HistoryMaintenanceStatus => ({
  sequence: 0,
  pending: value,
  canDiscard: true,
});
function fixture(
  onDiscard?: (target: string | undefined) => void,
  ownHash = () => 'ab'.repeat(32),
) {
  vi.useFakeTimers();
  vi.setSystemTime(0);
  // Phase 580: the owner names the conditions that do not hold; `ready(false)` fails them all.
  let unmet: readonly AutomaticHistoryCondition[] = [];
  // The owner's local-retention hint, which the scheduler no longer reads (phase 584). It is still
  // passed, as before, so that a wrong variant that counts it again meets it.
  let hint: { revision: number; records: number } | undefined = { revision: 0, records: MIN };
  // Phase 584: what every inspection's answer says about uploads since the latest verified snapshot,
  // as the real owner's always does (`positions`), unless the answer names its own. No delay unless
  // a case draws one.
  let since: number | undefined = MIN,
    draw = () => 0;
  let answer: (
    command: HistoryMaintenanceCommand,
  ) => Promise<HistoryMaintenanceStatus> = async () => none();
  const commands: string[] = [],
    controller = new AbortController();
  /** When each command started and ended, and the most running at once. */
  const runs: { command: string; at: number; end?: number }[] = [];
  let retainedAdmission: number | undefined;
  let active = 0,
    most = 0;
  const run = createAutomaticServiceHistory({
    signal: controller.signal,
    observe: () => ({ unmet, hint }),
    run: async ({ command: c, discardTarget, observedOwn, observedAdmission, pruneTarget }) => {
      if (c === 'discard') {
        if (onDiscard) onDiscard(discardTarget);
        else expect(discardTarget).toBe(ownHash());
      }
      commands.push(c);
      const entry: (typeof runs)[number] = { command: c, at: Date.now() };
      runs.push(entry);
      most = Math.max(most, ++active);
      try {
        const result = await answer(c);
        if (
          ['verify', 'create', 'resume'].includes(c) &&
          result.pending === 'none' &&
          !result.raced &&
          result.sequence >= 2
        )
          retainedAdmission = result.sequence;
        if (c === 'prune') {
          expect(pruneTarget).toBe(retainedAdmission?.toString(16).padStart(64, '0'));
          if (result.pruned) retainedAdmission = undefined;
        } else if (result.sequence === retainedAdmission && result.pending === 'none') {
          observedAdmission!(retainedAdmission.toString(16).padStart(64, '0'));
        }
        if (result.saved || result.tooLarge?.snapshot === 'saved') observedOwn(ownHash());
        return c === 'inspect' && result.positions === undefined && since !== undefined
          ? { ...result, positions: { since, allowed: 4096 } }
          : result;
      } finally {
        active--;
        entry.end = Date.now();
      }
    },
    random: () => draw(),
    retryable: (e) => e === 'network',
    raced: (e) => e === 'raced',
    refused: (e) => e === 'refused',
  });
  return {
    run,
    retainedAdmission: (n: number) => {
      retainedAdmission = n;
    },
    commands,
    runs,
    most: () => most,
    controller,
    ready: (v: boolean) => {
      unmet = v ? [] : CONDITIONS;
    },
    unmet: (v: readonly AutomaticHistoryCondition[]) => {
      unmet = v;
    },
    hint: (v: typeof hint) => {
      hint = v;
    },
    uploads: (v: number | undefined) => {
      since = v;
    },
    random: (v: () => number) => {
      draw = v;
    },
    answer: (v: typeof answer) => {
      answer = v;
    },
    tick: (n: number) => vi.advanceTimersByTimeAsync(n),
  };
}
it('requires a separate explicit experimental opt-in', () => {
  for (const value of ['', '0', 'true', '1']) {
    vi.stubEnv('VITE_ACCOUNT_HISTORY_AUTO', value);
    expect(hasAutomaticServiceHistory()).toBe(value === '1');
  }
});
it('inspects once after quiet even without growth and never polls an unchanged catalog', async () => {
  const f = fixture();
  f.uploads(MIN - 1);
  f.run.refresh();
  await f.tick(QUIET - 1);
  expect(f.commands).toEqual([]);
  await f.tick(1);
  expect(f.commands).toEqual(['inspect']);
  await f.tick(INTERVAL * 2);
  expect(f.commands).toEqual(['inspect']);
  expect(vi.getTimerCount()).toBe(0);
  f.run.dispose();
});
it('rechecks readiness and quiet without prompting or retaining authority', async () => {
  const f = fixture();
  f.uploads(0);
  f.run.refresh();
  f.ready(false);
  await f.tick(QUIET);
  expect(f.commands).toEqual([]);
  f.ready(true);
  f.run.activity();
  await f.tick(QUIET - 1);
  expect(f.commands).toEqual([]);
  f.hint({ revision: 0, records: 0 });
  await f.tick(1);
  expect(f.commands).toEqual(['inspect']);
  f.run.dispose();
});
it('creates when an inspection shows the threshold, needs no hour between Creates, and waits for a new event (phase 584, amending phase 126; control: before, the hour held the second)', async () => {
  const f = fixture();
  let sequence = 0;
  f.answer(async (c) =>
    c === 'create'
      ? none(++sequence)
      : c === 'prune'
        ? { ...none(sequence), pruned: true }
        : none(sequence),
  );
  f.run.refresh();
  await f.tick(QUIET);
  expect(f.commands).toEqual(['inspect', 'create']);
  // The service accepts 1,024 more uploads (and 1,024 more local records, so that before this phase
  // only the hour held the next Create). Status changes alone never look again.
  f.hint({ revision: 0, records: MIN * 2 });
  f.run.refresh();
  await f.tick(1000);
  expect(f.commands).toHaveLength(2);
  // An account notification a second later: it looks, and creates at once.
  f.run.hint();
  await f.tick(0);
  expect(f.commands).toEqual(['inspect', 'create', 'inspect', 'create', 'prune']);
  expect(f.runs[3]!.at - f.runs[1]!.at).toBe(1000);
  f.run.dispose();
});
it('parks a producer waiting for another device, even with large growth and routine refreshes', async () => {
  const f = fixture();
  f.answer(async () => pending('waiting'));
  f.run.refresh();
  await f.tick(QUIET);
  f.run.refresh();
  f.run.activity();
  await f.tick(INTERVAL * 3);
  expect(f.commands).toEqual(['inspect']);
  expect(f.run.status.reason).toBe('peer');
  expect(vi.getTimerCount()).toBe(0);
  f.answer(async () => none());
  f.run.hint();
  await f.tick(0);
  expect(f.commands).toEqual(['inspect', 'inspect', 'create']);
  f.run.dispose();
});
it('keeps observed service growth due when local reduction resets the physical suffix', async () => {
  const f = fixture();
  f.run.refresh();
  f.hint({ revision: 1, records: 0 });
  f.run.refresh();
  await f.tick(QUIET);
  expect(f.commands).toEqual(['inspect', 'create']);
  f.run.refresh();
  await f.tick(INTERVAL);
  expect(f.commands).toHaveLength(2);
  f.run.dispose();
});
it('keeps scheduling growth across custody refresh without treating it as authorization', async () => {
  const f = fixture();
  f.answer(async (c) => {
    if (c === 'inspect') f.hint(undefined);
    return none();
  });
  f.run.refresh();
  await f.tick(QUIET);
  expect(f.commands).toEqual(['inspect', 'create']);
  f.run.dispose();
});
it('never discards stale progress, never verifies its own waiting proposal', async () => {
  const f = fixture();
  f.answer(async () => pending('stale'));
  f.run.refresh();
  await f.tick(QUIET);
  await f.tick(INTERVAL);
  expect(f.commands).toEqual(['inspect']);
  expect(f.run.status.reason).toBe('stale');
  expect(f.run.status.history?.canDiscard).toBe(true);
  f.run.dispose();
});
it('resumes exact saved owner work and admits peer work through existing commands', async () => {
  for (const next of ['resume', 'verify'] as const) {
    const f = fixture();
    f.hint({ revision: 0, records: 0 });
    f.answer(async (c) => (c === 'inspect' ? pending(next) : none(1)));
    f.run.refresh();
    await f.tick(QUIET);
    expect(f.commands).toEqual(['inspect', next]);
    f.run.dispose();
  }
});
it('delegates pruning only after two snapshots and deduplicates an unchanged sequence', async () => {
  const f = fixture();
  f.retainedAdmission(2);
  f.uploads(0);
  f.answer(async (c) => (c === 'prune' ? { ...none(2), pruned: true } : none(2)));
  f.run.refresh();
  await f.tick(QUIET);
  f.run.hint();
  await f.tick(0);
  expect(f.commands).toEqual(['inspect', 'prune', 'inspect']);
  f.run.dispose();
});
it('continues a partial prune without an event and stops scheduling after the confirmed reply', async () => {
  const f = fixture();
  f.retainedAdmission(2);
  f.uploads(0);
  let steps = 0;
  f.answer(async (command) => {
    if (command !== 'prune') return none(2);
    return ++steps === 1
      ? { ...none(2), prunePending: '2'.padStart(64, '0') }
      : { ...none(2), pruned: true };
  });
  f.run.refresh();
  await f.tick(QUIET);
  expect(f.commands).toEqual(['inspect', 'prune']);
  await f.tick(999);
  expect(steps).toBe(1);
  await f.tick(1);
  expect(f.commands).toEqual(['inspect', 'prune', 'prune']);
  await f.tick(2 * RETRY);
  expect(f.commands).toHaveLength(3);
  f.run.dispose();
});
it('refuses progress for a different saved admission', async () => {
  const f = fixture();
  f.retainedAdmission(2);
  f.uploads(0);
  f.answer(async (c) =>
    c === 'prune' ? { ...none(2), prunePending: '3'.padStart(64, '0') } : none(2),
  );
  f.run.refresh();
  await f.tick(QUIET);
  expect(f.run.status.phase).toBe('halted');
  await f.tick(2 * RETRY);
  expect(f.commands).toEqual(['inspect', 'prune']);
  f.run.dispose();
});
it('input and newer control evidence stop the action chain and force a fresh inspect', async () => {
  const f = fixture();
  let done!: (v: HistoryMaintenanceStatus) => void;
  f.answer(
    () =>
      new Promise((resolve) => {
        done = resolve;
      }),
  );
  f.run.refresh();
  await f.tick(QUIET);
  f.run.activity();
  f.run.hint();
  done(none(2));
  await f.tick(QUIET - 1);
  expect(f.commands).toEqual(['inspect']);
  f.answer(async () => none(1));
  await f.tick(1);
  expect(f.commands).toEqual(['inspect', 'inspect', 'create']);
  f.run.dispose();
});
it('backs off transport failures without polling or letting repeated hints erase the clock', async () => {
  const f = fixture();
  f.answer(async () => {
    throw 'network';
  });
  f.run.refresh();
  await f.tick(QUIET);
  await f.tick(RETRY * 10);
  expect(f.commands).toEqual(['inspect']);
  f.run.hint();
  await f.tick(0);
  expect(f.commands).toHaveLength(2);
  f.run.hint();
  await f.tick(RETRY * 2 - 1);
  expect(f.commands).toHaveLength(2);
  await f.tick(1);
  expect(f.commands).toHaveLength(3);
  f.run.dispose();
});
it('phase 884: stops for the session, and says why, when two edits claim one identifier', async () => {
  const f = fixture();
  f.uploads(0);
  f.answer(async () => {
    throw new CoverageIdentityConflict();
  });
  f.run.refresh();
  await f.tick(QUIET);
  f.run.hint();
  await f.tick(INTERVAL);
  expect(f.commands).toEqual(['inspect']);
  expect(f.run.status).toEqual({ phase: 'halted', reason: 'coverage-identity-conflict' });
  f.run.dispose();
});
it('halts on integrity/unknown owner failures and ignores late closed results', async () => {
  const f = fixture();
  f.answer(async () => {
    throw Error('do not expose private diagnostics');
  });
  f.run.refresh();
  await f.tick(QUIET);
  f.run.hint();
  await f.tick(INTERVAL);
  expect(f.commands).toEqual(['inspect']);
  expect(f.run.status).toEqual({ phase: 'halted', reason: 'owner-error' });
  f.run.dispose();
  const g = fixture();
  let done!: (v: HistoryMaintenanceStatus) => void;
  g.answer(
    () =>
      new Promise((resolve) => {
        done = resolve;
      }),
  );
  g.run.refresh();
  await g.tick(QUIET);
  g.controller.abort();
  done(none(9));
  await g.tick(0);
  expect(g.run.status).toEqual({ phase: 'closed', reason: undefined });
  expect(vi.getTimerCount()).toBe(0);
});
it('keeps retry escalation when inspection succeeds but the mutation stays unavailable', async () => {
  const f = fixture();
  f.answer(async (c) => {
    if (c === 'create') throw 'network';
    return none();
  });
  f.run.refresh();
  await f.tick(QUIET);
  f.run.hint();
  await f.tick(RETRY);
  expect(f.commands).toEqual(['inspect', 'create', 'inspect', 'create']);
  f.run.hint();
  await f.tick(RETRY * 2 - 1);
  expect(f.commands).toHaveLength(4);
  await f.tick(1);
  expect(f.commands).toHaveLength(6);
  f.run.dispose();
});
it('refuses an unconfirmed prune instead of repeatedly treating it as permission', async () => {
  const f = fixture();
  f.retainedAdmission(2);
  f.hint({ revision: 0, records: 0 });
  f.answer(async () => none(2));
  f.run.refresh();
  await f.tick(QUIET);
  expect(f.commands).toEqual(['inspect', 'prune']);
  expect(f.run.status.phase).toBe('halted');
  f.run.dispose();
});
it('keeps status snapshots isolated and observer failures outside the owner', async () => {
  const f = fixture();
  f.hint({ revision: 0, records: 0 });
  const answer = none(1);
  f.answer(async () => answer);
  f.run.onStatus(() => {
    throw Error('observer');
  });
  f.run.refresh();
  await f.tick(QUIET);
  answer.sequence = 42;
  expect(f.run.status.history?.sequence).toBe(1);
  expect(Object.isFrozen(f.run.status.history)).toBe(true);
  f.run.dispose();
});

// Phase 568: an ordinary race between devices, refused outcomes, and the producer's own proposal.
const own = (
  sequence: number,
  value: HistoryMaintenanceStatus['pending'],
  saved?: HistoryMaintenanceStatus['saved'],
): HistoryMaintenanceStatus => ({
  sequence,
  pending: value,
  canDiscard: true,
  ...(saved ? { saved } : {}),
});
it('looks again on a later event after the account moved, under the same backoff, and never halts', async () => {
  const f = fixture();
  f.uploads(0);
  let moves = 2;
  f.answer(async () => {
    if (moves-- > 0) throw 'raced';
    return none(1);
  });
  f.run.refresh();
  await f.tick(QUIET);
  expect(f.run.status).toMatchObject({ phase: 'idle', reason: 'raced' });
  await f.tick(RETRY * 10);
  expect(f.commands).toEqual(['inspect']);
  // The other device's notification arrives after the first backoff step: a fresh inspection.
  f.run.hint();
  await f.tick(0);
  expect(f.commands).toHaveLength(2);
  expect(f.run.status).toMatchObject({ phase: 'idle', reason: 'raced' });
  // A second race escalates exactly as a connection failure would.
  f.run.hint();
  await f.tick(RETRY * 2 - 1);
  expect(f.commands).toHaveLength(2);
  await f.tick(1);
  expect(f.commands).toEqual(['inspect', 'inspect', 'inspect']);
  expect(f.run.status).toMatchObject({ phase: 'idle', reason: undefined });
  expect(f.run.status.history?.sequence).toBe(1);
  // Anything not classified as a race still halts.
  f.answer(async () => {
    throw Error('integrity');
  });
  f.run.hint();
  await f.tick(0);
  expect(f.run.status).toMatchObject({ phase: 'halted', reason: 'owner-error' });
  f.run.dispose();
});
it('keeps a create refused past the replay bound or as too large, and does not repeat it until the catalog changes', async () => {
  for (const outcome of [
    { replay: { snapshot: 'new', needed: 4097, allowed: 4096 } },
    { tooLarge: { snapshot: 'new', needed: 2_000_000, allowed: 1_400_000 } },
  ] as const) {
    const f = fixture();
    let sequence = 0;
    f.answer(async (c) =>
      c === 'create' ? { ...none(sequence), ...structuredClone(outcome) } : none(sequence),
    );
    f.run.refresh();
    await f.tick(QUIET);
    expect(f.commands).toEqual(['inspect', 'create']);
    expect(f.run.status.history).toMatchObject(outcome);
    // Growth and the hour would otherwise start the same Create on the next event.
    f.hint({ revision: 0, records: MIN * 8 });
    await f.tick(INTERVAL);
    for (let i = 0; i < 3; i++) {
      f.run.hint();
      await f.tick(0);
    }
    expect(f.commands).toEqual(['inspect', 'create', 'inspect', 'inspect', 'inspect']);
    expect(f.run.status.history).toMatchObject(outcome);
    // The catalog changes and changes back (another device's proposal went stale and was then
    // discarded): the refusal is no longer shown, and creating may be tried once more.
    let state: HistoryMaintenanceStatus['pending'] = 'stale';
    f.answer(async (c) =>
      c === 'create'
        ? { ...none(sequence), ...structuredClone(outcome) }
        : { ...none(sequence), pending: state },
    );
    f.run.hint();
    await f.tick(0);
    expect(f.commands.slice(5)).toEqual(['inspect']);
    expect(f.run.status.history).toEqual({ sequence: 0, pending: 'stale', canDiscard: false });
    state = 'none';
    f.run.hint();
    await f.tick(0);
    expect(f.commands.slice(6)).toEqual(['inspect', 'create']);
    expect(f.run.status.history).toMatchObject(outcome);
    // Another device's snapshot is admitted: a new sequence ends the park too.
    sequence = 1;
    f.hint({ revision: 0, records: MIN * 16 });
    await f.tick(INTERVAL);
    f.run.hint();
    await f.tick(0);
    expect(f.commands.slice(8)).toEqual(['inspect', 'create']);
    f.run.dispose();
  }
});
it('does not repeat a verify or resume refused for the same catalog, within a turn or on later events', async () => {
  // Phase 590: a Resume refused because this device's saved snapshot is too large to install is no
  // longer parked; that snapshot is discarded (the phase 590 cases below).
  for (const [command, outcome] of [
    ['verify', { tooLarge: { snapshot: 'pending', needed: 2_000_000, allowed: 1_400_000 } }],
    ['verify', { replay: { snapshot: 'pending', needed: 4097, allowed: 4096 } }],
    ['resume', { replay: { snapshot: 'pending', needed: 4097, allowed: 4096 } }],
  ] as const) {
    const f = fixture();
    f.hint({ revision: 0, records: 0 });
    let catalog = own(0, command);
    f.answer(async (c) => (c === command ? { ...catalog, ...structuredClone(outcome) } : catalog));
    f.run.refresh();
    await f.tick(QUIET);
    f.run.hint();
    await f.tick(0);
    expect(f.commands).toEqual(['inspect', command, 'inspect']);
    expect(f.run.status.history).toMatchObject(outcome);
    catalog = own(1, command);
    f.run.hint();
    await f.tick(0);
    expect(f.commands.slice(3)).toEqual(['inspect', command]);
    f.run.dispose();
  }
});
it('does not verify or resume again a pending snapshot it refused for holding writing the service did not accept, until the catalog changes (phase 571)', async () => {
  // Only the device that made such a snapshot can discard it, and every check of the same snapshot
  // would be refused the same way. At 0976dd619 the refusal halted the scheduler for the session.
  for (const command of ['verify', 'resume'] as const) {
    const f = fixture();
    f.uploads(0);
    let catalog = own(0, command),
      refusals = 0;
    f.answer(async (c) => {
      if (c !== command) return catalog;
      if (catalog.sequence === 0 && catalog.pending === command && refusals++ < 1) throw 'refused';
      return none(1);
    });
    f.run.refresh();
    await f.tick(QUIET);
    expect(f.commands).toEqual(['inspect', command]);
    expect(f.run.status).toMatchObject({ phase: 'idle', reason: 'refused' });
    expect(f.run.status.history).toEqual(catalog);
    // Account notifications, the backoff and the hour: it looks, and does not check that snapshot again.
    for (let i = 0; i < 3; i++) {
      f.run.hint();
      await f.tick(0);
    }
    await f.tick(RETRY * 32 + INTERVAL);
    expect(f.commands).toEqual(['inspect', command, 'inspect', 'inspect', 'inspect']);
    expect(f.run.status).toMatchObject({ phase: 'idle', reason: 'refused' });
    // The device that made it discards it (for Resume, this device, by hand): the next answer shows
    // nothing pending, ending the park.
    catalog = none(0);
    f.run.hint();
    await f.tick(0);
    expect(f.commands.slice(5)).toEqual(['inspect']);
    expect(f.run.status.reason).toBeUndefined();
    // It makes a new snapshot; this device checks that one, and it is admitted.
    catalog = own(0, command);
    f.run.hint();
    await f.tick(0);
    expect(f.commands.slice(6)).toEqual(['inspect', command]);
    expect(f.run.status).toMatchObject({ phase: 'idle', reason: undefined });
    expect(f.run.status.history).toMatchObject({ sequence: 1, pending: 'none' });
    f.run.dispose();
  }
});
it('a refusal of the same kind for another command, or a refusal it does not name, is not parked (phase 571)', async () => {
  // Create never meets it under phase 571 (its snapshot is the accepted replay); were it to, the
  // scheduler halts as for any unclassified failure, and Verify's other failures halt as before.
  for (const [command, failure] of [
    ['create', 'refused'],
    ['verify', 'integrity'],
  ] as const) {
    const f = fixture();
    if (command === 'verify') f.hint({ revision: 0, records: 0 });
    f.answer(async (c) => {
      if (c === command) throw failure;
      return command === 'verify' ? own(0, 'verify') : none();
    });
    f.run.refresh();
    await f.tick(QUIET);
    expect(f.commands).toEqual(['inspect', command]);
    expect(f.run.status).toEqual({
      phase: 'halted',
      reason: 'owner-error',
      history: command === 'verify' ? own(0, 'verify') : none(),
    });
    f.run.dispose();
  }
});
it('one pending snapshot cannot be told from the next at the same sequence: a snapshot made again after a discard it did not see waits for a changed catalog or a reopened scheduler (phase 571; documented limit)', async () => {
  const f = fixture();
  f.hint({ revision: 0, records: 0 });
  let honest = false;
  f.answer(async (c) => {
    if (c === 'verify') {
      if (!honest) throw 'refused';
      return none(1);
    }
    return own(0, 'verify');
  });
  f.run.refresh();
  await f.tick(QUIET);
  expect(f.run.status.reason).toBe('refused');
  // Discarded and made again between two of this device's looks: the answers are the same.
  honest = true;
  f.run.hint();
  await f.tick(0);
  expect(f.commands).toEqual(['inspect', 'verify', 'inspect']);
  f.run.dispose();
  // A new scheduler (the workspace opened again) checks it once, and it is admitted.
  const g = fixture();
  g.hint({ revision: 0, records: 0 });
  g.answer(async (c) => (c === 'verify' ? none(1) : own(0, 'verify')));
  g.run.refresh();
  await g.tick(QUIET);
  expect(g.commands).toEqual(['inspect', 'verify']);
  expect(g.run.status.history).toMatchObject({ sequence: 1, pending: 'none' });
  g.run.dispose();
});
it('reads its own pending proposal as waiting once the owner said so, and still resumes a lost or verified one', async () => {
  const f = fixture();
  let catalog = own(0, 'resume', 'waiting');
  // The first check finds nothing pending; Create's own answer says its proposal waits.
  f.answer(async (c) => {
    if (c === 'create') return own(0, 'waiting', 'waiting');
    if (c === 'inspect') return f.commands.length === 1 ? none() : catalog;
    return catalog.sequence ? none(1) : own(0, 'waiting', 'waiting');
  });
  f.run.refresh();
  await f.tick(QUIET);
  expect(f.commands).toEqual(['inspect', 'create']);
  expect(f.run.status.reason).toBe('peer');
  // Three account notifications while the other device has not verified: nothing is sent again.
  for (let i = 0; i < 3; i++) {
    f.run.hint();
    await f.tick(0);
  }
  expect(f.commands).toEqual(['inspect', 'create', 'inspect', 'inspect', 'inspect']);
  expect(f.run.status.reason).toBe('peer');
  // The service does not hold it (a lost request): it is sent again.
  catalog = own(0, 'resume', 'sendable');
  f.run.hint();
  await f.tick(0);
  expect(f.commands.slice(5)).toEqual(['inspect', 'resume']);
  expect(f.run.status.reason).toBe('peer');
  // The other device verified it: resuming finishes it. Its cut is now the latest verified one, so
  // no uploads are counted since (phase 584).
  f.uploads(0);
  catalog = own(1, 'resume');
  f.run.hint();
  await f.tick(0);
  expect(f.commands.slice(7)).toEqual(['inspect', 'resume']);
  expect(f.run.status.history).toMatchObject({ sequence: 1, pending: 'none' });
  f.run.dispose();
});
it('resumes its own pending proposal found by a first check: one device admits it, two devices then wait', async () => {
  for (const devices of [1, 2]) {
    const f = fixture();
    f.uploads(0);
    let admitted = false;
    f.answer(async (c) => {
      if (c === 'resume' && devices === 1) admitted = true;
      return admitted ? none(1) : c === 'resume' ? own(0, 'waiting') : own(0, 'resume', 'waiting');
    });
    f.run.refresh();
    await f.tick(QUIET);
    f.run.hint();
    await f.tick(0);
    expect(f.commands).toEqual(['inspect', 'resume', 'inspect']);
    expect(f.run.status.history?.pending).toBe(devices === 1 ? 'none' : 'resume');
    expect(f.run.status.reason).toBe(devices === 1 ? undefined : 'peer');
    f.run.hint();
    await f.tick(0);
    expect(f.commands).toHaveLength(4);
    f.run.dispose();
  }
});
it('halts on a saved, too-large or replay field outside its closed list', async () => {
  for (const extra of [
    { saved: 'elsewhere' },
    { tooLarge: { snapshot: 'new', needed: -1, allowed: 1 } },
    { replay: { snapshot: 'latest', needed: 1, allowed: 1 } },
    // Phase 584: the upload count now decides, so a malformed one halts as well.
    { positions: { since: -1, allowed: 4096 } },
  ]) {
    const f = fixture();
    f.answer(async () => ({ ...none(), ...extra }) as HistoryMaintenanceStatus);
    f.run.refresh();
    await f.tick(QUIET);
    expect(f.run.status).toEqual({ phase: 'halted', reason: 'owner-error' });
    f.run.dispose();
  }
});
it('a race during Create leaves creation due: the same catalog is tried again on a later event (phase 568, at review)', async () => {
  // The race case above races an inspection. A Create that raced was refused before anything was
  // saved or sent, and some races (the carried sources changing) leave the catalog as it was, so
  // nothing may count that Create as made or park it.
  const f = fixture();
  let races = 1;
  f.answer(async (c) => {
    if (c !== 'create') return none();
    if (races-- > 0) throw 'raced';
    return { ...none(), pending: 'waiting' };
  });
  f.run.refresh();
  await f.tick(QUIET);
  expect(f.commands).toEqual(['inspect', 'create']);
  expect(f.run.status).toMatchObject({ phase: 'idle', reason: 'raced' });
  f.run.hint();
  await f.tick(RETRY);
  expect(f.commands).toEqual(['inspect', 'create', 'inspect', 'create']);
  expect(f.run.status.reason).toBe('peer');
  expect(f.run.status.history).toMatchObject({ sequence: 0, pending: 'waiting' });
  f.run.dispose();
});
it('the live owner names only its own account-moved refusals a race, and preparation names only a moved latest snapshot one (source text; phase 568, at review)', () => {
  // The wiring in accountReceive.ts and the preparation race run only inside a native owner, which
  // no unit or node test drives. This pins their text and nothing more. Since phase 569 the race is
  // in historyCommand.ts, which historyOwner.ts binds to storage; the binding names no race.
  const owner = readFileSync(new URL('../src/crdt/accountReceive.ts', import.meta.url), 'utf8');
  expect(owner.match(/\braced:/g)).toHaveLength(1);
  expect(/^\s*raced: \(cause\) => cause instanceof HistoryAccountMoved,$/m.test(owner)).toBe(true);
  // Phase 571: only this device's own refusal of a snapshot holding unaccepted writing parks.
  expect(owner.match(/^\s*refused:/gm)).toHaveLength(1);
  expect(
    /refused: \(cause\) =>\s+cause instanceof HistoryRefusal && cause\.code === 'history-unaccepted-writing',/.test(
      owner,
    ),
  ).toBe(true);
  // Phase 575: no history command refuses for a pending receive any more (its write waits for its
  // own turn), so only an unavailable transport is a connection failure.
  expect(/retryable: \(cause\) => cause instanceof HistoryTransportUnavailable,/.test(owner)).toBe(
    true,
  );
  expect(owner).not.toMatch(/HistoryReceivePending/);
  const binding = readFileSync(new URL('../src/crdt/historyOwner.ts', import.meta.url), 'utf8');
  expect(binding).not.toMatch(/HistoryAccountMoved|HistoryRefusal/);
  const preparation = readFileSync(
    new URL('../src/crdt/historyCommand.ts', import.meta.url),
    'utf8',
  );
  expect(preparation.match(/new HistoryAccountMoved\(/g)).toHaveLength(1);
  expect(
    /if \(page\.catalog\.latest !== hash\)\s+throw new HistoryAccountMoved\(\s+'history-advanced',/.test(
      preparation,
    ),
  ).toBe(true);
  expect(
    /if \(\(page\.checkpoint === null\) !== \(hash === EMPTY_HISTORY_CHECKPOINT\)\)\s+throw new HistoryRefusal\(/.test(
      preparation,
    ),
  ).toBe(true);
});

// Phase 580: due work starts after ten quiet seconds as before, or at the latest after the bounded
// wait under input that never pauses that long, and each next command of a sequence the same way.
// Before phase 580 any input pushed the start out by ten seconds, so under steady typing nothing
// automatic ever started, and input between two commands ended the sequence.
const after = <T>(ms: number, value: T) =>
  new Promise<T>((resolve) => setTimeout(() => resolve(value), ms));
/** Input every 400 ms for `ms`. Each keystroke leaves the workspace not durable for 50 ms; with a
 * card, its send and the other device's receive keep sync busy for 300 ms of each 400. Every change
 * calls `refresh`, as the owner's status listeners do. */
async function typing(f: ReturnType<typeof fixture>, ms: number, card = true) {
  for (const end = Date.now() + ms; Date.now() < end;) {
    f.run.activity();
    f.unmet(card ? ['sync', 'durable'] : ['durable']);
    f.run.refresh();
    await f.tick(50);
    f.unmet(card ? ['sync'] : []);
    f.run.refresh();
    await f.tick(card ? 250 : 350);
    if (!card) continue;
    f.unmet([]);
    f.run.refresh();
    await f.tick(100);
  }
}
it('under a card every 0.4 s, or keystrokes alone, due work starts within the bound and the whole sequence runs, none cancelled (phase 580; control: before, it never started)', async () => {
  for (const card of [true, false]) {
    const f = fixture();
    f.answer((c) =>
      c === 'inspect'
        ? after(2000, none(1))
        : c === 'create'
          ? after(5000, none(2))
          : after(5000, { ...none(2), pruned: true }),
    );
    f.run.refresh();
    await typing(f, 10 * 60000, card);
    expect(f.commands).toEqual(['inspect', 'create', 'prune']);
    // Due from opening; each next command due from the end of the one before. Input every 400 ms
    // never gives ten quiet seconds, so each waits the whole bound and no more than one keystroke.
    const [first, ...rest] = f.runs;
    expect(first!.at).toBeGreaterThanOrEqual(BUSY);
    expect(first!.at).toBeLessThanOrEqual(BUSY + 400);
    rest.forEach((r, i) => {
      expect(r.at - f.runs[i]!.end!).toBeGreaterThanOrEqual(BUSY);
      expect(r.at - f.runs[i]!.end!).toBeLessThanOrEqual(BUSY + 400);
    });
    expect(f.most()).toBe(1);
    expect(f.runs.every((r) => r.end! - r.at >= 2000)).toBe(true);
    expect(f.run.status).toEqual({
      phase: 'idle',
      reason: undefined,
      history: { ...none(2), pruned: true },
    });
    expect(vi.getTimerCount()).toBe(0);
    f.run.dispose();
  }
});
it('quiet is still preferred: ten quiet seconds start it before the bound, and the sequence goes on at once while quiet (phase 580)', async () => {
  const f = fixture();
  f.answer((c) =>
    after(
      1000,
      c === 'inspect' ? none(1) : c === 'create' ? none(2) : { ...none(2), pruned: true },
    ),
  );
  f.run.refresh();
  await typing(f, 20000);
  const last = Date.now() - 400;
  await f.tick(BUSY);
  expect(f.commands).toEqual(['inspect', 'create', 'prune']);
  expect(f.runs.map((r) => r.at)).toEqual([last + QUIET, last + QUIET + 1000, last + QUIET + 2000]);
  f.run.dispose();
});
it('never in an owner’s first ten seconds, whatever arrives (phase 578’s empty allowance; phase 580)', async () => {
  const f = fixture();
  f.run.refresh();
  await f.tick(1000);
  f.run.hint();
  f.run.refresh();
  await f.tick(OPENING - 1001);
  expect(f.commands).toEqual([]);
  await f.tick(1);
  expect(f.commands).toEqual(['inspect', 'create']);
  f.run.dispose();
});
it('sync quiet is waived only once the bounded wait is over, for the first command and for the next (phase 580)', async () => {
  const f = fixture();
  f.unmet(['sync']);
  f.run.refresh();
  await f.tick(BUSY - 1);
  expect(f.commands).toEqual([]);
  await f.tick(1);
  expect(f.commands).toEqual(['inspect']);
  await f.tick(BUSY - 1);
  expect(f.commands).toEqual(['inspect']);
  await f.tick(1);
  expect(f.commands).toEqual(['inspect', 'create']);
  f.run.dispose();
});
it('every other condition is kept past the bound, with no timer, and the event that restores it starts the work at once (phase 580)', async () => {
  for (const name of CONDITIONS.filter((n) => n !== 'sync')) {
    const f = fixture();
    f.uploads(0);
    f.unmet([name]);
    f.run.refresh();
    await f.tick(BUSY * 3);
    expect(f.commands, name).toEqual([]);
    expect(vi.getTimerCount(), name).toBe(0);
    f.unmet([]);
    // As the owner wires them: visibilitychange is input, sign-in a hint, the rest publish status.
    if (name === 'visible') f.run.activity();
    else if (name === 'login') f.run.hint();
    else f.run.refresh();
    await f.tick(0);
    expect(f.commands, name).toEqual(['inspect']);
    f.run.dispose();
  }
});
it('a running command is never cancelled: input, a hint and the bound passing leave it running alone, its answer is used, and the hint still asks for a fresh inspection (phase 580; phase 592: the recheck shows the same catalog, so the next command follows it at once)', async () => {
  const f = fixture();
  f.retainedAdmission(7);
  f.hint({ revision: 0, records: 0 });
  f.answer((c) =>
    f.commands.length === 1
      ? after(180000, none(7))
      : Promise.resolve(c === 'prune' ? { ...none(7), pruned: true as const } : none(7)),
  );
  f.run.refresh();
  await typing(f, BUSY + 60000);
  expect(f.run.status.phase).toBe('running');
  f.run.hint();
  await typing(f, 120400);
  expect(f.runs[0]!.end).toBe(BUSY + 180000);
  expect(f.run.status.history?.sequence).toBe(7);
  expect(f.commands).toEqual(['inspect']);
  await typing(f, BUSY);
  expect(f.commands).toEqual(['inspect', 'inspect', 'prune']);
  expect(f.runs[1]!.at - f.runs[0]!.end!).toBeGreaterThanOrEqual(BUSY);
  expect(f.runs[1]!.at - f.runs[0]!.end!).toBeLessThanOrEqual(BUSY + 400);
  expect(f.runs[2]!.at).toBe(f.runs[1]!.end);
  expect(f.most()).toBe(1);
  f.run.dispose();
});
it('a hint during a paused sequence asks for a fresh inspection within the same bound (phase 580); phase 592: it shows the same catalog, so the paused Create follows it at once', async () => {
  const f = fixture();
  f.answer(async (c) => (c === 'inspect' ? none(1) : { ...none(1), pending: 'waiting' }));
  f.run.refresh();
  await typing(f, BUSY + 30000);
  expect(f.commands).toEqual(['inspect']);
  f.run.hint();
  await typing(f, 2 * BUSY);
  expect(f.commands).toEqual(['inspect', 'inspect', 'create']);
  // The bound still counts from the first inspection's end: the hint does not push it out.
  expect(f.runs[1]!.at).toBeLessThanOrEqual(2 * BUSY + 400);
  expect(f.runs[2]!.at).toBe(f.runs[1]!.end);
  f.run.dispose();
});
it('names each condition the owner composed before, and only that one (phase 580; moved from accountReceive.ts)', () => {
  const holds = {
    synchronizationQuiet: true,
    historyFlights: 0,
    removingLocalHistory: false,
    retention: 'idle' as const,
    gate: 'ready',
    passkeyNeeded: false,
    workspace: { durable: true, pendingItems: 0 },
    visibility: 'visible',
  };
  expect(automaticHistoryUnmet(holds)).toEqual([]);
  for (const [change, name] of [
    [{ synchronizationQuiet: false }, 'sync'],
    [{ historyFlights: 1 }, 'history'],
    [{ removingLocalHistory: true }, 'removal'],
    [{ retention: 'running' }, 'retention'],
    [{ gate: 'offline' }, 'gate'],
    [{ gate: 'local-storage' }, 'gate'],
    [{ gate: 'closed' }, 'gate'],
    [{ passkeyNeeded: true }, 'login'],
    [{ workspace: { durable: false, pendingItems: 0 } }, 'durable'],
    [{ workspace: { durable: true, pendingItems: 1 } }, 'durable'],
    [{ visibility: 'hidden' }, 'visible'],
  ] as const)
    expect(automaticHistoryUnmet({ ...holds, ...change }), name).toEqual([name]);
  for (const retention of [undefined, 'waiting', 'halted', 'closed'] as const)
    expect(automaticHistoryUnmet({ ...holds, retention })).toEqual([]);
});
it('the owner passes the same terms it composed before, and each kept condition has an event that calls the scheduler (source text; phase 580)', () => {
  const owner = readFileSync(new URL('../src/crdt/accountReceive.ts', import.meta.url), 'utf8');
  expect(
    /unmet: automaticHistoryUnmet\(\{\s+synchronizationQuiet,\s+historyFlights,\s+removingLocalHistory,\s+retention: automaticRetention\?\.status\.phase,\s+gate: gate\(\),\s+passkeyNeeded: networkLoginNeedsPasskey\(options\.networkLogin\?\.getSnapshot\(\)\),\s+workspace: workspace\.status,\s+visibility: pageRuntimePorts\.activity\.visibilityState\(\),\s+\}\),/.test(
      owner,
    ),
  ).toBe(true);
  // durable and gate: workspace status; retention: its status; visible: visibilitychange; history:
  // the command's end; removal: its end; login and online: hints.
  for (const wake of [
    /const statusChanged = workspace\.onStatus\(maintenance\.refresh\);\s+const localChanged = automaticRetention\?\.onStatus\(maintenance\.refresh\);/,
    /const activity = maintenance\.activity;\s+const stopActivity = \[[^\]]+onDocument\('visibilitychange', activity\),/,
    /historyFlights--;\s+automaticRetention\?\.refresh\(\);\s+if \(typeof command !== 'string'\) automaticHistory\?\.refresh\(\);\s+else automaticHistory\?\.hint\(\);/,
    /removingLocalHistory = false;\s+\/\/[^\n]*\n\s+automaticHistory\?\.refresh\(\);/,
    /unsubscribeLogin = options\.networkLogin\?\.subscribe\(\(\) => \{\s+automaticHistory\?\.hint\(\);/,
    /const online = \(\) => \{\s+automaticHistory\?\.hint\(\);/,
  ])
    expect(wake.test(owner), String(wake)).toBe(true);
});
it('phase 580, at review: after a retry backoff the bounded wait counts from the backoff’s end, so under busy sync the retry starts one bound after it and not as it ends', async () => {
  const f = fixture();
  f.hint({ revision: 0, records: 0 });
  f.unmet(['sync']);
  f.answer(async () => {
    throw 'network';
  });
  f.run.refresh();
  await f.tick(BUSY);
  expect(f.commands).toEqual(['inspect']);
  const failedAt = Date.now();
  // A failure waits for an event; the hint re-arms it and does not erase the backoff.
  f.run.hint();
  f.answer(async () => none(1));
  await f.tick(RETRY + BUSY - 1);
  expect(f.commands).toEqual(['inspect']);
  await f.tick(1);
  expect(f.commands).toEqual(['inspect', 'inspect']);
  expect(f.runs[1]!.at).toBe(failedAt + RETRY + BUSY);
  f.run.dispose();
});
it('phase 580, at review: a sequence that pauses between its commands is still one inspection and at most three actions; what is due after the fourth starts with a fresh inspection', async () => {
  const f = fixture();
  // Busy sync throughout, so the sequence pauses for the bound before every command.
  f.unmet(['sync']);
  // Phase 584: local growth no longer makes a Create due after the fourth command, so here another
  // device's next snapshot is pending after each Verify, and the fifth would be a Verify.
  f.answer(async (c) =>
    c === 'inspect'
      ? f.commands.length === 1
        ? pending('resume')
        : none(9)
      : c === 'resume'
        ? own(1, 'verify')
        : own(f.commands.length, 'verify'),
  );
  f.run.refresh();
  await f.tick(BUSY * 4);
  expect(f.commands).toEqual(['inspect', 'resume', 'verify', 'verify']);
  // It is not run as a fifth command; the next event's fresh inspection comes first.
  await f.tick(BUSY * 2);
  expect(f.commands).toHaveLength(4);
  f.run.hint();
  await f.tick(BUSY);
  expect(f.commands).toEqual(['inspect', 'resume', 'verify', 'verify', 'inspect']);
  expect(f.runs.map((r) => r.at)).toEqual([BUSY, BUSY * 2, BUSY * 3, BUSY * 4, BUSY * 7]);
  expect(f.most()).toBe(1);
  f.run.dispose();
});

// Phase 584: a Create is due from the uploads the service accepted since the latest verified
// snapshot, as an inspection's answer counts them, after a random delay and a second look. Before
// this phase, this device's local record growth and an hour in the session decided it.
it('phase 584: an inspection showing 1,023 uploads since the last verified snapshot starts no Create; 1,024, 3,073 and 4,097 do, with no local growth (control: before, uploads decided nothing)', async () => {
  for (const since of [MIN - 1, MIN, 3073, 4097]) {
    const f = fixture();
    f.hint({ revision: 3, records: 0 });
    f.uploads(since);
    f.run.refresh();
    await f.tick(QUIET);
    expect(f.commands, String(since)).toEqual(since >= MIN ? ['inspect', 'create'] : ['inspect']);
    f.run.dispose();
  }
});
it('phase 584: local record growth of any size with 10 uploads starts no Create and no inspection of its own (control: before, 1,024 records and the hour did)', async () => {
  const f = fixture();
  f.uploads(10);
  f.hint({ revision: 0, records: 0 });
  f.run.refresh();
  await f.tick(QUIET);
  expect(f.commands).toEqual(['inspect']);
  for (const [revision, records] of [
    [0, MIN],
    [0, 2000],
    [0, 1_000_000],
    // A local reduction resets the suffix, which then grows again.
    [1, 0],
    [1, Number.MAX_SAFE_INTEGER],
  ] as const) {
    f.hint({ revision, records });
    f.run.refresh();
    f.run.activity();
    await f.tick(INTERVAL);
  }
  expect(f.commands).toEqual(['inspect']);
  // An account notification: it looks again, and the service still counts 10.
  f.run.hint();
  await f.tick(0);
  expect(f.commands).toEqual(['inspect', 'inspect']);
  expect(vi.getTimerCount()).toBe(0);
  f.run.dispose();
});
it('phase 584: the delay comes from the injected draw, exact at 0, 15 and 30 s; after it a second look decides, and a zero delay needs none', async () => {
  for (const [r, ms] of [
    [0, 0],
    [0.5, 15000],
    [0.99999, DELAY],
  ] as const) {
    const f = fixture();
    f.random(() => r);
    f.answer((c) => after(1000, c === 'create' ? { ...none(), pending: 'waiting' } : none()));
    f.run.refresh();
    await f.tick(QUIET + 1000);
    const decision = f.runs[0]!.end!;
    expect(decision).toBe(QUIET + 1000);
    if (ms === 0) {
      expect(f.commands).toEqual(['inspect', 'create']);
      expect(f.runs[1]!.at).toBe(decision);
    } else {
      await f.tick(ms - 1);
      expect(f.commands, String(ms)).toEqual(['inspect']);
      expect(f.run.status.phase).toBe('waiting');
      await f.tick(1);
      expect(f.commands).toEqual(['inspect', 'inspect']);
      expect(f.runs[1]!.at).toBe(decision + ms);
      await f.tick(1000);
      expect(f.commands).toEqual(['inspect', 'inspect', 'create']);
      expect(f.runs[2]!.at).toBe(decision + ms + 1000);
    }
    await f.tick(DELAY * 4);
    expect(f.commands).toHaveLength(ms === 0 ? 2 : 3);
    f.run.dispose();
  }
});
it('phase 584: another device’s snapshot pending or admitted during the delay: the look finds it and no Create runs from the old decision, with or without a notification', async () => {
  for (const notified of [false, true]) {
    // Pending: the look (or the notification's inspection) finds it and verifies it instead.
    const f = fixture();
    f.random(() => 0.5);
    let catalog = none(0);
    f.answer(async (c) => (c === 'verify' ? none(1) : catalog));
    f.run.refresh();
    await f.tick(QUIET);
    expect(f.commands).toEqual(['inspect']);
    await f.tick(5000);
    catalog = { ...none(0), pending: 'verify' };
    if (notified) f.run.hint();
    await f.tick(DELAY * 4);
    expect(f.commands, `pending, notified ${notified}`).toEqual(['inspect', 'inspect', 'verify']);
    expect(f.runs[1]!.at).toBe(notified ? QUIET + 5000 : QUIET + 15000);
    f.run.dispose();
    // Admitted, and still past the threshold at the new sequence: the look decides afresh, so the
    // Create waits another delay and another look.
    const g = fixture();
    g.random(() => 0.5);
    let state = none(0);
    g.answer(async (c) => (c === 'create' ? { ...none(1), pending: 'waiting' } : state));
    g.run.refresh();
    await g.tick(QUIET + 5000);
    state = none(1);
    if (notified) g.run.hint();
    await g.tick(DELAY * 4);
    expect(g.commands, `admitted, notified ${notified}`).toEqual([
      'inspect',
      'inspect',
      'inspect',
      'create',
    ]);
    const look = g.runs[1]!.at;
    expect(look).toBe(notified ? QUIET + 5000 : QUIET + 15000);
    expect(g.runs[2]!.at).toBe(look + 15000);
    g.run.dispose();
  }
});
it('phase 584: a notification during the delay looks at once but neither shortens nor redraws the delay', async () => {
  const f = fixture();
  const draws = [0.5, 0.9];
  f.random(() => draws.shift() ?? 0);
  f.run.refresh();
  await f.tick(QUIET);
  expect(f.commands).toEqual(['inspect']);
  await f.tick(5000);
  f.run.hint();
  await f.tick(0);
  expect(f.commands).toEqual(['inspect', 'inspect']);
  await f.tick(10000 - 1);
  expect(f.commands).toHaveLength(2);
  await f.tick(1);
  expect(f.commands).toEqual(['inspect', 'inspect', 'inspect', 'create']);
  expect(f.runs[2]!.at).toBe(QUIET + 15000);
  expect(draws).toEqual([0.9]);
  f.run.dispose();
});
it('phase 584: under steady typing the look starts within the delay plus the one-minute bound of the decision, and the Create within the bound after the look; input never pushes either out', async () => {
  for (const [r, ms] of [
    [0, 0],
    [0.99999, DELAY],
  ] as const) {
    const f = fixture();
    f.random(() => r);
    f.answer((c) => after(2000, c === 'create' ? { ...none(), pending: 'waiting' } : none()));
    f.run.refresh();
    await typing(f, 6 * 60000);
    const decision = f.runs[0]!.end!;
    expect(f.runs[0]!.at).toBeLessThanOrEqual(BUSY + 400);
    if (ms === 0) {
      // No delay: the Create is the next command of the same turn, as under phase 580.
      expect(f.commands).toEqual(['inspect', 'create']);
      expect(f.runs[1]!.at - decision).toBeGreaterThanOrEqual(BUSY);
      expect(f.runs[1]!.at - decision).toBeLessThanOrEqual(BUSY + 400);
    } else {
      expect(f.commands).toEqual(['inspect', 'inspect', 'create']);
      const [, look, create] = f.runs;
      expect(look!.at - decision).toBeGreaterThanOrEqual(ms + BUSY);
      expect(look!.at - decision).toBeLessThanOrEqual(ms + BUSY + 400);
      expect(create!.at - look!.end!).toBeGreaterThanOrEqual(BUSY);
      expect(create!.at - look!.end!).toBeLessThanOrEqual(BUSY + 400);
    }
    // The stated bound: the Create starts at most 30 s + two minutes + the look after the decision.
    expect(f.runs.at(-1)!.at - decision).toBeLessThanOrEqual(DELAY + 2 * BUSY + 2000 + 800);
    expect(f.most()).toBe(1);
    expect(f.run.status.reason).toBe('peer');
    f.run.dispose();
  }
});
it('phase 584, at review: a decided Create is dropped when the look finds another device’s snapshot pending, also when verifying it is then refused: the scheduler waits for an event and does not keep inspecting', async () => {
  const f = fixture();
  f.random(() => 0.5);
  let catalog = none(0);
  f.answer(async (c) => {
    if (c === 'verify') throw 'refused';
    return catalog;
  });
  f.run.refresh();
  await f.tick(QUIET);
  expect(f.commands).toEqual(['inspect']);
  await f.tick(5000);
  catalog = { ...none(0), pending: 'verify' };
  await f.tick(DELAY * 4);
  expect(f.commands).toEqual(['inspect', 'inspect', 'verify']);
  expect(f.run.status.reason).toBe('refused');
  // Nothing is due any more: ten minutes pass with no inspection and no timer left.
  await f.tick(10 * 60000);
  expect(f.commands).toEqual(['inspect', 'inspect', 'verify']);
  expect(vi.getTimerCount()).toBe(0);
  f.run.dispose();
});

// Phase 590: automation discards this device's own saved snapshot when it can never be sent or
// verified as it stands (amends phase 126's "never cancel a saved proposal"). The answers below
// are the owner's shapes (phase 547: `describe`, Resume's too-large refusal, Discard's answers).
const LARGE = { needed: 2_000_000, allowed: 1_400_000 };
const mine = (
  saved: HistoryMaintenanceStatus['saved'],
  value: HistoryMaintenanceStatus['pending'] = 'resume',
  sequence = 0,
  extra: Partial<HistoryMaintenanceStatus> = {},
): HistoryMaintenanceStatus => ({ ...own(sequence, value, saved), ...extra });
const TOO_LARGE_TO_SEND = {
  ...own(0, 'resume'),
  tooLarge: { snapshot: 'saved' as const, ...LARGE },
};
/** Before the discard, the owner's inspection answer; after it, Discard's answer and what the next
 * inspections say. Verify admits; Resume of a saved snapshot too large to install refuses so; a
 * Create leaves this device's new snapshot waiting. The first `failures` discards are lost. */
function owner(
  f: ReturnType<typeof fixture>,
  before: HistoryMaintenanceStatus,
  then: HistoryMaintenanceStatus,
  failures = 0,
) {
  let state = before;
  f.answer(async (c) => {
    if (c === 'discard') {
      if (failures-- > 0) throw 'network';
      return (state = then);
    }
    if (c === 'verify') return (state = none(state.sequence + 1));
    if (c === 'resume' && state.saved === 'sendable') return TOO_LARGE_TO_SEND;
    if (c === 'create') return (state = own(state.sequence, 'waiting', 'waiting'));
    return state;
  });
}
/** Every state of requirement 1 that is discarded: name, inspection, Discard's answer, commands. */
const UNSENDABLE_STATES: [string, HistoryMaintenanceStatus, HistoryMaintenanceStatus, string[]][] =
  [
    // Another device's snapshot waits; this one's cancellation is kept and that one is verified.
    [
      'blocked',
      mine('blocked'),
      mine('cancelling', 'verify', 0, { canDiscard: false }),
      ['inspect', 'discard', 'verify'],
    ],
    ['superseded', mine('superseded', 'resume', 1), none(1), ['inspect', 'discard']],
    ['stale', mine('stale'), none(), ['inspect', 'discard']],
    ['own pending, account changed', mine('waiting', 'stale'), none(), ['inspect', 'discard']],
    [
      'own pending, too large to install',
      mine('waiting', 'resume', 0, { tooLarge: { snapshot: 'pending', ...LARGE } }),
      none(),
      ['inspect', 'discard'],
    ],
    [
      'saved, too large to send (Resume says so)',
      mine('sendable'),
      none(),
      ['inspect', 'resume', 'discard'],
    ],
  ];
it('phase 590: each own saved snapshot that can never be sent is discarded once, as the next command, and nothing more follows on later events (control: before, Resume on every event, or nothing)', async () => {
  for (const [name, before, then, commands] of UNSENDABLE_STATES) {
    const f = fixture();
    f.uploads(0);
    owner(f, before, then);
    f.run.refresh();
    await f.tick(QUIET);
    expect(f.commands, name).toEqual(commands);
    for (let i = 0; i < 3; i++) {
      f.run.hint();
      await f.tick(RETRY);
    }
    expect(f.commands, name).toEqual([...commands, 'inspect', 'inspect', 'inspect']);
    expect(f.run.status, name).toMatchObject({ phase: 'idle', reason: undefined });
    expect(f.run.status.history?.tooLarge, name).toBeUndefined();
    f.run.dispose();
  }
});
it('phase 590: a snapshot of this device’s that waits for another device or can still be resumed, and a cancellation already kept, are never discarded', async () => {
  const waiting = own(0, 'waiting', 'waiting');
  for (const [name, inspection, other, commands] of [
    ['sendable: Resume sends it', mine('sendable'), waiting, ['inspect', 'resume']],
    ['own pending: Resume once, then waits', mine('waiting'), waiting, ['inspect', 'resume']],
    ['own pending, said to wait', waiting, waiting, ['inspect']],
    [
      'own pending, the latest snapshot too large',
      mine('waiting', 'resume', 0, { tooLarge: { snapshot: 'latest', ...LARGE } }),
      waiting,
      ['inspect', 'resume'],
    ],
    [
      'own pending, past the replay bound on a sole device',
      mine('waiting'),
      mine('waiting', 'resume', 0, {
        replay: { snapshot: 'pending', needed: 4097, allowed: 4096 },
      }),
      ['inspect', 'resume'],
    ],
    [
      'cancellation kept, nothing else pending: Resume sends it',
      mine('cancelling'),
      none(),
      ['inspect', 'resume'],
    ],
    [
      'cancellation kept, another device’s snapshot pending',
      mine('cancelling', 'verify', 0, { canDiscard: false }),
      none(1),
      ['inspect', 'verify'],
    ],
    [
      'admitted, its reply lost: Resume reconciles',
      { ...none(), pending: 'resume' },
      none(1),
      ['inspect', 'resume'],
    ],
  ] as [string, HistoryMaintenanceStatus, HistoryMaintenanceStatus, string[]][]) {
    const f = fixture();
    f.uploads(0);
    let state = inspection;
    f.answer(async (c) => (c === 'inspect' ? state : (state = other)));
    f.run.refresh();
    await f.tick(QUIET);
    expect(f.commands, name).toEqual(commands);
    for (let i = 0; i < 3; i++) {
      f.run.hint();
      await f.tick(RETRY);
    }
    expect(f.commands, name).not.toContain('discard');
    expect(f.run.status.phase, name).toBe('idle');
    f.run.dispose();
  }
});
it('phase 590: another device’s pending snapshot is never discarded, whatever else the answer says, nor one the answer does not show is this device’s saved snapshot', async () => {
  const large = { snapshot: 'pending' as const, ...LARGE };
  for (const answer of [
    { ...none(), pending: 'stale', canDiscard: true },
    { ...none(), pending: 'stale', canDiscard: true, tooLarge: large },
    { ...none(), pending: 'verify', canDiscard: true, tooLarge: large },
    {
      ...none(),
      pending: 'verify',
      canDiscard: true,
      replay: { snapshot: 'pending', needed: 4097, allowed: 4096 },
    },
    { ...none(), pending: 'waiting', canDiscard: true, tooLarge: large },
    { ...none(), pending: 'resume', canDiscard: true, tooLarge: { snapshot: 'latest', ...LARGE } },
    mine('cancelling', 'verify', 0, { tooLarge: large }),
    mine('cancelling', 'stale'),
  ] as HistoryMaintenanceStatus[]) {
    for (const verify of ['answers', 'refused'] as const) {
      const f = fixture();
      f.uploads(0);
      f.answer(async (c) => {
        if (c === 'verify' && verify === 'refused') throw 'refused';
        return answer;
      });
      f.run.refresh();
      await f.tick(QUIET);
      for (let i = 0; i < 3; i++) {
        f.run.hint();
        await f.tick(RETRY * 4);
      }
      expect(f.commands, JSON.stringify(answer)).not.toContain('discard');
      f.run.dispose();
    }
  }
});
it('phase 590: a discard that fails waits for an event and the retry backoff, then is tried once per event; a too-large saved snapshot is not parked meanwhile', async () => {
  for (const [before, then, again] of [
    [
      mine('blocked'),
      mine('cancelling', 'verify', 0, { canDiscard: false }),
      ['inspect', 'discard', 'verify'],
    ],
    [mine('sendable'), none(), ['inspect', 'resume', 'discard']],
  ] as const) {
    const f = fixture();
    f.uploads(0);
    owner(f, before, then, 2);
    f.run.refresh();
    await f.tick(QUIET);
    const first = f.commands.length;
    expect(f.run.status.reason).toBe('connection');
    // No retry without an event, however long.
    await f.tick(RETRY * 10);
    expect(f.commands).toHaveLength(first);
    // An event after the first backoff step: the whole sequence again, and the discard once.
    f.run.hint();
    await f.tick(0);
    expect(f.commands).toHaveLength(first * 2);
    expect(f.commands.slice(first)).toEqual(f.commands.slice(0, first));
    // The second failure doubles the backoff; the third attempt succeeds.
    f.run.hint();
    await f.tick(RETRY * 2 - 1);
    expect(f.commands).toHaveLength(first * 2);
    await f.tick(1);
    expect(f.commands.slice(first * 2)).toEqual(again);
    expect(f.commands.filter((c) => c === 'discard')).toHaveLength(3);
    expect(f.run.status.reason).toBeUndefined();
    f.run.dispose();
  }
});
it('phase 590: after a discard a Create follows by the ordinary count, within the one inspection and three actions; below the count none does', async () => {
  for (const [since, before, commands] of [
    [MIN, mine('superseded', 'resume', 1), ['inspect', 'discard', 'create']],
    [MIN, mine('sendable'), ['inspect', 'resume', 'discard', 'create']],
    [MIN - 1, mine('superseded', 'resume', 1), ['inspect', 'discard']],
  ] as const) {
    const f = fixture();
    f.uploads(since);
    owner(f, before, none(before.sequence));
    f.run.refresh();
    await f.tick(QUIET);
    expect(f.commands, String(since)).toEqual(commands);
    // Later events only look: a Create is used once per count, and its snapshot then waits.
    for (let i = 0; i < 3; i++) {
      f.run.hint();
      await f.tick(RETRY);
    }
    expect(f.commands.slice(commands.length), String(since)).toEqual([
      'inspect',
      'inspect',
      'inspect',
    ]);
    expect(f.commands.filter((c) => c === 'discard')).toHaveLength(1);
    f.run.dispose();
  }
});
it('phase 590: a kept cancellation is neither discarded again nor skipped: while the other device’s snapshot cannot be verified here only inspections run, and once that snapshot is discarded Resume sends the cancellation, once', async () => {
  const f = fixture();
  f.uploads(0);
  const deferred = mine('cancelling', 'verify', 0, {
    canDiscard: false,
    tooLarge: { snapshot: 'pending', ...LARGE },
  });
  let state = mine('blocked', 'resume', 0, { tooLarge: { snapshot: 'pending', ...LARGE } });
  f.answer(async (c) => {
    if (c === 'discard') return (state = deferred);
    if (c === 'resume' && state === deferred) throw Error('Resume while another snapshot waits');
    if (c === 'resume' && state.saved === 'cancelling') return (state = none());
    return state;
  });
  f.run.refresh();
  await f.tick(QUIET);
  // The other device's snapshot is too large to verify here: Verify is parked at that state.
  expect(f.commands).toEqual(['inspect', 'discard', 'verify']);
  for (let i = 0; i < 3; i++) {
    f.run.hint();
    await f.tick(RETRY);
  }
  expect(f.commands.slice(3)).toEqual(['inspect', 'inspect', 'inspect']);
  // Its producer discards it: nothing else is pending, so the kept cancellation can be sent.
  state = mine('cancelling');
  f.run.hint();
  await f.tick(0);
  expect(f.commands.slice(6)).toEqual(['inspect', 'resume']);
  for (let i = 0; i < 3; i++) {
    f.run.hint();
    await f.tick(RETRY);
  }
  expect(f.commands.slice(8)).toEqual(['inspect', 'inspect', 'inspect']);
  expect(f.commands.filter((c) => c === 'discard')).toHaveLength(1);
  expect(f.run.status).toMatchObject({ phase: 'idle', reason: undefined });
  f.run.dispose();
});
it('phase 590: a discard waits as any next command does (phase 580), and a hint during that wait ends it: the fresh inspection decides, so a snapshot sendable again is resumed, not discarded', async () => {
  for (const hinted of [false, true]) {
    const f = fixture();
    f.uploads(0);
    let state = mine('blocked');
    f.answer(async (c) => {
      if (c === 'discard') return (state = mine('cancelling', 'verify', 0, { canDiscard: false }));
      if (c === 'verify') return (state = none(1));
      if (c === 'resume') return (state = own(0, 'waiting', 'waiting'));
      return state;
    });
    f.run.refresh();
    await typing(f, BUSY + 30000);
    expect(f.commands).toEqual(['inspect']);
    if (hinted) {
      // The other device discarded its snapshot meanwhile; its notification arrives.
      state = mine('sendable');
      f.run.hint();
    }
    await typing(f, 3 * BUSY);
    expect(f.commands, String(hinted)).toEqual(
      hinted ? ['inspect', 'inspect', 'resume'] : ['inspect', 'discard', 'verify'],
    );
    expect(f.runs[1]!.at - f.runs[0]!.end!).toBeLessThanOrEqual(BUSY + 400);
    if (!hinted) expect(f.runs[1]!.at - f.runs[0]!.end!).toBeGreaterThanOrEqual(BUSY);
    expect(f.most()).toBe(1);
    f.run.dispose();
  }
});
it('phase 590: a discard whose own answer still shows that snapshot halts, and is never sent again', async () => {
  const f = fixture();
  f.uploads(0);
  f.answer(async () => mine('superseded', 'resume', 1));
  f.run.refresh();
  await f.tick(QUIET);
  expect(f.commands).toEqual(['inspect', 'discard']);
  expect(f.run.status).toMatchObject({ phase: 'halted', reason: 'owner-error' });
  f.run.hint();
  await f.tick(INTERVAL);
  expect(f.commands).toEqual(['inspect', 'discard']);
  f.run.dispose();
});

// Phase 592: a hint (a session renewal, a re-subscription, this device's own change, or another
// device's) asks for a recheck before a paused sequence's next command, and ends the sequence only
// when the recheck shows a different catalog. Before, every hint ended it, so the next command came
// after a fresh inspection and a whole bound more. Busy sync throughout, so every command waits
// exactly the bound (B) from when it became due: without hints the three actions run at 2B, 3B, 4B.
const B = BUSY;
/** This device's superseded snapshot is discarded, another device's pending snapshot verified,
 * then the two verified snapshots pruned. `state` is what an inspection shows; `during` runs as
 * each command starts, so a hint there arrives while it runs. */
function chain(f: ReturnType<typeof fixture>) {
  const o = {
    state: mine('superseded', 'resume', 1),
    during: (_command: HistoryMaintenanceCommand, _index: number) => {},
  };
  f.unmet(['sync']);
  f.uploads(0);
  f.answer(async (c) => {
    o.during(c, f.commands.length - 1);
    if (c === 'discard') o.state = { ...none(1), pending: 'verify' };
    else if (c === 'verify') o.state = none(2);
    else if (c === 'prune') return { ...o.state, pruned: true as const };
    return o.state;
  });
  return o;
}
const ats = (f: ReturnType<typeof fixture>) => f.runs.map((r) => r.at);
it('phase 592: a session renewal and a re-subscription while a sequence waits do not move its next command: it follows a recheck at the moment it was due (control: a fresh inspection then, and the command a whole bound later)', async () => {
  for (const hinted of [false, true]) {
    const f = fixture();
    chain(f);
    f.run.refresh();
    await f.tick(B + 10000);
    if (hinted) f.run.hint(); // the session renewal
    await f.tick(10000);
    if (hinted) f.run.hint(); // the notification re-subscription, ten seconds later
    await f.tick(5 * B);
    expect(f.commands, String(hinted)).toEqual(
      hinted
        ? ['inspect', 'inspect', 'discard', 'verify', 'prune']
        : ['inspect', 'discard', 'verify', 'prune'],
    );
    expect(ats(f), String(hinted)).toEqual(
      hinted ? [B, 2 * B, 2 * B, 3 * B, 4 * B] : [B, 2 * B, 3 * B, 4 * B],
    );
    f.run.dispose();
  }
});
it('phase 592: at each of the three actions, a recheck that shows the same catalog lets the paused action follow at once; one that shows another device’s or the account’s change ends the sequence, and what follows waits the bound', async () => {
  const basis = [
    mine('superseded', 'resume', 1),
    { ...none(1), pending: 'verify' },
    none(2),
  ] as const;
  const action = ['discard', 'verify', 'prune'] as const;
  const changes: [number, string, HistoryMaintenanceStatus | undefined][] = [
    [0, 'nothing', undefined],
    [0, 'another device verified a snapshot', mine('superseded', 'resume', 2)],
    [0, 'membership changed', mine('stale', 'resume', 1)],
    [1, 'nothing', undefined],
    [1, 'another device discarded its snapshot', none(1)],
    [1, 'another device’s snapshot verified elsewhere', none(2)],
    [1, 'membership changed', { ...none(1), pending: 'stale', canDiscard: true }],
    [2, 'nothing', undefined],
    [2, 'another device created a snapshot', { ...none(2), pending: 'verify' }],
    [2, 'another device created and a third verified it', none(3)],
  ];
  for (const [k, name, changed] of changes) {
    const f = fixture();
    const o = chain(f);
    f.run.refresh();
    // Paused before action k + 1, which is due at (k + 2) B.
    await f.tick((k + 1) * B + B / 2);
    expect(f.commands.at(-1), name).toBe(['inspect', ...action][k]);
    expect(o.state, name).toEqual(basis[k]);
    if (changed) o.state = changed;
    f.run.hint();
    await f.tick(6 * B);
    const at = (k + 2) * B;
    expect([f.commands[k + 1], f.runs[k + 1]!.at], name).toEqual(['inspect', at]);
    if (!changed) expect([f.commands[k + 2], f.runs[k + 2]!.at], name).toEqual([action[k], at]);
    else expect(f.runs[k + 2]?.at ?? Infinity, name).toBeGreaterThanOrEqual(at + B);
    f.run.dispose();
  }
});
it('phase 592: this device’s own change does not restart its own sequence: the notification it causes arrives while the command runs, the recheck shows the catalog that command answered with, and the next one follows the recheck at once (control: a fresh inspection, then a whole bound more)', async () => {
  // Its own admission (Verify), then the Prune.
  const f = fixture();
  const o = chain(f);
  o.during = (c) => {
    if (c === 'verify') f.run.hint();
  };
  f.run.refresh();
  await f.tick(6 * B);
  expect(f.commands).toEqual(['inspect', 'discard', 'verify', 'inspect', 'prune']);
  expect(ats(f)).toEqual([B, 2 * B, 3 * B, 4 * B, 4 * B]);
  f.run.dispose();
  // A sole device's own pending snapshot admitted by Resume, then the Prune. (A Create after an
  // action always waits for phase 584's look, so it cannot show this.)
  const g = fixture();
  g.unmet(['sync']);
  g.uploads(0);
  let state = mine('waiting', 'resume', 1);
  g.answer(async (c) => {
    if (c === 'resume') {
      g.run.hint();
      state = none(2);
    }
    return c === 'prune' ? { ...state, pruned: true as const } : state;
  });
  g.run.refresh();
  await g.tick(5 * B);
  expect(g.commands).toEqual(['inspect', 'resume', 'inspect', 'prune']);
  expect(ats(g)).toEqual([B, 2 * B, 3 * B, 3 * B]);
  g.run.dispose();
});
it('phase 592: hints every five seconds while each command waits, and one during every recheck, neither hold an action off nor let it run early: one recheck before each action, each action at the moment it was due (control: the actions drift a bound later at each)', async () => {
  const f = fixture();
  const o = chain(f);
  o.during = (c, index) => {
    if (c === 'inspect' && index > 0 && index < 7) f.run.hint();
  };
  f.run.refresh();
  await f.tick(B);
  for (let t = B; t < 4 * B; t += 5000) {
    f.run.hint();
    await f.tick(5000);
  }
  expect(f.commands).toEqual([
    'inspect',
    'inspect',
    'discard',
    'inspect',
    'verify',
    'inspect',
    'prune',
  ]);
  expect(ats(f)).toEqual([B, 2 * B, 2 * B, 3 * B, 3 * B, 4 * B, 4 * B]);
  // The hint during the last recheck is not lost: once the sequence has ended, it looks again.
  expect(f.commands).toHaveLength(7);
  await f.tick(2 * B);
  expect(f.commands.slice(7)).toEqual(['inspect']);
  expect(f.most()).toBe(1);
  f.run.dispose();
});
it('phase 592: a hint while a command runs leaves it running and uses its answer; when another device changed the catalog meanwhile, the recheck ends the sequence', async () => {
  const f = fixture();
  const o = chain(f);
  o.during = (c) => {
    if (c !== 'verify') return;
    f.run.hint();
    // Another device publishes a snapshot just after this device's Verify was admitted.
    queueMicrotask(() => {
      o.state = { ...none(2), pending: 'verify' };
    });
  };
  f.run.refresh();
  await f.tick(5 * B);
  expect(f.commands).toEqual(['inspect', 'discard', 'verify', 'inspect', 'verify']);
  expect(ats(f)).toEqual([B, 2 * B, 3 * B, 4 * B, 5 * B]);
  f.run.dispose();
});
it('phase 592 with phase 590: a paused discard still ends when the other device changes the catalog; its snapshot discarded makes this one sendable (Resume), verified makes it superseded (Discard, after the bound)', async () => {
  for (const [changed, next] of [
    [mine('sendable'), 'resume'],
    [mine('superseded', 'resume', 1), 'discard'],
  ] as const) {
    const f = fixture();
    f.unmet(['sync']);
    f.uploads(0);
    let state: HistoryMaintenanceStatus = mine('blocked');
    f.answer(async (c) =>
      c === 'discard'
        ? (state = none(1))
        : c === 'resume'
          ? (state = own(0, 'waiting', 'waiting'))
          : state,
    );
    f.run.refresh();
    await f.tick(B + B / 2);
    expect(f.commands).toEqual(['inspect']);
    state = changed;
    f.run.hint();
    await f.tick(4 * B);
    expect(f.commands, next).toEqual(['inspect', 'inspect', next]);
    expect(ats(f), next).toEqual([B, 2 * B, 3 * B]);
    f.run.dispose();
  }
});
it.each(['visible', 'durable'] as const)(
  'a fresh recheck keeps the served wait while %s holds the paused action',
  async (unmet) => {
    const f = fixture();
    const o = chain(f);
    o.during = (c, index) => {
      // Visibility or pending writing can still block the action after its catalog check.
      if (c === 'inspect' && index === 1) f.unmet(['sync', unmet]);
    };
    f.run.refresh();
    await f.tick(B + 10000);
    f.run.hint();
    await f.tick(B);
    expect(f.commands).toEqual(['inspect', 'inspect']);
    expect(vi.getTimerCount()).toBe(0);
    // Eligible again 30 s after the recheck, well before another whole bound.
    await f.tick(20000);
    f.unmet(['sync']);
    f.run.activity();
    await f.tick(0);
    expect(f.commands).toEqual(['inspect', 'inspect', 'discard']);
    expect(f.runs[2]!.at).toBe(2 * B + 30000);
    f.run.dispose();
  },
);
it('phase 592: an action that fails after a recheck let its sequence go on waits for a new event, as before; the hint the recheck answered does not re-arm it', async () => {
  const f = fixture();
  const o = chain(f);
  let failures = 1;
  o.during = (c) => {
    if (c === 'discard' && failures-- > 0) throw 'network';
  };
  f.run.refresh();
  await f.tick(B + 10000);
  f.run.hint();
  await f.tick(B);
  expect(f.commands).toEqual(['inspect', 'inspect', 'discard']);
  expect(f.run.status.reason).toBe('connection');
  await f.tick(RETRY * 10);
  expect(f.commands).toHaveLength(3);
  // A new event: under busy sync the retry's inspection waits the bound from it (phase 580).
  f.run.hint();
  await f.tick(2 * B);
  expect(f.commands.slice(3)).toEqual(['inspect', 'discard']);
  f.run.dispose();
});

// Phase 592, at review (the coordinating session). Five cases the delivered ones did not have. The
// first failed on the code as handed back: a hint that came while a recheck ran was still waiting
// for its look when the action after that recheck failed, and the scheduler then waited for another
// event instead of retrying after the backoff.
it('phase 592, at review: a hint during a recheck is still waiting for its look when the action after that recheck fails, so the failure does not wait for another event: the retry comes after the backoff', async () => {
  const f = fixture();
  const o = chain(f);
  let failures = 1;
  o.during = (c, index) => {
    // Another device changes the catalog as the recheck reads it: the recheck's answer is the old
    // catalog, the notification arrives while it runs, and the discard then meets the change.
    if (c === 'inspect' && index === 1) f.run.hint();
    if (c === 'discard' && failures-- > 0) throw 'network';
  };
  f.run.refresh();
  await f.tick(B + 10000);
  f.run.hint(); // the session renewal, which the recheck answers
  await f.tick(B);
  expect(f.commands).toEqual(['inspect', 'inspect', 'discard']);
  expect(ats(f)).toEqual([B, 2 * B, 2 * B]);
  expect(f.run.status.reason).toBe('connection');
  // No further event. Under busy sync the retry's inspection waits the backoff and then the bound.
  await f.tick(RETRY + B);
  expect(f.commands.slice(3)).toEqual(['inspect']);
  expect(f.runs[3]!.at).toBe(2 * B + RETRY + B);
  await f.tick(B);
  expect(f.commands.slice(4)).toEqual(['discard']);
  f.run.dispose();
});
it('phase 592, at review: a hint while an action runs that then fails re-arms it, as before: the retry comes after the backoff with no further event', async () => {
  const f = fixture();
  const o = chain(f);
  let failures = 1;
  o.during = (c) => {
    if (c !== 'discard' || failures-- <= 0) return;
    f.run.hint();
    throw 'network';
  };
  f.run.refresh();
  await f.tick(2 * B);
  expect(f.commands).toEqual(['inspect', 'discard']);
  expect(f.run.status.reason).toBe('connection');
  await f.tick(RETRY + B);
  expect(f.commands.slice(2)).toEqual(['inspect']);
  expect(f.runs[2]!.at).toBe(2 * B + RETRY + B);
  f.run.dispose();
});
it('phase 592, at review: a hint during a recheck whose action then has to wait gets its own look before that action; one recheck, not one per hint', async () => {
  const f = fixture();
  const o = chain(f);
  o.during = (c, index) => {
    if (c !== 'inspect' || index !== 1) return;
    // The page is hidden while the recheck runs, and two hints arrive during it.
    f.unmet(['sync', 'visible']);
    f.run.hint();
    f.run.hint();
  };
  f.run.refresh();
  await f.tick(B + 10000);
  f.run.hint();
  await f.tick(B);
  expect(f.commands).toEqual(['inspect', 'inspect']);
  await f.tick(20000);
  f.unmet(['sync']);
  f.run.activity();
  await f.tick(0);
  // The wait already done still counts, so the second recheck and the discard start at once.
  expect(f.commands).toEqual(['inspect', 'inspect', 'inspect', 'discard']);
  expect(ats(f).slice(2)).toEqual([2 * B + 30000, 2 * B + 30000]);
  f.run.dispose();
});
it('phase 592, at review: a pending snapshot replaced by one too large to install, at the same sequence and pending state, is a changed catalog: the paused Verify does not follow the recheck at once', async () => {
  const f = fixture();
  f.unmet(['sync']);
  f.uploads(0);
  let state: HistoryMaintenanceStatus = { ...none(1), pending: 'verify' };
  f.answer(async (c) => (c === 'verify' && !state.tooLarge ? (state = none(2)) : state));
  f.run.refresh();
  await f.tick(B + 10000);
  expect(f.commands).toEqual(['inspect']);
  // Another device discards its snapshot and publishes a larger one; one notification.
  state = { ...state, tooLarge: { snapshot: 'pending', ...LARGE } };
  f.run.hint();
  await f.tick(3 * B);
  expect(f.commands).toEqual(['inspect', 'inspect', 'verify']);
  expect(ats(f)).toEqual([B, 2 * B, 3 * B]);
  // Verify met the size, so it is parked there and not tried again.
  await f.tick(3 * B);
  expect(f.commands).toHaveLength(3);
  f.run.dispose();
});
it('phase 592, at review: a hint while each action runs, the prune included, runs no action twice and leaves one sequence at three actions', async () => {
  const f = fixture();
  const o = chain(f);
  o.during = (c) => {
    // Not without end: a wrong variant that runs the prune again would otherwise never stop.
    if (c !== 'inspect' && f.commands.length < 12) f.run.hint();
  };
  f.run.refresh();
  await f.tick(6 * B);
  // A prune's answer shows the catalog it was chosen from, so a recheck put on the running
  // sequence would match and run it again.
  expect(f.commands).toEqual([
    'inspect',
    'discard',
    'inspect',
    'verify',
    'inspect',
    'prune',
    'inspect',
  ]);
  expect(ats(f)).toEqual([B, 2 * B, 3 * B, 3 * B, 4 * B, 4 * B, 5 * B]);
  expect(f.most()).toBe(1);
  f.run.dispose();
});

it('a conditional discard that now observes a different unsendable proposal targets that replacement once', async () => {
  const original = 'ab'.repeat(32),
    replacement = 'cd'.repeat(32);
  let current = original;
  const targets: (string | undefined)[] = [];
  const f = fixture(
    (t) => targets.push(t),
    () => current,
  );
  try {
    f.uploads(0);
    f.answer(async (command) => {
      if (command === 'inspect') return mine('stale');
      if (command !== 'discard') throw Error('Unexpected maintenance command');
      if (targets.length === 1) {
        current = replacement;
        return { ...mine('stale'), raced: true };
      }
      return none();
    });
    f.run.refresh();
    await f.tick(3 * B);
    expect(targets).toEqual([original, replacement]);
    expect(f.commands).toEqual(['inspect', 'discard', 'discard']);
    expect(f.run.status.phase).not.toBe('halted');
    await f.tick(INTERVAL);
    expect(targets).toHaveLength(2);
  } finally {
    f.run.dispose();
  }
});

it('an established catalog alone cannot schedule prune on another device or a later opening', async () => {
  const f = fixture();
  f.uploads(0);
  f.answer(async () => none(7));
  f.run.refresh();
  await f.tick(QUIET);
  f.run.hint();
  await f.tick(0);
  expect(f.commands).toEqual(['inspect', 'inspect']);
  f.run.dispose();
});
