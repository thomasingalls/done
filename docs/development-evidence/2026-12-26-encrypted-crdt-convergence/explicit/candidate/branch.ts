import { fixture, consent } from "./grant";
import { isolated } from "./continuation";
import { startWriter } from "./lifetime";

export const insert = (text: string, index = 0) => ({ op: "insert" as const, text, index });
export function blocked(single = false) {
  const f = fixture(single),
    { scope, signer, keys } = f;
  const device = isolated(keys);
  const n = device("B").edit({ op: "create" });
  const c = device("C");
  c.receive(n.wire);
  const child = c.edit({ op: "write", container: n.id, text: "q", index: 0 });
  const original = c.packets();
  const twin = device("B").edit(insert("x"));
  const shared = [n.wire, twin.wire];
  const holder = startWriter(scope, [...original, ...shared], signer("C"), insert("z"));
  const yes = consent(scope, signer("A"), holder.wire);
  const approved = [...shared, holder.wire, yes];
  return { ...f, n, twin, original, child, shared, holder, yes, approved };
}
