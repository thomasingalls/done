import { test, expect } from "vitest";
import { blocked, insert } from "./branch";
import { consent } from "./grant";
import { startWriter, replay } from "./lifetime";
import { journal, typeOffline, localBody, release } from "./offline";

test("two branches survive an aborted append, a lost reply and explicit release", async () => {
  for (const single of [true, false]) {
    const { scope, signer, holder, yes, shared, original, child } = blocked(single);
    const local = await journal(scope);
    await local.create(original, shared, holder.wire);
    const once = await local.load();
    const next = typeOffline(scope, once, holder, "!");
    await expect(local.append(1, next, "abort")).rejects.toThrow("aborted");
    expect(localBody(scope, await local.load())).toBe("z");
    await expect(local.append(1, next, "lost")).rejects.toThrow("lost");
    await expect(local.append(1, next)).rejects.toThrow("aborted");
    await expect(local.create(original, shared, holder.wire)).rejects.toThrow("aborted");
    const ready = await local.load();
    expect(localBody(scope, ready)).toBe("z!");
    expect(ready.original).toEqual(original);
    expect(replay(scope, ready.original).display.note?.text).toBe("q");
    expect(release(scope, ready, [])).toEqual([]);
    expect(replay(scope, [...shared, ...ready.draft]).display.body).toBe("");
    const alt = startWriter(scope, shared, signer("C"), insert("y"));
    expect(release(scope, ready, [alt.wire, consent(scope, signer("A"), alt.wire)])).toEqual([]);
    expect(() => typeOffline(scope, ready, alt, "?")).toThrow();
    const out = release(scope, ready, [yes]);
    expect(out).toEqual([holder.wire, next]);
    const peer = replay(scope, [...out, yes, ...shared, ...out]);
    expect(peer.display.body).toBe("z!");
    expect(peer.state.status.has(child.id)).toBe(false);
    out[0]!.fill(0);
    const restored = await local.load();
    expect(restored.original).toEqual(original);
    expect(restored.draft).toEqual([holder.wire, next]);
    expect(replay(scope, restored.original).display.note?.text).toBe("q");
    console.log({
      single,
      original: original.reduce((n, w) => n + w.length, 0),
      petition: holder.wire.length,
      decision: yes.length,
      offline: next.length,
    });
  }
});
test("late eligibility loss preserves an unpublishable suffix as originally typed", async () => {
  const { scope, signer, shared, original, holder, yes } = blocked();
  const local = await journal(scope);
  await local.create(original, shared, holder.wire);
  const next = typeOffline(scope, await local.load(), holder, "!");
  await local.append(1, next);
  const alt = startWriter(scope, shared, signer("C"), insert("x"));
  const evidence = [yes, alt.wire, consent(scope, signer("A"), alt.wire)];
  const later = await local.load();
  expect(release(scope, later, evidence)).toEqual([]);
  expect(localBody(scope, later)).toBe("z!");
  expect(replay(scope, [...shared, ...later.draft, ...evidence]).display.body).toBe("");
  expect(replay(scope, later.original).display.note?.text).toBe("q");
});
