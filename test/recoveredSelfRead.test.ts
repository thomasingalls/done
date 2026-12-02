// @vitest-environment node
import { expect, it } from 'vitest';
import { createHash, sign, type KeyObject } from 'node:crypto';
import {
  extendMembershipHistory,
  historyGeneration,
  historyMembership,
  historyPublisher,
  historyRecoveryCheckpointDigest,
  verifyEarlyHistory,
  type AdmissionHistory,
} from '../account-protocol/admissionHistory';
import { membershipState } from '../account-protocol/membership';
import {
  encodeInboundRequest,
  encodeInboundPage,
  inboundRequestMessage,
  inboundPageMessage,
} from '../account-protocol/inboundTransport';
import {
  verifyInboundPage,
  verifySelfReconciliationPage,
  type InboundContext,
} from '../src/crdt/accountInbound';
// @ts-expect-error Shared signed protocol fixtures.
import { fixture, transitionFixture } from './account-recovery/transition-fixtures.mjs';

const zero = '00'.repeat(32);
const lifetime = { assertCurrent() {}, now: () => 1000 };
async function setup() {
  const f = fixture();
  const first = await verifyEarlyHistory(f.f.base);
  const r = transitionFixture(historyMembership(first), f);
  const pending = extendMembershipHistory(r.proof, first);
  // Captured before the first await; mutable caller input must never supply the retained digest.
  const id: string = r.proof.epoch.intent.checkpointDigest;
  r.proof.epoch.intent.checkpointDigest = zero;
  const recovered = await pending;
  const self = historyPublisher(recovered, r.intent.bootstrap.newCredentialId);
  const context = (h: AdmissionHistory): InboundContext => ({
    authority: h.current,
    history: h,
    generation: historyGeneration(h),
    baseline: { kind: 'content-checkpoint', id },
    service: { id: f.f.pin.serviceId, origin: f.f.pin.origin },
    reader: { id: h.credential, publicKey: h.signingKey, active: true },
    publisher: {
      id: h.credential,
      publicKey: h.signingKey,
      principal: h.principal,
      system: true,
      active: true,
    },
    creatingCredential: h.credential,
    generationKey: new Uint8Array(32),
    prefix: { position: 0, link: zero, observedThrough: 0 },
  });
  function empty(c: InboundContext, readerKey: KeyObject) {
    const a = c.authority;
    const request = {
      serviceId: c.service.id,
      origin: c.service.origin,
      workspace: a.workspace,
      reader: c.reader.id,
      publisher: c.publisher.id,
      lineage: a.lineage,
      head: a.head,
      epoch: a.tip,
      after: 0,
      limit: 1,
      nonce: zero,
      expires: 2000,
      signature: '',
    };
    request.signature = sign(null, inboundRequestMessage(request), readerKey).toString('hex');
    const bytes = encodeInboundRequest(request);
    const page = {
      request: createHash('sha256').update(bytes).digest('hex'),
      through: 0,
      next: 0,
      entries: [],
      signature: '',
    };
    page.signature = sign(null, inboundPageMessage(page), r.keys.acceptance).toString('hex');
    return [bytes, encodeInboundPage(page)] as const;
  }
  return { f, r, first, recovered, self, context, empty };
}

it('accepts the exact historical recovery for a signed self-check, including after a later admission', async () => {
  const { f, r, recovered, self, context, empty } = await setup();
  const c = context(self),
    wire = empty(c, r.candidate);
  const later = await extendMembershipHistory(
    f.admit(membershipState(historyMembership(recovered))),
    recovered,
  );
  for (const h of [self, historyPublisher(later, self.credential)]) {
    const historical = { ...c, history: h };
    expect(historyRecoveryCheckpointDigest(h, 2)).toBe(c.baseline.id);
    await expect(verifySelfReconciliationPage(historical, ...wire, lifetime)).resolves.toEqual({
      kind: 'empty',
      position: 0,
      through: 0,
    });
    // An ordinary live receive could persist a receipt the previous reader cannot open.
    await expect(verifyInboundPage(historical, ...wire, lifetime)).rejects.toMatchObject({
      reason: 'unsupported',
    });
  }
  const bad = JSON.parse(new TextDecoder().decode(wire[1]));
  bad[6] = '00'.repeat(64);
  await expect(
    verifySelfReconciliationPage(
      c,
      wire[0],
      new TextEncoder().encode(JSON.stringify(bad)),
      lifetime,
    ),
  ).rejects.toMatchObject({ reason: 'unverified' });
  await expect(
    verifySelfReconciliationPage(c, ...wire, { ...lifetime, now: () => 2000 }),
  ).rejects.toMatchObject({ reason: 'expired' });
});

it('keeps ordinary admission, another digest, the wrong reader, publisher and authority head ineligible', async () => {
  const { f, r, recovered, self, first, context, empty } = await setup();
  const c = context(self);
  const ordinary = context(await verifyEarlyHistory(f.f.base, f.f.successor));
  // The original reader is authorized to read at the ordinary pending-admission head.
  await expect(
    verifySelfReconciliationPage(ordinary, ...empty(ordinary, f.keys.existing), lifetime),
  ).rejects.toMatchObject({ reason: 'unsupported' });
  const oldPublisher = historyPublisher(recovered, first.credential);
  for (const [invalid, key] of [
    [{ ...c, baseline: { ...c.baseline, id: zero } }, r.candidate],
    [{ ...c, reader: context(first).reader }, f.keys.existing],
    [
      {
        ...c,
        history: oldPublisher,
        publisher: context(first).publisher,
        creatingCredential: oldPublisher.credential,
      },
      r.candidate,
    ],
  ] as const) {
    await expect(
      verifySelfReconciliationPage(invalid, ...empty(invalid, key), lifetime),
    ).rejects.toMatchObject({ reason: 'unsupported' });
  }
  const wrongHead = { ...c, authority: { ...c.authority, head: ordinary.authority.head } };
  await expect(
    verifySelfReconciliationPage(wrongHead, ...empty(wrongHead, r.candidate), lifetime),
  ).rejects.toThrow('Authority is outside verified admission history');
  const oldSelf = {
    ...c,
    history: oldPublisher,
    reader: context(first).reader,
    publisher: context(first).publisher,
    creatingCredential: first.credential,
  };
  await expect(
    verifySelfReconciliationPage(oldSelf, ...empty(oldSelf, f.keys.existing), lifetime),
  ).rejects.toMatchObject({ reason: 'authority' });
});
