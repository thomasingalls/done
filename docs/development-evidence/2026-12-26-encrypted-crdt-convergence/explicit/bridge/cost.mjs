import * as Y from "yjs";
import { performance } from "node:perf_hooks";
import assert from "node:assert/strict";
import { archive, selective } from "./index.mjs";
import { bytes, channel, capture, issue, check, at, targetDelta } from "./basis.mjs";

// Single-client growth isolates the size of the lookup problem. One issued
// packet per letter. No GC and no unrelated UI, storage or protocol work.
function history(n) {
  const d = new Y.Doc({ gc: false }),
    c = channel();
  d.clientID = 17;
  const entries = [],
    frames = [];
  try {
    for (let i = 0; i < n; i++) {
      const raw = capture(d, (t) => t.insert(i, String.fromCharCode(65 + (i % 26))));
      const row = c.open(c.seal("B", i + 1, ["append", Buffer.from(raw).toString("base64")]));
      entries.push([
        [17, i],
        [row.id, 0],
      ]);
      frames.push(raw);
    }
    const state = Y.encodeStateAsUpdate(d);
    return {
      entries,
      frames,
      state,
      materialize() {
        const x = new Y.Doc({ gc: false });
        x.clientID = 99;
        Y.applyUpdate(x, state);
        return x;
      },
    };
  } finally {
    d.destroy();
  }
}
function measure(count, f) {
  f();
  const runs = [];
  for (let i = 0; i < count; i++) {
    const start = performance.now();
    f();
    runs.push(performance.now() - start);
  }
  runs.sort((a, b) => a - b);
  return [runs[Math.floor(count / 2)], runs[count - 1]].map((v) => Number(v.toFixed(4)));
}
for (const n of [16, 256, 4096]) {
  const h = history(n),
    table = archive(h.entries),
    anchors = new Set([table.root]);
  const indexed = new Map(h.entries.map(([s, p]) => [s.join("/"), p]));
  const query = issue(h, [h.entries[0][1], h.entries.at(-1)[1]], table.root);
  const proof = table.offer(query);
  const inputs = bytes(h.entries).length,
    paths = bytes(proof).length;
  const frameBytes = h.frames.reduce((t, b) => t + b.length, 0);
  const ref = (_, k) => indexed.get(k.join("/"));
  const pass = (f) => () => assert.equal(f(), "eligible");
  const baseline = measure(
    101,
    pass(() => check(query, ref)),
  );
  const scan = measure(
    101,
    pass(() => check(query, (_, k) => at(h.entries, k))),
  );
  const witness = measure(
    101,
    pass(() => selective(query, anchors, proof)),
  );
  const make = measure(31, () => table.offer(query));
  const rebuild = measure(7, () => assert.equal(archive(h.entries).root, table.root));
  const remap = measure(31, () => targetDelta(query, h));
  const replay = measure(7, () => {
    const r = new Y.Doc({ gc: false });
    r.clientID = 99;
    try {
      for (const frame of h.frames) Y.applyUpdate(r, frame);
      assert.deepEqual(Y.encodeStateAsUpdate(r), h.state);
    } finally {
      r.destroy();
    }
  });
  const snapshot = measure(7, () => {
    const r = h.materialize();
    try {
      assert.deepEqual(Y.encodeStateAsUpdate(r), h.state);
    } finally {
      r.destroy();
    }
  });
  console.log(
    JSON.stringify({
      n,
      inputs,
      paths,
      frameBytes,
      snapshotBytes: h.state.length,
      baseline,
      scan,
      witness,
      make,
      rebuild,
      remap,
      replay,
      snapshot,
    }),
  );
  if (n === 4096) {
    const d = h.materialize();
    // Keep 959's 16-unit limit on each span. One real transaction.
    const all = capture(d, (t) => {
      for (let i = n - 16; i >= 0; i -= 16) t.delete(i, 8);
    });
    d.destroy();
    const large = [
      "erase",
      table.root,
      Buffer.from(all).toString("base64"),
      h.entries.filter((e, i) => i % 16 < 8).map((e) => e[1]),
    ];
    const start = performance.now();
    const many = table.offer(large);
    const produced = performance.now();
    assert.equal(selective(large, anchors, many), "eligible");
    const verified = performance.now();
    assert.equal(check(large, ref), "eligible");
    const finished = performance.now();
    console.log(
      JSON.stringify({
        source: n,
        deleted: many.length,
        bytes: bytes(many).length,
        offer: produced - start,
        verify: verified - produced,
        indexed: finished - verified,
      }),
    );
  }
}
