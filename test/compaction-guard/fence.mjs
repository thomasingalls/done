import { isDeepStrictEqual } from 'node:util';

// A detached one-use plan. Expected inventories come from the old census and this attempt's
// exact reservation and sealed replacement. The observer of a boundary supplies only current data.
export function flight(source, reservedCounter, replacement, deletedKeys) {
  const reserved = structuredClone(source);
  reserved.disk.meta[1][0] = structuredClone(reservedCounter);
  const coexist = structuredClone(reserved);
  coexist.disk.content[0].push(replacement.seq);
  coexist.disk.content[1].push(structuredClone(replacement));
  const after = structuredClone(coexist);
  const drop = new Set(deletedKeys);
  const keep = after.disk.content[0].map((k) => !drop.has(k));
  after.disk.content = after.disk.content.map((list) => list.filter((_, i) => keep[i]));
  const phases = ['reserve', 'publish', 'readback', 'delete'];
  const cuts = [source, reserved, coexist, coexist].map((x) => structuredClone(x));
  let phase = 0;
  return {
    reserved,
    coexist,
    after,
    check(stage, current) {
      const ok =
        phase < phases.length && phases[phase] === stage && isDeepStrictEqual(cuts[phase], current);
      phase = ok ? phase + 1 : phases.length;
      return ok;
    },
  };
}
