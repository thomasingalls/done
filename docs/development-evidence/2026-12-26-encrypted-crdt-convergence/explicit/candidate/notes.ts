import { Y } from "../../../../../src/crdt/yjs";
import {
  addresses,
  capture,
  check,
  clients,
  decode,
  withView,
  type Fact,
  type Program,
} from "./replica";
import { offset, printable } from "./text";
import { issueEdit, targetEdit, type Editing } from "./undo";

export type Note =
  | { op: "create" }
  | { op: "write"; container: string; index: number; text: string }
  | { op: "remove" | "withdraw"; container: string };
// Only the detached trial constructs the empty authorization position.
// It cannot be an application edit or consume a native clock.
export type Command = Editing | Note | { op: "permit" };
type Row = Fact<Command>;

function active(prior: Row[], d: Y.Doc) {
  const note = d.getMap<Y.Text>("notes").get("note");
  if (!note) return null;
  const id = note._item!.id;
  const creation = addresses(prior).get(id.client + ":" + id.clock)!;
  const withdrawn = prior.some(
    (f) => f.payload.command.op === "withdraw" && f.payload.command.container === creation.event,
  );
  return { note, id: creation.event, withdrawn };
}
function requireOwner(writer: string) {
  check(writer === "A");
}
function requireCreation(prior: Row[], container: string) {
  check(prior.some((f) => f.id === container && f.payload.command.op === "create"));
}

export const documentProgram: Program<Command> = {
  target(ctx, body) {
    const { command, frame, links } = body;
    if (command.op === "insert" || command.op === "delete" || command.op === "undo")
      return targetEdit(ctx, { ...body, command });
    if (command.op === "permit") {
      check(ctx.author === "C2" && !ctx.prior.length && !frame && !links.length);
      return;
    }
    if (command.op !== "create") requireCreation(ctx.prior, command.container);
    if (command.op === "withdraw") {
      requireOwner(ctx.author);
      check(frame === "" && links.length === 0);
      return;
    }
    const { structs, ds } = Y.decodeUpdate(decode(frame));
    if (command.op === "remove") {
      check(
        !structs.length && links.some((l) => l.role === "erase" && l.event === command.container),
      );
      for (const e of links) {
        const target = ctx.prior.find((f) => f.id === e.event)?.payload.command;
        check(
          e.event === command.container ||
            (target?.op === "write" && target.container === command.container),
        );
      }
      return;
    }
    const item = structs[0];
    check(!ds.clients.size && structs.length === 1 && item instanceof Y.Item);
    if (command.op === "create") {
      check(item.content instanceof Y.ContentType && item.content.type instanceof Y.Text);
      return;
    }
    check(command.op === "write");
    printable(command.text);
    check(item.content instanceof Y.ContentString && item.content.str === command.text);
    // Nonempty nested text normally inherits a parent through its anchors.
    // Always bind the enclosing creation, including in that case.
    const anchors = links.filter((e) => e.role !== "prior");
    check(anchors.length > 0);
    for (const e of anchors) {
      const target = ctx.prior.find((f) => f.id === e.event)?.payload.command;
      if (e.role === "parent") check(e.event === command.container);
      else
        check(
          (e.role === "left" || e.role === "right") &&
            target?.op === "write" &&
            target.container === command.container,
        );
    }
  },
  issue(ctx, command) {
    if (command.op === "permit") {
      check(ctx.author === "C2" && !ctx.prior.length);
      return "";
    }
    if (command.op === "insert" || command.op === "delete" || command.op === "undo")
      return issueEdit(ctx, command);
    if (command.op === "withdraw") {
      requireOwner(ctx.author);
      requireCreation(ctx.prior, command.container);
      return "";
    }
    return withView(ctx.prior, (d) => {
      const map = d.getMap<Y.Text>("notes");
      d.clientID = clients[ctx.author];
      return capture(d, () => {
        const current = active(ctx.prior, d);
        if (command.op === "create") {
          check(!current);
          map.set("note", new Y.Text());
        } else {
          check(current && !current.withdrawn && current.id === command.container);
          if (command.op === "remove") map.delete("note");
          else {
            check(command.op === "write");
            printable(command.text);
            offset(command.index, current.note.length);
            current.note.insert(command.index, command.text);
          }
        }
      });
    });
  },
};

// Only for an already entitled holder. This is a projection, never a
// sanitized snapshot. Do not copy the backing history to a new principal.
export function project(prior: Row[]) {
  return withView(prior, (d) => {
    const note = active(prior, d);
    const visible = note && !note.withdrawn ? note : null;
    return {
      body: d.getText("body").toString(),
      note: visible ? { id: visible.id, text: visible.note.toString() } : null,
      withheld: prior
        .filter(
          (f) => f.payload.command.op === "write" && f.payload.command.container !== visible?.id,
        )
        .map((f) => f.id)
        .sort(),
    };
  });
}
export function localCopy(prior: Row[], id: string, owner: string) {
  const row = prior.find((r) => r.id === id);
  check(row && row.writer === owner && row.payload.command.op === "write");
  const selected = new Set([...row.payload.source, id]);
  const earlier = project(prior.filter((r) => selected.has(r.id)));
  check(earlier.note?.id === row.payload.command.container);
  return earlier.note;
}
