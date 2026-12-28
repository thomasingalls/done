import { createHash } from 'node:crypto';
import { isDeepStrictEqual as same } from 'node:util';
import {
  decodeNetworkEnvelope,
  sealNetworkEnvelope,
  openNetworkEnvelope,
} from '../../../../../account-protocol/envelope';
import { Y } from '../../../../../src/crdt/yjs';
import { world, encode, type Proposal, type ReaderKeys } from '../multiplayer/exchange';
import { observation } from '../multiplayer/stream';
import { packet, probe, cut } from '../retention';
import type { Original } from '../original';
import type { Authority } from '../replica';

type Sender = ReturnType<Awaited<ReturnType<typeof world>>['sender']>;
export const zero = '00'.repeat(32);
export const hash = (x: unknown) => createHash('sha256').update(JSON.stringify(x)).digest('hex');
export type Fact = { id: string; publisher: string; position: number; prior: string; op: Proposal };
export function fact(op: Proposal, position: number, prior = zero, lineage = 'generated'): Fact {
  const id = hash(['mailbox-v1', lineage, op.publisher, position, prior, observation(op).label]);
  return structuredClone({ id, publisher: op.publisher, position, prior, op });
}
export function event(o: Original, parent?: Fact) {
  return fact(packet(o), (parent?.position ?? 0) + 1, parent?.id);
}

// The mailbox only stores and returns bytes. Every piece of routing used for
// adjudication is authenticated independently of the mailbox. The recipient independently selects the allowed key era.
export async function publish(sender: Sender, source: Original, position = 1, prior = zero) {
  const p = packet(source);
  const wire = await sealNetworkEnvelope(
    {
      v: 2,
      workspace_id: sender.scope,
      credential_id: sender.id,
      epoch: sender.epoch,
      gen: 1,
      seq: position,
    },
    {
      actor_id: sender.principal,
      actor_kind: 'human',
      updates: [encode(p, sender.lineage), new TextEncoder().encode(prior)],
    },
    sender.key,
    sender.sign,
    crypto.getRandomValues(new Uint8Array(12)),
  );
  return { wire, id: fact(p, position, prior, sender.lineage).id };
}
export async function open(
  wire: Uint8Array<ArrayBuffer>,
  keys: Pick<ReaderKeys, 'lineage' | 'book' | 'grant' | 'keys'>,
  era = 1,
) {
  const owned = wire.slice();
  const { credential_id: id, seq } = decodeNetworkEnvelope(owned);
  const device = keys.book.get(id);
  if (!device) throw Error('unknown');
  const key = keys.keys.get(era);
  if (!key) throw Error('missing key');
  const body = await openNetworkEnvelope(
    owned,
    { v: 2, workspace_id: keys.grant.scope, credential_id: id, epoch: era, gen: 1 },
    device.publicKey,
    key,
  );
  if (
    body.actor_id !== device.principal ||
    body.actor_kind !== 'human' ||
    body.updates.length !== 2
  )
    throw Error('principal');
  const decode = new TextDecoder('utf-8', { fatal: true });
  const prior = decode.decode(body.updates[1]);
  const [, chain, scope, publisher, occurrence, text, list] = JSON.parse(
    decode.decode(body.updates[0]),
  );
  if (
    chain !== keys.lineage ||
    scope !== keys.grant.scope ||
    publisher !== id ||
    typeof occurrence !== 'string' ||
    !occurrence ||
    !Array.isArray(list) ||
    !/^[a-f0-9]{64}$/.test(prior) ||
    (seq === 1) !== (prior === zero)
  )
    throw Error('binding');
  const links = list.map(([slot, role, label, offset]) => {
    if (
      typeof slot !== 'string' ||
      typeof role !== 'string' ||
      typeof label !== 'string' ||
      !/^[a-f0-9]{64}$/.test(label) ||
      !Number.isSafeInteger(offset) ||
      offset < 0
    )
      throw Error('link');
    return { slot, role, label, offset };
  });
  const p = {
    scope,
    publisher,
    occurrence,
    links,
    bytes: new Uint8Array(Buffer.from(text, 'base64')),
  };
  if (!same(encode(p, chain), body.updates[0])) throw Error('encoding');
  return fact(p, seq, prior, chain);
}
export type Rule = 'hold' | 'first' | 'rank';
export type Options = {
  rule?: Rule;
  allow?: (f: Fact) => boolean;
  choose?: (candidates: Fact[]) => Fact | undefined;
};
export function value(bytes: Uint8Array) {
  const d = new Y.Doc({ gc: false });
  try {
    Y.applyUpdate(d, bytes);
    return d.getText('body').toString();
  } finally {
    d.destroy();
  }
}
// Rebuild shared state from immutable evidence. Never erase private work.
// Facts are already authenticated. This does not give irrevocable finality.
export function project(grant: Authority, facts: Fact[], opts: Options = {}) {
  const state = cut(grant, [], 0);
  const unique = new Map(facts.map((f) => [f.id, f]));
  const tips = new Map<string, string>(),
    status = new Map<string, string>();
  const forks = new Set<string>();
  const admitted: Fact[] = [];
  let progress;
  do {
    progress = false;
    for (const id of [...grant.members].sort()) {
      const pos = state.through.get(id)! + 1;
      const all = [...unique.values()].filter((f) => f.publisher === id && f.position === pos);
      const options = all.filter(
        (f) => f.prior === (tips.get(id) ?? zero) && (opts.allow?.(f) ?? true),
      );
      if (!options.length) continue;
      if (options.length > 1) forks.add(id);
      const f =
        options.length === 1
          ? options[0]
          : opts.choose
            ? opts.choose(options)
            : opts.rule === 'rank'
              ? options.sort((a, b) => (a.id < b.id ? -1 : 1))[0]
              : opts.rule === 'first'
                ? options[0]
                : undefined;
      if (!f) {
        for (const contender of options) status.set(contender.id, 'fork');
        continue;
      }
      if (!options.includes(f)) throw Error('invented choice');
      try {
        const v = probe(grant, state, id, pos, f.op);
        if (typeof v === 'string' && v !== 'repeat') {
          status.set(f.id, v);
          continue;
        }
        if (v !== 'repeat') {
          const entry = observation(f.op);
          state.streams.get(id)!.entries.push(entry);
          state.bytes = v;
        }
        status.set(f.id, v === 'repeat' ? 'repeat' : 'applied');
        admitted.push(f);
        tips.set(id, f.id);
        state.through.set(id, pos);
        progress = true;
      } catch {
        status.set(f.id, 'invalid');
      }
    }
  } while (progress);
  for (const f of unique.values()) if (!status.has(f.id)) status.set(f.id, 'blocked');
  return { state, admitted, tips, status, forks, text: value(state.bytes) };
}
export function* orders<T>(xs: T[]): Generator<T[]> {
  if (!xs.length) yield [];
  for (const [i, x] of xs.entries())
    for (const rest of orders(xs.filter((_, j) => i !== j))) yield [x, ...rest];
}
