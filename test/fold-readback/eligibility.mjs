// All inputs are read from the physical reread and this owner's previous verification.
export function canReadFoldSuffix(
  reuse,
  held,
  forceFullRead,
  baselineReuse,
  prior,
  context,
  chunks,
  equal,
) {
  return (
    !!reuse &&
    held.counter.v === 5 &&
    !forceFullRead &&
    !!baselineReuse?.matches(context) &&
    prior?.baseline?.anchor.hash === held.anchor.hash &&
    prior.baseline.anchor.revision === held.anchor.revision &&
    prior.baselineChunks?.length === chunks.length &&
    chunks.every((row, i) => equal(row, prior.baselineChunks[i]))
  );
}
