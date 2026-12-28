// Generated ASCII single-text broadcasts. Independent observations come from
// the pinned native linked list, never a replay through the candidate adapter.
import * as Y from "yjs";
import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { mkdtempSync, rmSync, readFileSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { resolve, join } from "node:path";

const pin = "6a1bfe1949602ccc7596b24de0fb0555c5d158ae";
const upstream = resolve(process.argv[2]);
assert.equal(execFileSync("git", ["rev-parse", "HEAD"], { cwd: upstream }).toString().trim(), pin);
assert.equal(execFileSync("git", ["status", "--porcelain"], { cwd: upstream }).length, 0);
const address = (i, n = 0) => (i ? [i.client, i.clock + n] : null);
const key = (i) => i?.join("/") ?? "-";
function units(item) {
  assert(item instanceof Y.Item && item.content instanceof Y.ContentString);
  const text = item.content.str;
  assert(/^[a-zA-Z]+$/.test(text));
  return [...text].map((c, i) => ({
    id: address(item.id, i),
    left: i ? address(item.id, i - 1) : address(item.origin),
    right: address(item.rightOrigin),
    c,
  }));
}
function snapshot(d) {
  assert(!d.store.pendingStructs && !d.store.pendingDs);
  const items = [];
  for (let it = d.getText("t")._start; it; it = it.right)
    items.push(...units(it).map((o) => ({ ...o, del: it.deleted })));
  assert.equal(
    items
      .filter((o) => !o.del)
      .map((o) => o.c)
      .join(""),
    d.getText("t").toString(),
  );
  return items;
}
// In the single-list fragment check the interval against the transitive
// origins of this insert, in predecessor order. Also require observed deletes.
function valid(rows, op) {
  const pos = new Map(rows.map((r, i) => [key(r.id), i]));
  if (op.target) return pos.has(key(op.target));
  const l = op.left ? pos.get(key(op.left)) : -1;
  const r = op.right ? pos.get(key(op.right)) : rows.length;
  if (!(l < r) || pos.has(key(op.id))) return false;
  const work = [op.left, op.right],
    seen = new Set();
  while (work.length) {
    const id = work.pop();
    if (!id || seen.has(key(id))) continue;
    const i = pos.get(key(id));
    if (i === undefined || (l < i && i < r)) return false;
    seen.add(key(id));
    work.push(rows[i].left, rows[i].right);
  }
  return true;
}
const batches = [],
  mapping = new Map(),
  next = new Map();
function author(client, seen, edit) {
  const d = new Y.Doc({ gc: false });
  try {
    const t = d.getText("t");
    for (const n of seen) Y.applyUpdate(d, batches[n].bytes);
    d.clientID = client; // resume the generated writer only after loading its prefix
    let bytes;
    const before = snapshot(d);
    const insertClock = Y.getState(d.store, client);
    d.on("update", (b) => {
      assert(!bytes);
      bytes = b;
    });
    d.transact(() => edit(t));
    const { structs, ds } = Y.decodeUpdate(bytes);
    const ops = structs.flatMap(units);
    for (const [a, spans] of ds.clients)
      for (const { clock, len } of spans)
        for (let i = 0; i < len; i++) ops.push({ target: [a, clock + i] });
    assert(ops.length && (structs.length === 0 || ds.clients.size === 0));
    const after = snapshot(d);
    for (const [i, o] of ops.entries()) {
      // For a multi-unit run its prior cells already precede this cell.
      const prior = new Set([...before, ...ops.slice(0, i)].map((x) => key(x.id)));
      assert(
        valid(
          after.filter((x) => prior.has(key(x.id))),
          o,
        ),
      );
      const clock = next.get(client) ?? 0;
      o.msg = [client, clock];
      next.set(client, clock + 1);
      if (o.id) {
        assert.equal(o.id[0], client);
        assert(!mapping.has(key(o.id)));
        mapping.set(key(o.id), o.msg);
      }
    }
    batches.push({ seen, ops, bytes, insertClock, after });
  } finally {
    d.destroy();
  }
}
author(10, [], (t) => t.insert(0, "ac"));
author(20, [0], (t) => t.insert(1, "X"));
author(30, [0], (t) => t.insert(1, "Y"));
author(20, [0, 1], (t) => t.delete(1, 1));
author(20, [0, 1, 3], (t) => t.insert(1, "Z"));
author(30, [0, 2, 1], (t) => t.insert(0, "p")); // observed X, does not reference it
author(10, [0, 1, 2, 3, 4, 5], (t) => t.delete(1, 2));
assert.equal(batches[3].insertClock, batches[4].insertClock);
assert.notDeepEqual(batches[3].ops[0].msg, batches[4].ops[0].msg);
assert(!valid([], batches[3].ops[0]));
assert(!valid([], batches[1].ops[0]));
const [a, b, o, n] = [
  { id: [0, 0], left: null, right: null },
  { id: [1, 0], left: [0, 0], right: null },
  { id: [2, 0], left: null, right: [1, 0] },
  { id: [3, 0], left: [0, 0], right: null },
];
assert(!valid([a, b], o));
assert(valid([a, b], n)); // contains another item, but not a reachable one
assert(valid(batches[2].after, batches[1].ops[0]));
// Full declared observation order, including edges that don't appear in the bytes.
function legal(seq) {
  const seen = new Set();
  for (const i of seq) {
    if (seen.has(i) || !batches[i].seen.every((x) => seen.has(x))) return false;
    seen.add(i);
  }
  return true;
}
assert(!legal([0, 2, 5]));
assert(valid(batches[2].after, batches[5].ops[0]));
assert(!legal([0, 0]));
const pair = ([w, t]) => "⟨" + w + "," + t + "⟩";
const ref = (p) => (p ? "(some " + pair(mapping.get(key(p))) + ")" : "none");
const list = (a) => "[" + a.join(",") + "]";
const leanOp = (o) =>
  o.id
    ? ".insert ⟨" + ref(o.left) + "," + ref(o.right) + ',"' + o.c + '",' + pair(o.msg) + "⟩"
    : ".delete " + pair(o.msg) + " " + pair(mapping.get(key(o.target)));
const raw = (rows) =>
  list(
    rows.map(
      (o) =>
        "⟨" +
        ref(o.left) +
        "," +
        ref(o.right) +
        ',"' +
        o.c +
        '",' +
        pair(mapping.get(key(o.id))) +
        "⟩",
    ),
  );
const outputs = new Set(),
  cases = [],
  orders = [];
function visit(seq) {
  assert(legal(seq));
  if (seq.length) {
    const d = new Y.Doc({ gc: false });
    try {
      for (const n of seq) Y.applyUpdate(d, batches[n].bytes);
      const rows = snapshot(d);
      Y.applyUpdate(d, batches[seq.at(-1)].bytes);
      assert.deepEqual(snapshot(d), rows);
      const msgs = seq.flatMap((i) => batches[i].ops);
      const dead = list(rows.filter((o) => o.del).map((o) => pair(mapping.get(key(o.id)))));
      cases.push("  check " + list(msgs.map(leanOp)) + " " + raw(rows) + " " + dead);
      if (seq.length === batches.length) {
        orders.push(seq);
        outputs.add(JSON.stringify(rows));
      }
    } finally {
      d.destroy();
    }
  }
  for (const i of batches.keys()) if (legal([...seq, i])) visit([...seq, i]);
}
visit([]);
assert(orders.length >= 2);
assert.equal(outputs.size, 1);
for (const [i, batch] of batches.entries()) assert(legal([...batch.seen, i]));
console.log({
  orders: orders.length,
  prefixes: cases.length,
  units: [...next.values()].reduce((a, b) => a + b),
  visible: JSON.parse([...outputs][0])
    .filter((o) => !o.del)
    .map((o) => o.c)
    .join(""),
});
const tmp = mkdtempSync(join(tmpdir(), "yjs-check-"));
try {
  const file = join(tmp, "Trace.lean");
  writeFileSync(
    file,
    readFileSync(new URL("./Trace.inc", import.meta.url), "utf8") +
      cases.join("\n") +
      '\n  IO.println "trace OK"\n',
  );
  const out = execFileSync("lake", ["env", "lean", "--run", file], {
    cwd: upstream,
    timeout: 90000,
    encoding: "utf8",
  });
  console.log(out.trim());
  assert(out.includes("trace OK") && !/sorryAx|warning:|error:/.test(out));
} finally {
  rmSync(tmp, { recursive: true });
}
