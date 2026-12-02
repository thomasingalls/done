/** Window-owned compose staging. The submitted command never receives the canonical document. */
import { Y, applyUpdate, forkDoc, hasPendingUpdates, sameDocState, type YDoc } from './yjs';
import { sameBytes } from './verifiedRecords';
import type { Bytes } from './custodyCrypto';
import type { SourceUpdate } from './sourceCapture';
import type { Origin } from './actors';
import { repairCardMemberships } from './days';
import { composeCard, type Workspace, type Ref } from './moves';
import { MAX_JOURNAL_UPDATE } from './custody';

const merge = (parts: Uint8Array[]): Bytes =>
  new Uint8Array(parts.length ? Y.mergeUpdates(parts) : [0, 0]);

/** Yjs reports the effective change on this particular predecessor. A pending dependency
 * can change without an update event, so callers must check pending state separately. */
export function observeCardChange(doc: YDoc, apply: () => void): Bytes {
  const events: Uint8Array[] = [];
  const capture = (bytes: Uint8Array) => {
    events.push(bytes);
  };
  doc.on('update', capture);
  try {
    apply();
    return merge(events);
  } finally {
    doc.off('update', capture);
  }
}

export interface AccountCardCandidate {
  readonly kind: 'card';
  readonly update: Bytes;
  readonly sources: SourceUpdate[];
  exactSources(update: Bytes, sources: readonly SourceUpdate[]): boolean;
  accept(
    update: Bytes,
    revision: number,
    canonicalChange: Bytes,
    canonicalComplete: boolean,
    matches: (doc: YDoc) => boolean,
  ): void;
  release(): void;
}

/** Byte equality is sufficient from the same verified base. Other encodings and
 * redundant frames get exactly the full reader's semantic decision. */
export function checkCardSources(base: YDoc, card: AccountCardCandidate): void {
  if (card.sources.length > 64 || card.sources.some((s) => !(s.bytes instanceof Uint8Array)))
    throw Error('Invalid source updates');
  if (card.exactSources(card.update, card.sources)) return;
  const draft = forkDoc(base);
  try {
    applyUpdate(draft, card.update);
    const sourced = forkDoc(base);
    try {
      for (const source of card.sources) applyUpdate(sourced, source.bytes);
      if (!sameDocState(sourced, draft))
        throw Error('Source updates do not cover the prepared change');
    } finally {
      sourced.destroy();
    }
  } finally {
    draft.destroy();
  }
}

export function createCardPlanner() {
  let scratch: YDoc | undefined,
    at = -1;
  const clear = () => {
    scratch?.destroy();
    scratch = undefined;
    at = -1;
  };
  function seed(base: YDoc, revision: number) {
    clear();
    if (hasPendingUpdates(base)) return;
    const copy = forkDoc(base, false);
    if (!sameDocState(copy, base)) {
      copy.destroy();
      return;
    }
    scratch = copy;
    at = revision;
  }
  return {
    clear,
    seed,
    advance(update: Bytes, revision: number) {
      if (!scratch || at === revision) return;
      if (at + 1 !== revision) {
        clear();
        return;
      }
      try {
        const doc = scratch;
        // The owner supplies the writer ID on the next command. Avoid a false
        // Yjs writer-collision warning when catching up its own accepted bytes.
        doc.transact(() => applyUpdate(doc, update), 'compose-buffer');
        if (hasPendingUpdates(scratch)) clear();
        else at = revision;
      } catch {
        clear();
      } // Re-establish from the verified owner on the next compose.
    },
    prepare(
      base: YDoc,
      revision: number,
      writer: number,
      clock: number,
      context: Omit<Workspace, 'doc' | 'undo'>,
      command: { to: Ref; text: string },
      promote: (
        frames: readonly SourceUpdate[],
        value: false | { id: string },
        revision: number,
      ) => void,
    ): AccountCardCandidate | undefined {
      if (!scratch || at !== revision) seed(base, revision);
      const doc = scratch;
      if (!doc) return undefined;
      if (Y.getState(doc.store, writer) !== clock) {
        clear();
        return undefined;
      }
      scratch = undefined; // Only this ticket can own the speculative successor.
      const frames: SourceUpdate[] = [];
      const capture = (bytes: Uint8Array, origin: Origin) => {
        if (origin !== context.origin && origin !== context.systemOrigin)
          throw Error('Unbound compose origin');
        frames.push({
          actor: origin.actor,
          kind: origin === context.origin ? 'human' : 'system',
          bytes: new Uint8Array(bytes),
        });
      };
      let retained = false;
      const release = () => {
        if (!retained && !doc.isDestroyed) doc.destroy();
        for (const frame of frames) frame.bytes.fill(0);
      };
      doc.clientID = writer;
      doc.on('update', capture);
      try {
        repairCardMemberships(doc, context.systemOrigin);
        const id = composeCard({ ...context, doc }, command.to, command.text);
        const expected = merge(frames.map((f) => f.bytes));
        if (expected.length > MAX_JOURNAL_UPDATE || hasPendingUpdates(doc)) {
          expected.fill(0);
          release();
          return undefined;
        }
        const insertsOnly = Y.decodeUpdate(expected).ds.clients.size === 0;
        return {
          kind: 'card',
          update: expected.slice(),
          sources: frames.map((f) => ({ ...f, bytes: f.bytes.slice() })),
          exactSources(update, sources) {
            return (
              sameBytes(expected, update) &&
              sources.length === frames.length &&
              frames.every((frame, i) => sameBytes(frame.bytes, sources[i]!.bytes))
            );
          },
          accept(update, next, canonicalChange, canonicalComplete, matches) {
            if (next !== revision + 1 || !sameBytes(expected, update))
              throw Error('Changed compose transition');
            const change = observeCardChange(base, () =>
              promote(frames, id ? { id } : false, next),
            );
            try {
              if (
                !(
                  insertsOnly &&
                  canonicalComplete &&
                  !hasPendingUpdates(base) &&
                  sameBytes(expected, canonicalChange) &&
                  sameBytes(change, canonicalChange)
                ) &&
                !(matches(base) && matches(doc))
              )
                throw Error('Compose projection differs from accepted state');
            } finally {
              change.fill(0);
            }
            scratch = doc;
            at = next;
            retained = true;
          },
          release() {
            expected.fill(0);
            release();
          },
        };
      } catch (error) {
        release();
        throw error;
      } finally {
        doc.off('update', capture);
      }
    },
  };
}
