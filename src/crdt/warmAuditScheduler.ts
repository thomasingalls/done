import { MaintenanceInterrupted } from './contentMaintenance';
import {
  WARM_AUDIT_INPUT_QUIET_MS,
  createWarmAuditStart,
  WARM_AUDIT_FORCE_ROWS,
  WARM_AUDIT_FORCE_POSITIONS,
} from './warmAuditStart';

const FORCED_REPLAY_RETRY_MS = 5000;

export type WarmAuditOutcome = boolean | 'deferred';

/** One owner timer over existing native work. The queue-head predicate is scheduling only;
 * run must retain every native, semantic, interruption and lifecycle guard. */
export function createWarmAuditScheduler(options: {
  signal: AbortSignal;
  due(): boolean;
  delay(): number;
  pendingRows(): number;
  pendingPositions?(): number;
  /** Milliseconds to the physical deadline, zero unless ordinary replay
   * can proceed independently of the rolling cursor. */
  replayWindow?(): number;
  run(mayStart: () => boolean): Promise<WarmAuditOutcome>;
}) {
  const policy = createWarmAuditStart();
  let retry: { at: number; rows: number; positions: number } | undefined;
  let timer: ReturnType<typeof setTimeout> | undefined,
    active = false,
    continuing = false,
    closed = false;
  const cancel = () => {
    if (timer !== undefined) clearTimeout(timer);
    timer = undefined;
  };
  // The first forced attempt is immediate. Pace only an interrupted retry
  // after a completed scan. Wake at quiet, but under sustained pressure
  // schedule a fresh attempt within five seconds even if input never stops.
  const startDelay = (rows: number, positions: number) => {
    const quiet = policy.delay(rows, positions);
    if (!retry) return quiet;
    const window = options.replayWindow?.() ?? 0;
    const elapsed = performance.now() - retry.at;
    if (
      !window ||
      elapsed < 0 ||
      (rows >= WARM_AUDIT_FORCE_ROWS && retry.rows < WARM_AUDIT_FORCE_ROWS) ||
      (positions >= WARM_AUDIT_FORCE_POSITIONS && retry.positions < WARM_AUDIT_FORCE_POSITIONS)
    ) {
      retry = undefined;
      return quiet;
    }
    if (quiet === undefined) return;
    const backoff = Math.max(WARM_AUDIT_INPUT_QUIET_MS - elapsed, policy.delay(0) ?? Infinity);
    return Math.max(quiet, Math.min(window, FORCED_REPLAY_RETRY_MS - elapsed, backoff));
  };
  const mayStart = () =>
    !closed &&
    !options.signal.aborted &&
    startDelay(options.pendingRows(), options.pendingPositions?.() ?? 0) === 0;
  const refresh = () => {
    if (closed || active || options.signal.aborted) return;
    cancel();
    const rows = options.pendingRows(),
      positions = options.pendingPositions?.() ?? 0,
      quiet = startDelay(rows, positions);
    if (quiet === undefined) return; // Actual foreground settlement will wake this owner.
    const due =
      continuing ||
      options.due() ||
      rows >= WARM_AUDIT_FORCE_ROWS ||
      positions >= WARM_AUDIT_FORCE_POSITIONS;
    timer = setTimeout(start, Math.max(quiet, due ? 0 : options.delay()));
  };
  const start = () => {
    timer = undefined;
    if (closed || active || options.signal.aborted) return;
    const rows = options.pendingRows(),
      positions = options.pendingPositions?.() ?? 0;
    if (
      startDelay(rows, positions) !== 0 ||
      (!continuing &&
        !options.due() &&
        rows < WARM_AUDIT_FORCE_ROWS &&
        positions < WARM_AUDIT_FORCE_POSITIONS)
    ) {
      refresh();
      return;
    }
    active = true;
    void (async () => {
      try {
        const result = await options.run(mayStart);
        if (result !== 'deferred') {
          retry = undefined;
          continuing = !result;
        }
      } catch (cause) {
        // A restart never counts as success. The native owner decides refusal/closure.
        continuing = false;
        retry =
          !closed &&
          !options.signal.aborted &&
          cause instanceof MaintenanceInterrupted &&
          options.replayWindow?.()
            ? { at: performance.now(), rows, positions }
            : undefined;
      } finally {
        active = false;
        refresh();
      }
    })();
  };
  const close = () => {
    if (closed) return;
    closed = true;
    cancel();
    policy.close();
    options.signal.removeEventListener('abort', close);
  };
  options.signal.addEventListener('abort', close, { once: true });
  if (options.signal.aborted) close();
  else refresh();
  return Object.freeze({
    refresh,
    foregroundPending: policy.foregroundPending,
    input() {
      policy.input();
      refresh();
    },
    /** Caller settles only after the actual native work and its owned cleanup drain. */
    foreground() {
      const settle = policy.foreground();
      refresh();
      return () => {
        settle();
        refresh();
      };
    },
    close,
  });
}
