import { setup } from "./loss";
import { approve, petition, write } from "./detached";
import { insert } from "./branch";

export function reserve(single = false, spare = true) {
  const f = setup(single),
    { scope, signer, base, twin } = f;
  const holder = petition(scope, signer("C"), spare);
  const yes = approve(scope, signer("A"), holder.wire);
  const key = { writer: "C2" as const, holder };
  const header = [holder.wire, yes];
  const first = write(scope, [...header, ...base], key, insert("z", 1));
  const before = [...header, ...base, first.wire],
    after = [...before, twin.wire];
  return { ...f, holder, yes, first, key, header, before, after };
}
