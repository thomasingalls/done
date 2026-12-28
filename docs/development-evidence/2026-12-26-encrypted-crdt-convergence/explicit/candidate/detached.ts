// A content-free petition occupies the writer's logical position 1 once
// the independent approval is present. It creates no Yjs struct.
import { generateKeyPairSync, sign } from "node:crypto";
import { bytes } from "../bridge/basis.mjs";
import { shape, verifyFresh, approved, type Letter, type Scope, type Seal } from "./grant";
import { check, clients, encode } from "./replica";
import { resolve, restart, spareView, type Event } from "./isolation";
import { proposal, read } from "./continuation";
import type { Command } from "./notes";

type Body = Event["payload"] & { afterLoss?: string };
type Roster = "A" | "A2" | "B" | "C";
type Grant = { id: string; pk: string; reserve: boolean };
const statement = (doc: string, pk: string, reserve: boolean) => ({
  kind: "permit",
  doc,
  parent: "C",
  generation: 1,
  client: clients.C2,
  ...(reserve ? { reserve: clients.spare } : {}),
  pk,
});
const claim = (doc: string, request: string, pos: number, body: Body) => ({
  kind: "use",
  doc,
  request,
  pos,
  body,
});

function verifyRequest(scope: Scope, r: Letter): Grant {
  const p = r.payload;
  check(r.writer === "C" && r.pos === 1 && typeof p.pk === "string");
  const reserve = "reserve" in p;
  if (reserve) check(p.reserve === clients.spare);
  const m = statement(scope.doc, p.pk, reserve);
  shape(p, [...Object.keys(m), "proof"]);
  check(
    p.kind === m.kind &&
      p.doc === m.doc &&
      p.parent === m.parent &&
      p.generation === m.generation &&
      p.client === m.client,
  );
  verifyFresh(p.pk, m, p.proof);
  return { id: r.id, pk: p.pk, reserve };
}
export function petition(scope: Scope, asCarol: Seal, reserve = false) {
  const { privateKey, publicKey } = generateKeyPairSync("ed25519");
  const pk = encode(publicKey.export({ type: "spki", format: "der" }));
  const signed = (m: object) => ({ ...m, proof: encode(sign(null, bytes(m), privateKey)) });
  const wire = asCarol(1, signed(statement(scope.doc, pk, reserve)));
  const { id } = verifyRequest(scope, scope.open(wire));
  return {
    wire,
    id,
    reserve,
    next: (pos: number, body: Body) => asCarol(pos, signed(claim(scope.doc, id, pos, body))),
  };
}
export function approve(scope: Scope, asOwner: Seal, wire: Buffer) {
  const { id } = verifyRequest(scope, scope.open(wire));
  return asOwner(1, { kind: "allow", doc: scope.doc, request: id });
}
function use(scope: Scope, r: Letter, g: Grant): Event {
  const p = r.payload;
  check(
    r.writer === "C" &&
      p.kind === "use" &&
      p.doc === scope.doc &&
      p.request === g.id &&
      p.pos === r.pos &&
      r.pos > 1,
  );
  const body = p.body as Body;
  const m = claim(scope.doc, g.id, r.pos, body);
  shape(p, [...Object.keys(m), "proof"]);
  verifyFresh(g.pk, m, p.proof);
  check(Array.isArray(body.source) && body.source.includes(g.id) && body.command.op !== "permit");
  const event: Event = { id: r.id, writer: "C2", pos: r.pos, payload: body };
  if (body.afterLoss !== undefined) {
    check(
      g.reserve &&
        r.pos === 3 &&
        typeof body.afterLoss === "string" &&
        body.command.op === "insert",
    );
    event[restart] = body.afterLoss;
  }
  return event;
}

export function inspect(scope: Scope, packets: readonly Buffer[]) {
  const rows = new Map<string, Letter>();
  for (const w of packets) {
    const r: Letter = scope.open(w);
    rows.set(r.id, r);
  }
  const facts: Event[] = [],
    petitions = new Map<string, Grant>(),
    yes = new Set<string>();
  const later: Letter[] = [],
    pending: string[] = [],
    rejected: string[] = [];
  for (const r of rows.values()) {
    try {
      switch (r.payload.kind) {
        case "permit":
          petitions.set(r.id, verifyRequest(scope, r));
          break;
        case "allow":
          yes.add(approved(scope, r));
          break;
        case "use":
          later.push(r);
          break;
        default: {
          const original = r as unknown as Event;
          check(r.payload.kind === undefined && ["A", "A2", "B", "C"].includes(r.writer));
          check(Array.isArray(original.payload.source) && original.payload.command.op !== "permit");
          facts.push(original);
        }
      }
    } catch {
      rejected.push(r.id);
    }
  }
  const grants = new Map<string, Grant>();
  for (const [id, g] of petitions) {
    if (!yes.has(id)) {
      pending.push(id);
      continue;
    }
    grants.set(id, g);
    facts.push({
      id,
      writer: "C2",
      pos: 1,
      payload: { command: { op: "permit" }, frame: "", links: [], source: [] },
    });
  }
  for (const id of yes) if (!petitions.has(id)) pending.push(id);
  for (const r of later) {
    const g = typeof r.payload.request === "string" && grants.get(r.payload.request);
    if (!g) {
      pending.push(r.id);
      continue;
    }
    try {
      facts.push(use(scope, r, g));
    } catch {
      rejected.push(r.id);
    }
  }
  const state = resolve(facts);
  return {
    display: read(state),
    state,
    facts,
    grants: [...grants.keys()].sort(),
    pending: pending.sort(),
    rejected: rejected.sort(),
  };
}

export type Device =
  | { writer: Roster; seal: Seal }
  | { writer: "C2"; holder: ReturnType<typeof petition> };
export function write(scope: Scope, packets: readonly Buffer[], device: Device, command: Command) {
  const { state, display, facts } = inspect(scope, packets);
  const { writer } = device;
  check(command.op !== "permit");
  if (command.op === "remove" || command.op === "write")
    check(display.unresolved?.container !== command.container);
  if (writer === "C2") check(state.status.get(device.holder.id) === "admit");
  const own = state.prior.filter((e) => e.writer === writer);
  const resumed = writer === "C2" && own.some((e) => e[restart] !== undefined);
  const pos = (own.at(-1)?.pos ?? 0) + 1;
  check(!facts.some((e) => e.writer === writer && e.pos >= pos));
  const body = resumed
    ? proposal({ ...state, prior: spareView(state.prior) }, "spare", command)
    : proposal(state, writer, command);
  const wire = writer === "C2" ? device.holder.next(pos, body) : device.seal(pos, body);
  const id: string = scope.open(wire).id;
  const after = inspect(scope, [...packets, wire]);
  check(
    after.state.status.get(id) === "admit" &&
      after.facts.some((e) => e.id === id && e.writer === writer),
  );
  return { wire, id };
}

export function resume(
  scope: Scope,
  packets: readonly Buffer[],
  holder: ReturnType<typeof petition>,
  text: string,
) {
  const { state, facts } = inspect(scope, packets);
  check(holder.reserve && state.status.get(holder.id) === "admit");
  check(!facts.some((e) => e.writer === "C2" && e.pos >= 3));
  const prev = facts.find((e) => e.writer === "C2" && e.pos === 2);
  check(prev && state.historic.get(prev.id) === "admit" && state.status.get(prev.id) === "blocked");
  // Carry the actual lost position into the evidence closure. Never copy
  // its native bytes or use the label of an unrelated disputed position.
  const body = proposal(state, "spare", { op: "insert", index: 0, text }, [prev.id]);
  const anchor = prev.payload.links.find(
    (l) =>
      (l.role === "left" || l.role === "right") &&
      [...state.forks.values()].some((ids) => ids.includes(l.event)),
  );
  check(anchor);
  const slot = [...state.forks.values()].find((ids) => ids.includes(anchor.event))!;
  const twin = slot.find((id) => id !== anchor.event)!;
  const forks = (body.forks ?? []).filter((pair) => !pair.some((id) => slot.includes(id)));
  forks.push(anchor.event < twin ? [anchor.event, twin] : [twin, anchor.event]);
  forks.sort(([l], [r]) => (l < r ? -1 : 1));
  const wire = holder.next(3, { ...body, afterLoss: prev.id, forks });
  const id: string = scope.open(wire).id;
  check(inspect(scope, [...packets, wire]).state.status.get(id) === "admit");
  return { id, wire };
}
