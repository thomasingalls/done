// Compare expanded raw UTF-16 units, including deleted payloads, with
// the pinned sequence interpreters. Never send surrogate literals to Lean.
import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
import * as Y from "yjs";
import { capture, observe } from "./basis.mjs";
const cwd = resolve(process.argv[2]);
assert.equal(
  execFileSync("git", ["rev-parse", "HEAD"], { cwd }).toString().trim(),
  "6a1bfe1949602ccc7596b24de0fb0555c5d158ae",
);
assert.equal(execFileSync("git", ["status", "--porcelain"], { cwd }).length, 0);
const pt = (id, i = 0) => (id ? "⟨" + id.client + "," + (id.clock + i) + "⟩" : null);
function cells(item) {
  assert(item.content instanceof Y.ContentString);
  const optional = (v) => (v ? "(some " + v + ")" : "none");
  return item.content.getContent().map((c, i) => {
    const l = optional(i ? pt(item.id, i - 1) : pt(item.origin)),
      r = optional(pt(item.rightOrigin));
    const id = pt(item.id, i);
    return { id, c, input: "⟨" + l + "," + r + ',"' + c.charCodeAt(0) + '",' + id + "⟩" };
  });
}
function expected(rows, contents) {
  return (
    "[" +
    rows
      .map((row) => row.input.replace(/"\d+"/, '"' + contents.get(row.id).charCodeAt(0) + '"'))
      .join(",") +
    "]"
  );
}
const tests = [];
function trial(label, commands, changed) {
  const d = new Y.Doc({ gc: false });
  d.clientID = 17;
  try {
    const frames = [capture(d, (t) => t.insert(0, "😀"))];
    d.clientID = 23;
    commands.forEach((f) => frames.push(capture(d, f)));
    const ops = [],
      created = new Map(),
      dead = new Set();
    let next = 0;
    for (const frame of frames) {
      const { structs, ds } = Y.decodeUpdate(frame);
      for (const row of structs.flatMap(cells)) {
        created.set(row.id, row.c);
        ops.push(".insert " + row.input);
      }
      for (const [w, ranges] of ds.clients)
        for (const { clock, len } of ranges)
          for (let i = 0; i < len; i++) {
            const id = pt({ client: w, clock }, i);
            assert(created.has(id));
            dead.add(id);
            ops.push(".delete ⟨23," + next++ + "⟩ " + id);
          }
    }
    const current = new Map(),
      rows = [];
    for (let item = d.getText("t")._start; item; item = item.right)
      for (const r of cells(item)) {
        assert.equal(dead.has(r.id), item.deleted);
        current.set(r.id, r.c);
        rows.push(r);
      }
    const diff = rows.filter((r) => current.get(r.id) !== created.get(r.id));
    assert.equal(diff.length, changed);
    if (changed) assert(diff.every((r) => r.c === "�"));
    const untouched = diff.filter((r) => r.id.startsWith("⟨17,") && !dead.has(r.id)).length;
    const model = rows
      .filter((r) => !dead.has(r.id))
      .map((r) => created.get(r.id))
      .join("");
    const [actual] = observe(d);
    assert.equal(actual === model, untouched === 0);
    // Compare both interpreters to original content and independently compare
    // native current row payloads. Changes are expected negative controls.
    tests.push(
      "  compareRows [" +
        ops.join(",") +
        "] " +
        expected(rows, created) +
        " " +
        expected(rows, current) +
        " [" +
        [...dead].join(",") +
        "] " +
        (changed > 0),
    );
    console.log(JSON.stringify({ label, actual, model, changed, untouched }));
  } finally {
    d.destroy();
  }
}
trial("intact", [], 0);
trial("boundary", [(t) => t.insert(2, "!")], 0);
trial("whole", [(t) => t.delete(0, 2)], 0);
trial("first", [(t) => t.delete(0, 1)], 2);
trial("second", [(t) => t.delete(1, 1)], 2);
trial("separate", [(t) => t.delete(0, 1), (t) => t.delete(0, 1)], 2);
trial("interior", [(t) => t.insert(1, "!")], 2);

const root = mkdtempSync(join(tmpdir(), "yjs-units-"));
try {
  const header = readFileSync(new URL("./Trace.inc", import.meta.url), "utf8").split(
    "open InconsistencyExample in",
  )[0];
  const file = join(root, "Units.lean");
  writeFileSync(
    file,
    header +
      `
def compareRows (ops : List (YjsOperation String))
    (original native : List (IntegrateInput String)) (deleted : List YjsId)
    (changed : Bool) : IO Unit := do
  check ops original deleted
  let .ok b := Indirect.interpOps ops Indirect.YjsEmptyState
    | throw (IO.userError "failed")
  unless (b.items.toList != native.map Indirect.mkItem) == changed do
    throw (IO.userError "unexpected payload comparison")

def main : IO Unit := do
` +
      tests.join("\n") +
      '\n  IO.println "units OK"\n',
  );
  const log = execFileSync("lake", ["env", "lean", "--run", file], {
    cwd,
    timeout: 60000,
    encoding: "utf8",
  });
  console.log(log.trim());
  assert(log.includes("units OK") && !/sorryAx|warning:|error:/.test(log));
} finally {
  rmSync(root, { recursive: true });
}
