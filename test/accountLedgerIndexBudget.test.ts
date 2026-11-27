// @vitest-environment node
import { expect, it } from 'vitest';
import * as ownership from '../src/crdt/verificationOwnership';
import * as ledger from '../src/crdt/incrementalAccountLedger';
import { inspectInbound, emptyInbound } from '../src/crdt/inboundLedger';
import { emptyDelivery } from '../src/crdt/deliveryRecord';
import {
  emptySpoolWitness,
  type ContentCounter,
  type OpenedRecord,
} from '../src/crdt/contentRecord';
import { makeSourceCapsule } from '../src/crdt/sourceCapture';
import { createVerificationMemo } from '../src/crdt/verificationMemo';
import { Y } from '../src/crdt/yjs';
import { context } from './account-inbound-codecs/oracle';
import { sendHistory } from './sendPathFixture';
import { sources, A } from './account-inbound/fixtures';
const MAX_BYTES = 32 * 1024 * 1024;
const capacity = (value: unknown) =>
  (
    ownership as typeof ownership & {
      ownedByteCapacity?: (value: unknown) => number;
    }
  ).ownedByteCapacity?.(value) ?? 0;
type View = ledger.AccountLedgerView;
const usage = (view: View, records: readonly OpenedRecord[], proofBytes = 0) => {
  const fn = (
    ledger as typeof ledger & {
      accountLedgerIndexUsage?: (
        view: View,
        records: readonly OpenedRecord[],
        proofBytes?: number,
      ) => { logicalRows: number; ownedBytes?: number };
    }
  ).accountLedgerIndexUsage;
  const bytes = records.reduce((n, r) => n + r.bytes.length, 0);
  return fn ? fn(view, records, proofBytes) : { logicalRows: records.length, ownedBytes: bytes };
};
const route = {
  workspace: context().authority.workspace,
  credential: A,
  principal: A,
  epoch: 1,
  generation: 1,
};
function fixture(bytes = sources().baseline) {
  const rows: OpenedRecord[] = [{ seq: 1, gen: 1, kind: 'state', bytes }];
  const census = inspectInbound(rows, route, context());
  const view: View = { census, delivery: emptyDelivery(), inbound: emptyInbound() };
  const counter: ContentCounter = {
    v: 2,
    store_id: 'ee'.repeat(32),
    intent: '04'.repeat(16),
    active_gen: 1,
    next_seq: 2,
    reserved: { 1: 1 },
    spool: emptySpoolWitness(),
    mac: new Uint8Array(32),
  };
  return { rows, view, counter };
}
it('counts backing capacity once across aliases, subviews, raw buffers, Maps, Sets and cycles', () => {
  const a = new ArrayBuffer(1024),
    b = new ArrayBuffer(31);
  const graph: { self?: unknown; all: unknown[] } = {
    all: [
      a,
      new Uint8Array(a, 500, 2),
      new DataView(a, 10, 3),
      new Map([[new Uint8Array(b), new Set([a, b])]]),
    ],
  };
  graph.self = graph;
  expect(capacity(graph)).toBe(1055);
});
it('charges independent copies even with byte-identical content and never mutates them', () => {
  const a = new Uint8Array([7, 8]),
    b = a.slice();
  expect(capacity([a, a, b])).toBe(4);
  expect(a).toEqual(new Uint8Array([7, 8]));
  expect(b).toEqual(a);
  const shared = new SharedArrayBuffer(17);
  expect(capacity([shared, new Uint8Array(shared)])).toBe(17);
});
it('the verified view includes separately owned receipt frames and retained originals in its byte charge', () => {
  const { rows, view } = fixture();
  const expected = rows[0]!.bytes.buffer.byteLength;
  view.inbound.retained.set(1, {
    previous: '00'.repeat(32),
    envelope: new Uint8Array(19),
    proof: new Uint8Array(23),
  });
  const result = usage(view, rows, 29);
  expect(result.ownedBytes).toBe(expected + 19 + 23 + 29);
  expect(result.logicalRows).toBe(1);
});
it('logical work counts each admitted position without expanding it into physical witness rows', () => {
  const { rows, view } = fixture();
  const e = {
    record: { ...rows[0]!, kind: 'heads' as const },
    event: { entry: 2 } as View['census']['entries'][number]['event'],
    extent: { firstEntry: 2, entryCount: 6 },
  };
  view.census.entries.push(e);
  expect(usage(view, rows).logicalRows).toBe(6);
  view.census.entries[0] = { ...e, extent: { firstEntry: 7, entryCount: 2 } };
  expect(() => usage(view, rows)).toThrow('extent');
});
it('logical rows far past the old 32,768 through range extents are counted and keep the real index (phase 567)', async () => {
  // Restates "expanded logical rows hit32768 even when physical rows are far below the ceiling",
  // which pinned the logical-row refusal at 32,768. The count stays exact and every extent is
  // still validated, at the index build as in the count; the count is no longer compared.
  const f = fixture();
  const item = {
    record: f.rows[0]!,
    event: { entry: 0 } as View['census']['entries'][number]['event'],
    extent: { firstEntry: 0, entryCount: 8 },
  };
  f.view.census.entries = Array(6000).fill(item);
  const physical = Array(6000).fill(f.rows[0]!) as OpenedRecord[];
  expect(usage(f.view, physical).logicalRows).toBe(48000);
  const index = await ledger.indexVerifiedLedger(
    f.view,
    physical,
    route,
    f.counter,
    crypto.subtle,
    0,
  );
  expect(index).toBeDefined();
  expect(index!.witness.events).toBe(0);
  f.view.census.entries.push({ ...item, extent: { firstEntry: 7, entryCount: 2 } });
  expect(() => usage(f.view, physical)).toThrow('extent');
  await expect(
    ledger.indexVerifiedLedger(f.view, physical, route, f.counter, crypto.subtle, 0),
  ).rejects.toThrow('extent');
});
it('physical rows far past the old 32,768 keep the real index (phase 567)', async () => {
  // The physical-row refusal (2026-10-10) is gone; 70,000 aliased content rows stay indexed.
  const f = fixture();
  const rows = Array.from({ length: 70000 }, (_, i) => ({ ...f.rows[0]!, seq: i + 1 }));
  expect(rows.reduce((n, r) => n + r.bytes.length, 0)).toBeLessThan(MAX_BYTES);
  const index = await ledger.indexVerifiedLedger(f.view, rows, route, f.counter, crypto.subtle);
  expect(index).toBeDefined();
  expect(index!.witness.events).toBe(0);
});
it('indexed sources far past the old 32,768 keep the real index, at the build and in the continuation (phase 567)', async () => {
  // 520 genuine capsules of 64 sources each: 33,280 indexed sources, past the old source bound.
  const f = fixture();
  const empty = new Uint8Array(Y.encodeStateAsUpdate(new Y.Doc()));
  const capsules: OpenedRecord[] = Array.from({ length: 520 }, (_, i) => ({
    seq: i + 2,
    gen: 1,
    kind: 'outbound',
    bytes: makeSourceCapsule(
      route,
      Array.from({ length: 64 }, () => ({ actor: A, kind: 'human' as const, bytes: empty })),
    ),
  }));
  f.view.census.delivery.spool.sourceRecords = capsules;
  const index = await ledger.indexVerifiedLedger(
    f.view,
    [...f.rows, ...capsules],
    route,
    f.counter,
    crypto.subtle,
  );
  expect(index).toBeDefined();
  expect(index!.sources.size).toBe(520);
  expect(index!.sourceCount).toBe(33280);
  // The continuation past the old source bound: one more genuine capture keeps the index.
  const records = [...f.rows, ...capsules],
    update = new Uint8Array(sources().entries[0]!.updates[0]!),
    capsule = makeSourceCapsule(route, [{ actor: A, kind: 'human', bytes: update }]);
  const after: OpenedRecord[] = [
    ...records,
    { seq: records.length + 1, gen: 1, kind: 'update', bytes: update },
    { seq: records.length + 2, gen: 1, kind: 'outbound', bytes: capsule },
  ];
  const base = context(),
    signer = await crypto.subtle.importKey(
      'raw',
      Buffer.from(base.publisher.publicKey, 'hex'),
      'Ed25519',
      false,
      ['verify'],
    );
  const next = await ledger.extendAccountLedger(
    { ...f.view, indexes: index! },
    records,
    after,
    route,
    { ...f.counter, next_seq: after.length + 1, reserved: { 1: after.length } },
    base,
    signer,
    crypto.subtle,
    { memo: createVerificationMemo(), current() {} },
  );
  expect(next, 'the continuation fell back to the full check').toBeDefined();
  expect(next!.indexes!.sources.size).toBe(521);
  expect(next!.indexes!.sourceCount).toBe(33281);
});
it('owned bytes past32MiB are reported without refusing the index, and invalid proof-byte observations are rejected', () => {
  const { rows, view } = fixture();
  const bytes = capacity([rows, view]);
  expect(usage(view, rows, MAX_BYTES - bytes).ownedBytes).toBe(MAX_BYTES);
  const over = usage(view, rows, MAX_BYTES - bytes + 1);
  expect(over.ownedBytes).toBe(MAX_BYTES + 1);
  for (const value of [-1, NaN, Infinity, 0.5, Number.MAX_SAFE_INTEGER + 1])
    expect(() => usage(view, rows, value)).toThrow();
});
it('the index build still rejects an invalid proof-byte or ownership observation (phase 567)', async () => {
  // The observation checks of the former gate stay at every site that called it.
  const { rows, view, counter } = fixture();
  for (const value of [-1, NaN, Infinity, 0.5, Number.MAX_SAFE_INTEGER + 1])
    await expect(
      ledger.indexVerifiedLedger(view, rows, route, counter, crypto.subtle, value),
    ).rejects.toThrow('observation');
  await expect(
    Reflect.apply(ledger.indexVerifiedLedger, undefined, [
      view,
      rows,
      route,
      counter,
      crypto.subtle,
      0,
      'other',
    ]),
  ).rejects.toThrow('ownership');
});
it('the real legacy index stays available when retained ownership passes32MiB but raw record bytes do not', async () => {
  // The reference path retains the same graph, so an owned-byte refusal only selected a full
  // check for every later ledger change. Since phase 567 raw record bytes are no gate either.
  const raw = sources().baseline,
    backing = new Uint8Array(MAX_BYTES + 1);
  backing.set(raw);
  const f = fixture(backing.subarray(0, raw.length));
  expect(f.rows[0]!.bytes.length).toBeLessThan(MAX_BYTES);
  expect(usage(f.view, f.rows).ownedBytes).toBeGreaterThan(MAX_BYTES);
  expect(
    await ledger.indexVerifiedLedger(f.view, f.rows, route, f.counter, crypto.subtle),
  ).toBeDefined();
});
it('the real legacy index stays available when raw record bytes pass the old 32 MiB three times over (phase 567)', async () => {
  // Restates "the real legacy index still falls back when raw record bytes pass32MiB", which
  // pinned the raw-byte refusal. One 1 MiB buffer aliased by 100 rows: 100 MiB of record bytes.
  const f = fixture(),
    big = new Uint8Array(1024 * 1024);
  const rows: OpenedRecord[] = [
    ...f.rows,
    ...Array.from({ length: 100 }, (_, i) => ({
      seq: i + 2,
      gen: 1,
      kind: 'state' as const,
      bytes: big,
    })),
  ];
  expect(rows.reduce((n, r) => n + r.bytes.length, 0)).toBeGreaterThan(3 * MAX_BYTES);
  expect(rows.length).toBeLessThan(32768);
  expect(
    await ledger.indexVerifiedLedger(f.view, rows, route, f.counter, crypto.subtle),
  ).toBeDefined();
});
it('a normal bounded legacy index remains available and its completeness witness stays physical', async () => {
  const f = fixture();
  const index = await ledger.indexVerifiedLedger(f.view, f.rows, route, f.counter, crypto.subtle);
  expect(index).toBeDefined();
  expect(index!.witness.events).toBe(0);
});
it("a member's receipts at the maximum extent add no index entries; the index keeps five per own position and no buffers (phase 567)", async () => {
  // Index memory is set by own history alone: one entry per own capsule, source, consumed source,
  // expected acceptance and retained envelope (five per one-source position), and none per
  // received position. 6,000 receipts of READ_COUNT_LIMIT = 8 positions (48,000 logical rows,
  // past the old bound) must leave every index size unchanged.
  const h = await sendHistory(8);
  try {
    const view = await h.view();
    const counter: ContentCounter = {
      v: 2,
      spool: h.witness(),
      store_id: '02'.repeat(16),
      intent: '04'.repeat(16),
      active_gen: 1,
      next_seq: h.rows.length + 1,
      reserved: { 1: h.rows.length },
      mac: new Uint8Array(32),
    };
    const sizes = (i: ledger.AccountLedgerIndexes) => ({
      capsules: i.sources.size,
      sources: i.sourceCount,
      used: i.used.size,
      expected: i.expected.size,
      envelopes: i.envelopes.size,
      buffers: capacity(i),
    });
    const own = sizes(view.indexes!);
    expect(own).toEqual({
      capsules: 8,
      sources: 8,
      used: 8,
      expected: 8,
      envelopes: 8,
      buffers: 0,
    });
    const entries = own.capsules + own.sources + own.used + own.expected + own.envelopes;
    expect(entries).toBe(5 * 8);
    expect(entries).toBeLessThanOrEqual(h.rows.length);
    const receipt = {
      record: { ...h.rows[0]!, kind: 'heads' as const },
      event: { entry: 0 } as View['census']['entries'][number]['event'],
      extent: { firstEntry: 0, entryCount: 8 },
    };
    const received: View = {
      ...view,
      census: { ...view.census, entries: [...view.census.entries, ...Array(6000).fill(receipt)] },
    };
    expect(usage(received, h.rows).logicalRows).toBe(h.rows.length + 6000 * 7);
    const index = await ledger.indexVerifiedLedger(
      received,
      h.rows,
      h.route,
      counter,
      crypto.subtle,
      h.memo.ownedBytes(),
      'shared',
    );
    expect(sizes(index!)).toEqual(own);
  } finally {
    h.cleanup();
  }
});
