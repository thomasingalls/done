import { fixture, consent } from "./grant";
import { isolated } from "./continuation";
import { startWriter } from "./lifetime";
import { insert } from "./branch";

// Keep Carol's old q private. A2, a separate writer from the approving
// device A, supplies a second anchor. Its twin is delivered only later.
export function setup(single: boolean) {
  const f = fixture(single),
    device = isolated(f.keys);
  const note = device("B").edit({ op: "create" });
  const c = device("C");
  c.receive(note.wire);
  const child = c.edit({ op: "write", text: "q", index: 0, container: note.id });
  const original = c.packets();
  const dispute = device("B").edit(insert("b"));
  const anchor = device("A2").edit(insert("x"));
  const twin = device("A2").edit(insert("y"));
  const base = [note.wire, dispute.wire, anchor.wire];
  return { ...f, base, original, anchor, child, twin };
}
export function attached(f: ReturnType<typeof setup>) {
  const { scope, signer, base, original, twin } = f;
  const holder = startWriter(scope, [...original, ...base], signer("C"), insert("z", 1));
  const yes = consent(scope, signer("A"), holder.wire);
  const before = [...base, holder.wire, yes];
  return { holder, yes, before, after: [...before, twin.wire] };
}
