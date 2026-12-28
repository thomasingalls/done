// Candidate 1. Treat a packet's historical check and its current
// eligibility separately. Full sets of generated, opened facts only.
import { isDeepStrictEqual as same } from "node:util";
import { compare, type Fact, type Verdict } from "./replica";
import { documentProgram, type Command } from "./notes";

export type Proof = [string, string];
export type Event = Fact<Command> & { payload: { forks?: Proof[] } };
export const slot = (e: Event) => e.writer + "/" + e.pos;
export const names = (rows: Event[]) => rows.map((r) => r.id).sort();
export type Certificate = {
  event: Event;
  // Strict past, including older observations missing from the live projection.
  observed: Set<string>;
};
export function contradictions(facts: Event[]) {
  const slots = new Map<string, string[]>();
  for (const r of facts) {
    const k = slot(r),
      group = slots.get(k) ?? [];
    if (!group.includes(r.id)) group.push(r.id);
    slots.set(k, group);
  }
  return new Map([...slots].filter(([, ids]) => ids.length > 1).map(([k, ids]) => [k, ids.sort()]));
}

function checkOn(row: Event, prior: Event[]): Verdict {
  const own = prior.filter((p) => p.writer === row.writer);
  if (own.length !== row.pos - 1 || own.some((r, i) => r.pos !== i + 1)) return "blocked";
  return compare(documentProgram, { author: row.writer, prior }, row.payload);
}

// Recheck the *same signed command* against only the surviving part of
// the author's observation. No concurrent events get inserted into that
// check. Keep an unbroken publishing prefix even across non-writing events.
export function projectCut(certs: Certificate[], excluded: ReadonlySet<string>) {
  const prior: Event[] = [],
    status = new Map<string, Verdict>();
  for (const { event, observed } of certs) {
    const { id, payload } = event;
    if (excluded.has(slot(event))) {
      status.set(id, "fork");
      continue;
    }
    const surviving = prior.filter((r) => observed.has(r.id));
    const originally = new Set(payload.source);
    if (
      surviving.some((r) => !originally.has(r.id)) ||
      (surviving.length !== originally.size && checkOn(event, surviving) !== "admit")
    ) {
      status.set(id, "blocked");
      continue;
    }
    status.set(id, "admit");
    prior.push(event);
  }
  return { prior, status };
}

// A signature on a contrary position authorizes exclusion only. Never
// integrate its frame or require its proposed dependencies to be available.
function declared(event: Event, byId: Map<string, Event>, certs: Certificate[]) {
  const { source, forks = [] } = event.payload;
  const chosen = new Set(source);
  const selection = certs.filter((c) => chosen.has(c.event.id));
  const observed = historyOf(certs, chosen);
  const past = certs.filter((c) => observed.has(c.event.id));
  const invalid = "invalid" as const;
  if (!same(names(selection.map((c) => c.event)), source) || !Array.isArray(forks)) return invalid;
  const cut = new Set<string>();
  for (const pair of forks) {
    if (!Array.isArray(pair) || pair.length !== 2 || !pair.every((id) => typeof id === "string"))
      return invalid;
    const [l, r] = pair;
    if (l >= r || (!observed.has(l) && !observed.has(r))) return invalid;
    const a = byId.get(l),
      b = byId.get(r);
    if (!a || !b) return "waiting" as const;
    if (slot(a) !== slot(b) || cut.has(slot(a))) return invalid;
    cut.add(slot(a));
  }
  // A witnessed omission is monotone. No descendant may silently drop a
  // known dispute, or combine a pair of branches into one live namespace.
  for (const c of past)
    for (const [id] of c.event.payload.forks ?? []) {
      if (!cut.has(slot(byId.get(id)!))) return invalid;
    }
  for (const s of contradictions(past.map((c) => c.event)).keys()) if (!cut.has(s)) return invalid;
  const prior = cut.size ? projectCut(past, cut).prior : past.map((c) => c.event);
  if (!same(names(prior), source)) return invalid;
  return { observed, prior };
}

export function historyOf(certs: Certificate[], chosen: Set<string>) {
  const observed = new Set(chosen);
  for (const c of certs) if (chosen.has(c.event.id)) for (const id of c.observed) observed.add(id);
  return observed;
}

// Topological induction. Each declared packet must pass at its own source
// before it can contribute to another source, even if its slot is disputed.
export function independently(facts: Event[]) {
  const unique = new Map(facts.map((f) => [f.id, f]));
  const certs: Certificate[] = [],
    historic = new Map<string, Verdict>();
  const pending = [...unique.values()].sort((a, b) => (a.id < b.id ? -1 : 1));
  while (pending.length) {
    const i = pending.findIndex((f) => f.payload.source.every((id) => historic.has(id)));
    if (i < 0) break;
    const event = pending.splice(i, 1)[0]!;
    const {
      id,
      payload: { source },
    } = event;
    if (source.some((k) => historic.get(k) === "waiting")) {
      historic.set(id, "waiting");
      continue;
    }
    if (source.some((k) => historic.get(k) !== "admit")) {
      historic.set(id, "blocked");
      continue;
    }
    const at = declared(event, unique, certs);
    if (typeof at === "string") {
      historic.set(id, at);
      continue;
    }
    const v = checkOn(event, at.prior);
    historic.set(id, v);
    if (v === "admit") certs.push({ event, observed: at.observed });
  }
  for (const r of pending) historic.set(r.id, "waiting");
  return { certs, historic };
}
export function resolve(facts: Event[]) {
  const checked = independently(facts);
  const forks = contradictions(facts);
  const { prior, status } = projectCut(checked.certs, new Set(forks.keys()));
  for (const { id } of facts) if (!status.has(id)) status.set(id, checked.historic.get(id)!);
  // Two different authenticated records suffice for the existing fork
  // stop. Neither has to be allowed to contribute any native writing.
  for (const ids of forks.values()) for (const id of ids) status.set(id, "fork");
  return { ...checked, prior, status, forks };
}
