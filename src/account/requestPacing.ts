/** A device-side estimate of the account service's request allowance for this device's login session
 * (phase 578), kept by the scoped transport from the requests it sends itself, so that history's
 * background requests use only what sync leaves.
 *
 * The service allows each login session a burst of requests, refilled at a steady rate, with a few
 * at once (account-service/requestBudget.ts). Sync is never paced: it is sent at once and only
 * counted. A background request waits, before it is built and signed, until a rule admits it:
 * - normally, when it can start and still leave sync `reserve` units and three of the four places;
 * - by the floor, once it has waited a second, whatever the estimate says about units, at most
 *   once a second, with the same places: steady sync traffic slows history and cannot stop it;
 * - by the last-place floor, once it has waited `lastPlaceMs`, in the last free place (at most three
 *   in flight), whatever the units, at most once in that long: sync that keeps three places busy
 *   without a gap slows history and cannot stop it either.
 * The places rule that admitted a request is checked again the moment the transport is about to
 * send it (`dispatch`); if it no longer holds the request is not sent, nothing is charged, and its
 * admission is given back without counting as a start.
 *
 * The estimate is conservative, with named exceptions (phase 578's record): it starts empty, it
 * charges a request when it is sent, it keeps a request the device stopped as in flight for 10 s,
 * a refusal for capacity empties it, and its units never fall below what its own requests still out
 * could take. What it cannot see: other clients of the same login session; a stopped request the
 * service is still working on after 10 s (it releases the place only once that work settles); the
 * gap between when the device sends and when the service counts; a service deployed with other
 * numbers; other accounts on the service. Every wait is computed from it and woken by its changes;
 * there is no polling and no count of attempts. */

/** The service's per-session allowance: `sessionBurst`, `sessionPerSecond` and `sessionActive` of
 * REQUEST_LIMITS in account-service/requestBudget.ts. A copy, since product code does not import
 * the service; test/historyReadPacing.test.ts fails when the two differ. */
export const SESSION_ALLOWANCE = Object.freeze({ burst: 120, perSecond: 16, active: 4 });

/** How background requests share the allowance with sync. These are phase 578's own choices, with
 * the reasons in its record. */
export const BACKGROUND_PACING = Object.freeze({
  /** Units the estimate keeps for sync: a background request starts only if at least this many
   * remain once it has taken its own. Half the burst, as the investigation's prototype kept. */
  reserve: 60,
  /** Background requests at once. History sends one at a time. */
  active: 1,
  /** A background request starts only while at most this many of this transport's requests are in
   * flight, so that once it has started a place is still free for sync, and sync can hold three of
   * the four. */
  startActive: 2,
  /** After a background request has waited this long, and at most once in this long, it may start
   * whatever the estimate says about units (the places rule still holds): the floor that keeps
   * history going under steady sync traffic. It can take the last unit sync wanted; that is its
   * cost, at most one unit a second. */
  floorMs: 1000,
  /** After a background request has waited this long, and at most once in this long, it may take
   * the last free place (at most three of this transport's requests in flight), whatever the
   * units: so that sync keeping three places busy without a gap cannot stop history for good. The
   * operator's decision ("Yes, after 10 s", 2026-11-29), on the coordinating session's
   * recommendation; ten seconds is that session's judgement, not a measurement: long enough that
   * ordinary overlap never reaches it, short enough that a command still moves. Its cost: sync
   * wanting a fourth request at once while that one is out is refused, at most once in this long.
   * Infinity turns it off. */
  lastPlaceMs: 10_000,
  /** How long a request the device stopped before its response still counts as in flight: the
   * service may still be working on it, up to its own 10 s request timer
   * (account-service/scoped-http.ts), and sometimes longer (see above). */
  lingerMs: 10_000,
});

/** How a request sent through the estimate ended. */
export type RequestEnd =
  /** A response arrived; the service released its place before it answered. */
  | 'answered'
  /** HTTP 429: refused for capacity, before the service counted it. */
  | 'refused'
  /** Stopped by the device (its signal: a deadline, a stop) before a response: the service may have
   * counted it, and may still be working on it. */
  | 'stopped'
  /** The connection failed with no response and no stop: the request most likely never reached
   * the service, or the service is no longer answering it. It keeps its charge but not its place. */
  | 'failed';

/** Which rule admitted a background request; the same rule is checked again when it is sent. */
type Rule = 'normal' | 'floor' | 'last-place';

interface Waiter {
  since: number;
  grant(release: () => void): void;
}

export class RequestAllowance {
  /** Starts empty: what this session spent before this estimate existed (an earlier owner, a
   * reload) is unknown. */
  #tokens = 0;
  #at = performance.now();
  #active = 0;
  /** What the requests on the wire were charged. */
  #activeCost = 0;
  /** Requests the device stopped, each kept as in flight until `until`. */
  #lingering: { until: number; cost: number }[] = [];
  #held = 0;
  /** When the last background request started; a grant given back at dispatch does not count. */
  #last = -Infinity;
  /** The background request admitted and not yet released, with what to restore if it is given
   * back and whether it has been sent. One at a time (`BACKGROUND_PACING.active`). */
  #permit: { rule: Rule; last: number; sent: boolean; givenBack: boolean } | undefined;
  #waiting: Waiter[] = [];
  #timer: ReturnType<typeof setTimeout> | undefined;

  #manualSince = performance.now();
  #manualListeners = new Set<() => void>();
  #manualTimer: ReturnType<typeof setTimeout> | undefined;
  #manualReady = false;

  /** Observing an opportunity takes no token or place. A manual command can use the time
   * its first request has already waited. Subsequent requests use ordinary pacing. */
  readonly manual = {
    ready: () => this.#opportunity(),
    subscribe: (fn: () => void) => {
      this.#manualListeners.add(fn);
      this.#updateManual();
      return () => {
        this.#manualListeners.delete(fn);
        if (!this.#manualListeners.size) clearTimeout(this.#manualTimer);
      };
    },
  };
  takeManualStart() {
    const since = this.#manualSince;
    this.#manualSince = performance.now();
    this.#updateManual();
    return since;
  }
  #opportunity() {
    if (this.#held || this.#waiting.length) return false;
    return this.#decision(performance.now(), this.#manualSince).rule !== undefined;
  }
  #updateManual() {
    clearTimeout(this.#manualTimer);
    if (!this.#manualListeners.size) return;
    const now = performance.now();
    const possible =
      !this.#held && !this.#waiting.length ? this.#decision(now, this.#manualSince) : undefined;
    const ready = !!possible?.rule;
    if (possible && !ready && Number.isFinite(possible.at))
      this.#manualTimer = setTimeout(() => this.#updateManual(), Math.max(1, possible.at - now));
    if (ready === this.#manualReady) return;
    this.#manualReady = ready;
    for (const listener of this.#manualListeners) {
      try {
        listener();
      } catch {
        // A view cannot interrupt request accounting or a queued background admission.
      }
    }
  }

  /** Refills, and keeps the units at or above minus what this transport's own requests still out
   * (and stopped ones still kept) could take: the service never holds less than nothing, so neither
   * does the estimate, once those are counted. Returns the requests in flight. */
  #settle(now: number) {
    this.#tokens = Math.min(
      SESSION_ALLOWANCE.burst,
      this.#tokens + (Math.max(0, now - this.#at) * SESSION_ALLOWANCE.perSecond) / 1000,
    );
    this.#at = Math.max(this.#at, now);
    let pending = this.#activeCost,
      kept = 0;
    for (const stopped of this.#lingering)
      if (stopped.until > now) {
        pending += stopped.cost;
        kept++;
      }
    this.#tokens = Math.max(this.#tokens, -pending);
    return this.#active + kept;
  }
  /** Forgets stopped requests whose time is over. */
  #prune(now: number) {
    this.#lingering = this.#lingering.filter((stopped) => stopped.until > now);
  }

  /** One request goes on the wire, sync or background. Its `cost` is charged at once, as the service
   * charges it on arrival; `refunded` is the part of it a refusal for capacity is known to give back.
   * Call what this returns once, when the request has ended. */
  sent(cost: number, refunded: number): (end: RequestEnd) => void {
    this.#settle(performance.now());
    this.#tokens -= cost;
    this.#active++;
    this.#activeCost += cost;
    this.#updateManual();
    let ended = false;
    return (end) => {
      if (ended) return;
      ended = true;
      const now = performance.now();
      this.#active--;
      this.#activeCost -= cost;
      // Refused for capacity: the session had less than one unit or no place left. Whatever the
      // estimate thought, it is empty now.
      if (end === 'refused') this.#tokens = Math.min(this.#tokens + refunded, 0);
      // Kept as in flight for a while. The list is pruned first, so it holds only stops whose time
      // is not over, whether or not any background request is waiting.
      else if (end === 'stopped') {
        this.#prune(now);
        this.#lingering.push({ until: now + BACKGROUND_PACING.lingerMs, cost });
      }
      this.#settle(now);
      this.#pump();
    };
  }

  /** Waits until one background request may start, and returns its release, to call once that
   * request's attempt has ended. Call it before the request is built and signed. `since` is when
   * this request first began waiting: a request held back at dispatch keeps its place in time.
   * Stops at once on `signal`. */
  admit(signal: AbortSignal, since = performance.now()): Promise<() => void> {
    return new Promise((resolve, reject) => {
      if (signal.aborted) return reject(signal.reason);
      const stop = () => {
        const at = this.#waiting.indexOf(waiter);
        if (at >= 0) this.#waiting.splice(at, 1);
        reject(signal.reason);
        this.#pump();
      };
      const waiter: Waiter = {
        since: Math.min(since, performance.now()),
        grant(release) {
          signal.removeEventListener('abort', stop);
          resolve(release);
        },
      };
      signal.addEventListener('abort', stop, { once: true });
      this.#waiting.push(waiter);
      this.#pump();
    });
  }

  /** The transport is about to send the admitted background request. True if the places rule that
   * admitted it still holds; otherwise the request must not be sent, and its admission no longer
   * counts as a start for either floor (its caller releases it and waits again), unless it was
   * already sent once under this admission (the transport sends again after a grant or access
   * refusal): that send was a start. A background request sent without an admission is checked
   * against the normal places rule. */
  dispatch(): boolean {
    const inFlight = this.#settle(performance.now()),
      permit = this.#permit;
    const limit =
      permit?.rule === 'last-place' ? SESSION_ALLOWANCE.active - 1 : BACKGROUND_PACING.startActive;
    if (inFlight <= limit) {
      if (permit) permit.sent = true;
      return true;
    }
    if (permit && !permit.sent && !permit.givenBack) {
      permit.givenBack = true;
      this.#last = permit.last;
    }
    return false;
  }

  /** Shared eligibility for a real waiter and the manual button. */
  #decision(now: number, since: number) {
    this.#prune(now);
    const inFlight = this.#settle(now),
      rate = SESSION_ALLOWANCE.perSecond / 1000,
      started = Math.max(this.#last, since),
      floorAt = started + BACKGROUND_PACING.floorMs,
      lastPlaceAt = started + BACKGROUND_PACING.lastPlaceMs;
    const room = inFlight <= BACKGROUND_PACING.startActive,
      lastPlace = inFlight <= SESSION_ALLOWANCE.active - 1;
    // The floors look at places, not units: the estimate is conservative, and under steady sync it
    // would never show one spare.
    const rule: Rule | undefined =
      room && this.#tokens - 1 >= BACKGROUND_PACING.reserve
        ? 'normal'
        : room && now >= floorAt
          ? 'floor'
          : lastPlace && now >= lastPlaceAt
            ? 'last-place'
            : undefined;
    const at = Math.min(
      room
        ? Math.min(floorAt, now + Math.max(0, BACKGROUND_PACING.reserve + 1 - this.#tokens) / rate)
        : Infinity,
      lastPlace ? lastPlaceAt : Infinity,
      ...this.#lingering.map((stopped) => stopped.until),
    );
    return { rule, at };
  }

  /** Grants the first waiter if a rule allows it now; otherwise sets one timer for the earliest
   * moment one could, without further requests. Every change to the estimate calls it again. */
  #pump() {
    this.#updateManual();
    clearTimeout(this.#timer);
    this.#timer = undefined;
    const waiter = this.#waiting[0];
    if (!waiter || this.#held >= BACKGROUND_PACING.active) return;
    const now = performance.now();
    const { rule, at } = this.#decision(now, waiter.since);
    if (rule) {
      this.#waiting.shift();
      this.#held++;
      const permit = { rule, last: this.#last, sent: false, givenBack: false };
      this.#permit = permit;
      this.#last = now;
      let released = false;
      waiter.grant(() => {
        if (released) return;
        released = true;
        this.#held--;
        if (this.#permit === permit) this.#permit = undefined;
        this.#pump();
      });
      this.#pump();
      return;
    }
    // Otherwise only a request ending can change the answer, and it calls this again.
    if (Number.isFinite(at)) this.#timer = setTimeout(() => this.#pump(), Math.max(1, at - now));
  }
}
