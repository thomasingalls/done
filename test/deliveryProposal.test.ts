// @vitest-environment node
import { afterEach, expect, it } from 'vitest';
import { createPrivateKey, sign } from 'node:crypto';
import { signSubmission } from '../account-protocol/submission';
import { createDeliveryOperations, type DeliveryContext } from '../src/crdt/accountDelivery';
import { inspectInbound } from '../src/crdt/inboundLedger';
import { createInboundReceiptTurn } from '../src/crdt/accountInbound';
import { withContentSelection, type ContentSelection } from '../src/crdt/contentSelection';
import type { ContentCounter, OpenedRecord } from '../src/crdt/contentRecord';
import {
  expectedPosition,
  encodeDeliveryEntry,
  verifyDelivery,
  type DeliveryEntry,
} from '../src/crdt/deliveryRecord';
import {
  extendAccountLedger,
  selectDeliveryProposal,
  verifyDeliveryProposal,
  type AccountLedgerView,
} from '../src/crdt/incrementalAccountLedger';
import { extendSpoolWitness } from '../src/crdt/spoolRecord';
import { createVerifiedRecords } from '../src/crdt/verifiedRecords';
import type { SessionTask } from '../src/crdt/writeSession';
import { entry, fields, A, ZERO } from './account-inbound/fixtures';
import { sendHistory } from './sendPathFixture';

const cleanups: (() => void)[] = [];
afterEach(() => {
  for (const f of cleanups.splice(0)) f();
});
const task: SessionTask = {
  signal: new AbortController().signal,
  step: (f) => f(),
  wait: async (f) => f(),
};
const pkcs8 = (byte: string) =>
  Buffer.from('302e020100300506032b657004220420' + byte.repeat(32), 'hex');
const current = () => {};

async function fixture(position = 8) {
  const f = await sendHistory(position - 1);
  cleanups.push(f.cleanup);
  let view = await f.view();
  for (const rows of f.next().slice(0, -1)) {
    const turn = createInboundReceiptTurn();
    try {
      view = (await f.extend(view, rows, turn)).view;
      turn.complete(view);
    } finally {
      turn.dispose();
    }
  }
  const counter: ContentCounter = {
    v: 2,
    spool: f.witness(),
    store_id: '02'.repeat(16),
    intent: '04'.repeat(16),
    active_gen: 1,
    next_seq: f.rows.at(-1)!.seq + 2,
    reserved: { 1: f.rows.length + 1 },
    mac: new Uint8Array(32),
  };
  const identity = {};
  const verified = createVerifiedRecords<AccountLedgerView>({ ownResults: true });
  cleanups.push(verified.clear);
  await verified.verify(f.rows, identity, async () => structuredClone(view), current);
  const seq = f.rows.at(-1)!.seq + 1;
  const row = (type: DeliveryEntry['type'], wire: Uint8Array<ArrayBuffer>): OpenedRecord => ({
    kind: type === 'submission' ? 'outbound' : 'heads',
    seq,
    gen: 1,
    bytes: encodeDeliveryEntry({ position, type, wire }, f.route, f.base.authority),
  });
  const signer = await crypto.subtle.importKey('pkcs8', pkcs8('41'), 'Ed25519', false, ['sign']);
  const envelope = view.census.delivery.spool.positions.at(-1)!.wire!;
  const submission = async (wire = envelope) =>
    signSubmission({ lineage: f.base.authority.lineage, envelope: wire, parent: null }, signer);
  const select = (at = seq, n = position) =>
    withContentSelection(
      task,
      identity,
      () => true,
      (lease) => selectDeliveryProposal(verified, lease, n, at, counter, f.memo.ownedBytes()),
    );
  const after = (r: OpenedRecord) => extendSpoolWitness(f.witness(), r.bytes, crypto.subtle);
  const reuse = { memo: f.memo, current };
  const full = async (r: OpenedRecord) => {
    const extended = await extendAccountLedger(
      structuredClone(view),
      f.rows,
      [...f.rows, r],
      f.route,
      { ...counter, spool: await after(r) },
      f.base,
      f.signer,
      crypto.subtle,
      reuse,
    );
    if (!extended) throw Error('unexpected fallback in ordinary reference');
    return extended.delivery;
  };
  const proposal = async (r: OpenedRecord) => {
    const selected = select()!;
    const ok = await verifyDeliveryProposal(
      selected,
      r,
      f.route,
      await after(r),
      f.base,
      f.signer,
      crypto.subtle,
      reuse,
    );
    expect(selected.position.wire!.every((b) => b === 0)).toBe(true);
    return ok;
  };
  return {
    ...f,
    position,
    seq,
    signerPrivate: signer,
    view,
    counter,
    identity,
    verified,
    row,
    submission,
    select,
    after,
    reuse,
    full,
    proposal,
  };
}

// Independent fixture acceptance key, as in account-inbound/fixtures.
async function refused(f: Awaited<ReturnType<typeof fixture>>) {
  const x = (await expectedPosition(f.view.census.delivery.spool, f.position, crypto.subtle))!;
  const args = [
    x.workspace,
    x.credential,
    String(x.position),
    x.digest,
    String(x.epoch),
    'stale-epoch',
    ZERO,
  ];
  const signature = sign(
    null,
    fields('done/position-refuse/v1', '1', ...args),
    createPrivateKey({ key: pkcs8('44'), format: 'der', type: 'pkcs8' }),
  );
  return new TextEncoder().encode(
    JSON.stringify([
      'done/position-response/v1',
      1,
      'refused',
      x.workspace,
      x.credential,
      x.position,
      x.digest,
      x.epoch,
      'stale-epoch',
      ZERO,
      signature.toString('hex'),
    ]),
  );
}

it.each([1, 8, 35])(
  'agrees with the ordinary verifier for a submission, acceptance and refusal at position %i',
  async (n) => {
    const f = await fixture(n);
    const original = structuredClone(f.view);
    for (const row of [
      f.row('submission', await f.submission()),
      f.row('response', f.proof(n)),
      f.row('response', await refused(f)),
    ]) {
      // The full check reconstructs the chain from the start without memo reuse.
      const expected = await verifyDelivery(
        inspectInbound([...f.rows, row], f.route, f.base).delivery,
        f.route,
        f.base.authority,
        f.signer,
        crypto.subtle,
      );
      const window = f.select()!;
      const projected = window.state;
      expect(
        await verifyDeliveryProposal(
          window,
          row,
          f.route,
          await f.after(row),
          f.base,
          f.signer,
          crypto.subtle,
          f.reuse,
        ),
      ).toBe(true);
      expect(projected.acceptedThrough).toBe(expected.acceptedThrough);
      expect(projected.refusals).toEqual(expected.refusals);
      expect(projected.submissions.has(n)).toEqual(expected.submissions.has(n));
      expect(projected.responses.has(n)).toEqual(expected.responses.has(n));
      expect(window.position.wire!.every((b) => b === 0)).toBe(true);
      expect(await f.full(row)).toEqual(expected);
      expect(f.verified.read(f.rows)).toEqual(original);
    }
  },
);

it('reads the persisted submission from the new authenticated view and erases only its detached copy', async () => {
  const f = await fixture(12);
  const submission = f.row('submission', await f.submission());
  const turn = createInboundReceiptTurn();
  try {
    const next = await f.extend(f.view, [submission], turn);
    turn.complete(next.view);
    const token = {};
    await f.verified.verify(f.rows, token, async () => structuredClone(next.view), current);
    const row = { ...f.row('response', f.proof(f.position)), seq: f.seq + 1 };
    const counter = { ...f.counter, v: 2 as const, next_seq: row.seq + 1, spool: f.witness() };
    const select = () =>
      withContentSelection(
        task,
        token,
        () => true,
        (lease) =>
          selectDeliveryProposal(
            f.verified,
            lease,
            f.position,
            row.seq,
            counter,
            f.memo.ownedBytes(),
          ),
      );
    expect(() => f.select(row.seq)).toThrow(/verified view/);
    const selected = select()!;
    const copy = selected.state.submissions.get(f.position)!;
    const original = next.view.delivery.submissions.get(f.position)!;
    expect(copy).toEqual(original);
    expect(selected.state.responses.size).toBe(0);
    expect(selected.state.submissions.size).toBe(1);
    expect(
      await verifyDeliveryProposal(
        selected,
        row,
        f.route,
        await f.after(row),
        f.base,
        f.signer,
        crypto.subtle,
        f.reuse,
      ),
    ).toBe(true);
    expect(copy.every((b) => b === 0)).toBe(true);
    expect(original.some((b) => b !== 0)).toBe(true);
    expect(select()!.state.submissions.get(f.position)).toEqual(original);
    const replay = await verifyDelivery(
      inspectInbound([...f.rows, row], f.route, f.base).delivery,
      f.route,
      f.base.authority,
      f.signer,
      crypto.subtle,
    );
    expect(selected.state.acceptedThrough).toBe(replay.acceptedThrough);
  } finally {
    turn.dispose();
  }
});

it('independently rejects damaged signatures, different attempts, misplaced and noncanonical rows', async () => {
  const f = await fixture();
  const other = entry({ publisher: A, updates: [new Uint8Array([0, 0])] }, f.position);
  const wrongSignature = await f.submission();
  wrongSignature[wrongSignature.length - 1]! ^= 1;
  const proof = JSON.parse(new TextDecoder().decode(f.proof(f.position)));
  proof[11] = ZERO.repeat(2);
  const good = f.row('response', f.proof(f.position));
  // Prime the exact-input memo at this sequence before offering different bytes.
  expect(await f.proposal(f.row('submission', await f.submission()))).toBe(true);
  for (const row of [
    f.row('submission', wrongSignature),
    f.row('submission', await f.submission(other.envelope)),
    f.row('response', new TextEncoder().encode(JSON.stringify(proof))),
    f.row('response', f.proof(f.position - 1)),
    { ...good, kind: 'outbound' as const },
    { ...good, bytes: new Uint8Array([...good.bytes, 32]) },
  ]) {
    await expect(f.proposal(row)).rejects.toThrow();
    await expect(f.full(row)).rejects.toThrow();
    await expect(async () =>
      verifyDelivery(
        inspectInbound([...f.rows, row], f.route, f.base).delivery,
        f.route,
        f.base.authority,
        f.signer,
        crypto.subtle,
      ),
    ).rejects.toThrow();
    expect(f.verified.read(f.rows, (v) => v.delivery.acceptedThrough)).toBe(f.position - 1);
  }
});

it('keeps the selection detached, requires current identity and checks the sealed sequence and both witness endpoints', async () => {
  const f = await fixture(),
    good = f.row('response', f.proof(f.position));
  expect(f.select(f.seq - 1)).toBeUndefined();
  expect(f.select(f.seq, f.position - 1)).toBeUndefined();
  expect(() =>
    withContentSelection(
      task,
      {},
      () => true,
      (lease) => selectDeliveryProposal(f.verified, lease, f.position, f.seq, f.counter, 0),
    ),
  ).toThrow(/verified view/);
  const window = f.select()!;
  const saved = window.position.wire!.slice();
  window.position.wire!.fill(0);
  expect(f.select()!.position.wire).toEqual(saved);
  const after = await f.after(good);
  await expect(
    verifyDeliveryProposal(
      f.select()!,
      good,
      f.route,
      { ...after, hash: ZERO },
      f.base,
      f.signer,
      crypto.subtle,
      f.reuse,
    ),
  ).rejects.toThrow(/commitment/);
  const wrongLink = f.select()!;
  wrongLink.previous = ZERO;
  await expect(
    verifyDeliveryProposal(
      wrongLink,
      good,
      f.route,
      after,
      f.base,
      f.signer,
      crypto.subtle,
      f.reuse,
    ),
  ).rejects.toThrow();
  const badSeq = f.select()!;
  badSeq.envelopeSeq = f.seq;
  await expect(
    verifyDeliveryProposal(badSeq, good, f.route, after, f.base, f.signer, crypto.subtle, f.reuse),
  ).rejects.toThrow(/precedes/);
  if (f.counter.v !== 2) throw Error('wrong fixture');
  f.counter.spool.hash = ZERO;
  expect(() => f.select()).toThrow(/commitment/);
});

it('preserves the full path for unindexed, reduced, retried and halted positions and catches duplicate submissions', async () => {
  const f = await fixture();
  const check = async (change: (v: AccountLedgerView) => void) => {
    const view = structuredClone(f.view);
    change(view);
    await f.verified.verify(f.rows, f.identity, async () => view, current);
    const answer = f.select();
    f.verified.clear();
    return answer;
  };
  f.verified.clear();
  expect(
    await check((v) => {
      delete v.indexes;
    }),
  ).toBeUndefined();
  expect(
    await check((v) => {
      v.baseline = {} as NonNullable<AccountLedgerView['baseline']>;
    }),
  ).toBeUndefined();
  expect(
    await check((v) => {
      v.census.delivery.spool.positions.at(-1)!.retries = [
        { wire: new Uint8Array(), refusal: new Uint8Array() },
      ];
    }),
  ).toBeUndefined();
  expect(
    await check((v) => {
      v.inbound.conflict = true;
    }),
  ).toBeUndefined();
  expect(
    await check((v) => {
      v.delivery.finalThrough = f.position - 1;
    }),
  ).toBeUndefined();
  expect(
    await check((v) => {
      v.delivery.conflict = true;
    }),
  ).toBeUndefined();
  expect(
    await check((v) => {
      v.delivery.refusals.set(f.position, ZERO);
    }),
  ).toBeUndefined();
  expect(
    await check((v) => {
      v.indexes!.expected.delete(f.position - 1);
    }),
  ).toBeUndefined();
  expect(
    await check((v) => {
      v.indexes!.envelopes.delete(f.position);
    }),
  ).toBeUndefined();
  expect(
    await check((v) => {
      v.delivery.responses.set(f.position, [f.proof(f.position)]);
    }),
  ).toBeUndefined();
  const wire = await f.submission();
  const duplicate = await check((v) => {
    v.delivery.submissions.set(f.position, wire.slice());
  });
  const row = f.row('submission', wire);
  await expect(
    verifyDeliveryProposal(
      duplicate!,
      row,
      f.route,
      await f.after(row),
      f.base,
      f.signer,
      crypto.subtle,
      f.reuse,
    ),
  ).rejects.toThrow(/eligibility/);
});

it('requires full replay for a signed conflicting acceptance', async () => {
  const f = await fixture();
  const previous = f.view.indexes!.expected.get(f.position - 1)!.next;
  const conflicting = entry(
    { publisher: A, updates: [new Uint8Array([0, 0])] },
    f.position,
    previous,
  );
  const row = f.row('response', conflicting.proof);
  expect(await f.proposal(row)).toBe(false);
  expect(
    (
      await verifyDelivery(
        inspectInbound([...f.rows, row], f.route, f.base).delivery,
        f.route,
        f.base.authority,
        f.signer,
        crypto.subtle,
      )
    ).conflict,
  ).toBe(true);
});

it.each(['clean', 'authority', 'lease', 'witness', 'cancel', 'fallback'] as const)(
  'checks each precommit attempt and reads back only committed evidence (%s)',
  async (fault) => {
    const f = await fixture();
    const state = structuredClone(f.view.delivery);
    let commits = 0,
      attempt = 0,
      selections = 0,
      raw = 0,
      readbacks = 0;
    const order: string[] = [];
    const owner = {
      carrier: {
        canSelect: true,
        async spoolWitness() {
          order.push('witness');
          return attempt === 2 && fault === 'witness'
            ? { ...f.witness(), hash: ZERO }
            : f.witness();
        },
        async load() {
          raw++;
          return f.rows.map((r) => ({ ...r, bytes: r.bytes.slice() }));
        },
        async appendSpool(
          _task: unknown,
          _input: unknown,
          transition: { beforeCommit: (rows: { seq: number; gen: number }[]) => Promise<void> },
        ) {
          for (attempt = 1; attempt <= 2; attempt++) {
            order.push('reserve');
            await transition.beforeCommit([{ seq: f.seq, gen: 1 }]);
          }
          commits++;
          state.acceptedThrough = f.position;
        },
        async select<T>(_t: SessionTask, pick: (lease: ContentSelection) => T) {
          selections++;
          order.push('selection');
          return withContentSelection(
            task,
            f.identity,
            () => attempt !== 2 || fault !== 'lease',
            pick,
          );
        },
      },
    } as unknown as Parameters<Parameters<DeliveryContext['run']>[0]>[1];
    const ops = createDeliveryOperations({
      authority: () => f.base.authority,
      pin: () => ({}) as never,
      signer: () => f.signerPrivate,
      publicKey: () => f.signer,
      assertCurrent: async () => {
        order.push('authority');
        if (attempt === 2 && fault === 'authority') throw Error('authority changed');
      },
      run: (run) => run(task, owner, f.route),
      loadState: async () => ({
        census: structuredClone(f.view.census.delivery),
        state: structuredClone(state),
      }),
      loadSelection: async (_t, _o, select) => {
        readbacks++;
        expect(commits).toBe(1);
        return structuredClone(select(state));
      },
      verifySelectedProposal: async (t, o, route, row, n, after) => {
        if (fault === 'fallback') return false;
        const selected = await o.carrier.select(t, (lease) =>
          selectDeliveryProposal(f.verified, lease, n, row.seq, f.counter, f.memo.ownedBytes()),
        );
        let checks = 0;
        return verifyDeliveryProposal(
          selected!,
          row,
          route,
          after,
          f.base,
          f.signer,
          crypto.subtle,
          {
            memo: f.memo,
            current() {
              if (attempt === 2 && fault === 'cancel' && ++checks > 1) throw Error('owner closed');
            },
          },
        );
      },
      inspect: (rows) => inspectInbound(rows, f.route, f.base).delivery,
    });
    const result = ops.recordResponse(f.position, f.proof(f.position));
    if (fault === 'clean' || fault === 'fallback') {
      await expect(result).resolves.toMatchObject({
        kind: 'accepted',
        recorded: true,
        status: { acceptedThrough: f.position },
      });
      expect([commits, readbacks]).toEqual([1, 1]);
      if (fault === 'clean') {
        expect(order.slice(-8)).toEqual([
          'reserve',
          'authority',
          'selection',
          'witness',
          'reserve',
          'authority',
          'selection',
          'witness',
        ]);
        expect(selections).toBe(2);
      }
    } else {
      await expect(result).rejects.toThrow(
        {
          authority: /authority changed/,
          lease: /invalidated/,
          witness: /changed before commit/,
          cancel: /owner closed/,
        }[fault],
      );
      expect(attempt).toBe(2);
      expect([commits, readbacks]).toEqual([0, 0]);
    }
    expect(raw).toBe(fault === 'fallback' ? 2 : 0);
  },
);
