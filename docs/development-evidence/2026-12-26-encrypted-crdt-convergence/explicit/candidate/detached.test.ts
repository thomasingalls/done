import { test, expect } from "vitest";
import { setup, attached } from "./loss";
import { insert } from "./branch";
import { petition, approve, inspect, write } from "./detached";
import { proposal } from "./continuation";
import { addresses } from "./replica";

test("identical insertion bytes and targets, different authority survival, same stopped publisher", () => {
  for (const single of [true, false]) {
    const f = setup(single),
      { scope, signer, base, twin, original } = f;
    const h = petition(scope, signer("C"));
    const yes = approve(scope, signer("A"), h.wire);
    const grant = [h.wire, yes];
    const start = inspect(scope, grant);
    expect(start.display.body).toBe("");
    expect(addresses(start.state.prior).size).toBe(0);
    expect(start.state.status.get(h.id)).toBe("admit");
    const key = { writer: "C2" as const, holder: h };
    const first = write(scope, [...grant, ...base, ...original], key, insert("z", 1));
    const control = attached(f);
    const a = scope.open(control.holder.wire).payload.first;
    const b = scope.open(first.wire).payload.body;
    expect(b).toEqual({ ...a, source: [...a.source, h.id].sort() });
    const before = [...grant, ...base, first.wire],
      after = [...before, twin.wire];
    expect(inspect(scope, before).display.body).toBe("xz");
    const at = inspect(scope, after);
    expect(at.grants).toEqual([h.id]);
    expect(at.state.status.get(h.id)).toBe("admit");
    expect(at.state.historic.get(first.id)).toBe("admit");
    expect(at.state.status.get(first.id)).toBe("blocked");
    expect(at.display.body).toBe("");
    expect(() => write(scope, after, key, insert("r"))).toThrow();
    // This time both the proof and the required credential reference pass.
    // Isolate the contiguous publisher requirement in the independent check.
    const body = proposal(at.state, "C2", insert("r"));
    expect(body.source).toEqual([h.id]);
    const skip = h.next(3, body);
    const peer = inspect(scope, [skip, ...after.slice().reverse()]);
    expect(peer.rejected).toEqual([]);
    expect(peer.state.historic.get(scope.open(skip).id)).toBe("blocked");
    const reuse = h.next(2, body);
    const fork = inspect(scope, [reuse, ...after]);
    expect(fork.state.status.get(first.id)).toBe("fork");
    expect(fork.state.status.get(scope.open(reuse).id)).toBe("fork");
    expect(inspect(scope, original).display.note?.text).toBe("q");
    expect(inspect(scope, before).display.body).toBe("xz");
  }
});
test("an incidental observation survives, with no second authorization", () => {
  const f = setup(false),
    { scope, signer, base, twin } = f;
  const holder = petition(scope, signer("C"));
  const grant = [holder.wire, approve(scope, signer("A"), holder.wire)];
  const key = { writer: "C2" as const, holder };
  // Create a note independently of the visible body.
  const n = write(scope, [...base, ...grant], key, { op: "create" });
  const after = [...base, ...grant, n.wire, twin.wire];
  const z = write(scope, after, key, insert("r"));
  const peer = inspect(scope, [z.wire, ...after.reverse()]);
  expect(peer.display.body).toBe("r");
  expect(peer.display.note?.id).toBe(n.id);
  expect(peer.grants).toEqual([holder.id]);
});
test("neither Carol's restored credential nor an inert command can mint an approval", () => {
  const { scope, signer } = setup(false);
  const holder = petition(scope, signer("C"));
  const rival = petition(scope, signer("C"));
  const ok = approve(scope, signer("A"), holder.wire);
  const falseYes = approve(scope, signer("C"), holder.wire);
  const key = { writer: "C2" as const, holder };
  for (const packets of [[holder.wire], [ok], [holder.wire, falseYes], [rival.wire, ok]]) {
    expect(() => write(scope, packets, key, insert("r"))).toThrow();
  }
  const ready = [holder.wire, ok];
  const use = write(scope, ready, key, insert("r"));
  const p = scope.open(use.wire).payload;
  const mutated = signer("C")(2, { ...p, body: { ...p.body, frame: "" } });
  const forged = signer("C")(1, { source: [], command: { op: "permit" }, frame: "", links: [] });
  const r = inspect(scope, [...ready, use.wire, mutated, forged]);
  expect(r.rejected).toEqual([scope.open(forged).id, scope.open(mutated).id].sort());
  expect(r.display.body).toBe("r");
  const both = inspect(scope, [
    ...ready,
    use.wire,
    rival.wire,
    approve(scope, signer("A"), rival.wire),
  ]);
  expect(both.state.status.get(holder.id)).toBe("fork");
  expect(both.state.status.get(use.id)).toBe("blocked");
  expect(both.display.body).toBe("");
});
