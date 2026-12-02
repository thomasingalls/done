import type { LedgerCensus } from './delivery.ts';
import type { VerifiedPrefix } from './publisherTips.ts';
import { HISTORY_EXCHANGE_LIFETIME_MS } from '../account-protocol/historyExchange.ts';

type Role = 'prune-step' | 'latest';
type Wake = (admitted: boolean) => void;
export interface HistorySharingRequest {
  role: Role;
  remaining: () => number;
}
interface Flight {
  role: Role;
  identity: () => string | undefined;
  deliver?: (prefix?: VerifiedPrefix) => void;
}

// Only the two competing History commands use this owner. Wait for a slot before SQLite
// capture, so queued requests retain a signed command but no publisher rows or indexes.
// The deployed 1 GiB owner has evidence for one overlapping pair at depth.
const MAX_ACTIVE = 2;
const MAX_WAITING = 8;
export function createHistoryLedgerSharing() {
  const active = new Set<string>();
  const queue = new Map<Wake, string>();
  const flights = new Map<object, Flight>();
  let closed = false;
  function clear() {
    for (const wake of queue.keys()) wake(false);
    for (const flight of flights.values()) flight.deliver?.();
    flights.clear();
    // Running requests still own their slots and release them in finally.
  }

  return {
    clear,
    get closed() {
      return closed;
    },
    close() {
      closed = true;
      clear();
    },
    async enter(workspace: string, role: Role, remaining: number): Promise<boolean> {
      if (closed || remaining <= 0) return false;
      const lane = workspace + ':' + role;
      if (active.size < MAX_ACTIVE && !active.has(lane)) {
        active.add(lane);
        return true;
      }
      if (queue.size >= MAX_WAITING) return false;
      return new Promise<boolean>((resolve) => {
        const wake: Wake = (admitted) => {
          clearTimeout(timer);
          queue.delete(wake);
          resolve(admitted);
        };
        const timer = setTimeout(
          () => wake(false),
          Math.min(remaining, HISTORY_EXCHANGE_LIFETIME_MS),
        );
        timer.unref();
        queue.set(wake, lane);
      });
    },
    leave(workspace: string, role: Role) {
      active.delete(workspace + ':' + role);
      for (const [wake, next] of queue) {
        if (!active.has(next)) {
          active.add(next);
          wake(true);
          break;
        }
      }
    },
    // The owner stamp is unique per publisher and changes on invalidation or commit.
    // Hash both exact captures only when two requests could actually share a proof.
    async verify(
      stamp: object,
      role: Role,
      identity: Flight['identity'],
      rows: number,
      remaining: () => number,
      full: () => Promise<LedgerCensus>,
      resume: (prefix: VerifiedPrefix) => Promise<LedgerCensus>,
    ): Promise<LedgerCensus> {
      const other = flights.get(stamp);
      if (other) {
        if (other.role === role || other.deliver) return full();
        const key = identity();
        if (key === undefined || other.identity() !== key) return full();
        const ms = remaining();
        if (ms <= 0) throw Error('History exchange expired');
        const prefix = await new Promise<VerifiedPrefix | undefined>((resolve, reject) => {
          const timer = setTimeout(
            () => {
              other.deliver = undefined;
              reject(Error('History verification wait expired'));
            },
            Math.min(ms, HISTORY_EXCHANGE_LIFETIME_MS),
          );
          timer.unref();
          other.deliver = (proof) => {
            clearTimeout(timer);
            other.deliver = undefined;
            resolve(proof);
          };
        });
        if (remaining() <= 0) throw Error('History exchange expired');
        return prefix ? resume(prefix) : full();
      }
      const flight: Flight = { role, identity };
      flights.set(stamp, flight);
      try {
        const result = await full();
        if (result.complete && result.count === rows) {
          const { count, through, commitment, previous } = result;
          flight.deliver?.({ count, through, commitment, previous });
        }
        return result;
      } finally {
        flight.deliver?.();
        if (flights.get(stamp) === flight) flights.delete(stamp);
      }
    },
  };
}
