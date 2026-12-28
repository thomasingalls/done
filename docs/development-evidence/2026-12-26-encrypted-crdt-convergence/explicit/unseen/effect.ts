import type { Summary } from "./metadata";
import { type Floor, type History, type Claim, full, readClaim, closed } from "./full";
import { grant, capture, type Point } from "./input";
import { rebuild, address, type Projection } from "../collision/translate";
import { isDeepStrictEqual as same } from "node:util";
type Open = Parameters<typeof full>[0];

// Stronger meaning for this *one* command. A receiver can repeat deletion of
// the named visible ASCII units, in reverse position order in one transaction.
export function selectable(open: Open, wire: Buffer, h: History) {
  const translated = full(open, wire, h);
  const q = readClaim(open, wire, h.floor);
  const source = rebuild(
    grant,
    closed(q.source, h.rows).map((r) => r.original),
  );
  const reissued = capture(source, q.names);
  if (reissued.delta !== q.delta || !same(q.names, reissued.names)) throw Error("not this capture");
  return translated;
}

export function onlyNames(q: Claim) {
  return { op: "delete-by-name", base: q.base, prev: q.prev, source: q.source, names: q.names };
}
// A separately signed effect. Keep the same declared source and observation
// rule. No caller may silently reinterpret a failed native claim this way.
export function direct(
  open: Open,
  wire: Buffer,
  floor: Floor,
  kept: Map<string, Summary>,
  current: Projection["places"],
) {
  const q = readClaim(open, wire, floor);
  if (!same(q, onlyNames(q)) || !q.names.length) throw Error("wrong command");
  const eligible = new Map(closed(q.source, kept).map((r) => [r.label, r.span]));
  const result = new Set<string>();
  for (const [label, offset] of q.names as Point[]) {
    const span = eligible.get(label);
    if (!span || !Number.isSafeInteger(offset) || offset < 0 || offset >= span.length)
      throw Error("undefined name");
    const id = address(current, { label, offset });
    result.add(id.client + ":" + id.clock);
  }
  if (result.size !== q.names.length) throw Error("repeated target");
  return [...result].sort();
}
