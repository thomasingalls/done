import { test, expect } from "vitest";
import { fixture, propose, request, consent, approved, continuation } from "./grant";
import type { Event } from "./isolation";

// Authority-only fixtures. Native command replay belongs to the receiver.
const first: Event["payload"] = {
  source: [],
  command: { op: "insert", text: "z", index: 0 },
  links: [],
  frame: "",
};
test("a restored C can request a second start, never approve it", () => {
  for (const single of [true, false]) {
    const { scope, signer } = fixture(single),
      { open } = scope;
    const attempt = propose(scope, signer("C"), first);
    const other = propose(scope, signer("C"), first);
    const yes = consent(scope, signer("A"), attempt.wire);
    expect(approved(scope, open(yes))).toBe(attempt.id);
    expect(approved(scope, open(yes))).not.toBe(other.id);
    for (const who of ["C", "B", "A2"] as const)
      expect(() => approved(scope, open(consent(scope, signer(who), other.wire)))).toThrow();
    expect(() => propose(scope, signer("A"), first)).toThrow();
    const p = open(attempt.wire).payload;
    expect(() => request(scope, open(signer("C")(2, p)))).toThrow();
    for (const change of [
      { doc: "other" },
      { parent: "A" },
      { generation: 2 },
      { client: 75 },
      { pk: open(other.wire).payload.pk },
      { first: { ...first, frame: "!" } },
      { proof: "" },
      { tag: "alias" },
    ])
      expect(() => request(scope, open(signer("C")(1, { ...p, ...change })))).toThrow();
    const foreign = fixture(single);
    expect(() => request(foreign.scope, foreign.keys.open(foreign.signer("C")(1, p)))).toThrow();
    expect(() =>
      approved(foreign.scope, foreign.keys.open(foreign.signer("A")(1, open(yes).payload))),
    ).toThrow();
  }
});
test("an earlier credential cannot manufacture a new-lifetime slot collision", () => {
  const { scope, signer } = fixture(),
    { open } = scope;
  const one = propose(scope, signer("C"), first),
    alt = propose(scope, signer("C"), first);
  const grant = request(scope, open(one.wire));
  const second = { ...first, source: [one.id] };
  const packet = open(one.next(2, second));
  expect(continuation(scope, grant, packet)).toEqual(second);
  const replay = open(signer("C")(2, packet.payload));
  expect(replay.id).toBe(packet.id);
  const replaced = open(alt.next(2, second)).payload;
  for (const change of [
    { request: alt.id },
    { pos: 3 },
    { proof: replaced.proof },
    { body: { ...second, frame: "?" } },
    { extra: 1 },
  ]) {
    expect(() =>
      continuation(scope, grant, open(signer("C")(2, { ...packet.payload, ...change }))),
    ).toThrow();
  }
  expect(() => continuation(scope, grant, open(one.next(2, first)))).toThrow();
  expect(() => continuation(scope, grant, open(signer("B")(2, packet.payload)))).toThrow();
});
