import { parseAuthorityPin, type AuthorityPin } from '../../account-protocol/authority';
import { closed, accountIdentifier } from '../../account-protocol/preparation';
import {
  grantActions,
  grantMessage,
  parseGrantScope,
  GRANT_CHALLENGE_MS,
  GRANT_LIFETIME_MS,
  type GrantScope,
  type GrantChallenge,
} from '../../account-protocol/scopedGrant';
import { INBOUND_BATCH_COUNT } from '../../account-protocol/inboundBatch';
import type { NetworkLogin, LoginProblem } from './networkLogin';
import { RequestAllowance } from './requestPacing';

export class NetworkSignInRequired extends Error {
  constructor(
    message = 'Reconnect sync with your account passkey to continue. Your progress is saved.',
  ) {
    super(message);
  }
}
export class NetworkAuthorityChanged extends Error {
  constructor() {
    super('Account authorization refused: authority-changed');
  }
}
export class NetworkThrottled extends Error {
  constructor() {
    super('The account service is busy. Saved progress can be retried.');
  }
}
/** A background request the transport did not send, because the places rule that admitted it no
 * longer held when it was about to go (phase 578). Nothing was sent or charged. Its caller waits on
 * the allowance again and sends a freshly built request; it is never a refusal by the service, and
 * says nothing about the service being busy. */
export class BackgroundHeldBack extends Error {
  constructor() {
    super('A background request was held back before it was sent');
  }
}
/** No access: the network login is not connected and is not asking for a passkey. `problem` is why
 * its last attempt failed, if it knows (phase 551). */
export class NetworkLoginUnavailable extends Error {
  constructor(readonly problem: LoginProblem | undefined) {
    super('Account connection unavailable');
  }
}
type Login = Pick<
  NetworkLogin,
  'authorization' | 'rejectAccess' | 'getSnapshot' | 'networkSignal'
> &
  Partial<Pick<NetworkLogin, 'getProblem'>>;
export interface GrantBinding {
  login: Login;
  scope: GrantScope;
  sign(message: Uint8Array<ArrayBuffer>): Promise<string>;
}
export interface ScopedAccess {
  readonly kind: 'scoped-account';
  readonly pin: AuthorityPin;
  fetch(path: string, init: RequestInit): Promise<Response>;
}
/** Access for background work (history maintenance, phase 578). Its requests share the session's
 * allowance with sync but take only what sync leaves (requestPacing.ts), and a refusal for capacity
 * comes back at once, not retried with the same bytes, so the caller can wait and sign afresh. */
export interface ManualHistoryAvailability {
  ready(): boolean;
  subscribe(fn: () => void): () => void;
}
export interface BackgroundAccess extends ScopedAccess {
  /** Waits until one background request may start; returns its release. Call it before the request
   * is built and signed, and release once that request's attempt has ended. `since` is when the
   * request first began waiting, kept across a hold-back at dispatch (`BackgroundHeldBack`). */
  admit(signal: AbortSignal, since?: number): Promise<() => void>;
}
// The removal owner and this transport both start a deadline before grant acquisition.
// A commit retry can still verify the old roster's ledgers before returning a saved outcome.
export const scopedRequestTimeoutMs = (path: string) =>
  path === '/account/membership/v2/removal/commit' ? 90_000 : 10_000;

const notificationPath = '/account/notifications/v1/subscribe';
/** What a request costs the session at the service (account-service/scoped-http.ts), and how much
 * of that a refusal for capacity gives back. One unit, given back: the service refuses before it
 * charges. A batch costs one unit for each inner read, so it is charged the most it can cost (the
 * service refunds unstarted reads later, the estimate does not), and its refusal can come after the
 * first unit was charged. A grant route's refusal can be a refusal of the grant itself, after the
 * charge. The notification stream has an allowance of its own. */
const requestCost = (path: string) =>
  path === notificationPath
    ? { cost: 0, refunded: 0 }
    : path === '/account/delivery/read-v2-batch'
      ? { cost: INBOUND_BATCH_COUNT, refunded: INBOUND_BATCH_COUNT - 1 }
      : path.startsWith('/account/grant/')
        ? { cost: 1, refunded: 0 }
        : { cost: 1, refunded: 1 };
const routes: Record<string, GrantScope['kind']> = {
  '/account/delivery/submit': 'workspace',
  '/account/history/v1/checkpoint': 'workspace',
  '/account/delivery/read': 'workspace',
  '/account/delivery/read-v2': 'workspace',
  '/account/delivery/read-v2-batch': 'workspace',
  '/account/authority/discover': 'workspace',
  '/account/membership/v2/discover': 'workspace',
  '/account/membership/v2/checkpoint': 'workspace',
  '/account/membership/v2/removal/discover': 'removal',
  '/account/membership/v2/removal/prepare': 'workspace',
  '/account/membership/v2/removal/commit': 'workspace',
  '/account/membership/v2/admit': 'enrollment',
  '/account/membership/v2/cancel': 'enrollment',
  '/account/membership/v2/ceremony': 'enrollment',
  '/account/membership/v2/transfer': 'enrollment',
  '/account/membership/v3/checkpoint': 'enrollment',
  '/__account-setup/authority/discover': 'workspace',
  '/__account-setup/content/checkpoint': 'workspace',
  '/__account-setup/enrollment/admit': 'enrollment',
  '/__account-setup/ceremony/exchange': 'enrollment',
  '/__account-setup/ceremony/transfer': 'enrollment',
};
async function smallBody(response: Response, signal: AbortSignal): Promise<string> {
  if (!response.body || response.headers.get('content-type')?.split(';')[0] !== 'application/json')
    throw Error('Invalid authorization response');
  const reader = response.body.getReader(),
    decoder = new TextDecoder('utf-8', { fatal: true });
  let size = 0,
    text = '';
  const cancel = () => {
    void reader.cancel().catch(() => {});
  };
  signal.addEventListener('abort', cancel, { once: true });
  try {
    for (;;) {
      signal.throwIfAborted();
      const { done, value } = await reader.read();
      signal.throwIfAborted();
      if (done) return text + decoder.decode();
      size += value.length;
      if (size > 4096) throw Error('Authorization response too large');
      text += decoder.decode(value, { stream: true });
    }
  } finally {
    signal.removeEventListener('abort', cancel);
    await reader.cancel().catch(() => {});
    reader.releaseLock();
  }
}
function refusal(value: unknown): string | undefined {
  if (
    !value ||
    typeof value !== 'object' ||
    !('kind' in value) ||
    value.kind !== 'authorization-refused'
  )
    return;
  const v = closed(value, ['v', 'kind', 'refusal']);
  if (v['v'] !== 1 || typeof v['refusal'] !== 'string')
    throw Error('Invalid authorization refusal');
  return v['refusal'];
}

/** Stops this request's wait for shared work (the login's access, a grant another request is
 * acquiring) as soon as its own signal stops; the shared work goes on for its other callers. Before
 * phase 575 the wait ended only when that work settled, so stopping a history command could wait
 * out another request's grant. */
function until<T>(work: Promise<T>, signal: AbortSignal): Promise<T> {
  if (signal.aborted) return Promise.reject(signal.reason);
  return new Promise<T>((resolve, reject) => {
    const stop = () => reject(signal.reason);
    signal.addEventListener('abort', stop, { once: true });
    work.then(
      (value) => {
        signal.removeEventListener('abort', stop);
        resolve(value);
      },
      (cause: unknown) => {
        signal.removeEventListener('abort', stop);
        reject(cause);
      },
    );
  });
}

/** One cache per unlocked runtime. The binding is supplied by its actual key/slot owner.
 * Only explicit authorization failures permit a bounded retry of the captured request bytes.
 * Since phase 578 it also keeps a conservative estimate of the session's request allowance, with
 * named exceptions (requestPacing.ts), that background access waits on; every request it sends is
 * counted there, and sync waits for nothing. */
export class ScopedTransport {
  readonly #pin: AuthorityPin;
  readonly #stop = new AbortController();
  readonly #fetch: typeof fetch;
  readonly #allowance = new RequestAllowance();
  #cache = new Map<string, { token: string; expires: number }>();
  #flights = new Map<string, Promise<{ token: string; expires: number }>>();
  #parents = new Set<AbortSignal>();
  #retire = () => this.close();
  constructor(pin: AuthorityPin, signal: AbortSignal, transport: typeof fetch = fetch) {
    this.#pin = parseAuthorityPin(pin);
    if (this.#pin.origin !== location.origin) throw Error('Account service origin changed');
    this.#fetch = transport.bind(globalThis);
    if (signal.aborted) this.close();
    else signal.addEventListener('abort', () => this.close(), { once: true });
  }
  close() {
    this.#stop.abort();
    this.#cache.clear();
    this.#flights.clear();
    for (const signal of this.#parents) signal.removeEventListener('abort', this.#retire);
    this.#parents.clear();
  }
  #binding(input: GrantBinding): GrantBinding {
    const binding = { ...input, scope: parseGrantScope(input.scope) };
    if (input.login.networkSignal.aborted) this.close();
    else if (!this.#parents.has(input.login.networkSignal)) {
      this.#parents.add(input.login.networkSignal);
      input.login.networkSignal.addEventListener('abort', this.#retire, { once: true });
    }
    return binding;
  }
  bind(
    input: GrantBinding,
  ): ScopedAccess & { openNotifications(signal: AbortSignal): Promise<Response> } {
    const binding = this.#binding(input);
    return Object.freeze({
      kind: 'scoped-account' as const,
      pin: { ...this.#pin },
      fetch: (path: string, init: RequestInit) => this.#request(binding, path, init),
      openNotifications: (signal: AbortSignal) =>
        this.#request(
          binding,
          notificationPath,
          {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify(binding.scope),
            signal,
          },
          true,
        ),
    });
  }
  /** The same session and grant as `bind`, for background work (phase 578): see BackgroundAccess. */
  background(input: GrantBinding) {
    const binding = this.#binding(input);
    const access: BackgroundAccess = {
      kind: 'scoped-account' as const,
      pin: { ...this.#pin },
      fetch: (path, init) => this.#request(binding, path, init, false, true),
      admit: (signal: AbortSignal, since?: number) =>
        this.#allowance.admit(
          AbortSignal.any([signal, this.#stop.signal, binding.login.networkSignal]),
          since,
        ),
    };
    return Object.freeze({
      ...access,
      availability: this.#allowance.manual,
      forManualCommand: (): BackgroundAccess => {
        let first = true;
        return {
          ...access,
          admit: (signal, since) => {
            if (!first) return access.admit(signal, since);
            first = false;
            return access.admit(signal, this.#allowance.takeManualStart());
          },
        };
      },
    });
  }
  async #post(
    path: string,
    body: string | Uint8Array<ArrayBuffer>,
    token: string,
    type: string,
    signal: AbortSignal,
    background = false,
  ) {
    for (let attempt = 0; ; attempt++) {
      signal.throwIfAborted();
      // A background request goes only if the places rule that admitted it still holds now; sync may
      // have taken places while it was being built and signed (phase 578).
      if (background && !this.#allowance.dispatch()) throw new BackgroundHeldBack();
      const { cost, refunded } = requestCost(path),
        ended = cost ? this.#allowance.sent(cost, refunded) : undefined;
      let response: Response;
      try {
        response = await this.#fetch(new URL(path, this.#pin.origin), {
          method: 'POST',
          headers: {
            'Content-Type': type,
            Authorization: 'Bearer ' + token,
            ...(path === notificationPath ? { 'X-Done-Notification-Events': '2' } : {}),
          },
          body,
          signal,
          credentials: 'omit',
          cache: 'no-store',
          redirect: 'error',
        });
      } catch (cause) {
        // Stopped by its own signal, the service may still be working on it; a connection that
        // failed on its own most likely never reached it.
        ended?.(signal.aborted ? 'stopped' : 'failed');
        throw cause;
      }
      ended?.(response.status === 429 ? 'refused' : 'answered');
      if (signal.aborted) {
        await response.body?.cancel();
        signal.throwIfAborted();
      }
      // A background request's refusal comes back at once: its caller waits on the allowance and
      // signs a fresh request, where waiting here would hold signed bytes (phase 578).
      if (response.status !== 429 || background || attempt >= 2) return response;
      const text = await smallBody(response, signal);
      if (refusal(JSON.parse(text)) !== 'capacity')
        return new Response(text, { status: response.status, headers: response.headers });
      // This explicit refusal has not executed the request. Retry its exact bytes, including
      // a grant finish proof, rather than creating another challenge or discarding a valid grant.
      await new Promise<void>((resolve, reject) => {
        const abort = () => {
          clearTimeout(timer);
          signal.removeEventListener('abort', abort);
          reject(signal.reason);
        };
        const timer = setTimeout(
          () => {
            signal.removeEventListener('abort', abort);
            resolve();
          },
          1000 * (attempt + 1),
        );
        signal.addEventListener('abort', abort, { once: true });
        if (signal.aborted) abort();
      });
    }
  }
  async #acquire(
    binding: GrantBinding,
    auth: NonNullable<Awaited<ReturnType<Login['authorization']>>>,
    signal: AbortSignal,
  ) {
    const begin = await this.#post(
      '/account/grant/v1/begin',
      JSON.stringify(binding.scope),
      auth.token,
      'application/json',
      signal,
    );
    const value = JSON.parse(await smallBody(begin, signal));
    const denied = refusal(value);
    if (denied) throw new GrantDenied(denied);
    const v = closed(value, ['ok', 'stage', 'challenge']);
    if (!begin.ok || v['ok'] !== true || v['stage'] !== 'challenge')
      throw Error('Invalid grant challenge');
    const c = closed(v['challenge'], [
      'v',
      'pin',
      'accountId',
      'sessionId',
      'scope',
      'head',
      'actions',
      'challengeId',
      'expiresAt',
    ]) as unknown as GrantChallenge;
    if (
      JSON.stringify(parseAuthorityPin(c.pin)) !== JSON.stringify(this.#pin) ||
      c.accountId !== auth.accountId ||
      c.sessionId !== auth.sessionId ||
      JSON.stringify(parseGrantScope(c.scope)) !== JSON.stringify(binding.scope) ||
      c.expiresAt <= Date.now() ||
      c.expiresAt > Date.now() + GRANT_CHALLENGE_MS + 60000 ||
      JSON.stringify(c.actions) !== JSON.stringify(grantActions(binding.scope))
    )
      throw Error('Grant identity changed');
    const message = grantMessage(c);
    signal.throwIfAborted();
    const signature = await binding.sign(message);
    signal.throwIfAborted();
    const end = await this.#post(
      '/account/grant/v1/finish',
      JSON.stringify({ challengeId: c.challengeId, signature }),
      auth.token,
      'application/json',
      signal,
    );
    const result = JSON.parse(await smallBody(end, signal)),
      rejected = refusal(result);
    if (rejected) throw new GrantDenied(rejected);
    const r = closed(result, ['ok', 'stage', 'grantToken', 'expiresAt', 'scope']);
    if (
      !end.ok ||
      r['ok'] !== true ||
      r['stage'] !== 'granted' ||
      JSON.stringify(parseGrantScope(r['scope'])) !== JSON.stringify(binding.scope) ||
      !Number.isSafeInteger(r['expiresAt']) ||
      (r['expiresAt'] as number) <= Date.now() ||
      (r['expiresAt'] as number) > Date.now() + GRANT_LIFETIME_MS + 60000
    )
      throw Error('Invalid grant');
    return { token: accountIdentifier(r['grantToken']), expires: r['expiresAt'] as number };
  }
  async #request(
    binding: GrantBinding,
    path: string,
    init: RequestInit,
    streaming = false,
    background = false,
  ): Promise<Response> {
    if (
      (streaming ? path !== notificationPath : routes[path] !== binding.scope.kind) ||
      init.method !== 'POST'
    )
      throw Error('Wrong grant route');
    // Snapshot before any await: a retry must not observe caller mutation or rebuild a semantic write.
    const body =
      typeof init.body === 'string'
        ? init.body
        : init.body instanceof Uint8Array
          ? new Uint8Array(init.body)
          : null;
    const type = new Headers(init.headers).get('Content-Type');
    if (body === null || !['application/json', 'application/octet-stream'].includes(type ?? ''))
      throw Error('Unsupported grant request');
    // Streaming has a handshake deadline, not a total lifetime deadline. The caller and
    // login still own cancellation after headers arrive.
    const deadline = new AbortController();
    const handshake = streaming ? setTimeout(() => deadline.abort(), 10000) : undefined;
    const signal = AbortSignal.any([
      this.#stop.signal,
      binding.login.networkSignal,
      ...(init.signal ? [init.signal] : []),
      streaming ? deadline.signal : AbortSignal.timeout(scopedRequestTimeoutMs(path)),
    ]);
    let renewed = false,
      retried = false;
    try {
      for (;;) {
        signal.throwIfAborted();
        const auth = await until(binding.login.authorization(), signal);
        signal.throwIfAborted();
        if (!auth) {
          if (
            ['connect', 'reconnect', 'signed-out', 'sign-out-pending'].includes(
              binding.login.getSnapshot(),
            )
          )
            throw new NetworkSignInRequired();
          throw new NetworkLoginUnavailable(binding.login.getProblem?.());
        }
        const key = JSON.stringify([auth.accountId, auth.sessionId, binding.scope]);
        try {
          let grant = this.#cache.get(key);
          if (!grant || grant.expires <= Date.now() + 1000) {
            let pending = this.#flights.get(key);
            if (!pending) {
              pending = this.#acquire(binding, auth, signal);
              this.#flights.set(key, pending);
              void pending
                .finally(() => {
                  if (this.#flights.get(key) === pending) this.#flights.delete(key);
                })
                .catch(() => {});
            }
            grant = await until(pending, signal);
            signal.throwIfAborted();
            // This owner uses at most enrollment and workspace scopes. Bound stale-session entries.
            if (this.#cache.size >= 4) this.#cache.delete(this.#cache.keys().next().value!);
            this.#cache.set(key, grant);
          }
          const response = await this.#post(path, body, grant.token, type!, signal, background);
          if (streaming && response.ok) {
            if (
              response.headers.get('Content-Type')?.split(';')[0] !== 'text/event-stream' ||
              !response.body
            ) {
              await response.body?.cancel();
              throw Error('Invalid notification stream');
            }
            return response;
          }
          if (response.ok || ![401, 403, 409, 429, 503].includes(response.status)) return response;
          const text = await smallBody(response, signal),
            reason = refusal(JSON.parse(text));
          if (!reason)
            return new Response(text, { status: response.status, headers: response.headers });
          // A late denial must not evict a different grant acquired by another request.
          if (reason !== 'capacity' && this.#cache.get(key)?.token === grant.token)
            this.#cache.delete(key);
          if (reason === 'grant-required' && !retried) {
            retried = true;
            continue;
          }
          throw new GrantDenied(reason);
        } catch (cause) {
          if (cause instanceof GrantDenied && cause.reason === 'access-required' && !renewed) {
            renewed = true;
            binding.login.rejectAccess(auth.token);
            continue;
          }
          if (cause instanceof GrantDenied && cause.reason === 'sign-in-required') {
            binding.login.rejectAccess(auth.token, true);
            throw new NetworkSignInRequired();
          }
          if (cause instanceof GrantDenied && cause.reason === 'authority-changed')
            throw new NetworkAuthorityChanged();
          if (cause instanceof GrantDenied && cause.reason === 'capacity')
            throw new NetworkThrottled();
          throw cause;
        }
      }
    } finally {
      clearTimeout(handshake);
      if (body instanceof Uint8Array) body.fill(0);
    }
  }
}
/** An authorization refusal the transport does not resolve itself. `reason` is unsigned. */
export class GrantDenied extends Error {
  constructor(readonly reason: string) {
    super('Account authorization refused: ' + reason);
  }
}
