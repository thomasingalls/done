/** Phase 586: typing ends a local-reduction commit attempt before its era switch begins.
 *
 * The commit holds the page's input queue from its journal flush to the page's key switch, so
 * that no key is journalled under the old era once storage holds the new one. Only the era switch,
 * the verification after it and the key switch need that. Before the switch the commit only reads,
 * copies, reserves sealing invocations in the old representation and seals in memory, so it can
 * give up there: the old era stays, the fence ends and the waiting input is admitted under it.
 *
 * The page's report of input is advisory and can only make the commit give up early. It
 * authorizes nothing, and a report that is lost or arrives after the last point below leaves the
 * commit running to its end, as before this phase. */
import { MaintenanceInterrupted } from './contentMaintenance';
import { ledgerWorkStart, measureLedgerWork } from './accountLedgerMetrics';
import type { OwnedReceiveQueue } from './admissionQueue';
import type { RuntimeActivityPort } from './runtimePorts';

/** The input the page forwards to the Worker (accountWorkerClient.ts), the same kinds that defer
 * automatic reduction's quiet window. A kind missing here only means no cut: the commit runs on. */
const INPUT_KINDS = ['keydown', 'beforeinput', 'pointerdown'] as const;

export interface ReductionInputCut {
  /** Fires only for real input before the final writing boundary. */
  readonly input: AbortSignal;
  /** A point before the era switch: if input was reported, end the attempt here. */
  check(): void;
  /** The last such point, immediately before the switch begins. Nothing can end it afterwards. */
  last(): void;
  /** True only for the exact error this watcher raised at one of its points. */
  owns(cause: unknown): boolean;
  stop(): void;
}

export function watchReductionInput(
  activity: Pick<RuntimeActivityPort, 'onDocument'>,
): ReductionInputCut {
  let armed = true,
    seen = false;
  const raised = new WeakSet<object>();
  const input = new AbortController();
  const onInput = () => {
    if (armed) {
      seen = true;
      input.abort();
    }
  };
  const stops = INPUT_KINDS.map((kind) => activity.onDocument(kind, onInput, true));
  const stop = () => {
    armed = false;
    for (const unlisten of stops.splice(0)) unlisten();
  };
  const check = () => {
    if (!armed || !seen) return;
    stop();
    // Not priority-only: the scheduler keeps its sixty-second retry clock, as for other input.
    const cut = new MaintenanceInterrupted([{ journal: true }]);
    raised.add(cut);
    throw cut;
  };
  return Object.freeze({
    input: input.signal,
    check,
    last() {
      try {
        check();
      } finally {
        stop();
      }
    },
    owns: (cause: unknown) => typeof cause === 'object' && cause !== null && raised.has(cause),
    stop,
  });
}

/** After the commit's first durable write a failure closes the session as uncertain, except this
 * watcher's own cut: it is raised only between steps that completed, before the switch, when
 * storage is known to hold the old era (at most with a reserved range that is never reused). */
export const reductionFailureCloses = (
  mutating: boolean,
  cause: unknown,
  cut: ReductionInputCut | undefined,
) => mutating && !cut?.owns(cause);

/** The reduction commit's fenced flight. Watching starts before the fence is requested; input
 * that is flushed by the fence would end the attempt at its plan check anyway. An interruption,
 * a cut included, settles the fence with an empty handoff and reports a skipped attempt, which the
 * automatic scheduler retries by its own clocks. */
export function fencedReductionCommit<T>(
  enqueue: OwnedReceiveQueue,
  activity: Pick<RuntimeActivityPort, 'onDocument'>,
  commit: (cut: ReductionInputCut) => Promise<T>,
): Promise<T | { readonly kind: 'skipped'; readonly reason: 'activity-or-journal' }> {
  const cut = watchReductionInput(activity);
  try {
    return enqueue(new Uint8Array([1]), async (_input, promote) => {
      const fenced = ledgerWorkStart();
      try {
        const result = await commit(cut);
        promote([]);
        return result;
      } catch (cause) {
        if (!(cause instanceof MaintenanceInterrupted)) throw cause;
        promote([]);
        return { kind: 'skipped' as const, reason: 'activity-or-journal' as const };
      } finally {
        cut.stop();
        measureLedgerWork('retentionFenced', fenced);
      }
    }).finally(cut.stop);
  } catch (cause) {
    // A busy handoff slot refuses synchronously, before anything ran.
    cut.stop();
    throw cause;
  }
}
