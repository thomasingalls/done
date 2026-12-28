import { Y } from "../../../../../src/crdt/yjs";
import {
  capture,
  check,
  clients,
  decode,
  withView,
  type Program,
  type Context,
  type Body,
} from "./replica";
export type TextEdit =
  | { op: "insert"; index: number; text: string }
  | { op: "delete"; index: number; count: number };

export function offset(i: number, len: number) {
  check(Number.isSafeInteger(i) && i >= 0 && i <= len);
}
export function printable(text: string) {
  check(typeof text === "string" && /^[ -~]+$/.test(text));
}

export function targetBody<C extends { op: string }>(
  ctx: Context<C>,
  { frame, command, links }: Body<TextEdit>,
) {
  const { structs, ds } = Y.decodeUpdate(decode(frame));
  if (command.op === "insert") {
    printable(command.text);
    const [item] = structs;
    check(
      structs.length === 1 &&
        !ds.clients.size &&
        item instanceof Y.Item &&
        item.content instanceof Y.ContentString &&
        item.content.str === command.text,
    );
    check(item.parent === null || (item.parent as unknown) === "body");
  } else {
    check(
      command.op === "delete" &&
        structs.length === 0 &&
        links.length > 0 &&
        links.length === command.count,
    );
  }
  for (const e of links)
    if (e.role !== "prior") {
      const creator = ctx.prior.find((f) => f.id === e.event);
      check(creator?.payload.command.op === "insert" || creator?.payload.command.op === "undo");
    }
}
export function issueBody<C>({ prior, author }: Context<C>, cmd: TextEdit) {
  return withView(prior, (d) => {
    const body = d.getText("body");
    d.clientID = clients[author];
    offset(cmd.index, body.length);
    return capture(d, () => {
      if (cmd.op === "insert") {
        printable(cmd.text);
        body.insert(cmd.index, cmd.text);
      } else {
        check(cmd.op === "delete" && cmd.count > 0);
        offset(cmd.count, body.length - cmd.index);
        body.delete(cmd.index, cmd.count);
      }
    });
  });
}
export const text: Program<TextEdit> = { target: targetBody, issue: issueBody };
