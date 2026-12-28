import { test, expect } from "vitest";
import { readFileSync } from "node:fs";
import { blocked, insert } from "./branch";
import { consent } from "./grant";
import { replay, startWriter } from "./lifetime";

test("the two-start authority gate matches Lean on every pair of partial cuts", () => {
  const table: number[] = JSON.parse(
    readFileSync(new URL("./lifetime-cases.json", import.meta.url), "utf8"),
  );
  expect(table.length).toBe(16);
  for (const single of [true, false]) {
    const { scope, signer, holder, yes, shared } = blocked(single);
    const rival = startWriter(scope, shared, signer("C"), insert("y"));
    const events = [holder.wire, yes, rival.wire, consent(scope, signer("A"), rival.wire)];
    const subset = (mask: number) => events.filter((_, k) => mask & (1 << k));
    // These starts have valid first edits. The authority comparison does
    // not rely on that fact. Display is checked separately.
    for (let l = 0; l < 16; l++)
      for (let r = 0; r < 16; r++) {
        const at = replay(scope, [...subset(l), ...subset(r).reverse()]);
        const actual = at.grants.length === 1 ? (at.grants[0] === holder.id ? 1 : 2) : 0;
        expect(actual).toBe(table[l | r]);
        expect(at.display.body).toBe(["", "z", "y"][table[l | r]!]);
      }
  }
});
