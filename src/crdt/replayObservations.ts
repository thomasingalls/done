import type { Bytes } from './custodyCrypto';
import type { OpenedRecord } from './contentRecord';
import { decodeSourceCapsule, eraseCapsule, type CaptureRoute } from './sourceCapture';
import type { CpuCheckpoint } from './cpuBudget';

/** Raw frame boundaries are evidence. A prior replay result, a merged Yjs state or a head
 * is never a substitute. The receiver lends plaintext only until its verification callback returns. */
export function replayObservations() {
  const originals: Bytes[] = [];
  const forks: Bytes[] = [];
  const observe = (updates: readonly Bytes[]) => {
    for (const bytes of updates) originals.push(bytes.slice());
  };
  return {
    observe,
    observeFork(updates: readonly Bytes[]) {
      for (const bytes of updates) forks.push(bytes.slice());
    },
    async sources(capsules: Iterable<Bytes>, route: CaptureRoute, step: CpuCheckpoint) {
      for (const bytes of capsules) {
        const pause = step();
        if (pause) await pause;
        const capsule = decodeSourceCapsule(bytes, route);
        try {
          for (const source of capsule.sources) observe([source.bytes]);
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
      };
    },
    clear() {
      for (const bytes of originals) bytes.fill(0);
      originals.length = 0;
      for (const bytes of forks) bytes.fill(0);
      forks.length = 0;
    },
  };
}
