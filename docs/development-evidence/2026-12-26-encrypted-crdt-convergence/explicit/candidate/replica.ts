// A full-history executable reference. Generated, typed envelopes only.
import { isDeepStrictEqual as same } from "node:util";
import { Y, hasPendingUpdates } from "../../../../../src/crdt/yjs";
import { channel } from "../bridge/basis.mjs";
import { inspect } from "../original";

export const clients = { A: 73, A2: 72, B: 74, C: 75, C2: 76, spare: 77 };
export type Writer = keyof typeof clients;
export type Link = { slot: string; role: string; event: string; offset: number };
export type Body<C> = { source: string[]; command: C; frame: string; links: Link[] };
export type Fact<C> = { id: string; writer: Writer; pos: number; payload: Body<C> };
export type Keys = ReturnType<typeof channel>;
export type Verdict = "admit" | "waiting" | "fork" | "invalid" | "blocked" | "impossible";
export type Context<C> = { author: Writer; prior: Fact<C>[] };
export type Program<C> = {
  // Restrict the declared rights, operation class and target scope.
  target: (ctx: Context<C>, body: Body<C>) => void;
  issue: (ctx: Context<C>, command: C) => string;
};
export const encode = (bytes: Uint8Array) => Buffer.from(bytes).toString("base64");
export const decode = (frame: string) => new Uint8Array(Buffer.from(frame, "base64"));
export function check(value: unknown): asserts value {
  if (!value) throw Error("invalid");
}
export function apply(d: Y.Doc, frame: string, origin: unknown = "remote") {
  if (!frame) return;
  Y.applyUpdate(d, decode(frame), origin);
  check(!hasPendingUpdates(d));
}
export function empty() {
  const d = new Y.Doc({ gc: false });
  d.getText("body");
  d.getMap("notes");
  return d;
}
export function withView<C, T>(prior: Fact<C>[], f: (d: Y.Doc) => T) {
  const doc = empty();
  try {
    for (const r of prior) apply(doc, r.payload.frame);
    return f(doc);
  } finally {
    doc.destroy();
  }
}
export function capture(d: Y.Doc, request: () => void) {
  const out: Uint8Array[] = [];
  const take = (u: Uint8Array) => {
    out.push(u);
  };
  d.on("update", take);
  try {
    request();
    check(out.length === 1 && !hasPendingUpdates(d));
    return encode(out[0]!);
  } finally {
    d.off("update", take);
  }
}

// Addresses are fixed only within this candidate's nonforking writer lifetimes.
// Everything referring to an earlier native cell also names its creating event.
export function addresses<C>(prior: Fact<C>[]) {
  const cells = new Map<string, { event: string; offset: number }>();
  for (const f of prior) {
    if (!f.payload.frame) continue;
    let offset = 0;
    for (const name of inspect(decode(f.payload.frame)).made.keys()) {
      check(!cells.has(name));
      cells.set(name, { event: f.id, offset: offset++ });
    }
  }
  return cells;
}
export function refs<C>({ author, prior }: Context<C>, frame: string) {
  if (!frame) return [];
  const cells = addresses(prior),
    { made, required } = inspect(decode(frame));
  const client = clients[author];
  let clock = 0;
  while (cells.has(client + ":" + clock)) clock++;
  for (const k of made.keys()) check(k === client + ":" + clock++);
  return required.map((e) => {
    const target = cells.get(e.slot);
    check(target);
    return { ...e, ...target };
  });
}

function structurallyValid<C>(program: Program<C>, ctx: Context<C>, body: Body<C>) {
  check(same(refs(ctx, body.frame), body.links));
  program.target(ctx, body);
  withView(ctx.prior, (d) => apply(d, body.frame));
}
export function compare<C>(program: Program<C>, ctx: Context<C>, body: Body<C>) {
  try {
    structurallyValid(program, ctx, body);
  } catch {
    return "invalid" as const;
  }
  try {
    if (program.issue(ctx, body.command) === body.frame) return "admit" as const;
  } catch {
    /* no such command in this replay */
  }
  return "impossible" as const;
}

// Recompute admission from the set. Never keep the first arrival as the winner.
export function evaluate<C>(program: Program<C>, facts: Fact<C>[]) {
  const status = new Map<string, Verdict>(),
    slots = new Map<string, Fact<C>[]>();
  for (const r of facts) {
    const k = r.writer + "/" + r.pos,
      group = slots.get(k) ?? [];
    group.push(r);
    slots.set(k, group);
  }
  for (const group of slots.values())
    if (group.length > 1) for (const r of group) status.set(r.id, "fork");
  const prior: Fact<C>[] = [];
  const pending = facts.filter((r) => !status.has(r.id)).sort((a, b) => (a.id < b.id ? -1 : 1));
  while (pending.length) {
    const i = pending.findIndex((r) => r.payload.source.every((id) => status.has(id)));
    if (i < 0) break;
    const r = pending.splice(i, 1)[0]!;
    const { source } = r.payload;
    if (source.some((id) => status.get(id) !== "admit")) {
      status.set(r.id, "blocked");
      continue;
    }
    const ids = new Set(source);
    const selected = prior.filter((row) => ids.has(row.id));
    const own = selected.filter((row) => row.writer === r.writer);
    if (
      !same([...ids].sort(), source) ||
      own.length !== r.pos - 1 ||
      own.some((row, j) => row.pos !== j + 1) ||
      selected.some((row) => row.payload.source.some((id) => !ids.has(id)))
    ) {
      status.set(r.id, "invalid");
      continue;
    }
    const decision = compare(program, { author: r.writer, prior: selected }, r.payload);
    status.set(r.id, decision);
    if (decision === "admit") prior.push(r);
  }
  for (const r of pending) status.set(r.id, "waiting");
  return { status, prior };
}

export class Replica<C> {
  private readonly facts = new Map<string, { wire: Buffer; fact: Fact<C> }>();
  constructor(
    readonly writer: Writer,
    private readonly program: Program<C>,
    private readonly open: Keys["open"],
    private readonly sign: (position: number, body: Body<C>) => Buffer,
  ) {}
  receive(...input: Buffer[]) {
    // Authentication precedes deduplication. No alias to the caller's bytes.
    for (const item of input) {
      const wire = Buffer.from(item);
      const fact: Fact<C> = this.open(wire);
      check(
        Array.isArray(fact.payload.source) &&
          fact.payload.source.every((x) => typeof x === "string"),
      );
      if (!this.facts.has(fact.id)) this.facts.set(fact.id, { wire, fact });
    }
  }
  packets() {
    return [...this.facts.values()].map((e) => Buffer.from(e.wire));
  }
  state() {
    return evaluate(this.program, structuredClone([...this.facts.values()].map((e) => e.fact)));
  }
  edit(command: C) {
    const { prior } = this.state(),
      ctx = { author: this.writer, prior };
    const position = 1 + prior.filter((f) => f.writer === this.writer).length;
    check(
      ![...this.facts.values()].some(
        (e) => e.fact.writer === this.writer && e.fact.pos >= position,
      ),
    );
    const frame = this.program.issue(ctx, command);
    const wire = this.sign(position, {
      source: prior.map((e) => e.id).sort(),
      command,
      frame,
      links: refs(ctx, frame),
    });
    this.receive(wire);
    const { id } = this.open(wire);
    check(this.state().status.get(id) === "admit");
    return { id, wire };
  }
}

export function group<C>(program: Program<C>, single = false) {
  // Harness controls the credential factory. Replicas only receive their own signer.
  const keys = channel(single);
  const device = (who: Writer) =>
    new Replica(who, program, keys.open, (pos, body) => keys.seal(who, pos, body));
  return { keys, device };
}
