type Entry = [number, string, ...Array<string | number | boolean>];
const rows: Entry[] = [];
const aggregates = new Map<string, { count: number; ms: number }>();
let enabled = false;
let dropped = 0;
let site = '';
let next = 0;
const jobIds = new WeakMap<object, number>();
const waiters = new Map<string, () => void>();

export const trace = {
  start() {
    aggregates.clear();
    rows.length = 0;
    dropped = 0;
    enabled = true;
  },
  dump() {
    return { rows, dropped, aggregates: Object.fromEntries(aggregates) };
  },
  elapsed(tag: string, start: number) {
    if (!enabled) return;
    const value = aggregates.get(tag) ?? { count: 0, ms: 0 };
    value.count++;
    value.ms += performance.now() - start;
    aggregates.set(tag, value);
  },
  wait(tag: string) {
    return new Promise<void>((resolve) => waiters.set(tag, resolve));
  },
  mark(name: string, ...values: Array<string | number | boolean>) {
    if (!enabled) return;
    if (rows.length >= 100000) {
      dropped++;
      return;
    }
    rows.push([performance.timeOrigin + performance.now(), name, ...values]);
    waiters.get(name)?.();
    waiters.delete(name);
  },
  caller<T extends unknown[], R>(label: string, fn: (...args: T) => R) {
    return (...args: T) => this.at(label, () => fn(...args));
  },
  at<T>(label: string, call: () => T): T {
    if (!enabled) return call();
    const previous = site;
    if (!site) site = label;
    try {
      return call();
    } finally {
      site = previous;
    }
  },
  pageJob(job: { kind: string }, event: string) {
    if (!enabled) return;
    let id = jobIds.get(job);
    if (id === undefined) {
      id = ++next;
      jobIds.set(job, id);
    }
    this.mark(event, id, job.kind);
    if (event === 'grant' && job.kind === 'remote') {
      (globalThis as unknown as { __remoteBoundary?: (s: string) => void }).__remoteBoundary?.(
        String(id),
      );
    }
  },
  sync<T>(name: string, run: () => T): T {
    if (!enabled) return run();
    this.mark(name + '-start');
    try {
      return run();
    } finally {
      this.mark(name + '-end');
    }
  },
  enqueue(kind: string) {
    const id = ++next;
    this.mark('queue-entry', id, site || kind);
    return id;
  },
};
Object.assign(globalThis, { __createLab: trace });
