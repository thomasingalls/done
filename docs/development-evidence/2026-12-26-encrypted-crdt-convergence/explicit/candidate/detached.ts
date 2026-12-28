// A content-free petition occupies the writer's logical position 1 once
// the independent approval is present. It creates no Yjs struct.
import { generateKeyPairSync, sign } from "node:crypto";
import { bytes } from "../bridge/basis.mjs";
import { shape, verifyFresh, approved, type Letter, type Scope, type Seal } from "./grant";
import { check, clients, encode } from "./replica";
import { resolve, type Event } from "./isolation";
import { proposal, read } from "./continuation";
import type { Command } from "./notes";

type Body = Event["payload"];
type Roster = "A" | "A2" | "B" | "C";
type Grant = { id: string; pk: string };
const statement = (doc: string, pk: string) => ({
  kind: "permit",
  doc,
  parent: "C",
  generation: 1,
  client: clients.C2,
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
  const m = statement(scope.doc, p.pk);
  shape(p, [...Object.keys(m), "proof"]);
  check(
    p.kind === m.kind &&
      p.doc === m.doc &&
      p.parent === m.parent &&
      p.generation === m.generation &&
      p.client === m.client,
  );
  verifyFresh(p.pk, m, p.proof);
  return { id: r.id, pk: p.pk };
}
export function petition(scope: Scope, asCarol: Seal) {
  const { privateKey, publicKey } = generateKeyPairSync("ed25519");
  const pk = encode(publicKey.export({ type: "spki", format: "der" }));
  const signed = (m: object) => ({ ...m, proof: encode(sign(null, bytes(m), privateKey)) });
  const wire = asCarol(1, signed(statement(scope.doc, pk)));
  const { id } = verifyRequest(scope, scope.open(wire));
  return {
    wire,
    id,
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
  return { id: r.id, writer: "C2", pos: r.pos, payload: body };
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
  const pos = state.prior.filter((e) => e.writer === writer).length + 1;
  check(!facts.some((e) => e.writer === writer && e.pos >= pos));
  const body = proposal(state, writer, command);
  const wire = writer === "C2" ? device.holder.next(pos, body) : device.seal(pos, body);
  const id: string = scope.open(wire).id;
  const after = inspect(scope, [...packets, wire]);
  check(
    after.state.status.get(id) === "admit" &&
      after.facts.some((e) => e.id === id && e.writer === writer),
  );
  return { wire, id };
}
