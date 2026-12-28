import { createHash } from 'node:crypto';
import { isDeepStrictEqual as same } from 'node:util';
import { Reader, type State } from './stream';
import { verify, type Message, type ReaderKeys } from './exchange';
import type { Cut } from '../retention';

export type Ledger = { state: State; links: Map<string, string[]> };
type Entry = NonNullable<ReturnType<Cut['streams']['get']>>['entries'][number];
export type Page = { entries: Entry[]; links: string[] };
export function pack(v: unknown) {
  return new TextEncoder().encode(JSON.stringify(v));
}
export function digest(data: Uint8Array) {
  return createHash('sha256').update(data).digest('hex');
}

// Replay on the verifying device. A known target head per nonempty stream
// comes from outside the offered archive. Require a clean, exact prefix.
export async function replay(keys: ReaderKeys, messages: Message[], tips: Map<string, string>) {
  const reader = new Reader(keys);
  const links = new Map(keys.grant.members.map((id) => [id, [] as string[]]));
  for (const message of messages) {
    const receipt = await verify(keys, message);
    const answer = await reader.receive(message);
    if (answer === 'fork' || answer === 'unverified') throw Error('unclean');
    const history = links.get(receipt.id)!;
    if (receipt.pos > messages.length) throw Error('gap');
    history[receipt.pos - 1] = receipt.link;
  }
  const state = reader.state();
  if (!same(state.heads, tips)) throw Error('wrong prefix');
  for (const [id, l] of links) {
    if (
      reader.why(id) ||
      l.length !== state.checkpoint.through.get(id) ||
      Array.from(l).some((v) => !v)
    )
      throw Error('unclean');
  }
  return { state, links };
}

function page(checked: Ledger, id: string): Page {
  const stream = checked.state.checkpoint.streams.get(id)!;
  const links = checked.links.get(id);
  if (stream.forgotDelete || !links || links.length !== checked.state.checkpoint.through.get(id))
    throw Error('already incomplete');
  return { entries: stream.entries, links };
}
function ordered<T>(items: Map<string, T>) {
  return [...items].sort(([a], [b]) => (a < b ? -1 : a > b ? 1 : 0));
}

// Tiny deterministic test representation. Authorities and the local
// journal are never loaded from another participant's package.
export function manifest(keys: ReaderKeys, l: Ledger) {
  const c = l.state.checkpoint;
  return pack([
    'generated-checkpoint',
    keys.grant.scope,
    keys.lineage,
    [...keys.history].sort(([a], [b]) => a - b).map(([i, h]) => [i, h.head, h.acceptanceKey]),
    [...keys.grant.grants].sort(([a], [b]) => a - b),
    ordered(keys.book).map(([id, v]) => [id, v.principal]),
    keys.boundary ? [ordered(keys.boundary.through), [...keys.boundary.editors].sort()] : null,
    Buffer.from(c.bytes).toString('base64'),
    ordered(c.through),
    ordered(l.state.heads),
    ordered(c.streams).map(([id]) => [id, page(l, id)]),
  ]);
}

// A producer signature identifies the producer. Only a separate local
// reconstruction can establish this verifier's expected commitment.
export async function checkOffer(
  keys: ReaderKeys,
  input: { id: string; data: Uint8Array<ArrayBuffer>; signature: Uint8Array<ArrayBuffer> },
  independent?: Ledger,
) {
  const { id, data, signature } = structuredClone(input);
  const signer = keys.book.get(id);
  if (!signer || !(await crypto.subtle.verify('Ed25519', signer.publicKey, signature, data)))
    return 'bad signature';
  if (!independent) return 'needs independent history';
  return same(manifest(keys, independent), data) ? 'matches' : 'differs';
}

// Whole publisher pages deliberately make completeness checkable including
// the set of old delete-only occurrences and the old signed-position links.
export function detach(keys: ReaderKeys, l: Ledger) {
  const empty = structuredClone(l.state);
  const pages = new Map<string, Uint8Array>();
  const roots = new Map<string, string>();
  for (const [id, stream] of empty.checkpoint.streams) {
    const { entries, links } = page(l, id);
    const bytes = pack([
      keys.grant.scope,
      keys.lineage,
      id,
      empty.checkpoint.through.get(id),
      empty.heads.get(id) ?? null,
      entries,
      links,
    ]);
    if (links.length) {
      roots.set(id, digest(bytes));
      pages.set(id, bytes);
    }
    stream.forgotDelete = entries.some((e) => e.span === null);
    stream.entries = [];
  }
  return { retained: { empty, roots }, pages };
}

export function hydrate(
  retained: ReturnType<typeof detach>['retained'],
  supplied: Map<string, Uint8Array>,
) {
  const state = structuredClone(retained.empty);
  const links = new Map<string, string[]>();
  for (const [id, n] of state.checkpoint.through) if (n === 0) links.set(id, []);
  for (const [id, body] of supplied) {
    const bytes = body.slice();
    if (retained.roots.get(id) !== digest(bytes)) throw Error('page mismatch');
    const decoded = JSON.parse(new TextDecoder().decode(bytes));
    state.checkpoint.streams.set(id, { entries: decoded[5], forgotDelete: false });
    links.set(id, decoded[6]);
  }
  return { state, links };
}

// Return a result only when authenticated older link evidence is available.
export async function oldReceipt(keys: ReaderKeys, l: Ledger, msg: Message) {
  const { id, pos, link } = await verify(keys, msg);
  const stored = l.links.get(id)?.[pos - 1];
  if (!stored) return 'unknown';
  return stored === link ? 'duplicate' : 'fork';
}
