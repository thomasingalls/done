/** Local reduction's fenced effects (a progress save, the final commit) start here (phase 546).
 * The Worker's single handoff slot can be held by a receive or another fenced operation; its busy
 * refusal comes before any effect, so this attempt yields and retries like other maintenance
 * interruptions instead of halting. Only that synchronous refusal is mapped: whatever happens
 * after the flight begins, and any other error, reaches the caller unchanged. */
import type { ConditionalFoldQueue, PageFoldDecline } from './pageFoldEligibility';
import { MaintenanceInterrupted } from './contentMaintenance';
import { WorkspaceQueueBusy } from './workerWorkspaceQueues';
export function enterRetentionFence<T>(enter: () => Promise<T>): Promise<T> {
  try {
    return enter();
  } catch (cause) {
    // `other`, not queue priority: the retry keeps the conservative sixty-second clock.
    if (cause instanceof WorkspaceQueueBusy) throw new MaintenanceInterrupted([{ other: true }]);
    throw cause;
  }
}

/** Advisory wait outside admission and the storage queue. Let an already-journalled key's
 * normal background flush finish. Continued typing or a closed owner yields the attempt. */
export function waitForSaveReadiness(
  page: Pick<import('./accountWorkspacePort').AccountWorkspacePort, 'status' | 'onStatus'>,
  signal: AbortSignal,
): Promise<void> {
  signal.throwIfAborted();
  if (page.status.durable) return Promise.resolve();
  return new Promise((resolve, reject) => {
    let stop: (() => void) | undefined;
    const finish = (ready: boolean) => {
      clearTimeout(timer);
      signal.removeEventListener('abort', abort);
      stop?.();
      if (ready) resolve();
      else reject(new MaintenanceInterrupted());
    };
    const abort = () => finish(false);
    const check = () => {
      if (signal.aborted || page.status.state !== 'active' || page.status.pressure) finish(false);
      else if (page.status.durable) finish(true);
    };
    const timer = setTimeout(abort, 5000);
    signal.addEventListener('abort', abort, { once: true });
    stop = page.onStatus(check);
    check();
  });
}

/** A page decline is advisory. Expected staleness settles the flight normally so it cannot
 * close the mirror. Each successful write still enters the native owner's authenticated turn. */
export async function progressSaveTurn<T>(
  page: ConditionalFoldQueue,
  phase: 'reserve' | 'publish',
  signal: AbortSignal,
  operation: () => Promise<T>,
  ready: () => Promise<void>,
): Promise<T> {
  type Reply =
    | { value: T }
    | { interrupted: MaintenanceInterrupted }
    | { decline: PageFoldDecline };
  for (let attempt = 0; ; attempt++) {
    await ready();
    signal.throwIfAborted();
    const reply = await enterRetentionFence(() =>
      page<Reply>(
        Uint8Array.of(1),
        async (_input, publish) => {
          try {
            const value = await operation();
            publish([]);
            return { value };
          } catch (cause) {
            if (!(cause instanceof MaintenanceInterrupted)) throw cause;
            publish([]);
            return { interrupted: cause };
          }
        },
        (decline) => ({ decline }),
      ),
    );
    if ('value' in reply) return reply.value;
    if ('interrupted' in reply) throw reply.interrupted;
    // A key at reservation release can momentarily decline publication. Keep the exact
    // ciphertext through one quiet interval outside either queue. No second reservation.
    if (
      phase !== 'publish' ||
      attempt ||
      (reply.decline !== 'typing' && reply.decline !== 'unsent-writing')
    )
      throw new MaintenanceInterrupted();
    await new Promise<void>((resolve) => {
      const settle = () => {
        clearTimeout(timer);
        signal.removeEventListener('abort', settle);
        resolve();
      };
      const timer = setTimeout(settle, 350);
      signal.addEventListener('abort', settle, { once: true });
      if (signal.aborted) settle();
    });
  }
}
