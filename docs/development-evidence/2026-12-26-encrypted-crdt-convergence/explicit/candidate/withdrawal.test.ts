import { test, expect } from "vitest";
import { fixture, consent } from "./grant";
import { edit, replay, startWriter } from "./lifetime";
import { insert } from "./branch";
import { project } from "./notes";

test("a successor can publish while the original B fork blocks the owner withdrawal", () => {
  for (const single of [true, false]) {
    const { scope, signer } = fixture(single);
    const b = { writer: "B" as const, seal: signer("B") };
    const a = { writer: "A" as const, seal: signer("A") };
    const c = { writer: "C" as const, seal: signer("C") };
    const anchor = edit(scope, [], b, insert("x"));
    const n = edit(scope, [anchor.wire], c, { op: "create" });
    const child = edit(scope, [anchor.wire, n.wire], c, {
      op: "write",
      text: "hidden",
      index: 0,
      container: n.id,
    });
    const seen = [anchor.wire, n.wire, child.wire];
    const depends = edit(scope, seen, a, insert("!", 1));
    const withdrawal = edit(scope, [...seen, depends.wire], a, { op: "withdraw", container: n.id });
    const prior = [...seen, depends.wire, withdrawal.wire];
    expect(replay(scope, prior).display.note).toBeNull();
    const twin = edit(scope, [], b, insert("y"));
    const blocked = [...prior, twin.wire];
    const h = startWriter(scope, blocked, signer("C"), insert("z"));
    const yes = consent(scope, signer("A"), h.wire);
    expect(scope.open(h.wire).payload.first.forks).toEqual([[anchor.id, twin.id].sort()]);
    const renewed = [...blocked, h.wire, yes];
    const key = { writer: "C2" as const, holder: h };
    const plus = edit(scope, renewed, key, insert("!", 1));
    for (const rows of [
      blocked,
      [...blocked, h.wire],
      [...blocked, yes],
      renewed,
      [...renewed, plus.wire],
    ]) {
      for (const packets of [rows, rows.slice().reverse()]) {
        const { state, display } = replay(scope, packets);
        expect(state.historic.get(withdrawal.id)).toBe("admit");
        expect(state.status.get(withdrawal.id)).toBe("blocked");
        // Retain the actual failing observation as a positive control.
        expect(project(state.prior).note?.text).toBe("hidden");
        expect(display.unresolved).toEqual({ container: n.id, evidence: [withdrawal.id] });
        expect(display.note).toBeNull();
        expect(display.withheld).toEqual([child.id]);
      }
    }
    expect(replay(scope, [...renewed, plus.wire]).display.body).toBe("z!");
    expect(() =>
      edit(scope, renewed, key, { op: "write", text: "?", index: 0, container: n.id }),
    ).toThrow();
    expect(() => edit(scope, renewed, key, { op: "remove", container: n.id })).toThrow();
  }
});

test("a late conflicting approval cannot erase historical withdrawal evidence", () => {
  for (const single of [true, false]) {
    const { scope, signer } = fixture(single);
    const b = { writer: "B" as const, seal: signer("B") };
    const a = { writer: "A" as const, seal: signer("A") };
    const n = edit(scope, [], b, { op: "create" });
    const child = edit(scope, [n.wire], b, {
      op: "write",
      text: "hidden",
      index: 0,
      container: n.id,
    });
    const base = [n.wire, child.wire];
    const h = startWriter(scope, base, signer("C"), insert("x"));
    const alt = startWriter(scope, base, signer("C"), insert("y"));
    const first = [...base, h.wire, consent(scope, signer("A"), h.wire)];
    const depends = edit(scope, first, a, insert("!", 1));
    const hide = edit(scope, [...first, depends.wire], a, { op: "withdraw", container: n.id });
    const cut = [...first, depends.wire, hide.wire];
    expect(replay(scope, cut).display.note).toBeNull();
    const approve = consent(scope, signer("A"), alt.wire);
    for (const tail of [
      [approve, alt.wire],
      [alt.wire, approve],
    ]) {
      const half = replay(scope, [...cut, tail[0]!]);
      expect(half.state.status.get(hide.id)).toBe("admit");
      expect(half.display.note).toBeNull();
      const all = [...cut, ...tail];
      for (const rows of [all, all.slice().reverse()]) {
        const { state, display } = replay(scope, rows);
        expect(state.historic.get(hide.id)).toBe("admit");
        expect(state.status.get(hide.id)).toBe("blocked");
        expect(project(state.prior).note?.text).toBe("hidden");
        expect(display.note).toBeNull();
        expect(display.unresolved?.evidence).toEqual([hide.id]);
      }
    }
  }
});
