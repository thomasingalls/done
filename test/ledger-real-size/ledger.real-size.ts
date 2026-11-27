// @vitest-environment node
/** Phase 567 real-size case: a genuinely signed Account ledger past every old index bound.
 *
 * Long-running, so not part of `pnpm test`. It runs from `test/ledger-real-size/real-size.test.mjs`
 * (`node --test test/ledger-real-size/real-size.test.mjs`) through `vite/ledgerRealSize.config.ts`.
 *
 * The history: own positions written as the Account owner writes them (capture, position,
 * attempt, envelope, submission, response: seven rows in six storage steps) and a peer's
 * positions received as binary range receipts of eight positions each (one physical row per
 * receipt), all signed by the independent Node oracle of `test/local-baseline/fixtures.mjs`.
 * 5,000 own positions and 1,100 receipts: 44,900 rows, about 34 MB, 52,600 logical rows.
 *
 * The owner is replicated as `accountReceive.ts`'s `validate` runs it on a composed, incremental,
 * shared-record device (the same verified-records cache, verification memo and incremental
 * coverage owned across calls; `checkFull`; the continuation; its validation after replay), and
 * the delivery proposal check as `accountDelivery.ts` and `verifyProposed` run it. Nothing in
 * the product is changed or mocked. The replica follows the investigation's probe (phase 567). */
import { expect, it } from 'vitest';
import { sign } from 'node:crypto';
// @ts-expect-error JavaScript fixture.
import { memberFixture } from '../local-baseline/fixtures.mjs';
// @ts-expect-error JavaScript oracle.
import { hash } from '../account-decisions/oracle.mjs';
import { referenceBytes } from '../inbound-page/fixtures';
import {
  accountLedgerLogicalRows,
  extendAccountLedger,
  indexVerifiedLedger,
  sameAccountLedger,
  type AccountLedgerView,
} from '../../src/crdt/incrementalAccountLedger';
import {
  createInboundCoverage,
  inboundMemoSlots,
  inspectInbound,
  verifyInboundLedger,
} from '../../src/crdt/inboundLedger';
import { extendSpoolWitness, verifySpool, verifySpoolWitness } from '../../src/crdt/spoolRecord';
import { verifyDelivery } from '../../src/crdt/deliveryRecord';
import { advanceSelfReceive } from '../../src/crdt/accountSyncState';
import { verifyInstalledSuccessor } from '../../src/crdt/accountSuccessor';
import { createInboundReceiptTurn } from '../../src/crdt/accountInbound';
import { createVerificationMemo } from '../../src/crdt/verificationMemo';
import { createVerifiedRecords, eraseVerified } from '../../src/crdt/verifiedRecords';
import {
  emptySpoolWitness,
  type ContentCounter,
  type OpenedRecord,
} from '../../src/crdt/contentRecord';

const OWN = Number(process.env['LEDGER_REAL_SIZE_OWN'] ?? 5000),
  PAGES = Number(process.env['LEDGER_REAL_SIZE_PAGES'] ?? 1100),
  SENDS = 2,
  RECEIVES = 2,
  OLD_ROWS = 32768,
  OLD_BYTES = 32 * 1024 * 1024;
const log = (label: string, value: unknown) =>
  process.stderr.write(`LEDGER-REAL-SIZE ${label} ${JSON.stringify(value)}\n`);
const json = (v: unknown) => new Uint8Array(Buffer.from(JSON.stringify(v)));
const hex = (b: Uint8Array) => Buffer.from(b).toString('hex');
const text = new TextDecoder();
type Row = OpenedRecord;
type Witness = ReturnType<typeof emptySpoolWitness>;
type Counter = Extract<ContentCounter, { v: 2 }>;

it('a signed ledger past every old index bound: zero full checks per sent position and received page, equal to a fresh replay, old rows still refused', async () => {
  const began = performance.now();
  const m = await memberFixture();
  const ctx = m.ctx,
    rows = m.rows as Row[];
  // The receiving owner reads binary receipts only after its receipt-version floor is set.
  ctx.inbound.inboundReceiptVersion = 1;
  const existing = ctx.inbound.reader.id as string,
    peer = m.f.context.candidate.id as string;
  const signed = (v: unknown[], key: unknown) =>
    json([...v, sign(null, json(v), key as Parameters<typeof sign>[2]).toString('hex')]);
  /** Eight peer positions through the fixture's own signing, received as one binary receipt. */
  const appendPage = async () => {
    const entries: { update: Uint8Array<ArrayBuffer>; envelope: Uint8Array; proof: Uint8Array }[] =
      [];
    let first: unknown[] | undefined, last: unknown[] | undefined;
    for (let i = 0; i < 8; i++) {
      const e = await m.appendPeer();
      const legacy = JSON.parse(text.decode(e.record)) as unknown[];
      first ??= legacy;
      last = legacy;
      entries.push(e);
    }
    rows.splice(rows.length - 16);
    const firstPosition = first![8] as number,
      lastPosition = last![8] as number,
      base = ctx.inbound;
    const request = signed(
      [
        'done/private-read/v2',
        2,
        base.service.id,
        base.service.origin,
        ctx.route.workspace,
        existing,
        peer,
        base.authority.lineage,
        base.authority.head,
        ctx.route.epoch,
        firstPosition - 1,
        8,
        '96'.repeat(32),
        30000,
      ],
      m.f.keys.existing,
    );
    const page = signed(
      [
        'done/private-read-page/v2',
        2,
        hash(request),
        lastPosition,
        lastPosition,
        entries.map((e) => [hex(e.envelope), hex(e.proof)]),
      ],
      m.f.f.keys.acceptance,
    );
    for (const e of entries)
      rows.push({ seq: rows.length + 1, gen: 1, kind: 'update', bytes: e.update });
    rows.push({
      seq: rows.length + 1,
      gen: 1,
      kind: 'heads',
      bytes: referenceBytes({
        baseline: base.baseline.id,
        lineage: base.authority.lineage,
        head: base.authority.head,
        reader: existing,
        publisher: peer,
        firstPosition,
        previous: first![9] as string,
        lastLink: last![10] as string,
        firstEntry: 0,
        entryCount: 8,
        request,
        page,
      }),
    });
  };

  // ---- History: OWN own positions with PAGES binary receipts interleaved evenly.
  let pages = 0;
  for (let i = 0; i < OWN; i++) {
    await m.appendOwn();
    while (pages < PAGES && (pages + 1) * (OWN / PAGES) <= i + 1) {
      await appendPage();
      pages++;
    }
  }
  const isEvent = (r: Row) =>
    r.kind === 'heads' ||
    (r.kind === 'outbound' &&
      !text.decode(r.bytes.subarray(0, 32)).startsWith('["done/source-capture/v1"'));
  let witness = emptySpoolWitness(),
    witnessed = 0;
  const witnessThrough = async (n: number) => {
    for (; witnessed < n; witnessed++)
      if (isEvent(rows[witnessed]!))
        witness = await extendSpoolWitness(witness, rows[witnessed]!.bytes, crypto.subtle);
  };
  await witnessThrough(rows.length);
  const counterAt = (spool: Witness = witness): Counter => ({
    v: 2,
    store_id: 'ee'.repeat(32),
    intent: '04'.repeat(16),
    active_gen: 1,
    next_seq: rows.length + 1,
    reserved: { 1: rows.length },
    spool: { ...spool },
    mac: new Uint8Array(32),
  });
  const copy = (list: readonly Row[]) => list.map((r) => ({ ...r, bytes: r.bytes.slice() }));
  const route = ctx.route,
    base = ctx.inbound,
    publicKey = ctx.signer as CryptoKey,
    installed = ctx.installation.successor,
    membership = ctx.installation.membership;
  const history = {
    rows: rows.length,
    rawBytes: rows.reduce((n, r) => n + r.bytes.length, 0),
    receipts: rows.filter((r) => r.kind === 'heads' && r.bytes[0] !== 91).length,
    buildMs: Math.round(performance.now() - began),
  };
  log('history', history);
  expect(history.rows).toBeGreaterThanOrEqual(40000);
  expect(history.rawBytes).toBeGreaterThan(OLD_BYTES);
  expect(history.receipts).toBe(PAGES);

  // ---- The owner replica.
  const owner = () => {
    const verified = createVerifiedRecords<AccountLedgerView>({ ownResults: true });
    const memo = createVerificationMemo(),
      coverage = createInboundCoverage({ incremental: true, direct: true });
    const subtle = crypto.subtle,
      lifetime = { assertCurrent() {} },
      reuse = { memo, current() {} };
    const counts = { full: 0, extended: 0, refused: 0, proposals: 0, fallbacks: 0 };
    let adopted: boolean | undefined;
    const validate = async (records: Row[], counter: ContentCounter) => {
      adopted = undefined;
      const checkFull = async (records: Row[]) => {
        counts.full++;
        const syntaxTurn = createInboundReceiptTurn();
        try {
          const checking = coverage.bind(records);
          const census = inspectInbound(records, route, base, undefined, syntaxTurn);
          await verifySpoolWitness(census.delivery.spool, counter, subtle, reuse);
          await verifyInstalledSuccessor(
            census.delivery.spool,
            route,
            installed,
            subtle,
            reuse,
            membership,
            syntaxTurn,
          );
          await verifySpool(
            census.delivery.spool,
            route,
            new Map([
              ...(base.retainedGenerationKeys ?? []),
              [base.generation, base.generationKey],
            ]),
            publicKey,
            subtle,
            reuse,
          );
          const delivery = await verifyDelivery(
            census.delivery,
            route,
            base.authority,
            publicKey,
            subtle,
            reuse,
          );
          const inbound = await verifyInboundLedger(
            census,
            records,
            base,
            lifetime,
            { memo, coverage: checking },
            undefined,
            syntaxTurn,
          );
          advanceSelfReceive(census.delivery, delivery, inbound, route, (updates) =>
            checking.check(records, updates),
          );
          memo.retain(
            new Set([
              'admission-prefix',
              ...census.delivery.spool.positions.flatMap((p) => [
                'spool:' + p.position,
                'link:' + p.position,
              ]),
              ...census.delivery.spool.events.map((_, i) => 'witness:' + i),
              ...census.delivery.entries.map((e) => 'delivery:' + e.record.seq),
              ...census.entries.flatMap(inboundMemoSlots),
              ...census.installations.map((e) => 'history:' + e.record.seq),
            ]),
          );
          const result: AccountLedgerView = { delivery, inbound, census };
          const indexes = await indexVerifiedLedger(
            result,
            records,
            route,
            counter,
            subtle,
            memo.ownedBytes(),
            'shared',
            syntaxTurn,
          );
          if (indexes) result.indexes = indexes;
          syntaxTurn.complete(result);
          adopted = !!result.indexes;
          return result;
        } finally {
          syntaxTurn.dispose();
        }
      };
      const extend = async (
        previous: AccountLedgerView,
        before: readonly Row[],
        records: Row[],
      ) => {
        const syntaxTurn = createInboundReceiptTurn();
        try {
          const next = await extendAccountLedger(
            previous,
            before,
            records,
            route,
            counter,
            base,
            publicKey,
            subtle,
            { memo, current() {}, recordOwnership: 'shared' },
            () => coverage.prepare(records) === 'equivalent',
            syntaxTurn,
          );
          if (!next) {
            counts.refused++;
            return;
          }
          counts.extended++;
          const checking = coverage.bind(records);
          const inbound = await verifyInboundLedger(
            next.census,
            records,
            base,
            lifetime,
            { memo, coverage: checking },
            { state: previous.inbound, after: before.at(-1)?.seq ?? 0 },
            syntaxTurn,
          );
          advanceSelfReceive(
            next.census.delivery,
            next.delivery,
            inbound,
            route,
            (updates) => checking.check(records, updates),
            previous.delivery.acceptedThrough,
          );
          const result = { ...next, inbound };
          accountLedgerLogicalRows(result, records, memo.ownedBytes(), 'shared');
          syntaxTurn.complete(result);
          adopted = !!result.indexes;
          return result;
        } finally {
          syntaxTurn.dispose();
        }
      };
      const at = performance.now();
      await verified.verify(records, {}, checkFull, () => {}, extend);
      return { ms: performance.now() - at, adopted };
    };
    /** accountDelivery's beforeCommit: `verifyProposed`, then the full delivery fallback. */
    const propose = async (loaded: Row[], row: Row, after: Witness) => {
      counts.proposals++;
      const proposed = [...loaded, { ...row, bytes: row.bytes.slice() }];
      const prior = verified.read(loaded);
      let candidate: unknown;
      try {
        const existing = new Set(loaded);
        const added = proposed
          .filter((r) => !existing.has(r))
          .map((r) => ({ ...r, bytes: r.bytes.slice() }));
        const owned = proposed.map((r) => (existing.has(r) ? r : added.shift()!));
        candidate = await extendAccountLedger(
          prior,
          loaded,
          owned,
          route,
          { ...counterAt(), spool: after },
          base,
          publicKey,
          subtle,
          { memo, current() {} },
        );
      } finally {
        eraseVerified(prior);
        eraseVerified(candidate);
      }
      if (candidate) return;
      counts.fallbacks++;
      eraseVerified(
        await verifyDelivery(
          inspectInbound(proposed, route, base).delivery,
          route,
          base.authority,
          publicKey,
          subtle,
          reuse,
        ),
      );
    };
    return { validate, propose, counts, verified, memo, coverage };
  };

  // ---- Open: one complete check, and the indexes are built past every old bound.
  const o = owner();
  let current = copy(rows);
  const open = await o.validate(current, counterAt());
  const view = o.verified.read(current);
  const logicalRows = accountLedgerLogicalRows(view, current, o.memo.ownedBytes());
  const indexSizes = {
    capsules: view.indexes?.sources.size,
    sources: view.indexes?.sourceCount,
    used: view.indexes?.used.size,
    expected: view.indexes?.expected.size,
    envelopes: view.indexes?.envelopes.size,
  };
  eraseVerified(view);
  log('open', { ms: Math.round(open.ms), adopted: open.adopted, logicalRows, indexSizes });
  // Soft from here to the receives, so that a failing build still reports every count.
  expect.soft(open.adopted, 'the index build past the old bounds').toBe(true);
  expect(o.counts.full).toBe(1);
  expect(current.length).toBeGreaterThan(OLD_ROWS);
  expect(logicalRows).toBe(current.length + PAGES * 7);
  expect(logicalRows).toBeGreaterThan(OLD_ROWS);
  // One entry per own capsule, source, consumed source, acceptance link and envelope; none per
  // received position.
  expect.soft(indexSizes).toEqual({
    capsules: OWN,
    sources: OWN,
    used: OWN,
    expected: OWN,
    envelopes: OWN,
  });

  // ---- Sends: each sent position, in the owner's six storage steps.
  const sends: unknown[] = [];
  for (let s = 0; s < SENDS; s++) {
    const start = rows.length;
    await m.appendOwn();
    const added = rows.slice(start);
    expect(added).toHaveLength(7);
    const before = { ...o.counts },
      steps: number[] = [];
    for (const group of [added.slice(0, 2), ...added.slice(2).map((r) => [r])]) {
      const row = group[0]!;
      if (row === added[5] || row === added[6]) {
        await witnessThrough(rows.indexOf(row));
        await o.propose(
          copy(current),
          row,
          await extendSpoolWitness(witness, row.bytes, crypto.subtle),
        );
      }
      await witnessThrough(rows.indexOf(group.at(-1)!) + 1);
      current = copy([...current, ...group]);
      const v = await o.validate(current, counterAt());
      expect.soft(v.adopted).toBe(true);
      steps.push(Math.round(v.ms));
    }
    const step = {
      steps,
      full: o.counts.full - before.full,
      extended: o.counts.extended - before.extended,
      proposals: o.counts.proposals - before.proposals,
      fallbacks: o.counts.fallbacks - before.fallbacks,
    };
    sends.push(step);
    log('send', step);
    expect.soft(step.full, 'full checks for one sent position').toBe(0);
    expect.soft(step.extended).toBe(6);
    expect(step.proposals).toBe(2);
    expect.soft(step.fallbacks, 'proposal fallbacks for one sent position').toBe(0);
  }

  // ---- Receives: each received range receipt, one storage step.
  for (let r = 0; r < RECEIVES; r++) {
    const start = rows.length;
    await appendPage();
    await witnessThrough(rows.length);
    const before = { ...o.counts };
    current = copy([...current, ...rows.slice(start)]);
    const v = await o.validate(current, counterAt());
    const received = {
      ms: Math.round(v.ms),
      full: o.counts.full - before.full,
      extended: o.counts.extended - before.extended,
    };
    log('receive', received);
    expect.soft(v.adopted).toBe(true);
    expect.soft(received.full, 'full checks for one received page').toBe(0);
    expect.soft(received.extended).toBe(1);
  }

  // ---- The extended view equals a fresh full replay of the same rows.
  const fresh = owner(),
    replayed = copy(current);
  const freshMs = (await fresh.validate(replayed, counterAt())).ms;
  const a = o.verified.read(current),
    b = fresh.verified.read(replayed);
  const equal = sameAccountLedger(a, b);
  eraseVerified(b);
  fresh.verified.clear();
  fresh.memo.clear();
  fresh.coverage.clear();
  log('replay', { ms: Math.round(freshMs), equal, rows: current.length });
  expect(equal).toBe(true);

  // ---- Negative controls at old rows past index 32,768: a changed, a removed and a reordered
  // row are each refused, by the continuation and by the complete check.
  const late = (from: number, predicate: (r: Row) => boolean) => {
    for (let i = from; i < current.length; i++) if (predicate(current[i]!)) return i;
    throw Error('No late row');
  };
  const spoolRow = (r: Row, type: string) =>
    text.decode(r.bytes.subarray(0, 48)).startsWith('["done/account-spool/v1"') &&
    text.decode(r.bytes).includes(`"${type}"`);
  const envelope = late(OLD_ROWS + 1, (r) => r.kind === 'outbound' && spoolRow(r, 'envelope'));
  const attempt = late(OLD_ROWS + 1, (r) => r.kind === 'heads' && spoolRow(r, 'attempt'));
  expect(Math.min(envelope, attempt)).toBeGreaterThan(OLD_ROWS);
  const changed = copy(current);
  {
    const source = text.decode(changed[envelope]!.bytes),
      at = source.search(/[0-9a-f]{200}/) + 100;
    changed[envelope] = {
      ...changed[envelope]!,
      bytes: new TextEncoder().encode(
        source.slice(0, at) + (source[at] === 'a' ? 'b' : 'a') + source.slice(at + 1),
      ),
    };
  }
  const removed = copy(current.filter((_, i) => i !== attempt));
  const reordered = copy(current);
  [reordered[attempt - 1], reordered[attempt]] = [
    { ...reordered[attempt]!, seq: reordered[attempt - 1]!.seq },
    { ...reordered[attempt - 1]!, seq: reordered[attempt]!.seq },
  ];
  const adoptedView = o.verified.read(current);
  const refusals: Record<string, string> = {};
  for (const [name, tampered] of Object.entries({ changed, removed, reordered })) {
    expect(
      await extendAccountLedger(
        adoptedView,
        current,
        tampered,
        route,
        counterAt(),
        base,
        publicKey,
        crypto.subtle,
        { memo: o.memo, current() {}, recordOwnership: 'shared' },
        () => o.coverage.prepare(tampered) === 'equivalent',
      ),
      name + ' borrowed the old prefix',
    ).toBeUndefined();
  }
  eraseVerified(adoptedView);
  for (const [name, tampered] of Object.entries({ changed, removed, reordered })) {
    const before = { ...o.counts };
    let message = 'NOT REFUSED';
    try {
      await o.validate(tampered, counterAt());
    } catch (e) {
      message = String((e as Error).message).slice(0, 100);
    }
    refusals[name] = message;
    expect(message, name + ' passed the complete check').not.toBe('NOT REFUSED');
    expect(o.counts.extended - before.extended, name + ' was extended').toBe(0);
  }
  log('refusals', { envelope, attempt, ...refusals });
  log('total', { ms: Math.round(performance.now() - began) });
  o.verified.clear();
  o.memo.clear();
  o.coverage.clear();
  m.clear();
});
