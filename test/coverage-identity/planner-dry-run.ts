/** Test oracle on the live planner's detached evidence. Neither this module nor its
 * comparator is an input to a real reservation or destructive exchange. */
import { expect, vi } from 'vitest';
import { IDBDatabase as FixtureDatabase } from 'fake-indexeddb';
import * as envelopes from '../../account-protocol/envelope';
import { decodeInboundPage } from '../../account-protocol/inboundTransport';
import * as capsules from '../../src/crdt/sourceCapture';
import * as installs from '../../src/crdt/historyInstall';
import * as planner from '../../src/crdt/localRetentionPlan';
import { inboundEntryExtent } from '../../src/crdt/inboundLedger';
import { parseBaselineCounter } from '../../src/crdt/localBaselineAnchor';
import { decodeLocalBaseline, type LocalBaseline } from '../../src/crdt/localBaselineRecord';
import { openEncryptedBaselineSnapshot } from '../../src/crdt/localBaselineStorage';
import { replayFullLocalHistory, replayLocalBaseline } from '../../src/crdt/localBaselineReplay';
import {
  CONTENT_STORES,
  parseCounter,
  parseStoredRecord,
  type OpenedRecord,
} from '../../src/crdt/contentRecord';
import type { Bytes } from '../../src/crdt/custodyCrypto';
import { compareCoverage } from './reference';

type Args = Parameters<typeof planner.planLocalRetention>;
type Replay = Awaited<ReturnType<typeof replayFullLocalHistory>>;
type Frames = { saved: Bytes[]; originals: Bytes[]; complete: boolean };
// Each injected fault removes observations *after* native authentication.
type Omission = 'source envelopes' | 'carried source index 1';
type Verdict = ReturnType<typeof compareCoverage>;

// Inventory comes from the completed replay and authenticated carrier. Repeated calls to
// a decoder cannot stand in for another required wire record, or for its second update.
export async function observe(
  read: () => Promise<Replay>,
  saved: Bytes[],
  baseline?: LocalBaseline,
  omission?: Omission,
): Promise<Frames> {
  const key = (kind: string, wire: Bytes) => kind + '/' + Buffer.from(wire).toString('base64');
  const seen = new Map<string, { count: number; frames: Map<number, Bytes> }>();
  function collect(kind: string, wire: Bytes, updates: readonly Bytes[]) {
    if (omission === 'source envelopes' && kind === 'envelope') return;
    const frames = new Map<number, Bytes>();
    updates.forEach((u, i) => {
      if (omission === 'carried source index 1' && kind === 'source' && i === 1) return;
      frames.set(i, u.slice());
    });
    seen.set(key(kind, wire), { count: updates.length, frames });
  }
  const open = envelopes.openNetworkEnvelope,
    decode = capsules.decodeSourceCapsule,
    install = installs.verifyHistoryInstall;
  const envSpy = vi.spyOn(envelopes, 'openNetworkEnvelope').mockImplementation(async (...args) => {
    const body = await open(...args);
    collect('envelope', args[0], body.updates);
    return body;
  });
  const srcSpy = vi.spyOn(capsules, 'decodeSourceCapsule').mockImplementation((...args) => {
    const capsule = decode(...args);
    collect(
      'source',
      args[0],
      capsule.sources.map((s) => s.bytes),
    );
    return capsule;
  });
  const cpSpy = vi.spyOn(installs, 'verifyHistoryInstall').mockImplementation(async (...args) => {
    const verified = await install(...args);
    collect('checkpoint', args[1], [verified.update]);
    return verified;
  });
  try {
    const { census } = await read();
    const required = new Set<string>();
    const need = (kind: string, wire: Bytes) => required.add(key(kind, wire));
    for (const bytes of census.delivery.spool.sources.values()) need('source', bytes);
    for (const p of census.delivery.spool.positions) {
      if (p.wire) need('envelope', p.wire);
      for (const retry of p.retries ?? []) need('envelope', retry.wire);
    }
    for (const e of census.entries) {
      const page = decodeInboundPage(e.event.page);
      const { first, count } = inboundEntryExtent(e);
      for (let i = first; i < first + count; i++) need('envelope', page.entries[i]!.envelope);
    }
    for (const h of census.installations) need('checkpoint', h.record.bytes);
    if (baseline) {
      for (const s of baseline.sources) need('source', s.record.bytes);
      if (baseline.own.receipt) need('envelope', baseline.own.receipt.envelope);
      for (const s of baseline.streams) if (s.receipt) need('envelope', s.receipt.envelope);
      if (baseline.history) need('checkpoint', baseline.history.bytes);
    }
    // An unclassified opener also makes this test collector incomplete.
    const complete =
      required.size === seen.size &&
      [...required].every((id) => {
        const hit = seen.get(id);
        return hit && hit.count > 0 && hit.frames.size === hit.count;
      });
    return {
      saved,
      originals: [...seen.values()].flatMap((s) => [...s.frames.values()]),
      complete,
    };
  } finally {
    cpSpy.mockRestore();
    srcSpy.mockRestore();
    envSpy.mockRestore();
  }
}

function saved(rows: OpenedRecord[]) {
  return rows.filter((r) => r.kind === 'state' || r.kind === 'update').map((r) => r.bytes);
}

async function currentFrames([task, inventory, ctx, crypt, binding]: Args, omission?: Omission) {
  const records: OpenedRecord[] = [];
  for (const row of inventory.rows) {
    const r = parseStoredRecord(row.value);
    records.push({ seq: r.seq, kind: r.kind, gen: r.gen, bytes: await crypt.open(r) });
  }
  records.sort((a, b) => a.seq - b.seq);
  const raw = inventory.metadata.find((m) => m.key === 'counter')?.value;
  const v = (raw as { v: number }).v;
  const full = (counter: ReturnType<typeof parseCounter>) =>
    observe(
      () => replayFullLocalHistory({ records, counter }, ctx),
      saved(records),
      undefined,
      omission,
    );
  if (v === 2) return [await full(parseCounter(raw, ctx.identity, binding.intent))];
  const stored = parseBaselineCounter(raw, ctx.identity, binding.intent, binding.allowReduced);
  const { baseline: pointer, ...allocation } = stored;
  const counter = parseCounter({ ...allocation, v: 2 }, ctx.identity, binding.intent);
  const chunks = Array.from({ length: pointer.chunks }, (_, i) =>
    parseStoredRecord(
      inventory.metadata.find(
        (m) => Array.isArray(m.key) && m.key[0] === 'local-baseline' && m.key[1] === i,
      )?.value,
    ),
  );
  const previous = await openEncryptedBaselineSnapshot(
    task,
    {
      identity: ctx.identity,
      intent: binding.intent,
      generation: stored.active_gen,
      allowReduced: binding.allowReduced === true,
      assertCurrent: async () => ctx.assertCurrent(),
      checkCommit: ctx.assertCurrent,
      crypt: { open: (_, r) => crypt.open(r), verify: (_, b, m) => crypt.verify(b, m) },
    },
    { counter: stored, chunks },
  );
  const b = decodeLocalBaseline(previous.baseline.payload);
  const suffix = records.filter((r) => r.seq >= b.cut.nextSequence);
  const logical = await observe(
    () =>
      replayLocalBaseline(
        previous.baseline,
        previous.anchor,
        { records: suffix, counter },
        ctx,
        crypt.auth,
      ),
    [b.snapshot, ...saved(suffix)],
    b,
    omission,
  );
  return v === 5 ? [logical] : [await full(counter), logical];
}

type Result = {
  source: Verdict;
  representations: Verdict[];
  transfer?: Verdict;
  reopen?: Verdict;
  decision: 'source' | 'native-skip' | 'incomplete' | 'transfer' | 'reopen' | 'eligible';
  nativeSkip?: string;
  carried?: number[][];
  installed?: boolean;
};

async function inspect(
  args: Args,
  plan: Awaited<ReturnType<typeof planner.planLocalRetention>>,
  omission?: Omission,
): Promise<Result> {
  const olds = await currentFrames(args, omission === 'source envelopes' ? omission : undefined);
  const representations = olds.map((o) => compareCoverage(o.saved, o.originals));
  const saved = olds.flatMap((o) => o.saved),
    originals = olds.flatMap((o) => o.originals);
  const combined = compareCoverage(saved, originals);
  const source = [combined, ...representations].includes('coverage-identity-conflict')
    ? 'coverage-identity-conflict'
    : (representations.find((v) => v !== 'covered') ?? combined);
  const sourceDecision =
    source !== 'covered' ? 'source' : olds.some((o) => !o.complete) ? 'incomplete' : undefined;
  if (plan.kind === 'skipped')
    return {
      source,
      representations,
      decision: sourceDecision ?? 'native-skip',
      nativeSkip: plan.reason,
    };
  const { inventory, deleteRows, candidate, counter } = planner.inspectRetentionPlan(plan);
  expect(planner.sameRetentionInventory(inventory, args[1])).toBe(true);
  const removed = new Set(deleteRows.map((r) => r.store + '/' + r.key));
  const survivors = inventory.rows.filter((r) => !removed.has(r.store + '/' + r.key));
  expect(removed.size).toBe(deleteRows.length);
  expect(removed.size).toBe(inventory.rows.length);
  expect(survivors).toEqual([]);
  // Current format proves an empty physical suffix above. This replay sees no source frames,
  // old disk rows, cached opener results or collector state from either preceding verification.
  const b = decodeLocalBaseline(candidate.baseline.payload);
  const next = await observe(
    () =>
      replayLocalBaseline(
        candidate.baseline,
        candidate.anchor,
        { records: [], counter },
        args[2],
        args[3].auth,
      ),
    [b.snapshot],
    b,
    omission === 'carried source index 1' ? omission : undefined,
  );
  const transfer = compareCoverage(next.saved, [...saved, ...originals, ...next.originals]);
  const reopen = compareCoverage(next.saved, next.originals);
  let decision: Result['decision'] = 'eligible';
  if (sourceDecision) decision = sourceDecision;
  else if (!next.complete) decision = 'incomplete';
  else if (transfer !== 'covered') decision = 'transfer';
  else if (reopen !== 'covered') decision = 'reopen';
  return {
    source,
    representations,
    transfer,
    reopen,
    decision,
    carried: b.sources.map((s) => s.consumed),
    installed: !!b.history,
  };
}

/** Forward the exact call and capability. The native planner already checks exact projection
 * equality. Observe it during preparation, while its private capability is still live. */
export async function samplePreparation<T>(
  db: IDBDatabase,
  action: () => Promise<T>,
  omission?: Omission,
) {
  const before = await diskImage(db);
  const actual = planner.planLocalRetention;
  const results: Result[] = [];
  const transactions = vi.spyOn(FixtureDatabase.prototype, 'transaction');
  const spy = vi.spyOn(planner, 'planLocalRetention').mockImplementation(async (...args) => {
    const plan = await actual(...args);
    try {
      results.push(await inspect(args, plan, omission));
    } catch (error) {
      if (plan.kind !== 'skipped') planner.disposeRetentionPlan(plan);
      throw error;
    }
    return plan;
  });
  try {
    const native = await action();
    expect(results).toHaveLength(1);
    expect(await diskImage(db)).toEqual(before);
    for (const [i, call] of transactions.mock.calls.entries()) {
      const connection = transactions.mock.contexts[i];
      if (connection instanceof FixtureDatabase && connection.name === db.name)
        expect(call[1] ?? 'readonly').toBe('readonly');
    }
    return { native, oracle: results[0]! };
  } finally {
    spy.mockRestore();
    transactions.mockRestore();
  }
}

export function diskImage(db: IDBDatabase) {
  return new Promise<Record<string, unknown>>((resolve, reject) => {
    const tx = db.transaction([...CONTENT_STORES], 'readonly'),
      image: Record<string, unknown> = {};
    for (const name of CONTENT_STORES) {
      const store = tx.objectStore(name),
        keys = store.getAllKeys(),
        values = store.getAll();
      values.onsuccess = () => {
        image[name] = [keys.result, values.result];
      };
    }
    tx.oncomplete = () => resolve(image);
    tx.onabort = () => reject(tx.error);
  });
}
