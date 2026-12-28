import { test, expect } from "vitest";
import { consent } from "./grant";
import { edit, replay, startWriter } from "./lifetime";
import { blocked, insert } from "./branch";
import { withView, encode } from "./replica";
import { Y } from "../../../../../src/crdt/yjs";

function* orders<T>(xs: T[]): Generator<T[]> {
  if (!xs.length) {
    yield [];
    return;
  }
  for (let i = 0; i < xs.length; i++)
    for (const tail of orders(xs.filter((_, k) => k !== i))) yield [xs[i]!, ...tail];
}
function competing(single: boolean) {
  const f = blocked(single);
  const { scope, signer, shared, holder, approved } = f;
  const alt = startWriter(scope, shared, signer("C"), insert("y"));
  const otherYes = consent(scope, signer("A"), alt.wire);
  const next = edit(scope, approved, { writer: "C2", holder }, insert("!", 1));
  return { ...f, alt, otherYes, next };
}

test("all arrival orders of the two decisions and starts plus a dependent command", () => {
  let ordersChecked = 0,
    prefixes = 0;
  for (const single of [true, false]) {
    const { scope, holder, yes, alt, otherYes, next } = competing(single);
    const five = [holder.wire, yes, alt.wire, otherYes, next.wire];
    const native = new Map<string, string>();
    for (const sequence of orders(five)) {
      ordersChecked++;
      const seen = new Set<Buffer>();
      for (const packet of sequence) {
        seen.add(packet);
        const left = seen.has(holder.wire) && seen.has(yes);
        const right = seen.has(alt.wire) && seen.has(otherYes);
        const expected = left === right ? "" : right ? "y" : seen.has(next.wire) ? "z!" : "z";
        const r = replay(scope, [...seen, packet]);
        expect(r.display.body).toBe(expected);
        expect(r.grants.length).toBe(Number(left) + Number(right));
        if (left && right) {
          for (const id of [holder.id, alt.id]) expect(r.state.status.get(id)).toBe("fork");
          if (seen.has(next.wire)) expect(r.state.status.get(next.id)).toBe("blocked");
        }
        const bytes = withView(r.state.prior, (d) => encode(Y.encodeStateAsUpdate(d)));
        if (!native.has(expected)) native.set(expected, bytes);
        expect(bytes).toBe(native.get(expected));
        prefixes++;
      }
    }
    expect(native.size).toBe(4);
  }
  expect([ordersChecked, prefixes]).toEqual([240, 1200]);
});
test("a second unapproved request and a forged later position have no veto", () => {
  const { scope, signer, holder, approved, next, alt } = competing(false);
  const payload = scope.open(next.wire).payload;
  const forged = signer("C")(2, { ...payload, body: { ...payload.body, frame: "bogus" } });
  const falseYes = consent(scope, signer("C"), alt.wire);
  const packets = [...approved, alt.wire, falseYes, next.wire, forged];
  const r = replay(scope, packets);
  expect(r.rejected).toEqual([scope.open(forged).id, scope.open(falseYes).id].sort());
  expect(r.pending).toEqual([alt.id]);
  expect(r.state.forks.has("C2/2")).toBe(false);
  expect(r.display.body).toBe("z!");
  expect(() => edit(scope, packets, { writer: "C2", holder: alt }, insert("x", 2))).toThrow();
  expect(() => edit(scope, packets, { writer: "C2", holder }, insert("x", 2))).not.toThrow();
});
test("no translation between rival starts even when the new address is identical", () => {
  const { scope, signer, holder, approved, next, alt, otherYes } = competing(false);
  const body = scope.open(next.wire).payload.body;
  // The rival can sign its own continuation. Substituting its start
  // in the source while retaining the original link is still invalid.
  const transplant = alt.next(2, { ...body, source: [alt.id] });
  const other = [alt.wire, otherYes, transplant];
  expect(replay(scope, other).state.status.get(scope.open(transplant).id)).toBe("invalid");
  expect(replay(scope, other).display.body).toBe("y");
  const copied = alt.next(2, body);
  expect(replay(scope, [...other, copied]).rejected).toEqual([scope.open(copied).id]);
  // A simultaneous unrelated editor can continue even after the two grants arrive.
  const third = { writer: "A2" as const, seal: signer("A2") };
  const independent = edit(scope, [], third, insert("u"));
  const partial = [...approved, next.wire, independent.wire];
  const depends = edit(
    scope,
    [...approved, next.wire],
    { writer: "A", seal: signer("A") },
    insert("?", 2),
  );
  const all = [...partial, depends.wire, alt.wire, otherYes];
  const r = replay(scope, all);
  expect(r.state.status.get(depends.id)).toBe("blocked");
  expect(r.display.body).toBe("u");
  const plus = edit(scope, all, third, insert("!", 1));
  expect(replay(scope, [plus.wire, ...all.reverse()]).display.body).toBe("u!");
  expect(() => edit(scope, all, { writer: "C2", holder }, insert("x"))).toThrow();
});
test("copying the new key too reproduces an ordinary fork inside the new lifetime", () => {
  const { scope, approved, holder, next } = competing(false);
  const key = { writer: "C2" as const, holder };
  const clone = edit(scope, approved, key, insert("?", 1));
  const all = [...approved, clone.wire, next.wire];
  const r = replay(scope, all);
  expect(r.display.body).toBe("z");
  expect(r.state.forks.get("C2/2")).toEqual([clone.id, next.id].sort());
  expect(() => edit(scope, all, key, insert("."))).toThrow();
});
