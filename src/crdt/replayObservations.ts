import type { Bytes } from './custodyCrypto';
import type { OpenedRecord } from './contentRecord';
import { decodeSourceCapsule, eraseCapsule, type CaptureRoute } from './sourceCapture';
import type { CpuCheckpoint } from './cpuBudget';

/** Raw frame boundaries are evidence. A prior replay result, a merged Yjs state or a head
 * is never a substitute. The receiver lends plaintext only until its verification callback returns. */
export function replayObservations() {
  const originals: Bytes[] = [];
  const forks: Bytes[] = [];
  const origins = new Map<Bytes, { sequence: number; publisher?: string }>();
  const copy = (to: Bytes[], updates: readonly Bytes[], sequence?: number, publisher?: string) => {
    for (const bytes of updates) {
      const held = bytes.slice();
      to.push(held);
      if (sequence !== undefined)
        origins.set(held, { sequence, ...(publisher ? { publisher } : {}) });
    }
  };
  const observe = (u: readonly Bytes[], seq?: number, publisher?: string) =>
    copy(originals, u, seq, publisher);
  return {
    observe,
    observeFork(updates: readonly Bytes[], seq?: number, publisher?: string) {
      copy(forks, updates, seq, publisher);
    },
    async sources(
      capsules: Iterable<Bytes | Pick<OpenedRecord, 'seq' | 'bytes'>>,
      route: CaptureRoute,
      step: CpuCheckpoint,
    ) {
      for (const row of capsules) {
        const bytes = row instanceof Uint8Array ? row : row.bytes;
        const pause = step();
        if (pause) await pause;
        const capsule = decodeSourceCapsule(bytes, route);
        try {
          for (const source of capsule.sources)
            observe([source.bytes], row instanceof Uint8Array ? undefined : row.seq);
        } finally {
          eraseCapsule(capsule);
        }
      }
    },
    evidence(records: readonly OpenedRecord[]) {
      return {
        saved: records.filter((r) => r.kind === 'update' || r.kind === 'state').map((r) => r.bytes),
        originals,
        forks,
        origins,
      };
    },
    clear() {
      for (const bytes of originals) bytes.fill(0);
      originals.length = 0;
      for (const bytes of forks) bytes.fill(0);
      forks.length = 0;
      origins.clear();
    },
  };
}
