// @vitest-environment node
// Register the independently signed fork fixtures in the ordinary owner suite.
import './local-baseline/replay-observation-boundary.test.mjs';
import { afterEach, expect, it, vi } from 'vitest';
import * as envelopes from '../account-protocol/envelope';
import * as retentionCoverage from '../src/crdt/retentionCoverage';
import * as capsules from '../src/crdt/sourceCapture';
import * as installations from '../src/crdt/historyInstall';
import * as replay from '../src/crdt/localBaselineReplay';
import { inspectInbound } from '../src/crdt/inboundLedger';
import { LocalBaselineCapacityError } from '../src/crdt/localBaselineRecord';
import { replayFullLocalHistory } from '../src/crdt/localBaselineReplay';
import type { OpenedRecord } from '../src/crdt/contentRecord';
import type { Bytes } from '../src/crdt/custodyCrypto';
import { extendSpoolWitness } from '../src/crdt/spoolRecord';
import { Y } from '../src/crdt/yjs';
import { preparationOwnerFixture, task } from './local-baseline/preparation-owner-fixture';
import { diskImage, samplePreparation } from './coverage-identity/planner-dry-run';
import { MaintenanceInterrupted } from '../src/crdt/contentMaintenance';
import { compareCoverage } from './coverage-identity/reference';

type Fixture = Awaited<ReturnType<typeof storage>>;
async function storage() {
  const f = await preparationOwnerFixture(clean);
  let owner = f.makeOwner();
  await owner.initialize(task);
  return {
    db: f.db,
    protocol: f.f,
    context: f.context,
    get owner() {
      return owner;
    },
    async reopen() {
      owner.dispose();
      owner = f.makeOwner();
      await owner.initialize(task);
      return owner;
    },
  };
}
const clean: (() => void)[] = [];
afterEach(() => {
  clean.splice(0).forEach((f) => f());
  vi.restoreAllMocks();
  vi.unstubAllGlobals();
  vi.unstubAllEnvs();
});

function content(rows: readonly OpenedRecord[]) {
  return rows.filter((r) => r.kind === 'state' || r.kind === 'update');
}

// Sample only a successful fresh read. Capture actual decrypted originals before the verifier
// wipes its buffers. The comparator never receives the fixture builder's expected update list.
async function capture(f: Fixture) {
  const opened: Bytes[] = [],
    sources: Bytes[] = [],
    installed: Bytes[] = [];
  const open = envelopes.openNetworkEnvelope,
    decode = capsules.decodeSourceCapsule,
    verify = installations.verifyHistoryInstall;
  const envelopeSpy = vi
    .spyOn(envelopes, 'openNetworkEnvelope')
    .mockImplementation(async (...args) => {
      const body = await open(...args);
      for (const u of body.updates) opened.push(u.slice());
      return body;
    });
  const capsuleSpy = vi.spyOn(capsules, 'decodeSourceCapsule').mockImplementation((...args) => {
    const result = decode(...args);
    for (const source of result.sources) sources.push(source.bytes.slice());
    return result;
  });
  const installSpy = vi
    .spyOn(installations, 'verifyHistoryInstall')
    .mockImplementation(async (...args) => {
      const result = await verify(...args);
      installed.push(result.update.slice());
      return result;
    });
  try {
    const owner = await f.reopen();
    const logical = await owner.loadAccount(task);
    if (logical.kind === 'complete') {
      // Unreduced storage returns authenticated physical rows. Run the real full ledger
      // verifier on the owner's census and counter, including the spool/receipt signatures.
      await owner.withBaselineCensus(task, async (input) => {
        await replayFullLocalHistory(input, f.context);
        expect(input.records).toEqual(logical.records);
      });
    }
    const rows = content(logical.records);
    const saved = rows.map((r) => r.bytes),
      originals = [...opened, ...sources, ...installed];
    expect(opened.length).toBeGreaterThan(0);
    return {
      kind: logical.kind,
      seq: rows.map((r) => r.seq),
      saved,
      originals,
      opened,
      sources,
      installed,
      verdict: compareCoverage(saved, originals),
    };
  } finally {
    installSpy.mockRestore();
    capsuleSpy.mockRestore();
    envelopeSpy.mockRestore();
  }
}

async function addOwn(f: Fixture, update?: Bytes, unallocated: Bytes[] = []) {
  const owner = f.owner;
  const old = f.protocol.rows.length;
  await f.protocol.appendOwn('accepted', update, unallocated);
  const rows = (f.protocol.rows as OpenedRecord[]).slice(old);
  const contentCount = 1 + unallocated.length;
  expect(rows.slice(0, contentCount).every((r) => r.kind === 'update')).toBe(true);
  expect(rows[contentCount]?.kind).toBe('outbound');
  await owner.append(task, rows.slice(0, contentCount + 1));
  for (const row of rows.slice(contentCount + 1)) {
    const before = await owner.spoolWitness(task);
    const after = await extendSpoolWitness(before, row.bytes, crypto.subtle);
    await owner.appendSpool(task, row, { before, after });
  }
}
async function addPeer(f: Fixture, text: string) {
  const { update, record } = await f.protocol.appendPeer(false, text);
  await persistPeer(f, update, record);
  return update as Bytes;
}
async function persistPeer(f: Fixture, update: Bytes, record: Bytes) {
  const owner = f.owner;
  const before = await owner.spoolWitness(task);
  const after = await extendSpoolWitness(before, record, crypto.subtle);
  await owner.appendInbound(
    task,
    [
      { kind: 'update', bytes: update },
      { kind: 'heads', bytes: record },
    ],
    { before, after, beforeCommit: async () => {} },
  );
}
async function addUnallocated(f: Fixture, bytes: Bytes) {
  const capsule = capsules.makeSourceCapsule(f.context.route, [
    { actor: f.context.route.principal, kind: 'human', bytes },
  ]);
  await f.owner.append(task, [
    { kind: 'update', bytes },
    { kind: 'outbound', bytes: capsule },
  ]);
}
function edit(text: string, client?: number) {
  const d = new Y.Doc({ gc: false });
  try {
    if (client !== undefined) d.clientID = client;
    d.getText('draft').insert(0, text);
    return new Uint8Array(Y.encodeStateAsUpdate(d));
  } finally {
    d.destroy();
  }
}
function has(frames: readonly Bytes[], update: Bytes) {
  return frames.some((u) => Buffer.from(u).equals(update));
}
// Read the exact two deleted UTF-16 clocks in the carrier's authenticated snapshot.
function deletedEmoji(snapshot: Bytes, peer: Bytes) {
  const [insert] = Y.decodeUpdate(peer).structs;
  if (!(insert instanceof Y.Item) || insert.length !== 2) throw Error('Expected one emoji');
  const d = new Y.Doc({ gc: false });
  try {
    Y.applyUpdate(d, snapshot);
    expect(d.getText('peer').toString()).toBe('peer text');
    return [0, 1]
      .map((offset) => {
        const id = Y.createID(insert.id.client, insert.id.clock + offset);
        const item = Y.getItem(d.store, id);
        if (
          !(item instanceof Y.Item) ||
          !(item.content instanceof Y.ContentString) ||
          !item.deleted
        )
          throw Error('Expected retained deleted string evidence');
        return item.content.str[id.clock - item.id.clock];
      })
      .join('');
  } finally {
    d.destroy();
  }
}
const noJournal = () => {}; // This fixture writes every operation to the carrier and has no journal entries.

async function dryRun(f: Fixture, omission?: Parameters<typeof samplePreparation>[2]) {
  return samplePreparation(
    f.db,
    () => f.owner.dryRunRetention(task, async () => {}, noJournal),
    omission,
  );
}

// Reconstruct stores that shipped writers could leave behind. This seam applies only while
// creating those historical artifacts. First exercise the new writer on the very same evidence.
async function oldWriter<T>(action: () => Promise<T>): Promise<T> {
  const src = vi.spyOn(retentionCoverage, 'checkSourceCoverage').mockResolvedValue(undefined);
  const next = vi.spyOn(retentionCoverage, 'checkReplacementCoverage').mockResolvedValue(undefined);
  try {
    return await action();
  } finally {
    next.mockRestore();
    src.mockRestore();
  }
}
async function rejectsSourceConflict(f: Fixture, revision = 0) {
  const before = await diskImage(f.db);
  await expect(
    f.owner.removeHistory(task, async () => {}, noJournal, revision),
  ).rejects.toMatchObject({ code: 'coverage-identity-conflict' });
  expect(await diskImage(f.db)).toEqual(before);
}

it.each([
  { compactFirst: false, retainDelete: false },
  { compactFirst: true, retainDelete: false },
  { compactFirst: false, retainDelete: true },
])(
  'honest peer emoji, own deletions, compactFirst=$compactFirst retainDelete=$retainDelete',
  async ({ compactFirst, retainDelete }) => {
    const f = await storage();
    const peer = await addPeer(f, '📝');
    const d = new Y.Doc({ gc: false });
    const deletes: Bytes[] = [];
    try {
      for (const r of content((await f.owner.loadAccount(task)).records)) Y.applyUpdate(d, r.bytes);
      const text = d.getText('peer'),
        at = text.toString().indexOf('📝');
      expect(at).toBeGreaterThanOrEqual(0);
      d.on('update', (bytes) => deletes.push(bytes.slice()));
      text.delete(at, 1);
      text.delete(at, 1);
    } finally {
      d.destroy();
    }
    expect(deletes).toHaveLength(2);
    for (const del of deletes) await addOwn(f, del);
    if (!retainDelete) await addOwn(f);
    const draft = edit('local draft');
    await addUnallocated(f, draft);

    const raw = await capture(f);
    expect(raw.kind).toBe('complete');
    expect(raw.verdict).toBe('covered');
    expect(has(raw.opened, peer)).toBe(true);
    expect(has(raw.sources, draft)).toBe(true);
    for (const del of deletes) expect(has(raw.opened, del)).toBe(true);
    if (compactFirst) {
      const trim = await f.owner.compact(task, noJournal);
      expect(trim).toMatchObject({ status: 'compacted', removed: raw.seq });
      const merged = await capture(f);
      expect(merged.seq).toEqual([trim.stateSequence]);
      expect(merged.verdict).toBe('covered');
      expect(compareCoverage(merged.saved, raw.saved)).toBe('covered');
      for (const del of deletes) expect(has(merged.opened, del)).toBe(true);
    }
    const simulateHistoricalWrite = !compactFirst && !retainDelete;
    if (simulateHistoricalWrite) {
      const before = await diskImage(f.db);
      expect(await f.owner.removeHistory(task, async () => {}, noJournal, 0)).toMatchObject({
        kind: 'skipped',
        reason: 'ineligible',
        coverage: { stage: 'candidate', verdict: 'unresolved' },
      });
      expect(await diskImage(f.db)).toEqual(before);
    }
    const makeOld = <T>(op: () => Promise<T>) => (simulateHistoricalWrite ? oldWriter(op) : op());
    const { native, oracle } = await makeOld(() => dryRun(f));
    expect(native.kind).toBe('planned');
    expect(oracle).toMatchObject({
      source: 'covered',
      transfer: 'covered',
      reopen: compactFirst || retainDelete ? 'covered' : 'unresolved',
      decision: compactFirst || retainDelete ? 'eligible' : 'reopen',
    });
    // Compare the old cold-open evidence with a currently eligible replacement.
    expect(
      await makeOld(() => f.owner.removeHistory(task, async () => {}, noJournal, 0)),
    ).toMatchObject({
      kind: 'removed',
      revision: 1,
    });
    const base = await capture(f);
    expect(base.kind).toBe('baseline-plus-suffix');
    expect(base.seq).toEqual([0]);
    expect(deletedEmoji(base.saved[0]!, peer)).toBe(compactFirst ? '📝' : '\ufffd\ufffd');
    expect(has(base.opened, peer)).toBe(true);
    expect(has(base.sources, draft)).toBe(true);
    expect(has(base.originals, deletes[0]!)).toBe(false);
    expect(has(base.originals, deletes[1]!)).toBe(retainDelete);
    expect(base.verdict).toBe(compactFirst || retainDelete ? 'covered' : 'unresolved');
    const deletionWitness = raw.opened.find((u) => Buffer.from(u).equals(deletes[0]!))!;
    expect(compareCoverage(base.saved, [...base.originals, deletionWitness])).toBe('covered');
    expect(compareCoverage(base.saved, raw.originals)).toBe('covered');

    const suffix = await addPeer(f, 'later');
    const rebase = await dryRun(f);
    expect(rebase.oracle).toMatchObject({
      source: base.verdict,
      decision: base.verdict === 'unresolved' ? 'source' : 'eligible',
    });
    const extended = await capture(f);
    expect(extended.seq).toHaveLength(2);
    expect(has(extended.opened, suffix)).toBe(true);
    expect(extended.verdict).toBe(base.verdict);
    const trim = await f.owner.compact(task, noJournal);
    expect(trim).toMatchObject({ status: 'retained', removed: [], stateSequence: null });
    const after = await capture(f);
    expect(after.seq).toEqual(extended.seq);
    expect(after.saved).toEqual(extended.saved);
    expect(after.verdict).toBe(extended.verdict);
  },
);

it('distinguishes the conflicting signed originals before and after trim, then measures what survives reduction', async () => {
  const f = await storage();
  const x = edit('ABC', 611),
    y = edit('XYZ', 611);
  await addOwn(f, x);
  await addOwn(f, y);
  await addOwn(f);
  const before = await capture(f);
  expect(before.verdict).toBe('coverage-identity-conflict');
  await rejectsSourceConflict(f);
  const trim = await f.owner.compact(task, noJournal);
  expect(trim).toMatchObject({ status: 'compacted', removed: before.seq });
  const merged = await capture(f);
  expect(merged.seq).toEqual([trim.stateSequence]);
  for (const u of [x, y]) expect(has(merged.opened, u)).toBe(true);
  expect(merged.verdict).toBe('coverage-identity-conflict');
  expect(compareCoverage(merged.saved, [])).toBe('covered');
  expect(compareCoverage(merged.saved, before.saved)).toBe('coverage-identity-conflict');
  await rejectsSourceConflict(f);
  expect((await oldWriter(() => dryRun(f))).oracle).toMatchObject({
    source: 'coverage-identity-conflict',
    transfer: 'coverage-identity-conflict',
    reopen: 'covered',
    decision: 'source',
  });
  expect(
    await oldWriter(() => f.owner.removeHistory(task, async () => {}, noJournal, 0)),
  ).toMatchObject({
    kind: 'removed',
  });
  const reduced = await capture(f);
  expect(reduced.seq).toEqual([0]);
  for (const u of [x, y]) expect(has(reduced.originals, u)).toBe(false);
  expect(reduced.verdict).toBe('covered');
  expect(compareCoverage(reduced.saved, merged.originals)).toBe('coverage-identity-conflict');
});

it.each([false, true])(
  'keeps exact pending frames across trim and resolves them on delivery (reduced=%s)',
  async (reduced) => {
    const f = await storage();
    if (reduced)
      expect(await f.owner.removeHistory(task, async () => {}, noJournal, 0)).toMatchObject({
        kind: 'removed',
      });
    // Prepare a real signed peer receipt but delay persisting it. Another writer has seen
    // its update and writes immediately to its right. Only that dependent update is on disk.
    const { update, record } = await f.protocol.appendPeer(false, ' remote basis');
    const d = new Y.Doc({ gc: false }),
      edits: Bytes[] = [];
    try {
      for (const r of content((await f.owner.loadAccount(task)).records)) Y.applyUpdate(d, r.bytes);
      Y.applyUpdate(d, update);
      d.on('update', (u) => edits.push(u.slice()));
      const t = d.getText('peer');
      t.insert(t.length, '!');
    } finally {
      d.destroy();
    }
    expect(edits).toHaveLength(1);
    const local = edits[0]!;
    await addUnallocated(f, local);
    const pending = await capture(f);
    expect(pending.verdict).toBe('pending');
    expect(has(pending.sources, local)).toBe(true);
    expect(has(pending.saved, local)).toBe(true);
    const waiting = await dryRun(f);
    expect(waiting.native).toMatchObject({ kind: 'skipped', reason: 'ineligible' });
    expect(waiting.oracle).toEqual({
      source: 'pending',
      representations: ['pending'],
      decision: 'source',
      nativeSkip: 'ineligible',
    });
    const held = await f.owner.compact(task, noJournal);
    expect(held).toMatchObject({ status: 'retained', stateSequence: null, removed: [] });
    const again = await capture(f);
    expect(again.saved).toEqual(pending.saved);
    expect(again.verdict).toBe('pending');
    await persistPeer(f, update, record);
    const complete = await capture(f);
    expect(has(complete.opened, update)).toBe(true);
    expect(complete.verdict).toBe('covered');
    expect((await dryRun(f)).oracle.decision).toBe('eligible');
  },
);

it('includes the verified installed checkpoint in both the full and reduced observations', async () => {
  const f = await storage(),
    first = f.protocol.rows.length;
  await f.protocol.appendHistory();
  const [state, head] = (f.protocol.rows as OpenedRecord[]).slice(first);
  if (state?.kind !== 'state' || head?.kind !== 'heads')
    throw Error('Expected checkpoint installation');
  await f.owner.append(task, [state]);
  const before = await f.owner.spoolWitness(task),
    after = await extendSpoolWitness(before, head.bytes, crypto.subtle);
  await f.owner.appendSpool(task, head, { before, after });
  const raw = await capture(f);
  expect(has(raw.installed, state.bytes)).toBe(true);
  expect(raw.verdict).toBe('covered');
  expect(await f.owner.compact(task, noJournal)).toMatchObject({
    status: 'compacted',
    removed: raw.seq,
  });
  const merged = await capture(f);
  expect(has(merged.installed, state.bytes)).toBe(true);
  expect(merged.verdict).toBe('covered');
  expect((await dryRun(f)).oracle).toMatchObject({ decision: 'eligible', installed: true });
  expect(await f.owner.removeHistory(task, async () => {}, noJournal, 0)).toMatchObject({
    kind: 'removed',
  });
  const base = await capture(f);
  expect(has(base.installed, state.bytes)).toBe(true);
  expect(base.verdict).toBe('covered');
});

it('checks complete physical history alongside an authenticated non-deleting predecessor', async () => {
  const f = await storage();
  await addOwn(f, edit('ABC', 615));
  await addOwn(f, edit('XYZ', 615));
  await addOwn(f);
  expect(await f.owner.installBaseline(task, async () => {}, noJournal)).toMatchObject({
    kind: 'installed',
  });
  await addPeer(f, ' suffix');
  await rejectsSourceConflict(f, 1);
  const { native, oracle } = await oldWriter(() => dryRun(f));
  expect(native).toMatchObject({ kind: 'planned', previousRevision: 1 });
  expect(oracle).toMatchObject({
    representations: ['coverage-identity-conflict', 'covered'],
    transfer: 'coverage-identity-conflict',
    reopen: 'covered',
    decision: 'source',
  });
});

it('accounts for every index of a partially consumed capsule, even when the remaining comparisons pass', async () => {
  const f = await storage();
  await addOwn(f, edit('published'), [edit('unallocated')]);
  for (const revision of [0, 1]) {
    const full = await dryRun(f);
    expect(full.native).toMatchObject({ kind: 'planned', previousRevision: revision });
    expect(full.oracle).toMatchObject({ carried: [[0]], decision: 'eligible' });
    const omitted = await dryRun(f, 'carried source index 1');
    expect(omitted.oracle).toMatchObject({
      source: 'covered',
      transfer: 'covered',
      reopen: 'covered',
      decision: 'incomplete',
    });
    if (revision === 0) {
      expect(await f.owner.removeHistory(task, async () => {}, noJournal, 0)).toMatchObject({
        kind: 'removed',
      });
      await addPeer(f, ' suffix');
    }
  }
});

it('cannot reserve against a passing dry run after the owned cut changes', async () => {
  const f = await storage();
  const { native, oracle } = await samplePreparation(f.db, () =>
    f.owner.prepareHistoryRemoval(task, async () => {}, noJournal, 0, noJournal),
  );
  if (native.kind !== 'prepared-removal') throw Error(native.kind);
  try {
    expect(oracle.decision).toBe('eligible');
    await addUnallocated(f, edit('after preparation'));
    const current = await diskImage(f.db),
      beforeMutation = vi.fn();
    await expect(
      native.commit(task, async () => {}, noJournal, beforeMutation),
    ).rejects.toBeInstanceOf(MaintenanceInterrupted);
    expect(beforeMutation).not.toHaveBeenCalled();
    expect(await diskImage(f.db)).toEqual(current);
  } finally {
    native.dispose();
  }
  expect((await dryRun(f)).oracle.decision).toBe('eligible');
});

it('requires the authenticated envelopes even when content rows and capsules alone agree', async () => {
  const f = await storage();
  const original = await dryRun(f);
  expect(original.oracle.decision).toBe('eligible');
  const omitted = await dryRun(f, 'source envelopes');
  expect(omitted.oracle).toMatchObject({
    source: 'covered',
    transfer: 'covered',
    reopen: 'covered',
    decision: 'incomplete',
  });
});

it('checks both representations of an eligible non-deleting predecessor with a journal era', async () => {
  const f = await storage();
  expect(
    await f.owner.installBaseline(task, async () => {}, noJournal, undefined, true),
  ).toMatchObject({ kind: 'installed' });
  await addPeer(f, 'after the pointer');
  const { native, oracle } = await dryRun(f);
  expect(native).toMatchObject({ kind: 'planned', previousRevision: 1 });
  expect(oracle).toMatchObject({
    representations: ['covered', 'covered'],
    transfer: 'covered',
    reopen: 'covered',
    decision: 'eligible',
  });
});

it('preserves the native unsettled-position refusal even when source coverage is complete', async () => {
  const f = await storage();
  const first = f.protocol.rows.length;
  await f.protocol.appendOwn();
  const [update, capsule, position] = (f.protocol.rows as OpenedRecord[]).slice(first);
  if (update?.kind !== 'update' || capsule?.kind !== 'outbound' || position?.kind !== 'heads')
    throw Error('Expected an allocation');
  await f.owner.append(task, [update, capsule]);
  const before = await f.owner.spoolWitness(task);
  await f.owner.appendSpool(task, position, {
    before,
    after: await extendSpoolWitness(before, position.bytes, crypto.subtle),
  });
  const { native, oracle } = await dryRun(f);
  expect(native).toMatchObject({ kind: 'skipped', reason: 'ineligible' });
  expect(oracle).toEqual({
    source: 'covered',
    representations: ['covered'],
    decision: 'native-skip',
    nativeSkip: 'ineligible',
  });
});

it('requires transfer even when old and replacement each pass independently', async () => {
  const old = { saved: [edit('ABC', 920)], originals: [] };
  const next = { saved: [edit('XYZ', 920)], originals: [] };
  expect(await retentionCoverage.checkSourceCoverage([old], () => undefined)).toBeUndefined();
  expect(await retentionCoverage.checkSourceCoverage([next], () => undefined)).toBeUndefined();
  expect(await retentionCoverage.checkReplacementCoverage([old], next, () => undefined)).toEqual({
    stage: 'transfer',
    verdict: 'coverage-identity-conflict',
  });
});

it('preserves missing coverage as a source failure and releases an interrupted comparison', async () => {
  const obs = { saved: [edit('ABC', 920)], originals: [edit('XYZ', 921)] };
  await expect(retentionCoverage.checkSourceCoverage([obs], () => undefined)).rejects.toMatchObject(
    { reason: 'integrity' },
  );
  const cut = new Error('owner changed');
  await expect(
    retentionCoverage.checkSourceCoverage([obs], () => Promise.reject(cut)),
  ).rejects.toBe(cut);
});

for (const verdict of ['pending', 'unresolved'] as const) {
  it.each(['first', 'predecessor', 'refused builder'] as const)(
    'withholds a ' + verdict + ' source at the %s branch',
    async (branch) => {
      const f = await storage();
      if (branch === 'predecessor') {
        expect(await f.owner.removeHistory(task, async () => {}, noJournal, 0)).toMatchObject({
          kind: 'removed',
        });
        await addPeer(f, ' later');
      }
      if (branch === 'refused builder') {
        vi.spyOn(replay, 'prepareLocalBaselineWithReference').mockImplementation(
          async (...args) => {
            args[5]?.();
            throw new LocalBaselineCapacityError();
          },
        );
      }
      const source = vi
        .spyOn(retentionCoverage, 'checkSourceCoverage')
        .mockResolvedValue({ stage: 'source', verdict });
      const transfer = vi.spyOn(retentionCoverage, 'checkReplacementCoverage');
      const before = await diskImage(f.db);
      expect(
        await f.owner.removeHistory(
          task,
          async () => {},
          noJournal,
          branch === 'predecessor' ? 1 : 0,
        ),
      ).toMatchObject({
        kind: 'skipped',
        reason: 'ineligible',
        coverage: { stage: 'source', verdict },
      });
      expect(source).toHaveBeenCalledOnce();
      expect(transfer).not.toHaveBeenCalled();
      expect(await diskImage(f.db)).toEqual(before);
    },
  );
}

it('compares overlapping claims across the two physical and baseline representations', async () => {
  const physical = { saved: [edit('first', 1312)], originals: [] };
  const baseline = { saved: [edit('other', 1312)], originals: [] };
  for (const e of [physical, baseline])
    expect(await retentionCoverage.checkSourceCoverage([e], () => undefined)).toBeUndefined();
  await expect(
    retentionCoverage.checkSourceCoverage([physical, baseline], () => undefined),
  ).rejects.toMatchObject({ code: 'coverage-identity-conflict' });
});

it('opens every frame of a signed peer envelope and every installed checkpoint as original evidence', async () => {
  const f = await storage();
  const first = edit('first peer frame', 492),
    second = edit('another independent frame', 493);
  const multi = await f.protocol.appendPeer(false, '', first, [second]);
  const before = await f.owner.spoolWitness(task);
  await f.owner.appendInbound(
    task,
    [
      { kind: 'update', bytes: first },
      { kind: 'update', bytes: second },
      { kind: 'heads', bytes: multi.record },
    ],
    {
      before,
      after: await extendSpoolWitness(before, multi.record, crypto.subtle),
      beforeCommit: async () => {},
    },
  );
  const firstRow = f.protocol.rows.length;
  await f.protocol.appendHistory();
  const [state, head] = (f.protocol.rows as OpenedRecord[]).slice(firstRow);
  if (state?.kind !== 'state' || head?.kind !== 'heads')
    throw Error('Expected a signed fixture checkpoint');
  await f.owner.append(task, [state]);
  const witness = await f.owner.spoolWitness(task);
  await f.owner.appendSpool(task, head, {
    before: witness,
    after: await extendSpoolWitness(witness, head.bytes, crypto.subtle),
  });
  await f.owner.withBaselineCensus(task, async (input) => {
    const observed = new Map<number, Bytes[]>();
    const replay = await replayFullLocalHistory(input, f.context, undefined, (updates, seq) => {
      const list = observed.get(seq) ?? [];
      for (const bytes of updates) list.push(bytes.slice());
      observed.set(seq, list);
    });
    const all = [...observed.values()].flat();
    expect(has(all, first)).toBe(true);
    expect(has(all, second)).toBe(true);
    expect(has(all, state.bytes)).toBe(true);
    const opened = await retentionCoverage.retentionEvidence(
      input.records,
      replay.census,
      f.context,
      () => undefined,
    );
    const reused = await retentionCoverage.retentionEvidence(
      input.records,
      replay.census,
      f.context,
      () => undefined,
      undefined,
      observed,
    );
    try {
      expect(reused.originals).toEqual(opened.originals);
    } finally {
      retentionCoverage.eraseOriginals(opened);
      retentionCoverage.eraseOriginals(reused);
      for (const frame of all) frame.fill(0);
    }
  });
  const real = retentionCoverage.checkSourceCoverage;
  let checked = false;
  vi.spyOn(retentionCoverage, 'checkSourceCoverage').mockImplementation(async (reps, step) => {
    for (const b of [first, second, state.bytes]) expect(has(reps[0]!.originals, b)).toBe(true);
    checked = true;
    return real(reps, step);
  });
  expect(await f.owner.removeHistory(task, async () => {}, noJournal, 0)).toMatchObject({
    kind: 'removed',
  });
  expect(checked).toBe(true);
});

it('collects carried source frames from the authenticated baseline even with an empty suffix inventory', async () => {
  const f = await storage(),
    free = edit('unallocated continuation', 8132);
  await addOwn(f, edit('allocated part', 8131), [free]);
  expect(await f.owner.removeHistory(task, async () => {}, noJournal, 0)).toMatchObject({
    kind: 'removed',
  });
  await addPeer(f, ' suffix');
  const real = retentionCoverage.retentionEvidence;
  let checked = false;
  vi.spyOn(retentionCoverage, 'retentionEvidence').mockImplementation(
    async (records, census, c, step, baseline) => {
      if (baseline && baseline.sources.length) {
        const only = await real([], inspectInbound([], c.route, c.inbound), c, step, baseline);
        try {
          expect(has(only.originals, free)).toBe(true);
          checked = true;
        } finally {
          retentionCoverage.eraseOriginals(only);
        }
      }
      return real(records, census, c, step, baseline);
    },
  );
  expect(await f.owner.removeHistory(task, async () => {}, noJournal, 1)).toMatchObject({
    kind: 'removed',
  });
  expect(checked).toBe(true);
});

it('the ordinary replay collector keeps the unconsumed member of a carried capsule', async () => {
  const { replayObservations } = await import('../src/crdt/replayObservations');
  const f = await storage();
  const free = edit('unallocated continuation', 8132);
  await addOwn(f, edit('allocated part', 8131), [free]);
  expect(await f.owner.removeHistory(task, async () => {}, noJournal, 0)).toMatchObject({
    kind: 'removed',
  });
  await addPeer(f, ' suffix');
  const original = retentionCoverage.retentionEvidence;
  let seen = false;
  vi.spyOn(retentionCoverage, 'retentionEvidence').mockImplementation(async (...args) => {
    const [, , c, step, baseline] = args;
    if (baseline?.sources.length) {
      const collector = replayObservations();
      try {
        await collector.sources(
          baseline.sources.map((s) => s.record.bytes),
          c.route,
          step,
        );
        expect(has(collector.evidence([]).originals, free)).toBe(true);
        seen = true;
      } finally {
        collector.clear();
      }
    }
    return original(...args);
  });
  expect(await f.owner.removeHistory(task, async () => {}, noJournal, 1)).toMatchObject({
    kind: 'removed',
  });
  expect(seen).toBe(true);
});
