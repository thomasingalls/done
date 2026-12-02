import { HISTORY_EXCHANGE_REQUEST_LIFETIME_MS } from '../../account-protocol/historyExchange';
import type { HistoryRequests } from './historyPacing';

/** Leave at least 20 s of the signed lifetime at transport entry. A clock that moved backward
 * during signing can also put the expiry outside the service's accepted window. */
export function historyRequestFresh(created: number, now: number): boolean {
  const age = now - created;
  return age >= 0 && age <= 10_000;
}

/** Sign inside the pacing admission. Rebuild only unsent reads, and hand the chosen request
 * to its transport in the same turn as the freshness and owner checks. */
export function historyReplaySender(
  lifetime: { assertCurrent(): void; now?(): number },
  pace?: HistoryRequests,
) {
  const now = () => lifetime.now?.() ?? Date.now();
  return function send<Request, Reply>(
    sign: (expiresAt: number) => Promise<Request>,
    dispatch: (request: Request) => Promise<Reply>,
  ): Promise<Reply> {
    const attempt = async () => {
      for (;;) {
        lifetime.assertCurrent();
        const created = now();
        const request = await sign(created + HISTORY_EXCHANGE_REQUEST_LIFETIME_MS);
        lifetime.assertCurrent();
        if (historyRequestFresh(created, now())) return dispatch(request);
      }
    };
    return pace ? pace(attempt) : attempt();
  };
}
