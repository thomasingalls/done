import { test, expect } from "vitest";
import { reserve } from "./reserve";
import { write, inspect, resume, petition, approve } from "./detached";
import { insert } from "./branch";
import { proposal } from "./continuation";

test("late evidence is required before accepting any part of the resumed stream", () => {
  const { scope, holder, after, first, twin, anchor, yes, key } = reserve();
  const r = resume(scope, after, holder, "r");
  const plus = write(scope, [...after, r.wire], key, insert("!", 1));
  for (const required of [holder.wire, yes, first.wire, anchor.wire, twin.wire]) {
    const missing = [plus.wire, r.wire, ...after.filter((w) => w !== required)];
    const half = inspect(scope, missing);
    expect(half.state.status.get(r.id)).not.toBe("admit");
    expect(half.state.status.get(plus.id)).not.toBe("admit");
    expect(half.display.body.includes("r")).toBe(false);
    expect(inspect(scope, [...missing, required]).display.body).toBe("r!");
  }
});

test("valid signatures alone cannot fill the missing publisher position", () => {
  const { scope, holder, after, first, anchor, twin, base, before, signer } = reserve();
  const r = resume(scope, after, holder, "r");
  const body = scope.open(r.wire).payload.body;
  const retry = proposal(inspect(scope, after).state, "C2", insert("r"));
  const tryBody = (edit: object) => {
    const w = holder.next(3, { ...body, ...edit });
    const view = inspect(scope, [...after, w]);
    expect(view.rejected).toEqual([]);
    expect(view.display.body).toBe("");
    return view.state.historic.get(scope.open(w).id);
  };
  // Without the predecessor the pair also falls outside the declared view.
  expect(tryBody({ afterLoss: undefined })).toBe("invalid");
  expect(tryBody({ afterLoss: undefined, forks: [] })).toBe("blocked");
  expect(tryBody({ afterLoss: anchor.id })).toBe("invalid");
  expect(tryBody({ forks: [] })).toBe("invalid");
  expect(tryBody({ forks: [[anchor.id, first.id].sort()] })).toBe("invalid");
  expect(tryBody({ forks: [[anchor.id, anchor.id]] })).toBe("invalid");
  expect(tryBody({ source: [holder.id, first.id].sort() })).toBe("invalid");
  expect(tryBody({ frame: retry.frame })).toBe("invalid");
  expect(tryBody({ command: insert("another") })).toBe("invalid");
  expect(tryBody({ command: insert("r", 1) })).toBe("impossible");
  expect(() => resume(scope, before, holder, "r")).toThrow();
  // An unrelated genuine dispute cannot authorize removing this position.
  const unrelated = base
    .slice(0, 2)
    .map((w) => scope.open(w).id)
    .sort();
  expect(tryBody({ forks: [unrelated] })).toBe("invalid");
  // A different true fork at the anchor's position still needs the
  // particular evidence named by this command.
  const extra = write(scope, [], { writer: "A2", seal: signer("A2") }, insert("w"));

  expect(tryBody({ forks: [[extra.id, anchor.id].sort()] })).toBe("waiting");
  const wrong = holder.next(3, { ...body, forks: [[extra.id, twin.id].sort()] });
  expect(inspect(scope, [...after, extra.wire, wrong]).state.status.get(scope.open(wrong).id)).toBe(
    "invalid",
  );
  const real = inspect(scope, [...after, extra.wire, r.wire]);
  expect(real.display.body).toBe("r");
});

test("a known invalid predecessor or a fork on the same publisher cannot justify renewal", () => {
  const { scope, holder, key, header, after, first, before, base, signer } = reserve();
  const r = resume(scope, after, holder, "r");
  const invalid = holder.next(2, {
    ...scope.open(first.wire).payload.body,
    command: insert("z", 0),
  });
  const changed = holder.next(3, {
    ...scope.open(r.wire).payload.body,
    afterLoss: scope.open(invalid).id,
  });
  const bad = inspect(scope, [...after.filter((w) => w !== first.wire), changed, invalid]);
  expect(bad.state.historic.get(scope.open(invalid).id)).toBe("impossible");
  expect(bad.state.historic.get(scope.open(changed).id)).toBe("blocked");

  const second = write(scope, [...base, ...header], key, insert("also", 1));
  const third = write(scope, before, key, insert("?", 2));
  const rival = petition(scope, signer("C"), true);
  for (const conflict of [
    [second.wire],
    [third.wire],
    [rival.wire, approve(scope, signer("A"), rival.wire)],
  ]) {
    const all = [...after, r.wire, ...conflict];
    for (const packets of [all, all.slice().reverse()]) {
      const at = inspect(scope, packets);
      expect(at.state.historic.get(r.id)).toBe("admit");
      expect(at.state.status.get(r.id)).toBe(conflict[0] === third.wire ? "fork" : "blocked");
      expect(at.display.body).toBe("");
      expect(() => write(scope, packets, key, insert("!"))).toThrow();
    }
  }
});
