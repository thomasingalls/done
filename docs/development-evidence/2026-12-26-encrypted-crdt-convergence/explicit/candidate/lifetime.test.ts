import { test, expect } from "vitest";
import { blocked, insert } from "./branch";
import { replay, edit } from "./lifetime";
import { addresses } from "./replica";
import { consent, propose } from "./grant";

test("the former failure now preserves q and publishes z without revealing q", () => {
  for (const single of [true, false]) {
    const { scope, signer, shared, holder, original, child, yes, approved } = blocked(single);
    const old = replay(scope, [...original, ...shared]);
    expect(old.state.status.get(child.id)).toBe("blocked");
    expect(() =>
      edit(scope, [...original, ...shared], { writer: "C", seal: signer("C") }, insert("z")),
    ).toThrow();
    expect(replay(scope, original).display.note?.text).toBe("q");
    expect(addresses(replay(scope, original).state.prior).get("75:0")?.event).toBe(child.id);
    const key = { writer: "C2" as const, holder };
    for (const withheld of [
      [...shared, holder.wire],
      [...shared, yes],
    ]) {
      const at = replay(scope, withheld);
      expect(at.pending).toEqual([holder.id]);
      expect(at.display.body).toBe("");
      expect(() => edit(scope, withheld, key, insert("a"))).toThrow();
    }
    const plus = edit(scope, approved, key, insert("!", 1));
    const all = [...approved, plus.wire];
    const reply = edit(scope, all, { writer: "A2", seal: signer("A2") }, insert("?", 2));
    const peer = [...all, reply.wire];
    const r = replay(scope, peer.slice().reverse());
    expect(r.display.body).toBe("z!?");
    expect(scope.open(holder.wire).payload.first.source).toEqual([]);
    expect(r.state.status.has(child.id)).toBe(false);
    expect(addresses(r.state.prior).get("76:0")?.event).toBe(holder.id);
    expect(addresses(r.state.prior).has("75:0")).toBe(false);
    const late = replay(scope, [...peer, ...original]);
    expect(late.state.status.get(child.id)).toBe("blocked");
    expect(late.display).toEqual(r.display);
    expect(replay(scope, original).display.note?.text).toBe("q");
    // No widening of Carol's role or undoable suffix.
    expect(() => edit(scope, peer, key, { op: "undo", of: [child.id] })).toThrow();
    const n = edit(scope, peer, { writer: "A2", seal: signer("A2") }, { op: "create" });
    const withdraw = { op: "withdraw" as const, container: n.id };
    expect(() => edit(scope, [...peer, n.wire], key, withdraw)).toThrow();
    expect(() =>
      edit(scope, [...peer, n.wire], { writer: "A", seal: signer("A") }, withdraw),
    ).not.toThrow();
    const undo = edit(scope, peer, key, { op: "undo", of: [plus.id] });
    expect(replay(scope, [...peer, undo.wire]).display.body).toBe("z?");
  }
});
test("old signed erasures stay on the old branch, even for equal text", () => {
  const { scope, signer } = blocked();
  const c = { writer: "C" as const, seal: signer("C") };
  const x = edit(scope, [], c, insert("z"));

  const first = scope.open(x.wire).payload;
  const retry = propose(scope, signer("C"), first);
  const wrong = replay(scope, [retry.wire, consent(scope, signer("A"), retry.wire)]);
  expect(wrong.state.status.get(retry.id)).toBe("invalid");
  const { holder, yes, scope: doc, signer: s } = blocked();
  const y = edit(doc, [], { writer: "C", seal: s("C") }, insert("z"));
  const d = edit(
    doc,
    [y.wire],
    { writer: "C", seal: s("C") },
    { op: "delete", index: 0, count: 1 },
  );
  const live = [holder.wire, yes, y.wire];
  expect(replay(doc, live).display.body).toBe("zz");
  expect(replay(doc, [...live, d.wire]).display.body).toBe("z");
  expect(doc.open(d.wire).payload.links[0].event).toBe(y.id);
  expect(replay(doc, [holder.wire, yes, d.wire]).state.status.get(d.id)).toBe("waiting");
  expect(replay(doc, [holder.wire, yes, d.wire]).display.body).toBe("z");
});
