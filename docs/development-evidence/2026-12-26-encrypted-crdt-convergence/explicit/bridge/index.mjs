// Standard binary inclusion paths. A valid root comes from a separately
// checked, unique-key table. The recipient never accepts roots from a proof.
import { hash, same, footprint, at, check } from "./basis.mjs";
function leaf(entry) {
  return hash(["slot", entry]);
}
function pair(l, r) {
  return hash(["branch", l, r]);
}
function build(entries) {
  if (!entries.length || new Set(entries.map(([k]) => JSON.stringify(k))).size !== entries.length)
    throw Error("not a function");
  const levels = [entries.map(leaf)];
  while (levels.at(-1).length > 1) {
    const row = levels.at(-1),
      up = [];
    for (let i = 0; i < row.length; i += 2) up.push(pair(row[i], row[i + 1] ?? row[i]));
    levels.push(up);
  }
  return {
    root: levels.at(-1)[0],
    prove(slot) {
      let i = entries.findIndex(([k]) => same(k, slot));
      if (i < 0) throw Error("no such slot");
      const proof = [entries[i], i, []];
      for (const row of levels.slice(0, -1)) {
        proof[2].push(row[i ^ 1] ?? row[i]);
        i = Math.floor(i / 2);
      }
      return proof;
    },
  };
}
export function archive(entries) {
  const tree = build(entries);
  return {
    ...tree,
    offer(msg) {
      return footprint(msg[2]).map((k) => tree.prove(k));
    },
  };
}
function verify(root, [entry, i, path]) {
  if (!Number.isSafeInteger(i) || i < 0 || path.length > 32) return false;
  let d = leaf(entry);
  for (const s of path) {
    d = i % 2 ? pair(s, d) : pair(d, s);
    i = Math.floor(i / 2);
  }
  return i === 0 && d === root;
}
export function selective(payload, anchors, proofs) {
  const root = payload[1];
  if (!anchors.has(root)) return "wait";
  const verified = proofs.filter((p) => verify(root, p)).map(([e]) => e);
  return check(payload, (_, slot) => at(verified, slot));
}
