/** The history replay bound, kept apart from the replay so page-side code can name it (phase 547). */
import type { HistoryCheckpoint } from '../../account-protocol/historyCheckpoint';

/** Separate bound on trying to substantiate an old, retired installation cut. */
export const HISTORY_REPLAY_EVENTS = 4096;

/** One unlocked replay retains its verified document and link across these turns. The
 * caller owns the frozen target and releases the operation's keys and document on closure. */
export function historyReplayTurns(current: () => void) {
  const size = 128;
  let left = size;
  return {
    get remaining() {
      return left;
    },
    async accepted(count: number) {
      if (!Number.isSafeInteger(count) || count < 0 || count > left)
        throw Error('Invalid replay turn');
      left -= count;
      if (left > 0) return;
      current();
      await new Promise<void>((resolve) => setTimeout(resolve, 0));
      current();
      left = size;
    },
  };
}

/** Preparing or verifying a snapshot would read more positions than one replay may. Raised
 * before any position is read; the message is the one the replay always used. */
export class HistoryReplayLimit extends Error {
  constructor(
    readonly needed: number,
    readonly allowed: number,
  ) {
    super('History replay exceeds its event bound');
  }
}

/** Positions a replay from `start` to `cuts` reads: per publisher, its cut less its start. */
export function historyReplayPositions(
  cuts: HistoryCheckpoint['heads'],
  start: HistoryCheckpoint['heads'],
): number {
  let total = 0;
  for (const cut of cuts) {
    const from = start.find((h) => h.credentialId === cut.credentialId)?.position ?? 0;
    total += Math.max(0, cut.position - from);
  }
  return total;
}
