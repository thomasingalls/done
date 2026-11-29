/** How a history command sends each request to the service (phase 578): it waits for the session's
 * allowance first, then builds, signs and sends the request at once, so a signed request never
 * waits to be sent. A refusal for capacity executed nothing; the command waits again and sends a
 * freshly signed request. A request the transport held back at dispatch was never sent; the same.
 * No count of either ends it, only the command's signal, or any other failure, which ends it as
 * before. */
import { HistoryTransportUnavailable } from './historyHttp';
import { BackgroundHeldBack, NetworkThrottled, type BackgroundAccess } from './scopedTransport';

/** The scoped transport's refusal for capacity: a replay read's own, or a history exchange's, which
 * the history transport wraps. Nothing else counts, not a busy login. */
export const refusedForCapacity = (cause: unknown) =>
  cause instanceof NetworkThrottled ||
  (cause instanceof HistoryTransportUnavailable && cause.cause instanceof NetworkThrottled);

/** A request the transport did not send because the places rule that admitted it no longer held:
 * a replay read's own, or a history exchange's, which the history transport wraps. */
export const heldBackAtDispatch = (cause: unknown) =>
  cause instanceof BackgroundHeldBack ||
  (cause instanceof HistoryTransportUnavailable && cause.cause instanceof BackgroundHeldBack);

/** Runs `attempt`, which must build, sign and send one fresh request, after the allowance admits it,
 * and again after each refusal for capacity or hold-back at dispatch. The request keeps the time it
 * first began waiting throughout, so a hold-back costs it no place in line. */
export type HistoryRequests = <T>(attempt: () => Promise<T>) => Promise<T>;

export function pacedHistoryRequests(
  access: Pick<BackgroundAccess, 'admit'>,
  signal: AbortSignal,
): HistoryRequests {
  return async (attempt) => {
    const since = performance.now();
    for (;;) {
      const release = await access.admit(signal, since);
      try {
        return await attempt();
      } catch (cause) {
        if (!refusedForCapacity(cause) && !heldBackAtDispatch(cause)) throw cause;
      } finally {
        release();
      }
    }
  };
}
