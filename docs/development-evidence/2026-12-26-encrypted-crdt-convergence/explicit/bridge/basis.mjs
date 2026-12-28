// Generated, single-document experiment. No production envelope or parsing claim.
// Offered operations are adversarial edits inside this small schema.
import * as Y from "yjs";
import {
  generateKeyPairSync,
  sign,
  verify,
  randomBytes,
  createCipheriv,
  createDecipheriv,
  createHash,
} from "node:crypto";
import assert from "node:assert/strict";

export const bytes = (v) => Buffer.from(JSON.stringify(v));
export const hash = (v) => createHash("sha256").update(bytes(v)).digest("hex");
export const same = (a, b) => JSON.stringify(a) === JSON.stringify(b);
export function channel(single = false) {
  const keys = new Map(["A", "A2", "B", "C"].map((n) => [n, generateKeyPairSync("ed25519")]));
  const scope = single ? "one" : "multi";
  const roster = single
    ? { A: "Alice", A2: "Alice", B: "Alice", C: "Alice" }
    : { A: "Alice", A2: "Alice", B: "Bob", C: "Carol" };
  const secret = randomBytes(32);
  const seal = (writer, pos, payload) => {
    const data = [scope, roster[writer], writer, pos, payload];
    const raw = bytes([
      data,
      sign(null, bytes(data), keys.get(writer).privateKey).toString("base64"),
    ]);
    const nonce = randomBytes(12),
      enc = createCipheriv("aes-256-gcm", secret, nonce);
    return Buffer.concat([nonce, enc.update(raw), enc.final(), enc.getAuthTag()]);
  };
  function open(packet) {
    const dec = createDecipheriv("aes-256-gcm", secret, packet.subarray(0, 12));
    dec.setAuthTag(packet.subarray(-16));
    const [data, sig] = JSON.parse(
      Buffer.concat([dec.update(packet.subarray(12, -16)), dec.final()]),
    );
    const [doc, principal, writer, pos, payload] = data;
    if (
      doc !== scope ||
      !keys.has(writer) ||
      roster[writer] !== principal ||
      !Number.isSafeInteger(pos) ||
      pos <= 0 ||
      !verify(null, bytes(data), keys.get(writer).publicKey, Buffer.from(sig, "base64"))
    )
      throw Error("unauthorized");
    return { writer, pos, payload, id: hash(data) };
  }
  return { seal, open };
}

const doc = (client) => {
  const d = new Y.Doc({ gc: false });
  d.clientID = client;
  d.getText("t");
  return d;
};
export function capture(d, edit) {
  const updates = [],
    save = (b) => updates.push(b);
  d.on("update", save);
  try {
    d.transact(() => edit(d.getText("t")));
    assert.equal(updates.length, 1);
    return updates[0];
  } finally {
    d.off("update", save);
  }
}
const b64 = (b) => Buffer.from(b).toString("base64");
function run(text, client) {
  const d = doc(client);
  try {
    const frames = [capture(d, (t) => t.insert(0, text))];
    if (text === "xy") frames.push(capture(d, (t) => t.insert(2, "."))); // same-writer continuation
    return frames;
  } finally {
    d.destroy();
  }
}
// Issuer positions must be independently admitted. Never infer eligibility
// from having a second projection available.
export function admitted(open, packets) {
  const seen = new Map(),
    orig = [];
  for (const p of packets) {
    const row = open(p),
      k = row.writer + ":" + row.pos;
    if (seen.has(k) && seen.get(k) !== row.id) throw Error("publisher fork");
    if (!seen.has(k)) orig.push(row);
    seen.set(k, row.id);
  }
  return orig;
}
export function fixture(single = false) {
  const c = channel(single);
  const make = (key, i, s) => c.seal(key, i, ["run", s, run(s, 73).map(b64)]);
  const originals = [
    make("A", 1, "xy"),
    make("A", 2, "UV"),
    make("A", 3, "zz"),
    make("A2", 1, "qq"),
  ];
  const rows = admitted(c.open, originals);
  for (const r of rows) {
    const [tag, s, frames] = r.payload;
    assert.equal(tag, "run");
    assert.deepEqual(frames, run(s, 73).map(b64));
  }
  const [x, u, z, q] = rows;
  const left = view([x], true),
    right = view([u], true);
  // Fixed, independently reconstructed recovery orders for this trial.
  const source = view([x, u]),
    later = view([z, x, u]),
    latest = view([q, z, x, u]);
  const targets = [
    [x.id, 0],
    [u.id, 1],
  ];
  return { c, make, originals, rows, x, u, z, q, left, right, source, later, latest, targets };
}
// Each run is a disconnected root. The fixture numbers runs in a supplied
// stable order. No assignment policy for arbitrary Yjs histories is assumed.
export function view(rows, raw = false) {
  assert(!raw || rows.length === 1);
  const entries = [],
    frames = [];
  for (const [i, r] of rows.entries()) {
    const client = raw ? 73 : 10 + i;
    const s = r.payload[1];
    const updates = run(s, client);
    frames.push(...updates);
    for (let j = 0; j < s.length + (s === "xy" ? 1 : 0); j++)
      entries.push([
        [client, j],
        [r.id, j],
      ]);
  }
  return {
    entries,
    frames,
    materialize() {
      const d = doc(99);
      for (const frame of frames) Y.applyUpdate(d, frame, "remote");
      return d;
    },
  };
}
export function footprint(base64) {
  const { structs, ds } = Y.decodeUpdate(Buffer.from(base64, "base64"));
  if (structs.length) throw Error("delete only");
  const result = [];
  for (const [client, spans] of ds.clients)
    for (const { clock, len } of spans) {
      if (len < 1 || len > 16) throw Error("outside fixture");
      for (let j = 0; j < len; j++) result.push([client, clock + j]);
    }
  if (!result.length || new Set(result.map((k) => JSON.stringify(k))).size !== result.length)
    throw Error("invalid targets");
  return result.sort(([a, i], [b, j]) => a - b || i - j);
}
export function at(entries, slot) {
  return entries.find(([k]) => same(k, slot))?.[1];
}
export function resolve(entries, point) {
  const match = entries.filter(([, p]) => same(p, point));
  if (match.length !== 1) throw Error("missing or ambiguous creation");
  return match[0][0];
}
function erase(t, slots) {
  const indexes = [];
  let i = 0;
  for (let item = t._start; item; item = item.right)
    if (!item.deleted)
      for (let j = 0; j < item.length; j++, i++)
        if (slots.some((k) => same(k, [item.id.client, item.id.clock + j]))) indexes.push(i);
  assert.equal(indexes.length, slots.length);
  for (const k of indexes.reverse()) t.delete(k, 1);
}
export function issue(basis, targets, root = hash(basis.entries)) {
  const d = basis.materialize();
  try {
    const frame = b64(
      capture(d, (t) =>
        erase(
          t,
          targets.map((p) => resolve(basis.entries, p)),
        ),
      ),
    );
    const names = footprint(frame).map((id) => at(basis.entries, id));
    return ["erase", root, frame, names];
  } finally {
    d.destroy();
  }
}
export function check(payload, lookup) {
  const [kind, root, frame, names] = payload;
  if (kind !== "erase") return "dispute";
  const slots = footprint(frame);
  if (slots.length !== names.length) return "dispute";
  let missing = false;
  for (const [i, k] of slots.entries()) {
    const point = lookup(root, k);
    if (point === undefined) missing = true;
    else if (!same(names[i], point)) return "dispute";
  }
  return missing ? "wait" : "eligible";
}
export const full = (views) => (id, k) => {
  const v = views.find((v) => hash(v.entries) === id);
  if (!v) return undefined;
  return at(v.entries, k) ?? false;
};
// Translate a checked pure deletion to the recipient addresses without
// regenerating user intent. Only the test subset of V1 is supported.
export function remap(delta, move) {
  const ds = Y.createDeleteSet();
  for (const [a, i] of footprint(delta)) {
    const [c, k] = move([a, i]);
    const cells = ds.clients.get(c) ?? [];
    cells.push({ clock: k, len: 1 });
    ds.clients.set(c, cells);
  }
  const enc = new Y.UpdateEncoderV1();
  enc.writeLen(0);
  enc.writeLen(ds.clients.size);
  for (const [c, cells] of [...ds.clients].sort(([a], [b]) => b - a)) {
    enc.resetDsCurVal();
    enc.writeClient(c);
    enc.writeLen(cells.length);
    for (const r of cells.sort((a, b) => a.clock - b.clock)) {
      enc.writeDsClock(r.clock);
      enc.writeDsLen(r.len);
    }
  }
  return enc.toUint8Array();
}
export function targetDelta(payload, to) {
  const slots = footprint(payload[2]);
  return remap(payload[2], (slot) =>
    resolve(to.entries, payload[3][slots.findIndex((k) => same(k, slot))]),
  );
}
export function observe(d) {
  assert(!d.store.pendingStructs && !d.store.pendingDs);
  return [d.getText("t").toString(), b64(Y.encodeStateAsUpdate(d))];
}
