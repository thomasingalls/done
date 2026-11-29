// @vitest-environment node
/** Phase 582: a completed lost-device recovery stops holding local reduction; nothing else does. */
import { beforeEach, expect, it, vi } from 'vitest';
import type { CustodyRecord } from '../src/crdt/custodyRecord';
import type { SessionTask } from '../src/crdt/writeSession';

type Channel = 'history' | 'approval' | 'rotation';
const custody = vi.hoisted(() => ({
  slots: {} as Partial<Record<Channel, unknown>>,
  writes: [] as unknown[],
  refuse: undefined as string | undefined,
  source: undefined as unknown,
  proofs: undefined as unknown,
}));
// The slot permit and authenticated loading are the real owner's; this seam only hands the
// check its owner. It refuses as the real one does when no active installation exists.
vi.mock('../src/crdt/accountProgressCustody', () => ({
  withAccountProgressCustody: async (
    _task: unknown,
    _kind: unknown,
    _slotId: unknown,
    _code: unknown,
    channel: Channel,
    work: (owner: unknown) => Promise<unknown>,
  ) => {
    if (custody.refuse) throw Error(custody.refuse);
    return work({
      source: custody.source,
      proofs: custody.proofs,
      vault: {
        participant: { id: '33'.repeat(16), wPub: '44'.repeat(32), sPub: '55'.repeat(32) },
        load: async () => structuredClone(custody.slots[channel] ?? null),
        save: async (value: unknown) => {
          custody.writes.push([channel, value]);
          custody.slots[channel] = value;
        },
      },
    });
  },
}));
// Stand-in for the ceremony's own verifier: it derives the outcome authority from the saved
// record exactly as `verifyLostRecoveryProgress` does, and refuses a changed or foreign record.
vi.mock('../src/account/lostRecoveryProgress', () => ({
  verifyLostRecoveryProgress: async (input: Record<string, any>, pin: unknown) => {
    if (input?.['kind'] !== 'lost-device-recovery' || input['tampered'] || pin !== PIN)
      throw Error('Saved recovery target changed');
    if (input['key'] && !input['successor']) throw Error('Recovery key has no committed successor');
    const proofs = input['prepared'].proofs;
    return {
      progress: input,
      authority: input['successor']
        ? {
            base: input['prepared'].base,
            successor: proofs.successor,
            certification: proofs.certification,
            continuations: [...proofs.continuations, input['successor']],
          }
        : null,
    };
  },
}));
vi.mock('../src/account/membershipConnection', () => ({
  completedRetainedConnection: async (raw: { done?: boolean }) => raw.done === true,
}));
const { retentionAttemptsSettled } = await import('../src/crdt/retentionAttempts');

const PIN = { serviceId: 'service', origin: 'http://localhost:53221' };
const base = { pin: PIN, request: { account: 'a1' }, receipt: { epoch: 1 } };
const recoveryStep = (head: string) => ({ kind: 'recovery-successor', head });
const never = { successor: null, certification: null, continuations: [] as unknown[] };
const paired = {
  successor: { kind: 'successor', head: '01' },
  certification: { kind: 'certification', head: '02' },
  continuations: [
    { kind: 'membership-admission', head: '03' },
    { kind: 'membership-certification', head: '04' },
  ],
};
type Prior = typeof never | typeof paired;
const recovery = (
  prior: Prior,
  stage: 'prepared' | 'committed' | 'sealed',
  head = 'aa',
): Record<string, unknown> => ({
  v: 1,
  kind: 'lost-device-recovery',
  prepared: { base, proofs: prior },
  successor: stage === 'prepared' ? null : recoveryStep(head),
  key: stage === 'sealed' ? { sequence: 7, ct: '66'.repeat(48) } : null,
});
/** What `installRecoveryWriting` stores in the joined marker: the outcome's own authority. */
const installed = (prior: Prior, head = 'aa') => ({
  base,
  successor: prior.successor,
  certification: prior.certification,
  continuations: [...prior.continuations, recoveryStep(head)],
});
function joined(authority: ReturnType<typeof installed>, proofs: unknown = authority) {
  custody.source = { kind: 'joined', authority, proofs, initialGeneration: 2 };
  custody.proofs = proofs;
}
const task = { step: (f: () => void) => f() } as unknown as SessionTask;
async function settled(
  slots: Partial<Record<Channel, unknown>>,
  kind: 'joined' | 'promotion' = 'joined',
  record: Partial<CustodyRecord> = {},
) {
  custody.slots = structuredClone(slots);
  const present = Object.fromEntries(Object.keys(slots).map((c) => [c, { v: 1 }]));
  const result = await retentionAttemptsSettled(task, kind, 'slot', 'code', {
    ...present,
    ...record,
  } as unknown as CustodyRecord);
  // Read only: the retained ceremony stays in its slot, byte for byte, whatever the answer.
  expect(custody.writes).toEqual([]);
  expect(custody.slots).toEqual(slots);
  return result;
}
beforeEach(() => {
  custody.writes = [];
  custody.refuse = undefined;
});

it('counts a completed direct recovery settled once its own outcome is the active installation', async () => {
  joined(installed(never));
  expect(await settled({ approval: recovery(never, 'sealed') })).toBe(true);
});

it('counts a completed paired-account recovery settled the same way', async () => {
  joined(installed(paired));
  expect(await settled({ approval: recovery(paired, 'sealed') })).toBe(true);
});

it('stays settled after the account moves on: later membership proofs are not the installation', async () => {
  const later = {
    ...installed(paired),
    continuations: [
      ...installed(paired).continuations,
      { kind: 'membership-admission', head: '05' },
      { kind: 'membership-certification', head: '06' },
    ],
  };
  joined(installed(paired), later);
  expect(await settled({ approval: recovery(paired, 'sealed') })).toBe(true);
});

it('keeps a later device approval in charge when the recovery is held beneath it', async () => {
  joined(installed(never));
  const wrapped = (done: boolean) => ({
    v: 2,
    kind: 'membership-progress',
    previous: recovery(never, 'sealed'),
    current: { done },
  });
  expect(await settled({ approval: wrapped(true) })).toBe(true);
  expect(await settled({ approval: wrapped(false) })).toBe(false);
});

it('holds at every saved step before the recovered installation, as before', async () => {
  joined(installed(never));
  expect(await settled({ approval: recovery(never, 'prepared') })).toBe(false);
  expect(await settled({ approval: recovery(never, 'committed') })).toBe(false);
  // Sealed, but this device installed another outcome: not this ceremony's installation.
  expect(await settled({ approval: recovery(never, 'sealed', 'bb') })).toBe(false);
  // No active installation at all (before install, or still `installing`): refused, not settled.
  custody.refuse = 'Installed account required';
  await expect(settled({ approval: recovery(never, 'sealed') })).rejects.toThrow(
    'Installed account required',
  );
});

it('holds, without failing, for a record the ceremony itself would refuse', async () => {
  joined(installed(never));
  expect(await settled({ approval: { ...recovery(never, 'sealed'), tampered: true } })).toBe(false);
});

it('holds for a recovery record on an original device', async () => {
  custody.source = { kind: 'original', base, proofs: null };
  custody.proofs = null;
  expect(await settled({ approval: recovery(never, 'sealed') }, 'promotion')).toBe(false);
});

it('does not lift another saved attempt: an unselected rotation still holds', async () => {
  joined(installed(never));
  expect(await settled({ approval: recovery(never, 'sealed'), rotation: { kind: 'x' } })).toBe(
    false,
  );
});

it('leaves an additional device’s own enrollment rule as it was', async () => {
  const certification = { kind: 'certification', head: '02' };
  joined({ ...installed(paired), continuations: [] }, { ...paired, certification });
  expect(await settled({ approval: { content: { certification } } })).toBe(true);
  expect(
    await settled({ approval: { content: { certification: { ...certification, head: '09' } } } }),
  ).toBe(false);
});
