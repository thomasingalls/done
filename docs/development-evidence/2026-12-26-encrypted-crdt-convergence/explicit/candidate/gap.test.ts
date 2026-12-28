import { test, expect } from "vitest";
import { readFileSync } from "node:fs";
import { Y, hasPendingUpdates } from "../../../../../src/crdt/yjs";
import { reserve } from "./reserve";
import { insert } from "./branch";
import { inspect, write, resume } from "./detached";
import { encode, withView } from "./replica";

// Independent native execution for the seven possible shared texts.
// No projection, signature or history routines from the candidate.
function reference(body: string) {
  const d = new Y.Doc({ gc: false });
  try {
    const t = d.getText("body");
    for (const c of body) {
      d.clientID = c === "x" || c === "y" ? 72 : c === "z" || c === "u" ? 76 : 77;
      t.insert(t.length, c);
    }
    return encode(Y.encodeStateAsUpdate(d));
  } finally {
    d.destroy();
  }
}

test("all partial deliveries including a restored writer on the original branch", () => {
  const table: string[] = JSON.parse(readFileSync(new URL("./gap.json", import.meta.url), "utf8"));
  expect(table.length).toBe(256);
  const native = new Map([...new Set(table)].map((t) => [t, reference(t)]));
  expect(native.size).toBe(7);
  for (const single of [true, false]) {
    const { scope, key, header, anchor, twin, first, before, after, holder } = reserve(single);
    const r = resume(scope, after, holder, "r");
    const more = write(scope, [...after, r.wire], key, insert("!", 1));
    const clone = write(scope, before, key, insert("u", 2));
    const packets = [...header, anchor.wire, twin.wire, first.wire, r.wire, more.wire, clone.wire];
    for (const [mask, text] of table.entries()) {
      const rows = packets.filter((_, k) => mask & (1 << k));
      const reverse = rows.slice().reverse();
      const left = inspect(scope, rows),
        right = inspect(scope, [...reverse, ...reverse]);
      expect(left.display.body, "mask " + mask).toBe(text);
      expect(right.display).toEqual(left.display);
      expect(right.state.status).toEqual(left.state.status);
      expect(right.state.historic).toEqual(left.state.historic);
      for (const result of [left, right])
        withView(result.state.prior, (d) => {
          expect(hasPendingUpdates(d)).toBe(false);
          expect(encode(Y.encodeStateAsUpdate(d))).toBe(native.get(text));
        });
    }
  }
}, 15000);
