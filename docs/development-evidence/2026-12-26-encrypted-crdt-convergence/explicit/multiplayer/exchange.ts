// Private generated transport. A production v2 update slot is used only as a
// carrier for experimental bytes. No such input is sent to a product reader.
import { isDeepStrictEqual as same } from 'node:util';
import {
  openNetworkEnvelope,
  sealNetworkEnvelope,
  decodeNetworkEnvelope,
  verifyNetworkEnvelope,
} from '../../../../../account-protocol/envelope';
import {
  acceptanceLink,
  headMessage,
  encodePositionResponse,
  verifyPositionResponse,
  ZERO_REFUSAL,
  type Bytes,
  type DecisionAuthority,
} from '../../../../../account-protocol/positionDecision';
import { hex } from '../../../../../account-protocol/recovery';
import { setup } from '../returning/lab';
import { packet } from '../retention';
import type { Authority } from '../replica';
import { permitted, change, type Boundary } from './permission';

export type Proposal = ReturnType<typeof packet>;
export type Message = { wire: Bytes; stamp: Bytes; previous: string };
type Identity = { principal: string; publicKey: CryptoKey };
type Sender = {
  id: string;
  principal: string;
  sign: CryptoKey;
  key: Bytes;
  epoch: number;
  scope: string;
  lineage: string;
};
export type ReaderKeys = {
  grant: Authority;
  book: Map<string, Identity>;
  keys: Map<number, Bytes>;
  lineage: string;
  history: Map<number, DecisionAuthority>;
  boundary: Boundary | undefined;
};

export async function world(multi = true, rotate = false) {
  const initial = await setup(multi);
  const next = crypto.getRandomValues(new Uint8Array(32));
  if (rotate) {
    initial.grant.members.push('E');
    initial.grant.grants.set(78, 'E');
    initial.devices.set('E', {
      device: 'replacement',
      credential: 'E',
      principal: multi ? 'Bob' : 'Alice',
      key: (await crypto.subtle.generateKey('Ed25519', false, ['sign', 'verify'])) as CryptoKeyPair,
    });
  }
  const book = new Map<string, Identity>();
  for (const [id, d] of initial.devices)
    book.set(id, { principal: d.principal, publicKey: d.key.publicKey });
  const receiver: ReaderKeys = {
    grant: initial.grant,
    book,
    lineage: initial.authority.lineage,
    history: new Map([[1, initial.authority]]),
    keys: new Map([[1, initial.generation]]),
    boundary: rotate ? change() : undefined,
  };
  if (rotate) {
    receiver.keys.set(2, next);
    receiver.history.set(2, {
      ...initial.authority,
      tip: 2,
      head: hex(crypto.getRandomValues(new Uint8Array(32))),
    });
  }
  // Test controller can deliberately supply the stale signer and a read-only
  // member can know the current content key. Never give these to the reader.
  function sender(id: string, epoch = 1): Sender {
    if (epoch === 2 && (!rotate || id === 'C')) throw Error('withdrawn');
    const d = initial.devices.get(id)!;
    return {
      id,
      principal: d.principal,
      sign: d.key.privateKey,
      key: receiver.keys.get(epoch)!.slice(),
      epoch,
      scope: initial.grant.scope,
      lineage: initial.authority.lineage,
    };
  }
  return {
    sender,
    reader: () => structuredClone(receiver),
    issuer: { sign: initial.service.privateKey, scope: initial.grant.scope, book },
  };
}

export function encode(p: Proposal, lineage: string) {
  return new TextEncoder().encode(
    JSON.stringify([
      'experiment',
      lineage,
      p.scope,
      p.publisher,
      p.occurrence,
      Buffer.from(p.bytes).toString('base64'),
      p.links.map((e) => [e.slot, e.role, e.label, e.offset]),
    ]),
  );
}
function decode(bytes: Bytes, context: ReaderKeys, id: string): Proposal {
  const parsed: unknown = JSON.parse(new TextDecoder('utf-8', { fatal: true }).decode(bytes));
  if (!Array.isArray(parsed) || parsed.length !== 7) throw Error('fields');
  const [v, lineage, scope, publisher, occurrence, text, list] = parsed;
  if (
    v !== 'experiment' ||
    lineage !== context.lineage ||
    scope !== context.grant.scope ||
    publisher !== id ||
    typeof occurrence !== 'string' ||
    !occurrence.length ||
    typeof text !== 'string' ||
    !Array.isArray(list)
  )
    throw Error('binding');
  const links = list.map((e) => {
    if (!Array.isArray(e) || e.length !== 4) throw Error('reference');
    const [slot, role, label, offset] = e;
    if (
      typeof slot !== 'string' ||
      typeof role !== 'string' ||
      typeof label !== 'string' ||
      !/^[0-9a-f]{64}$/.test(label) ||
      !Number.isSafeInteger(offset) ||
      offset < 0
    )
      throw Error('reference');
    return { slot, role, label, offset };
  });
  const p = {
    scope,
    publisher,
    occurrence,
    links,
    bytes: new Uint8Array(Buffer.from(text, 'base64')),
  };
  if (!same(encode(p, lineage), bytes)) throw Error('noncanonical');
  return p;
}

export function seal(sender: Sender, position: number, p: Proposal) {
  return sealNetworkEnvelope(
    {
      v: 2,
      workspace_id: sender.scope,
      credential_id: sender.id,
      epoch: sender.epoch,
      gen: sender.epoch,
      seq: position,
    },
    { actor_id: sender.principal, actor_kind: 'human', updates: [encode(p, sender.lineage)] },
    sender.key,
    sender.sign,
    crypto.getRandomValues(new Uint8Array(12)),
  );
}
const route = (scope: string, id: string, epoch: number) => ({
  v: 2 as const,
  workspace_id: scope,
  credential_id: id,
  epoch,
  gen: epoch,
});
function subject(e: ReturnType<typeof decodeNetworkEnvelope>) {
  return {
    workspace: e.workspace_id,
    credential: e.credential_id,
    epoch: e.epoch,
    position: e.seq,
    digest: hex(e.digest),
  };
}

// Opaque receipt oracle. Intentionally permits equivocation and stale positions
// for negative cases. It gets neither a generation key nor a creation graph.
export async function issue(
  issuer: Awaited<ReturnType<typeof world>>['issuer'],
  payload: Bytes,
  previous = ZERO_REFUSAL,
) {
  const wire = payload.slice();
  const header = decodeNetworkEnvelope(wire);
  const id = header.credential_id;
  const e = await verifyNetworkEnvelope(
    wire,
    route(issuer.scope, id, header.epoch),
    issuer.book.get(id)!.publicKey,
  );
  const sub = subject(e);
  const link = await acceptanceLink(sub, previous);
  const h = {
    workspace: sub.workspace,
    credential: id,
    position: sub.position,
    epoch: sub.epoch,
    link,
    final: false,
    signature: '',
  };
  h.signature = hex(
    new Uint8Array(await crypto.subtle.sign('Ed25519', issuer.sign, headMessage(h))),
  );
  const stamp = encodePositionResponse({
    kind: 'accepted',
    head: h,
    leaf: { epoch: h.epoch, digest: sub.digest },
  });
  return { message: { wire, stamp, previous }, link };
}

// Verify receipt separately from editing permission and plaintext. Even
// service-accepted malformed writing must leave its position unadvanced.
export async function verify(keys: ReaderKeys, input: Message) {
  const { wire, stamp, previous } = structuredClone(input);
  const header = decodeNetworkEnvelope(wire);
  const { credential_id: id, seq: pos, epoch } = header;
  const signer = keys.book.get(id);
  const history = keys.history.get(epoch);
  if (!history || history.lineage !== keys.lineage || !signer || epoch !== header.gen)
    throw Error('unknown');
  if (!keys.keys.has(epoch)) throw Error('missing generation');
  const who = route(keys.grant.scope, id, epoch);
  const e = await verifyNetworkEnvelope(wire, who, signer.publicKey);
  const reply = await verifyPositionResponse(
    stamp,
    { ...subject(e), previous, parent: ZERO_REFUSAL },
    history,
  );
  if (reply.kind !== 'accepted' || reply.head.final) throw Error('receipt');
  const receipt = { id, pos, previous, link: reply.head.link };
  if (!permitted(keys.boundary, id, pos, epoch))
    return { ...receipt, entry: 'permission' as const };
  const body = await openNetworkEnvelope(wire, who, signer.publicKey, keys.keys.get(epoch)!);
  try {
    if (
      body.actor_kind !== 'human' ||
      body.actor_id !== signer.principal ||
      body.updates.length !== 1
    )
      throw Error('actor');
    return { ...receipt, entry: decode(body.updates[0]!, keys, id) };
  } catch {
    return { ...receipt, entry: 'unreadable' as const };
  }
}
