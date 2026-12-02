import type { AdmissionStatus, OwnedReceiveQueue } from './admissionQueue';
import type { Bytes } from './custodyCrypto';

export type PageFoldDecline = 'hidden' | 'typing' | 'unsent-writing' | 'local-storage';
export type ConditionalFoldQueue = <T>(
  bytes: Bytes,
  commit: (bytes: Bytes, promote: (updates: readonly Bytes[]) => void) => Promise<T>,
  decline: (reason: PageFoldDecline) => T,
) => Promise<T>;

/** Runs in the owning Window. Inspect and enter the real queue in the same JS turn. */
export function pageFoldEligibility(signal: AbortSignal, status: () => AdmissionStatus) {
  let lastInput = -Infinity;
  const input = () => {
    lastInput = performance.now();
  };
  const page = globalThis.document;
  page?.addEventListener('keydown', input, { capture: true, signal });
  page?.addEventListener('beforeinput', input, { capture: true, signal });
  return (): PageFoldDecline | undefined => {
    const s = status();
    if (page?.visibilityState === 'hidden') return 'hidden';
    if (s.state !== 'active' || s.pressure !== null) return 'local-storage';
    if (!s.durable || s.pendingItems) return 'unsent-writing';
    if (performance.now() - lastInput < 300) return 'typing';
    return undefined;
  };
}

export function conditionalPageFold(
  eligibility: () => PageFoldDecline | undefined,
  enqueue: OwnedReceiveQueue,
): ConditionalFoldQueue {
  return (bytes, commit, decline) => {
    const reason = eligibility();
    return reason ? Promise.resolve(decline(reason)) : enqueue(bytes, commit);
  };
}
