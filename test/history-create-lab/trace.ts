type Entry = [number, string, ...Array<string | number | boolean>];
const rows: Entry[] = [];
let enabled = false;
let dropped = 0;
let site = '';
let next = 0;
const waiters = new Map<string, () => void>();

export const trace = {
  start() {
    rows.length = 0;
    dropped = 0;
    enabled = true;
  },
  dump() {
    return { rows, dropped };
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
  enqueue(kind: string) {
    const id = ++next;
    this.mark('queue-entry', id, site || kind);
    return id;
  },
};
Object.assign(globalThis, { __createLab: trace });
