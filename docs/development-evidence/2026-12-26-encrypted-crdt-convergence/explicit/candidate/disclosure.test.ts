import { test, expect } from "vitest";
import { reserve } from "./reserve";
import { insert } from "./branch";
import { inspect, write, resume } from "./detached";
import { journal } from "./offline";
import { proposal } from "./continuation";

test("the pending restart does not rescue a first position its author keeps private", async () => {
  for (const single of [true, false]) {
    const { scope, holder, base, original, after, header, first, key, twin, anchor, child } =
      reserve(single);
    const local = await journal(scope);
    await local.create(original, [...base, ...header], first.wire);
    const r = resume(scope, after, holder, "r");
    await expect(local.append(1, r.wire, "lost")).rejects.toThrow("lost");
    const vault = await local.load();
    expect(vault.original).toEqual(original);
    expect(vault.draft).toEqual([first.wire, r.wire]);
    expect(inspect(scope, vault.original).display.note?.text).toBe("q");
    expect(inspect(scope, [...vault.base, vault.draft[0]!]).display.body).toBe("xz");
    expect(inspect(scope, [...vault.base, ...vault.draft, twin.wire]).display.body).toBe("r");
    const sparse = [...header, anchor.wire, twin.wire, r.wire];
    const incomplete = inspect(scope, sparse);
    expect(incomplete.state.historic.get(r.id)).toBe("waiting");
    expect(incomplete.display.body).toBe("");
    expect(scope.open(r.wire).payload.body.afterLoss).toBe(first.id);
    const supplied = [...sparse, first.wire];
    const full = inspect(scope, supplied);
    expect(full.display.body).toBe("r");
    expect(full.state.status.has(child.id)).toBe(false);
    expect(full.state.status.get(first.id)).toBe("blocked");
    expect(full.facts.find((e) => e.id === first.id)?.payload.command).toEqual(insert("z", 1));
    // The alternative to publishing a blocked private packet is to withhold
    // release. No authorization to silently relay it follows from this test.
    const another = write(scope, supplied, key, insert("!", 1));
    expect(inspect(scope, [...sparse, another.wire]).display.body).toBe("");
    console.log({
      single,
      approval: header.reduce((n, w) => n + w.length, 0),
      first: first.wire.length,
      proofPair: anchor.wire.length + twin.wire.length,
      resume: r.wire.length,
      all: supplied.reduce((n, w) => n + w.length, 0),
    });
  }
});
test("a second disputed anchor consumes the only fallback", () => {
  for (const single of [true, false]) {
    const { scope, signer, after, holder, key } = reserve(single);
    const a = { writer: "A" as const, seal: signer("A") };
    const other = write(scope, [], a, insert("w"));
    const later = write(scope, [], a, insert("t"));
    const view = [...after, other.wire];
    const r = resume(scope, view, holder, "r");
    const cut = [...view, r.wire];
    expect(inspect(scope, cut).display.body).toBe("rw");
    expect(
      scope
        .open(r.wire)
        .payload.body.links.some(
          (e: { event: string; role: string }) => e.event === other.id && e.role === "right",
        ),
    ).toBe(true);
    const current = [...cut, later.wire];
    const lost = inspect(scope, current);
    expect(lost.state.status.get(holder.id)).toBe("admit");
    expect(lost.state.historic.get(r.id)).toBe("admit");
    expect(lost.state.status.get(r.id)).toBe("blocked");
    expect(lost.display.body).toBe("");
    expect(() => write(scope, current, key, insert("s"))).toThrow();
    expect(() => resume(scope, current, holder, "s")).toThrow();
    const body = proposal(lost.state, "spare", insert("s"));
    const skip = holder.next(4, {
      ...body,
      afterLoss: r.id,
      forks: [other.id < later.id ? [other.id, later.id] : [later.id, other.id]],
    });
    expect(inspect(scope, [...current, skip]).rejected).toEqual([scope.open(skip).id]);
    expect(inspect(scope, cut).display.body).toBe("rw");
  }
});
