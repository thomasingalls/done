// An independent authority input to the experiments, never supplied by a message.
// Old grants freeze at a count per publisher. Never move a writer between credentials.
export type Boundary = { through: Map<string, number>; editors: Set<string> };
export function permitted(
  period: Boundary | undefined,
  publisher: string,
  position: number,
  epoch: number,
) {
  if (!Number.isSafeInteger(position) || position < 1) return false;
  if (!period) return epoch === 1 && ['A', 'B', 'C', 'D'].includes(publisher);
  const last = period.through.get(publisher);
  if (last === undefined || !Number.isSafeInteger(last) || last < 0) return false;
  return position <= last
    ? epoch === 1 && ['A', 'B', 'C', 'D'].includes(publisher)
    : epoch === 2 && period.editors.has(publisher);
}
export function change(): Boundary {
  // B is now read-only. C is revoked. E is a replacement credential with
  // its own writer. Sharing a principal does not transfer a grant.
  return {
    through: new Map([
      ['A', 1],
      ['B', 1],
      ['C', 1],
      ['D', 0],
      ['E', 0],
    ]),
    editors: new Set(['A', 'D', 'E']),
  };
}
