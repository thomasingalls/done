import { expect, test } from "vitest";
import { group, type Writer } from "./replica";
import { documentProgram, project, localCopy } from "./notes";

test("withdrawal, native removal, replacement, and an isolated offline author", () => {
  let compared = 0;
  for (const single of [true, false])
    for (const populated of [true, false])
      for (const effect of ["withdraw", "remove", "replace"] as const) {
        const { keys, device } = group(documentProgram, single);
        const b = device("B"),
          c = device("C"),
          a = device("A");
        const root = b.edit({ op: "create" });
        if (populated) b.edit({ op: "write", container: root.id, index: 0, text: "b" });
        a.receive(...b.packets());
        c.receive(...b.packets());
        // C did not receive A's action before composing the offline update.
        const child = c.edit({
          op: "write",
          container: root.id,
          index: Number(populated),
          text: "!",
        });
        const hide = a.edit({
          op: effect === "withdraw" ? "withdraw" : "remove",
          container: root.id,
        });
        const replacement = effect === "replace" ? a.edit({ op: "create" }) : null;
        const cmd = keys.open(child.wire).payload;
        expect(cmd.links.some((e: { role: string }) => e.role === "parent")).toBe(!populated);
        const expected = populated ? "b!" : "!";
        expect(project(c.state().prior).note?.text).toBe(expected);
        for (const order of [
          [...a.packets(), child.wire],
          [...c.packets(), ...a.packets()].reverse(),
          [...c.packets(), ...a.packets()],
        ]) {
          const r = device("A2");
          r.receive(...order);
          const h = r.state();
          expect(h.status.get(child.id)).toBe("admit");
          expect(h.status.get(hide.id)).toBe("admit");
          const current = project(h.prior);
          expect(current.note).toEqual(replacement ? { id: replacement.id, text: "" } : null);
          expect(current.withheld).toContain(child.id);
          const reopened = device("C");
          reopened.receive(...r.packets().reverse());
          expect(project(reopened.state().prior)).toEqual(current);
          expect(localCopy(reopened.state().prior, child.id, "C")).toEqual({
            id: root.id,
            text: expected,
          });
          expect(() =>
            reopened.edit({ op: "write", container: root.id, index: 0, text: "?" }),
          ).toThrow();
          if (replacement) {
            reopened.edit({ op: "write", container: replacement.id, index: 0, text: "new" });
            expect(project(reopened.state().prior).note?.text).toBe("new");
            expect(localCopy(reopened.state().prior, child.id, "C").text).toBe(expected);
          }
        }
        // With the very same anchors, claim to have seen the suppression first.
        const source = a
          .state()
          .prior.map((f) => f.id)
          .sort();
        function disputed(who: Writer, info: object) {
          const wire = keys.seal(who, 1, info),
            r = device("A2");
          r.receive(...a.packets(), wire);
          return r.state().status.get(keys.open(wire).id);
        }
        expect(disputed("C", { ...cmd, source })).toBe("impossible");
        if (replacement)
          expect(
            disputed("C", {
              ...cmd,
              source,
              command: { ...cmd.command, container: replacement.id },
            }),
          ).toBe("invalid");
        if (effect === "withdraw")
          expect(disputed("C", keys.open(hide.wire).payload)).toBe("invalid");
        compared++;
      }
  expect(compared).toBe(12);
});
test("visibility change does not erase the body, or mutate the native log", () => {
  const { device } = group(documentProgram);
  const b = device("B"),
    c = device("C"),
    a = device("A");
  const root = b.edit({ op: "create" });
  c.receive(root.wire);
  const child = c.edit({ op: "write", container: root.id, index: 0, text: "private" });
  a.receive(...c.packets());
  a.edit({ op: "withdraw", container: root.id });
  const scratch = a.edit({ op: "insert", index: 0, text: "elsewhere" });
  expect(project(a.state().prior)).toEqual({ body: "elsewhere", note: null, withheld: [child.id] });
  a.edit({ op: "undo", of: [scratch.id] });
  expect(project(a.state().prior).body).toBe("");
  expect(localCopy(a.state().prior, child.id, "C").text).toBe("private");
});
