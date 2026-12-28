// Candidate 2, generated roster. One reserved native namespace, one
// generation. The original C credential is shared with the restored copy.
// Its outer seal alone must never suffice to write in the new namespace.
import { generateKeyPairSync, randomBytes, createPublicKey, sign, verify } from "node:crypto";
import { channel, bytes } from "../bridge/basis.mjs";
import { check, encode, type Keys } from "./replica";
import type { Event } from "./isolation";

type Content = Event["payload"];
export type Scope = { doc: string; open: Keys["open"] };
export type Letter = {
  writer: string;
  pos: number;
  id: string;
  payload: Partial<
    Record<
      | "kind"
      | "doc"
      | "parent"
      | "generation"
      | "client"
      | "pk"
      | "first"
      | "proof"
      | "request"
      | "pos"
      | "body",
      unknown
    >
  >;
};
export type Seal = (pos: number, payload: unknown) => Buffer;
export function fixture(single = false) {
  const keys = channel(single);
  const scope: Scope = { doc: randomBytes(32).toString("hex"), open: keys.open };
  const signer =
    (who: "A" | "A2" | "B" | "C"): Seal =>
    (pos, value) =>
      keys.seal(who, pos, value);
  return { keys, scope, signer };
}

export function shape(v: object, ns: string[]) {
  check(Object.keys(v).join(",") === ns.join(","));
}
function exact64(input: unknown) {
  check(typeof input === "string");
  const b = Buffer.from(input, "base64");
  check(encode(b) === input);
  return b;
}
export function verifyFresh(pk: string, message: unknown, proof: unknown) {
  const key = createPublicKey({ type: "spki", format: "der", key: exact64(pk) });
  check(
    key.asymmetricKeyType === "ed25519" &&
      encode(key.export({ type: "spki", format: "der" })) === pk,
  );
  check(verify(null, bytes(message), key, exact64(proof)));
}

const address = { parent: "C", generation: 1, client: 76 } as const;
const start = (doc: string, pk: string, first: Content) => ({
  kind: "start",
  doc,
  ...address,
  pk,
  first,
});
const later = (doc: string, request: string, pos: number, body: Content) => ({
  kind: "later",
  doc,
  request,
  pos,
  body,
});
const allow = (doc: string, request: string) => ({ kind: "allow", doc, request });

// Holder only. Keep the same request ID through approval and any retries.
// The approval is for this exact first command. It never contains an old
// private branch or an instruction to translate its edits.
export function propose(scope: Scope, asCarol: Seal, first: Content) {
  const { publicKey, privateKey } = generateKeyPairSync("ed25519");
  const pk = encode(publicKey.export({ type: "spki", format: "der" }));
  const signed = (m: object) => ({ ...m, proof: encode(sign(null, bytes(m), privateKey)) });
  const wire = asCarol(1, signed(start(scope.doc, pk, first)));
  const { id } = request(scope, scope.open(wire));
  return {
    wire,
    id,
    next: (pos: number, body: Content) => asCarol(pos, signed(later(scope.doc, id, pos, body))),
  };
}

function content(v: unknown): Content {
  const body = v as Content;
  check(Array.isArray(body.source) && body.source.every((s) => typeof s === "string"));
  return body;
}
export function request(scope: Scope, r: Letter) {
  const p = r.payload;
  check(r.writer === "C" && r.pos === 1 && p.kind === "start" && p.doc === scope.doc);
  check(
    p.parent === address.parent &&
      p.generation === address.generation &&
      p.client === address.client,
  );
  check(typeof p.pk === "string");
  const first = content(p.first),
    statement = start(scope.doc, p.pk, first);
  check(first.command.op === "insert");
  shape(p, [...Object.keys(statement), "proof"]);
  verifyFresh(p.pk, statement, p.proof);
  return { id: r.id, pk: p.pk, first };
}
export function consent(scope: Scope, asOwner: Seal, wire: Buffer) {
  const { id } = request(scope, scope.open(wire));
  return asOwner(1, allow(scope.doc, id));
}
export function approved(scope: Scope, r: Letter) {
  const p = r.payload;
  check(r.writer === "A" && r.pos === 1 && p.kind === "allow" && p.doc === scope.doc);
  check(typeof p.request === "string");
  shape(p, Object.keys(allow(scope.doc, p.request)));
  return p.request;
}
export function continuation(scope: Scope, grant: ReturnType<typeof request>, r: Letter) {
  const p = r.payload;
  check(r.writer === "C" && r.pos > 1 && p.kind === "later" && p.doc === scope.doc);
  check(p.request === grant.id && p.pos === r.pos);
  const body = content(p.body),
    statement = later(scope.doc, grant.id, r.pos, body);
  shape(p, [...Object.keys(statement), "proof"]);
  verifyFresh(grant.pk, statement, p.proof);
  check(body.source.includes(grant.id));
  return body;
}
