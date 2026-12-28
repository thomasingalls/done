import { Y } from '../../../../../src/crdt/yjs';
import { hash } from '../mailbox/facts';

export type Op =
  | ['move', string, string]
  | ['node', string]
  | ['put', string, string, string]
  | ['erase', string, string]
  | ['undo', string];
export type Atom = { id: string; who: string; stamp: string; op: Op };
export type Index = Map<string, Atom>;
export type Rule = (x: Atom) => boolean;
export const valid = (x: unknown): x is string => typeof x === 'string' && /^[a-f0-9]{64}$/.test(x);
export function make(who: string, stamp: string, op: Op): Atom {
  if (
    !who ||
    !stamp ||
    typeof who !== 'string' ||
    typeof stamp !== 'string' ||
    !Array.isArray(op) ||
    !op.every((x) => typeof x === 'string')
  )
    throw Error('header');
  const good =
    op[0] === 'move'
      ? op.length === 3 && valid(op[1]) && valid(op[2]) && op[1] !== op[2]
      : op[0] === 'node'
        ? op.length === 2 && !!op[1]
        : op[0] === 'put'
          ? op.length === 4 &&
            valid(op[1]) &&
            (!op[2] || valid(op[2])) &&
            [...op[3]].length === 1 &&
            !/^[\uD800-\uDFFF]$/.test(op[3])
          : op[0] === 'erase'
            ? op.length === 3 && valid(op[1]) && valid(op[2])
            : op[0] === 'undo' && op.length === 2 && valid(op[1]);
  if (!good) throw Error('command');
  return { id: hash(['trial', who, stamp, op]), who, stamp, op: [...op] as Op };
}
export function needs({ op }: Atom): string[] {
  switch (op[0]) {
    case 'node':
      return [];
    case 'put':
      return op[2] ? [op[1], op[2]] : [op[1]];
    case 'move':
    case 'erase':
      return [op[1], op[2]];
    case 'undo':
      return [op[1]];
  }
}
// Called only when all named parents are admitted.
export function compatible({ who, op }: Atom, ok: Index) {
  if (op[0] === 'node') return true;
  const x = ok.get(op[1])!;
  if (op[0] === 'undo') return x.who === who && ['put', 'erase'].includes(x.op[0]);
  if (x.op[0] !== 'node') return false;
  if (op[0] === 'move') return ok.get(op[2])!.op[0] === 'node';
  if (!op[2]) return true;
  const y = ok.get(op[2])!;
  return y.op[0] === 'put' && y.op[1] === op[1];
}
export function replay(xs: Atom[], allowed: Rule = () => true) {
  const ok: Index = new Map(),
    rest: Index = new Map(),
    no = new Set<string>();
  for (const x of xs) {
    const item = make(x.who, x.stamp, x.op);
    if (item.id !== x.id) throw Error('name');
    if (!allowed(item)) no.add(item.id);
    else rest.set(item.id, item);
  }
  let changed;
  do {
    changed = false;
    for (const [id, x] of rest) {
      const refs = needs(x);
      if (refs.some((k) => no.has(k))) no.add(id);
      else if (refs.some((k) => !ok.has(k))) continue;
      else if (compatible(x, ok)) ok.set(id, x);
      else no.add(id);
      rest.delete(id);
      changed = true;
    }
  } while (changed);
  return { ok, no, waiting: new Set(rest.keys()) };
}
// Deterministic forest traversal. Tombstoned anchors still order their children.
export function render(ok: Index) {
  const off = new Set<string>(),
    hidden = new Set<string>(),
    after = new Map<string, string[]>(),
    out = new Map<string, string>();
  for (const { op, id } of ok.values()) {
    if (op[0] === 'undo') off.add(op[1]);
    if (op[0] === 'put') {
      const key = op[2] || op[1],
        list = after.get(key) ?? [];
      list.push(id);
      after.set(key, list);
    }
  }
  for (const { op, id } of ok.values()) if (op[0] === 'erase' && !off.has(id)) hidden.add(op[2]);
  for (const root of [...ok.keys()].sort())
    if (ok.get(root)!.op[0] === 'node') {
      let s = '';
      const stack = [...(after.get(root) ?? [])].sort().reverse();
      while (stack.length) {
        const id = stack.pop()!;
        if (!hidden.has(id) && !off.has(id)) s += ok.get(id)!.op[3]!;
        stack.push(...(after.get(id) ?? []).sort().reverse());
      }
      out.set(root, s);
    }
  return out;
}
export function materialize(ok: Index) {
  const d = new Y.Doc({ gc: false });
  try {
    d.clientID = 17;
    for (const [id, t] of render(ok)) d.getMap('notes').set(id, new Y.Text(t));
    return Y.encodeStateAsUpdate(d);
  } finally {
    d.destroy();
  }
}

// Illustrative display policy only. Keep the commands even on a cycle.
export function parents(ok: Index) {
  const out = new Map<string, string>();
  for (const id of [...ok.keys()].sort()) {
    const { op } = ok.get(id)!;
    if (op[0] !== 'move' || out.has(op[1])) continue;
    let current: string | undefined = op[2];
    while (current && current !== op[1]) current = out.get(current);
    if (!current) out.set(op[1], op[2]);
  }
  return out;
}
