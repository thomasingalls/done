import { Y } from "../../../../../src/crdt/yjs";
import {
  apply,
  capture,
  check,
  clients,
  decode,
  empty,
  type Context,
  type Body,
  type Program,
} from "./replica";
import { issueBody, targetBody, type TextEdit } from "./text";
export type Undo = { op: "undo"; of: string[] };
export type Editing = TextEdit | Undo;

// The named command is an inverse of a declared suffix, not an assertion
// about private timeout, selection, Undo depth or a stack surviving restart.
function groupFor<C extends { op: string }>({ author, prior }: Context<C>, command: Undo) {
  const own = prior.filter((f) => f.writer === author);
  check(command.of.length > 0 && command.of.length <= own.length);
  const suffix = own.slice(-command.of.length);
  check(suffix.every((f, i) => f.id === command.of[i]));
  const kind = suffix[0]!.payload.command.op;
  check(
    (kind === "delete" && suffix.length === 1) ||
      (kind === "insert" && suffix.every((f) => f.payload.command.op === "insert")),
  );
  return { suffix, kind };
}
export function targetEdit<C extends { op: string }>(ctx: Context<C>, body: Body<Editing>) {
  const { command, frame, links } = body;
  if (command.op !== "undo") return targetBody(ctx, { ...body, command });
  const { kind } = groupFor(ctx, command);
  const { structs, ds } = Y.decodeUpdate(decode(frame));
  if (kind === "insert") {
    check(
      !structs.length &&
        links.length > 0 &&
        links.every((e) => e.role === "erase" && command.of.includes(e.event)),
    );
  } else {
    check(
      !ds.clients.size &&
        structs.length > 0 &&
        structs.every((s) => s instanceof Y.Item && s.content instanceof Y.ContentString),
    );
    for (const e of links)
      if (e.role !== "prior") {
        const op = ctx.prior.find((f) => f.id === e.event)?.payload.command.op;
        check(op === "insert" || op === "undo");
      }
  }
}
export function issueEdit<C extends { op: string }>(ctx: Context<C>, command: Editing) {
  if (command.op !== "undo") return issueBody(ctx, command);
  const { suffix } = groupFor(ctx, command);
  const d = empty(),
    tracked = Symbol();
  const manager = new Y.UndoManager(d.getText("body"), {
    captureTimeout: Infinity,
    trackedOrigins: new Set([tracked]),
  });
  try {
    // Replay each selected local command at its own source. A concurrent delete
    // integrated too early can erase the tracked transaction's Undo record.
    const seen = new Set<string>();
    const integrate = (id: string, origin?: symbol) => {
      if (seen.has(id)) return;
      const f = ctx.prior.find((row) => row.id === id)!;
      apply(d, f.payload.frame, origin);
      seen.add(id);
    };
    for (const member of suffix) {
      const before = new Set(member.payload.source);
      for (const f of ctx.prior) if (before.has(f.id)) integrate(f.id);
      integrate(member.id, tracked);
    }
    for (const f of ctx.prior) integrate(f.id);
    check(manager.undoStack.length === 1);
    d.clientID = clients[ctx.author];
    return capture(d, () => manager.undo());
  } finally {
    manager.destroy();
    d.destroy();
  }
}
export const editing: Program<Editing> = { target: targetEdit, issue: issueEdit };
