import type { LedgerCensus } from './delivery.ts';
import type { VerifiedPrefix } from './publisherTips.ts';
import { HISTORY_EXCHANGE_LIFETIME_MS } from '../account-protocol/historyExchange.ts';

type Role = 'prune-step' | 'latest';
type Wake = (admitted: boolean) => void;
interface Group {
  active: Set<Role>;
  waiting: Map<Wake, Role>;
}
interface Flight {
  role: Role;
  identity: () => string | undefined;
  deliver?: (prefix?: VerifiedPrefix) => void;
}

// Only the two competing History commands use this owner. Wait for a slot before SQLite
// capture, so queued requests retain a signed command but no publisher rows or indexes.
const MAX_WORKSPACES = 8;
const MAX_WAITING = 8;
export function createHistoryLedgerSharing() {
  const groups = new Map<string, Group>();
  const flights = new Map<object, Flight>();
  let waiting = 0;
  let closed = false;
  function clear() {
    for (const group of groups.values()) for (const wake of group.waiting.keys()) wake(false);
    for (const flight of flights.values()) flight.deliver?.();
    flights.clear();
    // Running requests still own their slots and release them in finally.
  }

  return {
    clear,
    close() {
      closed = true;
      clear();
    },
    async enter(workspace: string, role: Role, remaining: number): Promise<boolean> {
      if (closed || remaining <= 0) return false;
      let group = groups.get(workspace);
      if (!group) {
        if (groups.size >= MAX_WORKSPACES) return false;
        group = { active: new Set(), waiting: new Map() };
        groups.set(workspace, group);
      }
      if (!group.active.has(role)) {
        group.active.add(role);
        return true;
      }
      if (waiting >= MAX_WAITING) return false;
      const queue = group.waiting;
      return new Promise<boolean>((resolve) => {
        const wake: Wake = (admitted) => {
          clearTimeout(timer);
          queue.delete(wake);
          waiting--;
          resolve(admitted);
        };
        const timer = setTimeout(
          () => wake(false),
          Math.min(remaining, HISTORY_EXCHANGE_LIFETIME_MS),
        );
        timer.unref();
        queue.set(wake, role);
        waiting++;
      });
    },
    leave(workspace: string, role: Role) {
      const group = groups.get(workspace)!;
      for (const [wake, next] of group.waiting) {
        if (next === role) {
          wake(true);
          return;
        }
      }
      group.active.delete(role);
      if (!group.active.size) groups.delete(workspace);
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
