// @vitest-environment node
import { afterAll, afterEach, expect, it, vi } from 'vitest';
import { appendPageFixture } from './inbound-page/append-fixtures';
import {
  extendAccountLedger,
  sameAccountLedger,
  accountLedgerIndexUsage,
} from '../src/crdt/incrementalAccountLedger';
import {
  inspectInbound,
  verifyInboundLedger,
  createInboundCoverage,
} from '../src/crdt/inboundLedger';
import { decodeNetworkEnvelope } from '../account-protocol/envelope';
import type { AccountLedgerView } from '../src/crdt/incrementalAccountLedger';
import type { OpenedRecord } from '../src/crdt/contentRecord';
import { emptySpoolWitness } from '../src/crdt/contentRecord';
import * as inbound from '../src/crdt/inboundLedger';
import { Y } from '../src/crdt/yjs';
let fixture: Awaited<ReturnType<typeof appendPageFixture>> | undefined;
afterEach(() => {
  vi.restoreAllMocks();
  fixture?.cleanup();
  fixture = undefined;
});
const setup = async () => (fixture = await appendPageFixture());
async function extend(
  f: Awaited<ReturnType<typeof setup>>,
  previous: AccountLedgerView,
  before: OpenedRecord[],
  records: OpenedRecord[],
) {
  const next = await extendAccountLedger(
    previous,
    before,
    records,
    f.route,
    await f.counter(records),
    f.base,
    f.signer,
    crypto.subtle,
    { memo: f.memo, current() {} },
  );
  if (!next) return;
  const coverage = createInboundCoverage();
  try {
    const inbound = await verifyInboundLedger(
      next.census,
      records,
      f.base,
      f.lifetime,
      { memo: f.memo, coverage },
      { state: previous.inbound, after: before.at(-1)?.seq ?? 0 },
    );
    return { ...next, inbound };
  } finally {
    coverage.clear();
  }
}
it('binary then legacy append agrees with independent full replay and retains the actual signed original for every position', async () => {
  const f = await setup();
  let before = f.rows,
    previous: AccountLedgerView = await f.indexed();
  for (const raw of [f.f.producer.raw, f.f.producer.legacy]) {
    const records = f.add(before, raw),
      next = await extend(f, previous, before, records);
    expect(next).toBeDefined();
    const full = await f.full(records);
    expect(sameAccountLedger(next!, full)).toBe(true);
    const peer = next!.inbound.peers!.get(f.f.f.input.producer)!;
    for (const [position, kept] of peer.retained) {
      expect(decodeNetworkEnvelope(kept.envelope).seq).toBe(position);
      expect(kept.envelope).toEqual(new Uint8Array(f.f.producer.entries[position - 1]!.envelope));
    }
    expect(next!.indexes!.witness.events).toBe(raw === f.f.producer.raw ? 1 : 2);
    previous = next!;
    before = records;
  }
  expect(previous.inbound.peers!.get(f.f.f.input.producer)!.prefix.position).toBe(9);
});
it('own-publisher pages keep reference fallback and changed retained bytes cannot borrow the old prefix', async () => {
  const f = await setup(),
    previous = await f.indexed();
  expect(await extend(f, previous, f.rows, f.add(f.rows, f.f.candidate.raw))).toBeUndefined();
  const records = f.add(f.rows, f.f.producer.raw).map((r) => ({ ...r, bytes: r.bytes.slice() }));
  records[0]!.bytes[0]! ^= 1;
  expect(await extend(f, previous, f.rows, records)).toBeUndefined();
  expect(f.rows[0]!.bytes).not.toEqual(records[0]!.bytes);
});
it('a port without an actual proof-byte observation keeps binary reference fallback', async () => {
  const f = await setup(),
    previous = await f.indexed(),
    records = f.add(f.rows, f.f.producer.raw);
  const port = { check: f.memo.check, clear: f.memo.clear, retain: f.memo.retain };
  expect(
    await extendAccountLedger(
      previous,
      f.rows,
      records,
      f.route,
      await f.counter(records),
      f.base,
      f.signer,
      crypto.subtle,
      { memo: port, current() {} },
    ),
  ).toBeUndefined();
});
it('an append stays incremental when retained proof bytes pass the old32MiB ceiling', async () => {
  // Regression for the 2026-11-08 release. An owned-byte refusal here dropped the index, and
  // every later ledger change on that device then ran the full reference check.
  const f = await setup(),
    previous = await f.indexed(),
    records = f.add(f.rows, f.f.producer.raw);
  const memo = { ...f.memo, ownedBytes: () => 64 * 1024 * 1024 };
  expect(accountLedgerIndexUsage(previous, records, memo.ownedBytes()).ownedBytes).toBeGreaterThan(
    32 * 1024 * 1024,
  );
  const next = await extendAccountLedger(
    previous,
    f.rows,
    records,
    f.route,
    await f.counter(records),
    f.base,
    f.signer,
    crypto.subtle,
    { memo, current() {} },
  );
  expect(next).toBeDefined();
  expect(next!.indexes).toBeDefined();
});
/** Phase 567: 40,000 aliased content rows (authenticated-baseline states, and every 1,500th a
 * 1 MiB local state over it), then the genuine binary page (seven admitted positions) at rows
 * 40,001 and after: physical rows, raw bytes and logical rows are all past the old index bounds.
 * The repeated states add no received writing. */
const FILLER = 40000;
function filler(f: Awaited<ReturnType<typeof setup>>): OpenedRecord[] {
  const doc = new Y.Doc({ gc: false });
  Y.applyUpdate(doc, f.rows[0]!.bytes);
  doc.getText('filler').insert(0, 'x'.repeat(1024 * 1024));
  const large = new Uint8Array(Y.encodeStateAsUpdate(doc));
  doc.destroy();
  return Array.from({ length: FILLER }, (_, i) => ({
    ...f.rows[0]!,
    seq: i + 1,
    ...(i % 1500 === 1 ? { bytes: large } : {}),
  }));
}
/** Built once and shared by the phase 567 cases; each case copies whatever it changes. */
let large: Awaited<ReturnType<typeof appendPageFixture>> | undefined;
let pastOld:
  | Promise<{
      f: Awaited<ReturnType<typeof appendPageFixture>>;
      before: OpenedRecord[];
      previous: AccountLedgerView;
      records: OpenedRecord[];
    }>
  | undefined;
afterAll(() => large?.cleanup());
const pastOldBounds = () =>
  (pastOld ??= (async () => {
    const f = (large = await appendPageFixture()),
      before = f.add(filler(f), f.f.producer.raw);
    return {
      f,
      before,
      previous: await f.indexed(before),
      records: f.add(before, f.f.producer.legacy),
    };
  })());
it('an append past the old physical, byte and expanded-work bounds stays incremental and equals independent full replay (phase 567)', async () => {
  // Restates "expanded work exceeding32768 falls back before any full signed-frame decode even
  // below the physical row limit", which pinned the phase 405 cumulative refusal. The same
  // append now continues, with zero full checks, and agrees with a fresh full replay.
  const { f, before, previous, records } = await pastOldBounds();
  expect(before.length).toBeGreaterThan(32768);
  expect(before.reduce((n, r) => n + r.bytes.length, 0)).toBeGreaterThan(32 * 1024 * 1024);
  expect(previous.indexes, 'the index build past the old bounds').toBeDefined();
  expect(accountLedgerIndexUsage(previous, before, f.memo.ownedBytes()).logicalRows).toBe(
    before.length + 6,
  );
  const next = await extend(f, previous, before, records);
  expect(next, 'the continuation fell back to the full check').toBeDefined();
  expect(next!.indexes).toBeDefined();
  expect(next!.indexes!.witness.events).toBe(2);
  expect(sameAccountLedger(next!, await f.full(records))).toBe(true);
  expect(next!.inbound.peers!.get(f.f.f.input.producer)!.prefix.position).toBe(9);
});
it('past the old bounds, a changed, a removed and a reordered old row past index 32,768 are each refused (phase 567)', async () => {
  const { f, before, previous, records } = await pastOldBounds();
  const page = before.findIndex((r) => r.kind === 'heads');
  expect(page).toBeGreaterThan(32768);
  const renumber = (rows: OpenedRecord[]) => rows.map((r, i) => ({ ...r, seq: i + 1 }));
  const changed = records.map((r) => ({ ...r, bytes: r.bytes.slice() }));
  changed[page]!.bytes[changed[page]!.bytes.length - 3]! ^= 1;
  const removed = renumber(records.filter((_, i) => i !== page));
  // The old page moves after the later receipt. (Moving it past its own content rows is an
  // equivalent history that the full reference accepts, so it is not a refusal control.)
  const reordered = renumber([
    ...records.slice(0, page),
    ...records.slice(page + 1),
    records[page]!,
  ]);
  for (const [name, tampered] of Object.entries({ changed, removed, reordered })) {
    const extended = await extendAccountLedger(
      previous,
      before,
      tampered,
      f.route,
      await f.counter(tampered),
      f.base,
      f.signer,
      crypto.subtle,
      { memo: f.memo, current() {} },
      () => true,
    );
    expect(extended, name + ' borrowed the old prefix').toBeUndefined();
    await expect(f.full(tampered), name + ' passed the full reference').rejects.toThrow();
  }
});
it('past the old bounds, a changed and a reordered row near the start of the history are not borrowed by the continuation (phase 567, at review)', async () => {
  // The case above changes rows near the end. The retained-prefix comparison must also cover
  // the oldest rows of a long history: a comparison of only the newest 32,768 rows, or of their
  // bytes only, would borrow these. Only the continuation is asked; the complete check decides
  // such a history, and it accepts reordered identical content.
  const { f, before, previous, records } = await pastOldBounds();
  expect(before.length - 32768).toBeGreaterThan(5);
  const changed = records.map((r) => ({ ...r, bytes: r.bytes.slice() }));
  changed[5]!.bytes[changed[5]!.bytes.length - 3]! ^= 1;
  // Rows 1 and 2 hold different content (the 1 MiB state and the baseline state).
  expect(records[1]!.bytes.length).not.toBe(records[2]!.bytes.length);
  const reordered = records.map((r) => ({ ...r }));
  [reordered[1], reordered[2]] = [
    { ...records[2]!, seq: records[1]!.seq },
    { ...records[1]!, seq: records[2]!.seq },
  ];
  for (const [name, tampered] of Object.entries({ changed, reordered }))
    expect(
      await extendAccountLedger(
        previous,
        before,
        tampered,
        f.route,
        await f.counter(tampered),
        f.base,
        f.signer,
        crypto.subtle,
        { memo: f.memo, current() {} },
        () => true,
      ),
      name + ' borrowed the old prefix',
    ).toBeUndefined();
});
it('the continuation still rejects an invalid proof-byte observation (phase 567)', async () => {
  // The former gate's observation check stays where it ran, before any new row is read.
  const f = await setup(),
    previous = await f.indexed(),
    records = f.add(f.rows, f.f.producer.raw);
  for (const value of [-1, NaN, 0.5])
    await expect(
      extendAccountLedger(
        previous,
        f.rows,
        records,
        f.route,
        await f.counter(records),
        f.base,
        f.signer,
        crypto.subtle,
        { memo: { ...f.memo, ownedBytes: () => value }, current() {} },
      ),
    ).rejects.toThrow('observation');
});
it('a malformed or over-limit page extent is still refused before any full signed-frame decode (phase 567)', async () => {
  // The fixed-header check of phase 405 stays: only its cumulative comparison is gone.
  const f = await setup(),
    previous = await f.indexed(),
    good = f.add(f.rows, f.f.producer.raw);
  for (const [first, count] of [
    [0, 9],
    [1, 8],
    [0, 0],
    [8, 1],
  ] as const) {
    const records = good.map((r) => ({ ...r, bytes: r.bytes.slice() })),
      page = records.at(-1)!;
    page.bytes[229] = first;
    page.bytes[230] = count;
    const observe = vi.spyOn(TextDecoder.prototype, 'decode');
    await expect(
      extendAccountLedger(
        previous,
        f.rows,
        records,
        f.route,
        await f.counter(records),
        f.base,
        f.signer,
        crypto.subtle,
        { memo: f.memo, current() {} },
      ),
    ).rejects.toThrow('Invalid inbound record');
    expect(observe).not.toHaveBeenCalled();
    observe.mockRestore();
  }
});
it('a received page costs the same signature checks and ledger decoding at 1 and at 40,000 history rows, at most 2 + 2 x 7 for its seven positions (phase 567)', async () => {
  // A member's input reaches this device only as received receipts. Their per-append signed
  // work is set by the receipt (at most READ_COUNT_LIMIT = 8 positions in at most
  // INBOUND_RECORD_LIMIT bytes), never by the history: these counts must not grow with stored
  // rows. (The fresh coverage this file's helper builds per append decodes every content row;
  // the owner's coverage is incremental and unchanged here, so it is not measured.)
  const counts: { verify: number; decoded: number }[] = [];
  const { f, before: grown } = await pastOldBounds();
  for (const before of [f.rows, grown.slice(0, FILLER)]) {
    const previous = await f.indexed(before),
      records = f.add(before, f.f.producer.raw);
    f.memo.clear();
    const verify = vi.spyOn(crypto.subtle, 'verify'),
      decode = vi.spyOn(TextDecoder.prototype, 'decode');
    const next = await extendAccountLedger(
      previous,
      before,
      records,
      f.route,
      await f.counter(records),
      f.base,
      f.signer,
      crypto.subtle,
      { memo: f.memo, current() {} },
    );
    expect(next).toBeDefined();
    const decoded = decode.mock.calls.reduce(
      (n, [input]) => n + ((input as Uint8Array | undefined)?.byteLength ?? 0),
      0,
    );
    decode.mockRestore();
    const coverage = createInboundCoverage();
    try {
      await verifyInboundLedger(
        next!.census,
        records,
        f.base,
        f.lifetime,
        { memo: f.memo, coverage },
        { state: previous.inbound, after: before.at(-1)!.seq },
      );
    } finally {
      coverage.clear();
    }
    counts.push({ verify: verify.mock.calls.length, decoded });
    verify.mockRestore();
  }
  expect(grown.slice(0, FILLER).length).toBeGreaterThan(32768);
  expect(counts[1]).toEqual(counts[0]);
  expect(counts[0]!.verify).toBe(2 + 2 * 7);
  expect(counts[0]!.decoded).toBeGreaterThan(0);
  expect(counts[0]!.decoded).toBeLessThan(64 * 1024);
});
it('successful append keeps logical work, actual ownership bounds and the predecessor unmodified', async () => {
  const f = await setup(),
    previous = await f.indexed(),
    records = f.add(f.rows, f.f.producer.raw);
  const original = structuredClone(previous),
    next = await extend(f, previous, f.rows, records);
  expect(next).toBeDefined();
  expect(sameAccountLedger(previous, original)).toBe(true);
  expect(next!.census.entries).toHaveLength(1);
  expect(next!.census.entries[0]!.extent).toEqual({ firstEntry: 1, entryCount: 7 });
  // Phase 567: no eligibility; the logical count stays exact and is reported, never compared.
  expect(accountLedgerIndexUsage(next!, records, f.memo.ownedBytes()).logicalRows).toBe(
    records.length + 6,
  );
  expect(next!.indexes!.epoch).toBe(f.route.epoch);
  expect(inspectInbound(records, f.route, f.base).delivery.spool.events).toHaveLength(1);
});

it('refused append erases only new metadata while preserving caller and predecessor buffers', async () => {
  const f = await setup(),
    previous = await f.indexed(),
    records = f.add(f.rows, f.f.producer.raw);
  const before = records.map((r) => r.bytes.slice()),
    old = structuredClone(previous);
  const capture = inbound.captureInboundLedgerRecord;
  const observed: NonNullable<ReturnType<typeof capture>>[] = [];
  vi.spyOn(inbound, 'captureInboundLedgerRecord').mockImplementation((row, context) => {
    const entry = capture(row, context);
    if (entry) observed.push(entry);
    return entry;
  });
  const counter = await f.counter(records);
  if (counter.v !== 2) throw Error('Fixture needs v2 counter');
  await expect(
    extendAccountLedger(
      previous,
      f.rows,
      records,
      f.route,
      { ...counter, spool: emptySpoolWitness() },
      f.base,
      f.signer,
      crypto.subtle,
      { memo: f.memo, current() {} },
    ),
  ).rejects.toThrow('Spool ledger commitment changed');
  expect(observed).toHaveLength(1);
  expect(new Uint8Array(observed[0]!.event.request.buffer).every((b) => b === 0)).toBe(true);
  expect(new Uint8Array(observed[0]!.event.page.buffer).every((b) => b === 0)).toBe(true);
  for (const [i, row] of records.entries()) expect(row.bytes).toEqual(before[i]);
  expect(sameAccountLedger(previous, old)).toBe(true);
});
