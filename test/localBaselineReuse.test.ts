// @vitest-environment node
import { afterEach, expect, it, vi } from 'vitest';
import fc from 'fast-check';
import { createBaselineReuse } from '../src/crdt/localBaselineReuse';
import { prepareLocalBaseline, type LocalBaselineContext } from '../src/crdt/localBaselineReplay';
import { verifyCompleteLocalBaseline } from '../src/crdt/localBaselineShadow';
import { inspectInbound } from '../src/crdt/inboundLedger';
import { extendSpoolWitness } from '../src/crdt/spoolRecord';
import {
  emptySpoolWitness,
  type ContentCounter,
  type OpenedRecord,
} from '../src/crdt/contentRecord';
import { sameAccountLedger } from '../src/crdt/incrementalAccountLedger';
import type { SessionTask } from '../src/crdt/writeSession';
import { decodeHistoryInstall, encodeHistoryInstall } from '../src/crdt/historyInstall';
import { makeSourceCapsule } from '../src/crdt/sourceCapture';
import { encodeDeliveryEntry, publicationState } from '../src/crdt/deliveryRecord';
import { decodePositionResponse } from '../account-protocol/positionDecision';
// @ts-expect-error Independent signed service responses from the Node fixture.
import { refusal, response } from './account-decisions/oracle.mjs';
import { Y } from '../src/crdt/yjs';
import { WARM_AUDIT_MS, WARM_AUDIT_ROWS } from '../src/crdt/warmContent';
// @ts-expect-error Shared real-crypto Node protocol fixture.
import { memberFixture } from './local-baseline/fixtures.mjs';

const clean: (() => void)[] = [];
afterEach(() => {
  clean.splice(0).forEach((f) => f());
  vi.restoreAllMocks();
});
const task: SessionTask = {
  signal: new AbortController().signal,
  step: (f) => f(),
  wait: async (f) => f(),
};
async function fixture() {
  const f = await memberFixture();
  clean.push(f.clear);
  await f.appendOwn();
  await f.appendPeer();
  const c: LocalBaselineContext = f.ctx,
    rows: OpenedRecord[] = f.rows;
  const key = await crypto.subtle.generateKey({ name: 'HMAC', hash: 'SHA-256' }, false, [
    'sign',
    'verify',
  ]);
  const auth = {
    sign: async (b: Uint8Array<ArrayBuffer>) =>
      new Uint8Array(await crypto.subtle.sign('HMAC', key, b)),
    verify: (b: Uint8Array<ArrayBuffer>, mac: Uint8Array<ArrayBuffer>) =>
      crypto.subtle.verify('HMAC', key, mac, b),
  };
  const input = async () => {
    const census = inspectInbound(rows, c.route, c.inbound);
    let spool = emptySpoolWitness();
    for (const e of census.delivery.spool.events)
      spool = await extendSpoolWitness(spool, e, crypto.subtle);
    const next = rows.at(-1)!.seq + 1;
    const counter: ContentCounter = {
      v: 2,
      store_id: c.identity.storeId,
      intent: '04'.repeat(16),
      active_gen: 1,
      next_seq: next,
      reserved: { 1: next - 1 },
      spool,
      mac: new Uint8Array(32),
    };
    return { records: rows, counter };
  };
  const first = await input(),
    cut = first.counter.next_seq;
  const held = await prepareLocalBaseline(first, c, auth, null, {
    current: '12'.repeat(32),
    previous: null,
    revision: 1,
  });
  const suffix = async () => ({ ...(await input()), records: rows.filter((r) => r.seq >= cut) });
  const replay = async () =>
    (await verifyCompleteLocalBaseline(await suffix(), c, auth, held, true, true))!;
  const initial = await replay(),
    id = {},
    reuse = await createBaselineReuse(task, initial, c, first.counter, id);
  clean.push(reuse.clear);
  return { f, c, rows, input, suffix, replay, initial, id, reuse };
}
it('unchanged baseline and allocation-only reservations reuse the verified origin', async () => {
  const x = await fixture(),
    a = await x.suffix();
  const verify = vi.spyOn(crypto.subtle, 'verify');
  a.counter.next_seq += 3;
  a.counter.reserved['1']! += 3;
  expect(await x.reuse.advance(task, a.records, x.c, a.counter, x.id)).toBeUndefined();
  expect(x.reuse.hasIdentity(x.id)).toBe(true);
  expect(verify).not.toHaveBeenCalled();
  if (a.counter.v !== 2) throw Error('counter');
  a.counter.spool.hash = 'ab'.repeat(32);
  await expect(x.reuse.advance(task, a.records, x.c, a.counter, x.id)).rejects.toThrow('witness');
});
it('generated own/peer append histories match independent full baseline replay at each step', async () => {
  await fc.assert(
    fc.asyncProperty(fc.array(fc.boolean(), { minLength: 2, maxLength: 8 }), async (actions) => {
      const x = await fixture();
      for (const own of actions) {
        await (own ? x.f.appendOwn() : x.f.appendPeer());
        const a = await x.suffix(),
          next = await x.reuse.advance(task, a.records, x.c, a.counter, {});
        expect(next).toBeDefined();
        const reference = await x.replay();
        expect(sameAccountLedger(next!.ledger, reference.ledger)).toBe(true);
        expect(next!.records).toEqual(reference.records);
        x.reuse.compare(reference);
        // Projections are detached, including logical prefix and retained proof bytes.
        next!.records.forEach((r) => r.bytes.fill(0));
        next!.ledger.delivery.responses.clear();
        x.reuse.compare(reference);
      }
      x.reuse.clear();
      x.f.clear();
    }),
    { seed: 131026, numRuns: 8 },
  );
});
it.each(['already verified', 'appended with the peer receipt'])(
  'replays a peer receipt with an own delivery contradiction %s',
  async (when) => {
    const x = await fixture();
    const membership = x.f.f;
    const own = await x.f.appendOwn();
    const accepted = decodePositionResponse(own.proof);
    if (accepted.kind !== 'accepted') throw Error('Expected accepted own upload');
    const { workspace, credential, position, link } = accepted.head;
    const refused = response({
      kind: 'refused',
      refusal: refusal(
        { workspace, credential, position, ...accepted.leaf },
        membership.f.keys.acceptance,
      ),
    });
    const appendRefusal = () =>
      x.rows.push({
        seq: x.rows.at(-1)!.seq + 1,
        gen: 1,
        kind: 'heads',
        bytes: encodeDeliveryEntry(
          { type: 'response', position, wire: refused },
          x.c.route,
          x.c.inbound.authority,
        ),
      });
    if (when === 'already verified') appendRefusal();
    const prior = await x.replay();
    expect(prior.ledger.inbound.prefix.observedThrough).toBe(position);
    expect(prior.ledger.delivery.conflict).toBe(when === 'already verified');
    const reuse = await createBaselineReuse(task, prior, x.c, (await x.suffix()).counter, {});
    clean.push(reuse.clear);
    if (when !== 'already verified') appendRefusal();
    const peer = await x.f.appendPeer();
    const candidate = await x.suffix();
    const cold = await x.replay();
    // A disputed projection must return control to the carrier's authenticated baseline replay.
    expect(
      await reuse.advance(task, candidate.records, x.c, candidate.counter, {}),
    ).toBeUndefined();
    expect(reuse.matches(x.c)).toBe(false);
    const { delivery, inbound } = cold.ledger;
    expect(publicationState(delivery)).toBe('conflict');
    expect(delivery.acceptedThrough).toBe(position);
    expect(delivery.refusals.has(position)).toBe(true);
    expect(delivery.responses.get(position)).toEqual([own.proof, refused]);
    expect(inbound.conflict).toBe(true);
    expect(inbound.prefix).toEqual({ position, link, observedThrough: position });
    expect(inbound.retained.get(position)?.proof).toEqual(own.proof);
    const received = inbound.peers?.get(membership.context.candidate.id);
    expect(received?.prefix.position).toBe(2);
    expect(received?.retained.get(2)?.proof).toEqual(peer.proof);
    // The receipt alone cannot establish that the new peer update is present on disk.
    x.rows.splice(x.rows.length - 2, 1);
    await expect(x.replay()).rejects.toThrow(/coverage/i);
  },
);
it('unallocated capsule coverage is checked before the view is installed', async () => {
  const x = await fixture(),
    d = new Y.Doc({ gc: false });
  d.getText('missing').insert(0, 'never durable');
  const bytes = makeSourceCapsule(x.c.route, [
    { actor: x.c.route.principal, kind: 'human', bytes: new Uint8Array(Y.encodeStateAsUpdate(d)) },
  ]);
  d.destroy();
  x.rows.push({ seq: x.rows.at(-1)!.seq + 1, gen: 1, kind: 'outbound', bytes });
  const a = await x.suffix();
  await expect(x.reuse.advance(task, a.records, x.c, a.counter, {})).rejects.toThrow();
  expect(x.reuse.matches(x.c)).toBe(false);
});
it('old-row replacement forces replay and a supported installation must match independent replay', async () => {
  const x = await fixture();
  await x.f.appendPeer();
  let a = await x.suffix();
  await x.reuse.advance(task, a.records, x.c, a.counter, {});
  a = structuredClone(a);
  a.records[0]!.bytes[0]! ^= 1;
  expect(await x.reuse.advance(task, a.records, x.c, a.counter, {})).toBeUndefined();
  expect(x.reuse.matches(x.c)).toBe(false);
  const y = await fixture();
  await y.f.appendHistory();
  a = await y.suffix();
  const installed = await y.reuse.advance(task, a.records, y.c, a.counter, {});
  if (process.env['FOLD_READBACK'] === 'suffix') {
    expect(installed).toBeDefined();
    expect(sameAccountLedger(installed!.ledger, (await y.replay()).ledger)).toBe(true);
    y.reuse.compare(await y.replay());
  } else {
    expect(installed).toBeUndefined();
    expect(y.reuse.matches(y.c)).toBe(false);
  }
});
it('the reference comparison refuses changed retained delivery obligations even with identical rows', async () => {
  const x = await fixture();
  await x.f.appendOwn();
  const a = await x.suffix();
  await x.reuse.advance(task, a.records, x.c, a.counter, {});
  const oracle = await x.replay();
  oracle.ledger.delivery.acceptedThrough--;
  expect(() => x.reuse.compare(oracle)).toThrow('reference mismatch');
});
it('authority replacement, scope changes and closure cannot reuse the old origin', async () => {
  const x = await fixture();
  expect(x.reuse.matches({ ...x.c, inbound: { ...x.c.inbound } })).toBe(false);
  expect(x.reuse.matches({ ...x.c, route: { ...x.c.route, epoch: x.c.route.epoch + 1 } })).toBe(
    false,
  );
  expect(x.reuse.matches({ ...x.c, identity: { ...x.c.identity, slotId: 'other' } })).toBe(false);
  x.reuse.clear();
  expect(x.reuse.matches(x.c)).toBe(false);
});
it('late crypto completion cannot reinstall a cleared view', async () => {
  const x = await fixture();
  await x.f.appendOwn();
  const a = await x.suffix();
  let release!: () => void, started!: () => void;
  const ready = new Promise<void>((r) => {
      started = r;
    }),
    gate = new Promise<void>((r) => {
      release = r;
    });
  const original = crypto.subtle.verify.bind(crypto.subtle);
  vi.spyOn(crypto.subtle, 'verify').mockImplementationOnce(async (...args) => {
    started();
    await gate;
    return original(...args);
  });
  const pending = x.reuse.advance(task, a.records, x.c, a.counter, {});
  const refused = expect(pending).rejects.toThrow();
  await ready;
  x.reuse.clear();
  release();
  await refused;
  expect(x.reuse.matches(x.c)).toBe(false);
});
it('the reference audit becomes due by elapsed time independently of rolling disk audits', async () => {
  const x = await fixture();
  expect(x.reuse.due()).toBe(false);
  vi.spyOn(performance, 'now').mockReturnValue(performance.now() + WARM_AUDIT_MS + 1);
  expect(x.reuse.due()).toBe(true);
  expect(x.reuse.delay()).toBe(0);
});
it('the reference audit becomes due after 256 appended rows without waiting for idleness', async () => {
  const x = await fixture();
  for (let n = 0; n < WARM_AUDIT_ROWS; n++)
    x.rows.push({
      seq: x.rows.at(-1)!.seq + 1,
      gen: 1,
      kind: 'update',
      bytes: new Uint8Array([0, 0]),
    });
  const a = await x.suffix();
  expect(await x.reuse.advance(task, a.records, x.c, a.counter, {})).toBeDefined();
  expect(x.reuse.due()).toBe(true);
  expect(x.reuse.delay()).toBe(0);
});

// The experimental suffix reader is injected by the test configuration; production falls
// through to the full reader. Both inspect independently recomputed event witnesses.
it.each([
  'missing snapshot content',
  'invalid admission signature',
  'changed checkpoint ciphertext',
  'different reader',
] as const)('the readback refuses a correctly witnessed installation with %s', async (change) => {
  const x = await fixture();
  await x.f.appendHistory();
  const record = x.rows.at(-1)!;
  const install = decodeHistoryInstall(record.bytes);
  const flip = (hex: string) => (hex.startsWith('0') ? '1' : '0') + hex.slice(1);
  switch (change) {
    case 'missing snapshot content':
      x.rows.at(-2)!.bytes = Uint8Array.of(0, 0);
      break;
    case 'invalid admission signature':
      install.admission.signature = flip(install.admission.signature);
      break;
    case 'changed checkpoint ciphertext':
      install.checkpoint.ct = flip(install.checkpoint.ct);
      break;
    case 'different reader':
      install.reader = flip(install.reader);
      break;
  }
  record.bytes = encodeHistoryInstall(install);
  await expect(x.replay()).rejects.toThrow();
  await expect(
    (async () => {
      const a = await x.suffix();
      return (await x.reuse.advance(task, a.records, x.c, a.counter, {})) ?? (await x.replay());
    })(),
  ).rejects.toThrow();
});

it('matches complete replay before and after a fold across mixed generated suffixes', async () => {
  await fc.assert(
    fc.asyncProperty(fc.array(fc.boolean(), { minLength: 2, maxLength: 6 }), async (actions) => {
      const x = await fixture();
      let reader = x.reuse;
      const step = async (fold = false) => {
        const a = await x.suffix();
        const reference = await x.replay();
        const next = await reader.advance(task, a.records, x.c, a.counter, {});
        if (next) {
          expect(sameAccountLedger(next.ledger, reference.ledger)).toBe(true);
          expect(next.records).toEqual(reference.records);
          reader.compare(reference);
        } else {
          if (fold && process.env['FOLD_READBACK'] === 'suffix')
            throw Error('Experimental fold was not exercised');
          reader.clear();
          reader = await createBaselineReuse(task, reference, x.c, a.counter, {});
          clean.push(reader.clear);
        }
      };
      for (const own of actions) {
        if (own) await x.f.appendOwn();
        else await x.f.appendPeer();
        await step();
      }
      await x.f.appendHistory();
      await step(true);
      await x.f.appendPeer();
      await step();
      await x.f.appendOwn();
      await step();
      await x.f.appendHistory();
      await step(true);
    }),
    { seed: 629, numRuns: 8 },
  );
});

it.skipIf(!process.env['FOLD_WIDE'])(
  'compares two installs in each of 200 distinct seeded mixed histories',
  async () => {
    const counts = {
      histories: 0,
      installs: 0,
      suffix: 0,
      fallback: 0,
      unsafe: 0,
      disagreements: 0,
    };
    const failures: string[] = [];
    for (let seed = 0; seed < 200; seed++) {
      // A permutation modulo 256 gives each fixture its own eight-action schedule.
      const schedule = (seed * 157 + 91) & 255;
      const x = await fixture();
      let reader = x.reuse;
      try {
        for (let i = 0; i < 8; i++) {
          if (schedule & (1 << i)) await x.f.appendOwn();
          else await x.f.appendPeer();
          const a = await x.suffix();
          if (!(await reader.advance(task, a.records, x.c, a.counter, {}))) {
            throw Error('fixture did not establish its verified prefix');
          }
          if (i !== 3 && i !== 7) continue;
          await x.f.appendHistory();
          const input = await x.suffix();
          const full = await x.replay().catch(() => undefined);
          const candidate = await reader
            .advance(task, input.records, x.c, input.counter, {})
            .catch(() => undefined);
          counts.installs++;
          if (candidate) {
            counts.suffix++;
            if (!full) {
              counts.unsafe++;
              failures.push('unsafe ' + seed + '/' + i);
              break;
            }
            try {
              reader.compare(full);
              expect(candidate.records).toEqual(full.records);
              expect(candidate.anchor).toEqual(full.anchor);
              expect(candidate.authorityEpoch).toBe(full.authorityEpoch);
              expect(candidate.firstSuffix).toBe(full.firstSuffix);
            } catch {
              counts.disagreements++;
              failures.push('projection ' + seed + '/' + i);
            }
          } else {
            counts.fallback++;
            if (!full) {
              failures.push('valid install refused by both ' + seed + '/' + i);
              break;
            }
            reader.clear();
            reader = await createBaselineReuse(task, full, x.c, input.counter, {});
          }
        }
        counts.histories++;
      } finally {
        reader.clear();
        clean.splice(0).forEach((f) => f());
      }
    }
    if (process.env['FOLD_REPORT']) {
      const { writeFileSync } = await import('node:fs');
      writeFileSync(process.env['FOLD_REPORT'], JSON.stringify({ counts, failures }) + '\n', {
        flag: 'wx',
      });
    }
    expect(failures).toEqual([]);
    expect(counts.installs).toBe(400);
    expect(counts.suffix).toBeGreaterThan(0);
  },
  1_200_000,
);

it('restricts the experimental install extension to the verified atomic suffix and witness', async () => {
  const { installExtension } = await import('./fold-readback/install-extension');
  const { indexVerifiedLedger } = await import('../src/crdt/incrementalAccountLedger');
  const x = await fixture(),
    prior = await x.suffix();
  const indexes = await indexVerifiedLedger(
    x.initial.ledger,
    x.initial.records,
    x.c.route,
    prior.counter,
    crypto.subtle,
  );
  if (!indexes) throw Error('missing fixture indexes');
  const before = { ...x.initial.ledger, indexes };
  await x.f.appendHistory();
  const a = await x.suffix(),
    tail = a.records.slice(-2);
  const check = (
    rows = tail,
    previous: import('../src/crdt/incrementalAccountLedger').AccountLedgerView = before,
    allocation: ContentCounter = a.counter,
    context = x.c,
  ) =>
    installExtension(
      previous,
      [...x.initial.records, ...a.records],
      rows,
      context,
      allocation,
      crypto.subtle,
    );
  expect(await check()).toBeDefined();
  const { indexes: _, ...without } = before;
  expect(await check(tail, without)).toBeUndefined();
  expect(await check(tail, before, { ...a.counter, v: 1 })).toBeUndefined();
  expect(await check([...tail, tail[0]!])).toBeUndefined();
  expect(await check([{ ...tail[0]!, kind: 'outbound' }, tail[1]!])).toBeUndefined();
  expect(await check([tail[0]!, { ...tail[1]!, kind: 'outbound' }])).toBeUndefined();
  expect(await check([tail[0]!, { ...tail[1]!, bytes: Uint8Array.of(0) }])).toBeUndefined();
  expect(
    await check(tail, before, a.counter, {
      ...x.c,
      route: { ...x.c.route, epoch: x.c.route.epoch + 1 },
    }),
  ).toBeUndefined();
  expect(
    await check(tail, { ...before, indexes: { ...indexes, epoch: x.c.route.epoch + 1 } }),
  ).toBeUndefined();
  if (a.counter.v !== 2) throw Error('missing witness');
  await expect(
    check(tail, before, {
      ...a.counter,
      spool: { ...a.counter.spool, events: a.counter.spool.events + 1 },
    }),
  ).rejects.toThrow('witness');
});
