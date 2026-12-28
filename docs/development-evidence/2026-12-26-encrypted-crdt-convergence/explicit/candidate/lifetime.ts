// Encrypted-set reader. Any replica can check the transition using only
// the pinned public roster, document decryption and received ciphertexts.
import {
  approved,
  continuation,
  request,
  type Scope,
  type Letter,
  type Seal,
  propose,
} from "./grant";
import { resolve, type Event } from "./isolation";
import { read, proposal } from "./continuation";
import { check, type Writer } from "./replica";
import type { Command } from "./notes";

type Request = ReturnType<typeof request>;
type Subject = Exclude<Writer, "C2">;

export function replay(scope: Scope, packets: readonly Buffer[]) {
  // Authentication before deduplication. Reopen on every call, retaining
  // no mutable references from a previously returned trial view.
  const letters = new Map<string, Letter>();
  for (const w of packets) {
    const row: Letter = scope.open(w);
    letters.set(row.id, row);
  }
  const facts: Event[] = [],
    requests = new Map<string, Request>(),
    approvals = new Set<string>();
  const pending: string[] = [],
    rejected: string[] = [],
    later: Letter[] = [];
  for (const row of letters.values()) {
    const { id, payload } = row;
    try {
      switch (payload.kind) {
        case "start":
          requests.set(id, request(scope, row));
          break;
        case "allow":
          approvals.add(approved(scope, row));
          break;
        case "later":
          later.push(row);
          break;
        default: {
          // Original, generated Candidate 1 channel. C2 has no roster
          // signing credential and cannot be selected by a payload field.
          const e = row as unknown as Event;
          check(payload.kind === undefined && ["A", "A2", "B", "C"].includes(row.writer));
          check(
            Array.isArray(e.payload.source) && e.payload.source.every((s) => typeof s === "string"),
          );
          facts.push(e);
        }
      }
    } catch {
      rejected.push(id);
    }
  }
  const grants = new Map<string, Request>();
  for (const [id, g] of requests) {
    if (!approvals.has(id)) {
      pending.push(id);
      continue;
    }
    grants.set(id, g);
    // Each signed start *is* C2/1. Even with two approvals we retain
    // both branches for historical checks, never integrate them together.
    facts.push({ id, writer: "C2", pos: 1, payload: g.first });
  }
  for (const id of approvals) if (!requests.has(id)) pending.push(id);
  for (const r of later) {
    const ref = r.payload.request;
    const grant = typeof ref === "string" && grants.get(ref);
    if (!grant) {
      pending.push(r.id);
      continue;
    }
    try {
      const payload = continuation(scope, grant, r);
      facts.push({ id: r.id, writer: "C2", pos: r.pos, payload });
    } catch {
      rejected.push(r.id);
    }
  }
  const state = resolve(facts);
  return {
    state,
    display: read(state),
    facts,
    grants: [...grants.keys()].sort(),
    pending: pending.sort(),
    rejected: rejected.sort(),
  };
}

function plan(at: ReturnType<typeof replay>, writer: Writer, cmd: Command) {
  if (cmd.op === "remove" || cmd.op === "write")
    check(at.display.unresolved?.container !== cmd.container);
  const pos = 1 + at.state.prior.filter((e) => e.writer === writer).length;
  check(!at.facts.some((e) => e.writer === writer && e.pos >= pos));
  return { pos, body: proposal(at.state, writer, cmd) };
}

export function startWriter(scope: Scope, packets: readonly Buffer[], asCarol: Seal, cmd: Command) {
  const at = replay(scope, packets);
  const { pos, body } = plan(at, "C2", cmd);
  check(pos === 1 && cmd.op === "insert");
  return propose(scope, asCarol, body);
}

type WriterKey =
  | { writer: Subject; seal: Seal }
  | { writer: "C2"; holder: ReturnType<typeof propose> };
export function edit(scope: Scope, packets: readonly Buffer[], key: WriterKey, cmd: Command) {
  const at = replay(scope, packets);
  const { pos, body } = plan(at, key.writer, cmd);
  let wire: Buffer;
  if (key.writer === "C2") {
    check(at.state.status.get(key.holder.id) === "admit" && pos > 1);
    wire = key.holder.next(pos, body);
  } else wire = key.seal(pos, body);
  const id: string = scope.open(wire).id;
  const after = replay(scope, [...packets, wire]);
  check(
    after.state.status.get(id) === "admit" &&
      after.facts.some((f) => f.id === id && f.writer === key.writer),
  );
  return { id, wire };
}
