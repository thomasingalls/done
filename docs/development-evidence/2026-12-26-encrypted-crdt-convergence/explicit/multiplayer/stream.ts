import { createHash } from 'node:crypto';
import { ZERO_REFUSAL } from '../../../../../account-protocol/positionDecision';
import { cut, probe, type Cut } from '../retention';
import { inspect } from '../original';
import { verify, type Proposal, type Message, type ReaderKeys } from './exchange';

// Reconstruct the experimental equality term from the receiver's own
// plaintext. No call to the original-author packet builder or the full oracle.
export function observation(p: Proposal) {
  const source = [
    p.scope,
    p.publisher,
    p.occurrence,
    Buffer.from(p.bytes).toString('base64'),
    p.links.map((e) => [e.slot, e.role, e.label, e.offset]),
  ];
  const label = createHash('sha256').update(JSON.stringify(source)).digest('hex');
  const { made } = inspect(p.bytes);
  let span: { writer: number; start: number; length: number } | null = null;
  for (const [name, writer] of made) {
    const clock = Number(name.split(':')[1]);
    span ??= { writer, start: clock, length: 0 };
    if (span.writer !== writer || span.start + span.length !== clock) throw Error('not one run');
    span.length++;
  }
  return { label, span };
}
type Authenticated = Awaited<ReturnType<typeof verify>>;
export type State = { checkpoint: Cut; heads: Map<string, string> };

// Serial reader. The only persisted prefix in the model is the admitted one.
// Buffer authenticated but unsettled rows by publisher and retry on new input.
export class Reader {
  #keys: ReaderKeys;
  #state: State;
  #inbox = new Map<string, Map<number, Authenticated>>();
  #history = new Map<string, Map<number, string>>();
  #fork = false;
  #why = new Map<string, string>();
  constructor(keys: ReaderKeys, independent?: State) {
    this.#keys = structuredClone(keys);
    this.#state = independent
      ? structuredClone(independent)
      : { checkpoint: cut(keys.grant, [], 0), heads: new Map() };
    for (const id of keys.grant.members) {
      this.#inbox.set(id, new Map());
      this.#history.set(id, new Map());
    }
  }
  state() {
    return structuredClone(this.#state);
  }
  why(id: string) {
    return this.#fork ? 'fork' : this.#why.get(id);
  }
  async receive(input: Message) {
    if (this.#fork) return 'fork';
    let data: Authenticated;
    try {
      data = await verify(this.#keys, input);
    } catch {
      return 'unverified';
    }
    const { id, pos, link } = data;
    const history = this.#history.get(id)!;
    const prior = history.get(pos);
    const count = this.#state.checkpoint.through.get(id)!;
    if (prior !== undefined || pos === count) {
      if ((prior ?? this.#state.heads.get(id)) !== link) {
        this.#fork = true;
        return 'fork';
      }
      return 'duplicate';
    }
    if (pos < count) return 'retired-unknown';
    history.set(pos, link);
    this.#inbox.get(id)!.set(pos, data);
    this.drain();
    return this.#fork
      ? 'fork'
      : this.#state.checkpoint.through.get(id)! >= pos
        ? 'settled'
        : this.why(id);
  }
  private drain() {
    const { checkpoint: c, heads } = this.#state;
    let advanced;
    do {
      advanced = false;
      for (const [id, pending] of this.#inbox) {
        const pos = c.through.get(id)! + 1;
        const frame = pending.get(pos);
        if (!frame) {
          if (pending.size) this.#why.set(id, 'waiting-position');
          continue;
        }
        if (frame.previous !== (heads.get(id) ?? ZERO_REFUSAL)) {
          this.#fork = true;
          return;
        }
        const p = frame.entry;
        if (typeof p === 'string') {
          this.#why.set(id, p);
          continue;
        }
        try {
          const verdict = probe(this.#keys.grant, c, id, pos, p);
          if (typeof verdict === 'string' && verdict !== 'repeat') {
            this.#why.set(id, verdict);
            continue;
          }
          if (verdict !== 'repeat') {
            const entry = observation(p);
            c.streams.get(id)!.entries.push(entry);
            c.bytes = verdict;
          }
        } catch {
          this.#why.set(id, 'invalid');
          continue;
        }
        heads.set(id, frame.link);
        this.#why.delete(id);
        pending.delete(pos);
        c.through.set(id, pos);
        advanced = true;
      }
    } while (advanced);
  }
}
