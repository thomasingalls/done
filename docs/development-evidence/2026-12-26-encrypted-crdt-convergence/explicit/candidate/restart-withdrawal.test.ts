import { test, expect } from "vitest";
import { fixture, type Scope } from "./grant";
import { write, inspect, resume, petition, approve } from "./detached";
import { project } from "./notes";
import { insert } from "./branch";

function checkHold(scope: Scope, all: Buffer[], container: string, child: string, hide: string) {
  for (const rows of [all, all.slice().reverse()]) {
    const { state, display } = inspect(scope, rows);
    expect(state.historic.get(hide)).toBe("admit");
    expect(state.status.get(hide)).toBe("blocked");
    // Positive reproducer: this guard must still do real work.
    expect(project(state.prior).note).toEqual({ id: container, text: "hidden" });
    expect(display.unresolved).toEqual({ container, evidence: [hide] });
    expect(display.withheld).toEqual([child]);
    expect(display.note).toBeNull();
  }
}

test("a withdrawal blocked by the original anchor stays effective during a restart", () => {
  for (const single of [true, false]) {
    const { scope, signer } = fixture(single);
    const a = { writer: "A" as const, seal: signer("A") };
    const b = { writer: "B" as const, seal: signer("B") };
    const c = { writer: "C" as const, seal: signer("C") };
    const anchor = write(scope, [], b, insert("x"));
    const n = write(scope, [anchor.wire], c, { op: "create" });
    const child = write(scope, [anchor.wire, n.wire], c, {
      op: "write",
      text: "hidden",
      index: 0,
      container: n.id,
    });
    const base = [anchor.wire, n.wire, child.wire];
    const depends = write(scope, base, a, insert("!", 1));
    const hide = write(scope, [...base, depends.wire], a, { op: "withdraw", container: n.id });
    const holder = petition(scope, signer("C"), true);
    const key = { writer: "C2" as const, holder };
    const firstView = [...base, holder.wire, approve(scope, signer("A"), holder.wire)];
    const first = write(scope, firstView, key, insert("z", 1));
    const before = [...firstView, first.wire, depends.wire, hide.wire];
    expect(inspect(scope, before).display.note).toBeNull();
    const after = [...before, write(scope, [], b, insert("y")).wire];
    const r = resume(scope, after, holder, "r");
    const ready = [...after, r.wire];
    const plus = write(scope, ready, key, insert("!", 1));
    for (const rows of [after, ready, [...ready, plus.wire]])
      checkHold(scope, rows, n.id, child.id, hide.id);
    expect(inspect(scope, [...ready, plus.wire]).display.body).toBe("r!");
    expect(() => write(scope, ready, key, { op: "remove", container: n.id })).toThrow();
    expect(() =>
      write(scope, ready, key, { op: "write", text: "x", index: 0, container: n.id }),
    ).toThrow();
  }
});

test("a withdrawal using a resumed writer survives a late approval or predecessor conflict", () => {
  for (const single of [true, false]) {
    const { scope, signer } = fixture(single);
    const a = { writer: "A" as const, seal: signer("A") };
    const b = { writer: "B" as const, seal: signer("B") };
    const other = { writer: "A2" as const, seal: signer("A2") };
    const n = write(scope, [], b, { op: "create" });
    const child = write(scope, [n.wire], b, {
      op: "write",
      text: "hidden",
      index: 0,
      container: n.id,
    });
    const holder = petition(scope, signer("C"), true);
    const key = { writer: "C2" as const, holder };
    const anchor = write(scope, [], other, insert("x"));
    const view = [
      n.wire,
      child.wire,
      holder.wire,
      approve(scope, signer("A"), holder.wire),
      anchor.wire,
    ];
    const first = write(scope, view, key, insert("z", 1));
    const after = [...view, first.wire, write(scope, [], other, insert("y")).wire];
    const r = resume(scope, after, holder, "r");
    const depends = write(scope, [...after, r.wire], a, insert("!", 1));
    const visible = [...after, r.wire, depends.wire];
    const hide = write(scope, visible, a, { op: "withdraw", container: n.id });
    const cut = [...visible, hide.wire];
    expect(inspect(scope, cut).display.note).toBeNull();
    const rival = petition(scope, signer("C"), true);
    const conflict = write(scope, view, key, insert("s", 1));
    for (const evidence of [
      [rival.wire, approve(scope, signer("A"), rival.wire)],
      [conflict.wire],
    ]) {
      const late = [...cut, ...evidence];
      checkHold(scope, late, n.id, child.id, hide.id);
      expect(inspect(scope, late).display.body).toBe("");
    }
  }
});
