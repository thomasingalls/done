import { test, expect } from "vitest";
import { Y, hasPendingUpdates } from "../../../../../src/crdt/yjs";
import { setup, attached } from "./loss";
import { edit, replay } from "./lifetime";
import { insert } from "./branch";
import { proposal } from "./continuation";
import { decode, withView } from "./replica";

test("one approval still exists when its attached first command loses its anchor", () => {
  for (const single of [true, false]) {
    const f = setup(single),
      { scope, original, anchor } = f;
    const { before, after, holder } = attached(f);
    const c = { writer: "C2" as const, holder };
    const shown = replay(scope, before),
      late = replay(scope, after);
    expect(shown.display.body).toBe("xz");
    const first = scope.open(holder.wire).payload.first;
    expect(first.links.some((e: { event: string }) => e.event === anchor.id)).toBe(true);
    expect(late.grants).toEqual([holder.id]);
    expect(late.state.historic.get(holder.id)).toBe("admit");
    expect(late.state.status.get(holder.id)).toBe("blocked");
    expect(late.display.body).toBe("");
    expect(() => edit(scope, after, c, insert("r"))).toThrow();

    // Bypass the local gate and sign the next position from the reduced view.
    const body = proposal(late.state, "C2", insert("r"));
    const skip = holder.next(2, body);
    expect(replay(scope, [...after, skip]).rejected).toEqual([scope.open(skip).id]);
    // Naming the lost first edit while omitting its actual original view
    // cannot make the fresh clock-zero operation valid.
    const lie = holder.next(2, { ...body, source: [holder.id] });
    expect(replay(scope, [...after, lie]).state.status.get(scope.open(lie).id)).toBe("invalid");

    // Appending against the private original gives clock 1. Applying those
    // same bytes to the surviving native state must leave a pending struct.
    const next = edit(scope, before, c, insert("r", 2));
    expect(replay(scope, [...before, next.wire]).display.body).toBe("xzr");
    expect(replay(scope, [...after, next.wire]).state.status.get(next.id)).toBe("blocked");
    const old = scope.open(next.wire).payload.body;
    expect(
      old.links.some(
        (e: { event: string; role: string }) => e.role === "prior" && e.event === holder.id,
      ),
    ).toBe(true);
    withView(late.state.prior, (d) => {
      Y.applyUpdate(d, decode(old.frame));
      expect(hasPendingUpdates(d)).toBe(true);
      expect(d.getText("body").toString()).toBe("");
    });
    expect(replay(scope, original).display.note?.text).toBe("q");
    expect(replay(scope, before).display.body).toBe("xz");
  }
});
