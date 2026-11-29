// @vitest-environment node
import { afterEach, expect, it, vi } from 'vitest';
import { readFileSync } from 'node:fs';
import {
  createAutomaticServiceHistory,
  hasAutomaticServiceHistory,
  SERVICE_HISTORY_QUIET_MS as QUIET,
  SERVICE_HISTORY_MIN_RECORDS as MIN,
  SERVICE_HISTORY_INTERVAL_MS as INTERVAL,
  SERVICE_HISTORY_RETRY_MS as RETRY,
} from '../src/account/automaticHistoryMaintenance';
import type {
  HistoryMaintenanceStatus,
  HistoryMaintenanceCommand,
} from '../src/account/historyMaintenance';

afterEach(() => {
  vi.useRealTimers();
  vi.unstubAllEnvs();
});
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
function fixture() {
  vi.useFakeTimers();
  vi.setSystemTime(0);
  let ready = true;
  let hint: { revision: number; records: number } | undefined = { revision: 0, records: MIN };
  let answer: (
    command: HistoryMaintenanceCommand,
  ) => Promise<HistoryMaintenanceStatus> = async () => none();
  const commands: string[] = [],
    controller = new AbortController();
  const run = createAutomaticServiceHistory({
    signal: controller.signal,
    observe: () => ({ ready, hint }),
    run: async (c) => {
      commands.push(c);
      return answer(c);
    },
    retryable: (e) => e === 'network',
    raced: (e) => e === 'raced',
    refused: (e) => e === 'refused',
  });
  return {
    run,
    commands,
    controller,
    ready: (v: boolean) => {
      ready = v;
    },
    hint: (v: typeof hint) => {
      hint = v;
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
  f.hint({ revision: 0, records: MIN - 1 });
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
  f.hint({ revision: 0, records: 0 });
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
it('creates only for growth, keeps a one-hour cadence and waits for a new event', async () => {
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
  f.hint({ revision: 0, records: MIN * 2 });
  f.run.refresh();
  await f.tick(INTERVAL);
  expect(f.commands).toHaveLength(2);
  f.run.refresh();
  await f.tick(0);
  expect(f.commands).toEqual(['inspect', 'create', 'inspect', 'create', 'prune']);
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
  f.hint({ revision: 0, records: 0 });
  f.answer(async (c) => (c === 'prune' ? { ...none(2), pruned: true } : none(2)));
  f.run.refresh();
  await f.tick(QUIET);
  f.run.hint();
  await f.tick(0);
  expect(f.commands).toEqual(['inspect', 'prune', 'inspect']);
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
  f.hint({ revision: 0, records: 0 });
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
  for (const [command, outcome] of [
    ['verify', { tooLarge: { snapshot: 'pending', needed: 2_000_000, allowed: 1_400_000 } }],
    ['verify', { replay: { snapshot: 'pending', needed: 4097, allowed: 4096 } }],
    ['resume', { tooLarge: { snapshot: 'saved', needed: 2_000_000, allowed: 1_400_000 } }],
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
    f.hint({ revision: 0, records: 0 });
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
  // The other device verified it: resuming finishes it.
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
    f.hint({ revision: 0, records: 0 });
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
  expect(owner.match(/\brefused:/g)).toHaveLength(1);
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
