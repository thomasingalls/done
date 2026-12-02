/** A history command beside sync (phase 575). The command (`runHistoryCommand`) runs in the owner's
 * network task, outside the storage queue, and enters the queue only for its short storage steps,
 * so sending and receiving run between them. This is the owner's side of that, with no storage of
 * its own, so tests drive the same composition the receive owner uses:
 * - one history command or local baseline change at a time per owner (`exclusive`), first come
 *   first served, every wait stopped by its signal;
 * - an owner-scoped lifetime for each command, retired synchronously by every authority transition
 *   and local baseline change before that work can yield; a retired command ends as an account
 *   move, which automatic maintenance treats as a race to look at again later (phase 568);
 * - each write step waits, outside both queues, until every staged receive handoff has been
 *   applied, takes its place in the storage queue at that moment, and runs its work once. */
import { HistoryAccountMoved } from '../account/historyFailure';
import type { HistoryCommandSteps } from './historyCommand';
import type { SessionTask } from './writeSession';

type StepTask = Pick<SessionTask, 'signal' | 'step' | 'wait'>;

/** What the receive owner lends the coordination. */
export interface HistoryOwnerPorts<Task extends StepTask> {
  /** A task with the owner's lifetime that does not hold the storage queue (`runNetworkTask`). */
  network<T>(work: (task: Task) => Promise<T>): Promise<T>;
  /** One queued storage task (`runCaptureTask`). */
  storage<T>(work: (task: Task) => Promise<T>): Promise<T>;
  /** The owner's fresh authority check at the start of every storage step (`assertCurrent`). */
  enter(task: Task): Promise<void>;
  /** After a write step, on success or failure: re-read custody, allow only history's own fields
   * to have moved, and make that the receive owner's expected custody (`refreshHistoryCustody`). */
  refresh(task: Task): Promise<void>;
  /** Receive handoffs staged and not yet applied (`pendingPromotions`). */
  pendingHandoffs(): number;
  /** The owner's expected custody record, by identity. Once the owner is open only history's own
   * refresh replaces it; every other change to custody in the owner retires the command first. */
  custody(): unknown;
}

/** One command's owner-scoped lifetime. */
export interface HistoryLifetime {
  readonly signal: AbortSignal;
  readonly retired: boolean;
  /** Throws the account-moved refusal once retired. */
  check(): void;
}

/** The refusal a retired command ends with. Code and message are ones history already had; the
 * history view shows the code's sentence. */
const accountMoved = () =>
  new HistoryAccountMoved('history-authority-changed', 'History source authority changed');

/** A macrotask boundary inside a write step: whatever the storage task before it started (an
 * empty receive staged after `status`, a fenced handoff staged after its operation) runs first. */
const settle = () => new Promise<void>((resolve) => setTimeout(resolve, 0));

export function createHistoryCoordination<Task extends StepTask>(ports: HistoryOwnerPorts<Task>) {
  let held = false;
  const waiting: { grant(): void }[] = [];
  let current: { retire(): void } | undefined;
  const turns = new Set<() => void>();

  const pump = () => {
    if (held || !waiting.length) return;
    held = true;
    waiting.shift()!.grant();
  };
  const releaser = () => {
    let released = false;
    return () => {
      if (released) return;
      released = true;
      held = false;
      pump();
    };
  };
  /** First come, first served. A waiter whose signal stops leaves the line. */
  const acquire = (signal: AbortSignal) =>
    new Promise<() => void>((resolve, reject) => {
      if (signal.aborted) return reject(signal.reason);
      const stop = () => {
        const at = waiting.indexOf(entry);
        if (at >= 0) waiting.splice(at, 1);
        reject(signal.reason);
      };
      const entry = {
        grant() {
          signal.removeEventListener('abort', stop);
          resolve(releaser());
        },
      };
      signal.addEventListener('abort', stop, { once: true });
      waiting.push(entry);
      pump();
    });

  const begin = () => {
    const controller = new AbortController(),
      reason = accountMoved();
    let retired = false;
    const life: HistoryLifetime & { readonly reason: HistoryAccountMoved } = {
      signal: controller.signal,
      reason,
      get retired() {
        return retired;
      },
      check() {
        if (retired) throw reason;
      },
    };
    const entry = {
      retire() {
        if (retired) return;
        retired = true;
        controller.abort(reason);
      },
    };
    current = entry;
    return {
      life,
      end() {
        if (current === entry) current = undefined;
      },
    };
  };

  /** Runs `start` once no staged handoff is pending: at once, or synchronously when the last one is
   * applied, so the storage task it queues is ahead of any receive that has not yet queued. */
  const turn = <R>(signal: AbortSignal, start: () => Promise<R>) =>
    new Promise<R>((resolve, reject) => {
      if (signal.aborted) return reject(signal.reason);
      const run = () => {
        let work: Promise<R>;
        try {
          work = start();
        } catch (cause) {
          reject(cause);
          return;
        }
        work.then(resolve, reject);
      };
      if (!ports.pendingHandoffs()) return run();
      const stop = () => {
        turns.delete(wake);
        reject(signal.reason);
      };
      const wake = () => {
        if (ports.pendingHandoffs()) return;
        turns.delete(wake);
        signal.removeEventListener('abort', stop);
        run();
      };
      turns.add(wake);
      signal.addEventListener('abort', stop, { once: true });
    });

  const steps = (network: Task, life: HistoryLifetime): HistoryCommandSteps<Task> => {
    const signal = AbortSignal.any([network.signal, life.signal]);
    // The owner's custody as this command's latest step saw it: at its start, and after a write's
    // refresh. Nothing else changes custody inside a step.
    let seen: unknown;
    const enter = async (task: Task) => {
      await ports.enter(task);
      task.step(() => life.check());
      seen = ports.custody();
    };
    return {
      signal,
      guard() {
        network.step(() => {});
        life.check();
      },
      read: (work) =>
        ports.storage(async (task) => {
          await enter(task);
          return work(task);
        }),
      write: async (work) => {
        // A handoff staged after the last one was applied, before this step's task started, makes
        // it wait again; its work runs once, in the task that found none pending.
        for (;;) {
          const outcome = await turn(signal, () =>
            ports.storage(async (task) => {
              await enter(task);
              await task.wait(settle);
              if (ports.pendingHandoffs()) return { again: true as const };
              try {
                return { done: await work(task) };
              } finally {
                await ports.refresh(task);
                seen = ports.custody();
              }
            }),
          );
          if (!('again' in outcome)) return outcome.done;
        }
      },
      // The custody the latest step saw, while it is still the owner's; otherwise a value equal to
      // nothing, so a progress load is read again in a step.
      custody: () => {
        const current = ports.custody();
        return current === seen ? seen : {};
      },
    };
  };

  return Object.freeze({
    /** One history command beside sync. It waits for any other history command or local baseline
     * change to end, then runs with steps that each queue on their own. If an authority transition
     * or a local baseline change retired it, it ends as an account move whatever stopped it. */
    command<R>(run: (steps: HistoryCommandSteps<Task>) => Promise<R>): Promise<R> {
      return ports.network(async (network) => {
        const release = await acquire(network.signal);
        const { life, end } = begin();
        try {
          return await run(steps(network, life));
        } catch (cause) {
          if (life.retired) throw life.reason;
          throw cause;
        } finally {
          end();
          release();
        }
      });
    },
    /** A local baseline change (reduction's commit, a baseline install, replace, advance or dry
     * run), exclusive of history commands. Wait for it outside any admission fence. */
    async exclusive<R>(signal: AbortSignal, work: () => Promise<R>): Promise<R> {
      const release = await acquire(signal);
      try {
        return await work();
      } finally {
        release();
      }
    },
    /** The same turn for a caller that cannot wait for it, because it already holds an admission
     * fence a waiting history write may need: the release, or undefined while the turn is held. */
    tryExclusive(): (() => void) | undefined {
      if (held) return undefined;
      held = true;
      return releaser();
    },
    /** Retires the running command, if any. Call synchronously, before the transition's first
     * await, wherever authority, custody or the local baseline is about to change. */
    retire() {
      current?.retire();
    },
    /** Capture the publication barrier while the join's verified storage turn still owns its cut.
     * The caller awaits outside storage, so the Window can acknowledge the staged writing. */
    whenHandoffsSettled(signal: AbortSignal): Promise<void> {
      return turn(signal, async () => {});
    },
    /** The receive owner applied a staged handoff. */
    handoffSettled() {
      for (const wake of [...turns]) wake();
    },
    /** Whether a history command or baseline change holds or waits for the owner's turn. */
    get busy() {
      return held || waiting.length > 0;
    },
  });
}
