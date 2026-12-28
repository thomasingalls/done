import { createHash } from 'node:crypto';
import { isDeepStrictEqual as same } from 'node:util';
import {
  acceptanceLink,
  verifyPositionResponse,
  ZERO_REFUSAL,
  type DecisionAuthority,
  type PositionSubject,
  type Bytes,
} from '../../../../../account-protocol/positionDecision';
import { decodeNetworkEnvelope } from '../../../../../account-protocol/envelope';
import { hex } from '../../../../../account-protocol/recovery';
import { cut, type Cut } from '../retention';
import type { Authority, Receipt } from '../replica';
import { seal, issue, open, type Keys } from './lab';

// The hypothetical private opening reveals one compact identity and its run.
// Only a blinded digest goes to the generated issuer. It is intentionally
// different from the current product's ciphertext digest.
type Entry = NonNullable<ReturnType<Cut['streams']['get']>>['entries'][number];
export type Witness = {
  publisher: string;
  position: number;
  entry: Entry;
  cipher: string;
  salt: string;
  previous: string;
  stamp: Bytes;
};
type Logged = { witness: Witness; envelope: Bytes; origin: Bytes };
// A publisher signs the experimental commitment separately from the real
// envelope. This signature is checked at first admission, before forgetting.
function originMessage(s: PositionSubject) {
  return new TextEncoder().encode('generated-origin-v1/' + s.digest);
}
export type Anchor = {
  authority: DecisionAuthority;
  grant: Authority;
  checkpoint: Cut;
  tips: Map<string, string>;
};
export type Method = 'single-history' | 'anchored';

function digest(authority: DecisionAuthority, w: Omit<Witness, 'stamp'>) {
  const { span, label } = w.entry;
  const fixed = (s: string) => typeof s === 'string' && /^[a-f0-9]{64}$/.test(s);
  if (!fixed(w.cipher) || !fixed(label) || !fixed(w.salt) || !fixed(w.previous))
    throw Error('bad opening');
  if (
    span !== null &&
    (!Number.isSafeInteger(span.writer) ||
      span.writer < 0 ||
      !Number.isSafeInteger(span.start) ||
      span.start < 0 ||
      !Number.isSafeInteger(span.length) ||
      span.length < 1 ||
      !Number.isSafeInteger(span.start + span.length))
  )
    throw Error('bad range');
  return createHash('sha256')
    .update(
      JSON.stringify([
        'experiment-only',
        authority.workspace,
        authority.lineage,
        w.publisher,
        w.position,
        w.cipher,
        w.salt,
        label,
        span === null ? null : [span.writer, span.start, span.length],
      ]),
    )
    .digest('hex');
}
function subject(authority: DecisionAuthority, w: Omit<Witness, 'stamp'>): PositionSubject {
  return {
    workspace: authority.workspace,
    credential: w.publisher,
    position: w.position,
    epoch: 1,
    digest: digest(authority, w),
  };
}

// The receipt alone establishes an authenticated link, not its membership
// of the reader's history. A witness-supplied predecessor is a claim only.
async function signedLink(authority: DecisionAuthority, w: Witness) {
  if (w.position === 1 && w.previous !== ZERO_REFUSAL) throw Error('origin link');
  const decision = await verifyPositionResponse(
    w.stamp,
    { ...subject(authority, w), previous: w.previous, parent: ZERO_REFUSAL },
    authority,
  );
  if (decision.kind !== 'accepted' || decision.head.final) throw Error('invalid receipt');
  return decision.head.link;
}

// Reconstruction is local to one query. No mutation of the checked cut or
// reliance on the presenter's other rows. A failed proof contributes nothing.
export async function recover(
  input: Anchor,
  proof: Witness,
  method: Method,
  following: readonly string[] = [],
) {
  const { authority, checkpoint, grant, tips } = structuredClone(input);
  const w = structuredClone(proof),
    tail = [...following];
  const end = checkpoint.through.get(w.publisher);
  if (end === undefined || w.position > end || !Number.isSafeInteger(w.position) || w.position < 1)
    return 'outside-cut';
  try {
    let link = await signedLink(authority, w);
    if (w.entry.span && grant.grants.get(w.entry.span.writer) !== w.publisher) return 'invalid';
    if (method !== 'single-history' || w.position === end) {
      if (tail.length !== end - w.position) return 'needs-extension';
      for (const [i, d] of tail.entries()) {
        link = await acceptanceLink(
          {
            workspace: authority.workspace,
            credential: w.publisher,
            position: w.position + 1 + i,
            epoch: 1,
            digest: d,
          },
          link,
        );
      }
      if (link !== tips.get(w.publisher)) return 'unlinked';
    }
    const stream = checkpoint.streams.get(w.publisher)!;
    stream.entries.push(w.entry);
    return checkpoint;
  } catch {
    return 'invalid';
  }
}

// Fixture construction only. Inputs below include the full replay and private
// keys. They are never passed to recover. Each call issues only new positions.
export async function append(keys: Keys, old: Logged[], rows: Receipt[], claims: Entry[]) {
  if (rows.length !== claims.length) throw Error('fixture length');
  const log = [...old];
  for (const [i, r] of rows.entries()) {
    const prior = [...log].reverse().find((e) => e.witness.publisher === r.publisher);
    const previous = prior ? await signedLink(keys.authority, prior.witness) : ZERO_REFUSAL;
    const envelope = await seal(keys, r);
    const opening = {
      publisher: r.publisher,
      position: r.position,
      entry: structuredClone(claims[i]!),
      cipher: hex(decodeNetworkEnvelope(envelope).digest),
      salt: hex(crypto.getRandomValues(new Uint8Array(32))),
      previous,
    };
    const binding = subject(keys.authority, opening);
    const origin = new Uint8Array(
      await crypto.subtle.sign(
        'Ed25519',
        keys.devices.get(r.publisher)!.key.privateKey,
        originMessage(binding),
      ),
    );
    const { stamp } = await issue(keys, binding, previous);
    log.push({ envelope, origin, witness: { ...opening, stamp } });
  }
  return log;
}

export function claims(keys: Keys, rows: Receipt[]) {
  const full = cut(keys.grant, rows, Infinity);
  return rows.map((r) => full.streams.get(r.publisher)!.entries[r.position - 1]!);
}

// Trust boundary. Independently replay the originals and verify each binding
// against the encrypted update before retiring any label. A service signature
// cannot turn a false opening into an admitted fact.
export async function certify(keys: Keys, rows: Receipt[], log: Logged[]): Promise<Anchor> {
  if (log.length !== rows.length) throw Error('missing row');
  const checked = claims(keys, rows);
  const tips = new Map<string, string>();
  const checkpoint = cut(keys.grant, rows, 0);
  const seen = new Map<string, number>();
  for (const [i, r] of rows.entries()) {
    const { witness: w, envelope, origin } = log[i]!;
    if (
      w.publisher !== r.publisher ||
      w.position !== r.position ||
      w.position !== (seen.get(w.publisher) ?? 0) + 1 ||
      w.previous !== (tips.get(w.publisher) ?? ZERO_REFUSAL)
    )
      throw Error('discontinuous');
    if (
      !(await crypto.subtle.verify(
        'Ed25519',
        keys.devices.get(r.publisher)!.key.publicKey,
        origin,
        originMessage(subject(keys.authority, w)),
      ))
    )
      throw Error('origin signature');
    const body = await open(keys, r.publisher, envelope);
    const parsed = decodeNetworkEnvelope(envelope);
    if (
      parsed.seq !== r.position ||
      hex(parsed.digest) !== w.cipher ||
      body.actor_id !== keys.devices.get(w.publisher)!.principal ||
      body.actor_kind !== 'human' ||
      !same(body.updates, [r.source.bytes]) ||
      !same(checked[i], w.entry)
    )
      throw Error('unjustified opening');
    tips.set(w.publisher, await signedLink(keys.authority, w));
    seen.set(w.publisher, w.position);
  }
  return structuredClone({ authority: keys.authority, grant: keys.grant, checkpoint, tips });
}

// The helper can supply only opaque later subjects. It cannot change the
// reader's independently held tip. Fixed epoch in these generated histories.
export function extension(issuer: DecisionAuthority, log: Logged[], after: Witness) {
  return log
    .filter((e) => e.witness.publisher === after.publisher && e.witness.position > after.position)
    .map((e) => digest(issuer, e.witness));
}
