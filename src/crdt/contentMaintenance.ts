import type { CpuYieldClock } from './cpuBudget';
import type { SessionTask } from './writeSession';

export const RETENTION_STAGES = [
  'durability',
  'reading',
  'opening',
  'verifying',
  'building',
  'coverage',
  'current',
  'installing',
  'readback',
  'complete',
] as const;
export interface RetentionProgress {
  readonly stage: (typeof RETENTION_STAGES)[number];
  readonly completed?: number;
  readonly total?: number;
  /** Phase 565, verifying only: the preparation journal's counts of verified results. `saved`
   * were imported from saved progress when the pass began; `held` are held now (saved plus this
   * pass's fresh results, which are saved only when the pass saves); `fresh` were checked in this
   * pass; `budget` is the pass's fresh-work budget in milliseconds, reported at its first fresh
   * check; `planned` is about how many results a full check makes, estimated from the census. */
  readonly saved?: number;
  readonly held?: number;
  readonly fresh?: number;
  readonly budget?: number;
  readonly planned?: number;
}
export type RetentionProgressSink = (progress: RetentionProgress) => void;
const journalCounts = ['saved', 'held', 'fresh', 'budget', 'planned'] as const;
/** Presentation only: copy fixed labels/numbers, never retain arbitrary observer payloads. */
export function copyRetentionProgress(value: RetentionProgress): RetentionProgress | undefined {
  try {
    if (!value || typeof value !== 'object') return;
    const { stage, completed, total, saved, held, fresh, budget, planned } = value;
    if (!RETENTION_STAGES.includes(stage)) return;
    const counts = { saved, held, fresh, budget, planned };
    const present = journalCounts.filter((k) => counts[k] !== undefined);
    if (
      present.length &&
      (stage !== 'verifying' ||
        present.some((k) => !Number.isSafeInteger(counts[k]) || counts[k]! < 0))
    )
      return;
    const journal = Object.fromEntries(present.map((k) => [k, counts[k]!]));
    if (completed !== undefined || total !== undefined) {
      if (
        !Number.isSafeInteger(completed) ||
        !Number.isSafeInteger(total) ||
        completed! < 0 ||
        total! < completed!
      )
        return;
      return Object.freeze({
        stage,
        completed: completed!,
        total: total!,
        ...journal,
      });
    }
    return Object.freeze({ stage, ...journal });
  } catch {
    return;
  }
}
export function reportRetentionProgress(
  sink: RetentionProgressSink | undefined,
  value: RetentionProgress,
) {
  if (!sink) return;
  try {
    const snapshot = copyRetentionProgress(value);
    if (snapshot) sink(snapshot);
  } catch {
    /* Presentation cannot change verification or storage outcomes. */
  }
}

export interface MaintenanceInterruptionConditions {
  readonly queuePriority?: boolean;
  readonly suspended?: boolean;
  readonly shadowActivity?: boolean;
  readonly journal?: boolean;
  readonly handoff?: boolean;
  readonly authorityStamp?: boolean;
  readonly other?: boolean;
}
const interruptionFields = [
  'queuePriority',
  'suspended',
  'shadowActivity',
  'journal',
  'handoff',
  'authorityStamp',
  'other',
] as const;
const interruptionConditions = new WeakMap<MaintenanceInterrupted, readonly number[]>();
const conditionMask = (input: MaintenanceInterruptionConditions): number => {
  const fields = Object.getOwnPropertyDescriptors(input);
  let mask = 0;
  for (const key of Reflect.ownKeys(input)) {
    const field = typeof key === 'string' ? fields[key] : undefined;
    const index = interruptionFields.indexOf(key as (typeof interruptionFields)[number]);
    if (!field || !('value' in field) || typeof field.value !== 'boolean' || index < 0)
      return 1 << interruptionFields.length;
    if (field.value) mask |= 1 << index;
  }
  return mask;
};
/** Discretionary maintenance yielded; never a storage/integrity refusal or mutation permission. */
export class MaintenanceInterrupted extends Error {
  override readonly name = 'MaintenanceInterrupted';
  constructor(conditions: readonly MaintenanceInterruptionConditions[] = []) {
    super('Content maintenance yielded to foreground work.');
    interruptionConditions.set(this, conditions.length ? conditions.map(conditionMask) : [0]);
  }
}
/** Add observed conditions when another guarded boundary is already unwinding. */
export function addMaintenanceInterruptionConditions(
  cause: MaintenanceInterrupted,
  conditions: MaintenanceInterruptionConditions,
) {
  const mask = conditionMask(conditions);
  if (mask)
    interruptionConditions.set(cause, [...(interruptionConditions.get(cause) ?? [0]), mask]);
  return cause;
}
/** Only locally constructed, entirely priority-only observations shorten a retry clock. */
export function isPriorityOnlyMaintenanceInterruption(cause: unknown): boolean {
  const observed =
    cause instanceof MaintenanceInterrupted ? interruptionConditions.get(cause) : undefined;
  return !!observed?.length && observed.every((mask) => mask === 1);
}

const maintenanceTasks = new WeakSet<SessionTask>();
export const isMaintenanceTask = (task: SessionTask): boolean => maintenanceTasks.has(task);

/** What stops a warm audit before its next step or wait. */
export interface WarmAuditGuards {
  readonly suspended: () => boolean;
  /** Local input was journalled since the pass began. */
  readonly inputSince: () => boolean;
  readonly foregroundPending: () => boolean;
}
/** The warm audit's interruptible task. Suspension, new local input and queued foreground work
 * interrupt it, except that queued work does not interrupt the content owner while it records a
 * completed oracle replay (phase 549): the replay already held the serialized queue, so yielding
 * then returns no time to that work and only discards the replay. The owner closing aborts
 * through the signal maintenanceTask observes. */
export function warmAuditInterruptible(
  parent: SessionTask,
  owner: { recordingOracle(): boolean },
  guards: WarmAuditGuards,
): SessionTask {
  const check = () => {
    const suspended = guards.suspended(),
      shadowActivity = guards.inputSince(),
      queuePriority = guards.foregroundPending() && !owner.recordingOracle();
    if (suspended || shadowActivity || queuePriority)
      throw new MaintenanceInterrupted([{ suspended, shadowActivity, queuePriority }]);
  };
  return {
    signal: parent.signal,
    step: (effect) =>
      parent.step(() => {
        check();
        return effect();
      }),
    wait: (start) =>
      parent.wait(() => {
        check();
        return start();
      }),
  };
}

/** Keep the writer lifetime and native settlement ownership. Cancellation prevents the next
 * effect; it does not release admission while an earlier transaction or crypto job is in flight.
 * Yield only before starting async work, never inside an active IDB transaction callback. */
export function maintenanceTask(
  parent: SessionTask,
  interrupt?: AbortSignal,
  shared?: CpuYieldClock,
): SessionTask {
  if (!interrupt) return parent;
  const clock = shared ?? { yieldedAt: performance.now() };
  const check = () => {
    if (interrupt.aborted) throw new MaintenanceInterrupted();
  };
  const task: SessionTask = {
    signal: parent.signal,
    step(effect) {
      parent.step(check);
      return parent.step(effect);
    },
    wait(start) {
      return parent.wait(async () => {
        parent.step(check);
        if (performance.now() - clock.yieldedAt >= 8) {
          await new Promise<void>((resolve) => setTimeout(resolve, 0));
          clock.yieldedAt = performance.now();
          parent.step(check);
        }
        // Return owned outputs to their existing cleanup scopes even if input arrives while
        // this operation is pending. The next step/wait checks cancellation before any effect.
        return start();
      });
    },
  };
  maintenanceTasks.add(task);
  return task;
}
