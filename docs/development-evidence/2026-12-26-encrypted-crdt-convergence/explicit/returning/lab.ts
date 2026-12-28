import {
  acceptanceLink,
  headMessage,
  encodePositionResponse,
  verifyPositionResponse,
  ZERO_REFUSAL,
  type DecisionAuthority,
  type PositionSubject,
  type Bytes,
} from '../../../../../account-protocol/positionDecision';
import {
  decodeNetworkEnvelope,
  sealNetworkEnvelope,
  openNetworkEnvelope,
} from '../../../../../account-protocol/envelope';
import { hex } from '../../../../../account-protocol/recovery';
import type { Authority, Receipt } from '../replica';

// Synthetic credentials. Only the issuer has the acceptance signing key.
// An original station and a restored copy use the very same device entry.
type Device = { principal: string; device: string; credential: string; key: CryptoKeyPair };
export type Keys = {
  grant: Authority;
  devices: Map<string, Device>;
  service: CryptoKeyPair;
  authority: DecisionAuthority;
  generation: Bytes;
};
const random32 = () => crypto.getRandomValues(new Uint8Array(32));
const keyPair = async () =>
  (await crypto.subtle.generateKey('Ed25519', false, ['sign', 'verify'])) as CryptoKeyPair;

export async function setup(multi: boolean): Promise<Keys> {
  const service = await keyPair();
  const authority = {
    workspace: 'generated',
    lineage: hex(random32()),
    tip: 1,
    head: hex(random32()),
    acceptanceKey: hex(new Uint8Array(await crypto.subtle.exportKey('raw', service.publicKey))),
  };
  const devices = new Map<string, Device>();
  for (const [credential, principal] of [
    ['A', 'Alice'],
    ['B', 'Alice'],
    ['C', 'Bob'],
    ['D', 'Carol'],
  ] as const) {
    devices.set(credential, {
      credential,
      principal: multi ? principal : 'Alice',
      device: 'device-' + credential,
      key: await keyPair(),
    });
  }
  return {
    grant: {
      scope: authority.workspace,
      members: [...devices.keys()],
      grants: new Map([
        [73, 'A'],
        [74, 'B'],
        [75, 'C'],
        [76, 'A'],
        [77, 'D'],
      ]),
    },
    devices,
    service,
    authority,
    generation: random32(),
  };
}

export function route(keys: Keys, publisher: string) {
  return {
    v: 2 as const,
    workspace_id: keys.grant.scope,
    credential_id: publisher,
    epoch: 1,
    gen: 1,
  };
}
export function seal(keys: Keys, r: Receipt) {
  const device = keys.devices.get(r.publisher)!;
  return sealNetworkEnvelope(
    { ...route(keys, r.publisher), seq: r.position },
    { actor_id: device.principal, actor_kind: 'human', updates: [new Uint8Array(r.source.bytes)] },
    keys.generation,
    device.key.privateKey,
    crypto.getRandomValues(new Uint8Array(12)),
  );
}

export async function open(keys: Keys, publisher: string, envelope: Bytes) {
  const d = keys.devices.get(publisher)!;
  return openNetworkEnvelope(envelope, route(keys, publisher), d.key.publicKey, keys.generation);
}

// A blind ledger fixture. The positive experiment passes a *different*
// opaque digest from the control arm. This does not run an account service.
export async function issue(keys: Keys, subject: PositionSubject, previous: string) {
  const link = await acceptanceLink(subject, previous);
  const fields = {
    workspace: subject.workspace,
    credential: subject.credential,
    position: subject.position,
    epoch: 1,
    final: false,
    link,
  };
  const signature = hex(
    new Uint8Array(
      await crypto.subtle.sign(
        'Ed25519',
        keys.service.privateKey,
        headMessage({ ...fields, signature: '' }),
      ),
    ),
  );
  const stamp = encodePositionResponse({
    kind: 'accepted',
    head: { ...fields, signature },
    leaf: { digest: subject.digest, epoch: subject.epoch },
  });
  return { link, stamp };
}

export async function control(keys: Keys, r: Receipt) {
  const envelope = await seal(keys, r);
  const subject = {
    workspace: keys.grant.scope,
    credential: r.publisher,
    position: 1,
    epoch: 1,
    digest: hex(decodeNetworkEnvelope(envelope).digest),
  };
  const { stamp } = await issue(keys, subject, ZERO_REFUSAL);
  const verified = await verifyPositionResponse(
    stamp,
    { ...subject, previous: ZERO_REFUSAL, parent: ZERO_REFUSAL },
    keys.authority,
  );
  if (verified.kind !== 'accepted') throw Error('control receipt');
  return open(keys, r.publisher, envelope);
}
