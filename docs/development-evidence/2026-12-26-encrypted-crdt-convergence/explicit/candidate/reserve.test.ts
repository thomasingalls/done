import { expect, test } from "vitest";
import { reserve } from "./reserve";
import { inspect, write, resume } from "./detached";
import { addresses, withView } from "./replica";
import { insert } from "./branch";
import { hasPendingUpdates } from "../../../../../src/crdt/yjs";

test("one signed grant, consecutive publisher positions, separate clock zero", () => {
  for (const single of [true, false]) {
    const { scope, signer, original, after, before, holder, first, child, anchor, twin, key } =
      reserve(single);
    const r = resume(scope, after, holder, "r");
    const done = [...after, r.wire];
    const a = inspect(scope, done);
    expect(a.display.body).toBe("r");
    expect(a.state.status.get(first.id)).toBe("blocked");
    expect(a.state.historic.get(first.id)).toBe("admit");
    expect(a.state.status.get(r.id)).toBe("admit");
    expect(a.state.certs.find((c) => c.event.id === r.id)?.observed.has(first.id)).toBe(true);
    expect(scope.open(r.wire).payload.body.forks).toEqual([[anchor.id, twin.id].sort()]);
    expect(a.grants).toEqual([holder.id]);
    expect(addresses(a.state.prior).get("77:0")?.event).toBe(r.id);
    expect(addresses(a.state.prior).has("76:0")).toBe(false);
    const more = write(scope, done, key, insert("!", 1));
    const again = [...done, more.wire];
    const peer = inspect(scope, [...again.slice().reverse(), r.wire]);
    expect(peer.state.status.has(child.id)).toBe(false);
    expect(peer.display.body).toBe("r!");
    expect(
      peer.facts
        .filter((e) => e.writer === "C2")
        .map((e) => e.pos)
        .sort(),
    ).toEqual([1, 2, 3, 4]);
    expect(addresses(peer.state.prior).get("77:1")?.event).toBe(more.id);
    expect(withView(peer.state.prior, hasPendingUpdates)).toBe(false);
    const undo = write(scope, again, key, { op: "undo", of: [more.id] });
    expect(inspect(scope, [...again, undo.wire]).display.body).toBe("r");
    expect(() => write(scope, again, key, { op: "undo", of: [first.id] })).toThrow();
    const answer = write(scope, again, { writer: "A", seal: signer("A") }, insert("?", 2));
    expect(inspect(scope, [...again, answer.wire]).display.body).toBe("r!?");
    expect(inspect(scope, original).display.note?.text).toBe("q");
    expect(inspect(scope, before).display.body).toBe("xz");
    expect(addresses(inspect(scope, before).state.prior).get("76:0")?.event).toBe(first.id);
  }
});
test("no grant upgrade by editing the old petition or the local holder", () => {
  const { scope, holder, after, signer } = reserve(false, false);
  expect(() => resume(scope, after, holder, "r")).toThrow();
  expect(() => resume(scope, after, { ...holder, reserve: true }, "r")).toThrow();
  const p = scope.open(holder.wire).payload;
  const changed = signer("C")(1, { ...p, reserve: 77 });
  expect(inspect(scope, [...after, changed]).rejected).toEqual([scope.open(changed).id]);
});
