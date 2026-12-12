import assert from 'node:assert/strict';

function bucket() {
  return {
    turns: 0,
    progress: 0,
    empty: 0,
    other: 0,
    positions: 0,
    ms: 0,
    singles: 0,
    batches: 0,
    primary: 0,
    probes: 0,
    returned: 0,
    stored: 0,
    decisions: 0,
  };
}
function add(b, r, end) {
  b.turns++;
  b.ms += end - r.start;
  assert.ok(end >= r.start);
  assert.ok(r.returned <= r.planned && r.stored <= r.returned);
  if (r.results.some(([kind]) => kind === 'received')) b.progress++;
  else if (r.results.length && r.results.every(([kind]) => kind === 'empty')) b.empty++;
  else b.other++;
  for (const [kind, n] of r.results) {
    assert.ok(['empty', 'received', 'other'].includes(kind));
    assert.ok(Number.isInteger(n) && (kind === 'received' ? n > 0 : n === 0));
    b.positions += n;
  }
  b.singles += r.singles;
  b.batches += r.batches;
  b.primary += r.prepared;
  b.probes += r.planned;
  b.returned += r.returned;
  b.stored += r.stored;
  b.decisions += r.decisions;
}
// One completed receiveNext, even when a group returned several originals.
// Never call a failed, partial or not-yet-completed selection an empty read.
export function summarizeActivity(events) {
  const sources = Object.fromEntries(
    ['self', 'peer', 'quiet', 'tail', 'none'].map((k) => [k, bucket()]),
  );
  const reasons = Object.fromEntries(
    ['pending', 'first', 'rollback', 'due', 'recent', 'fresh'].map((k) => [k, bucket()]),
  );
  const following = { peer: 0, quiet: 0, tail: 0, other: 0, sendBetween: 0, contentBetween: 0 };
  const afterSelf = { quiet: 0, tail: 0, peer: 0, other: 0 };
  const solo = bucket(),
    paired = bucket();
  let previous,
    sent = false,
    lastHint = -Infinity,
    transport = 0,
    selected = 0,
    completed = 0,
    freshPeers = 0;
  let previousEnd = -Infinity;
  const hints = events.filter(([, kind]) => kind === 'content').map(([at]) => at);
  const probesUsed = { immediate: 0, progress: 0, empty: 0, positions: 0 };
  const freshAfterEmpty = { noHint: 0, hint: 0, sendBetween: 0, single: 0, batch: 0 };
  let lastEnd = -Infinity;
  for (const [end, kind, r] of [...events].sort((a, b) => a[0] - b[0])) {
    if (kind === 'selection') selected++;
    if (kind === 'transport') transport++;
    if (kind === 'start' && r === 'send') sent = true;
    if (kind === 'content') lastHint = end;
    if (kind !== 'receiveActivity') continue;
    assert.ok(r.start >= lastEnd, 'overlapping selections');
    previousEnd = lastEnd;
    lastEnd = end;
    assert.ok(Object.hasOwn(sources, r.source));
    const own = r.source === 'self';
    const cached = r.source === 'quiet' || r.source === 'tail';
    if (cached) assert.equal(r.singles + r.batches + r.prepared, 0);
    if (r.source !== 'none') completed++;
    add(sources[r.source], r, end);
    if (own) {
      assert.ok(Object.hasOwn(reasons, r.self));
      assert.equal(r.pending, r.self === 'pending');
      add(reasons[r.self], r, end);
      if (r.self === 'recent' || r.self === 'fresh') {
        const dry =
          previous &&
          ['peer', 'quiet', 'tail'].includes(previous.source) &&
          previous.results.length &&
          previous.results.every(([k]) => k === 'empty');
        following[dry ? previous.source : 'other']++;
        if (sent) following.sendBetween++;
        if (lastHint > previousEnd) following.contentBetween++;
        if (dry) {
          add(r.planned ? paired : solo, r, end);
          if (sent) freshAfterEmpty.sendBetween++;
          freshAfterEmpty.single += r.singles;
          freshAfterEmpty.batch += r.batches;
          // Count the signal only if observed before starting the self turn.
          // Hints during the check cannot explain its start.
          const hint = hints.some((at) => at > previousEnd && at < r.start);
          freshAfterEmpty[hint ? 'hint' : 'noHint']++;
        }
      }
    } else if (r.source === 'peer') freshPeers++;
    if (previous?.source === 'self') afterSelf[!own && r.source !== 'none' ? r.source : 'other']++;
    if (previous?.source === 'self' && previous.stored && r.source === 'quiet') {
      probesUsed.immediate++;
      if (r.results.some(([k]) => k === 'received')) probesUsed.progress++;
      if (r.results.length && r.results.every(([k]) => k === 'empty')) probesUsed.empty++;
      for (const [, n] of r.results) probesUsed.positions += n;
    }
    previous = r;
    sent = false;
  }
  assert.ok(completed > 0, 'Missing receive activity');
  for (const b of [...Object.values(sources), ...Object.values(reasons), solo, paired])
    b.ms = Math.round(b.ms);
  // BroadcastChannel attaches after open and samples can straddle the last
  // group. Preserve both counts. Never fill in missing outcomes by subtraction.
  const unpaired = {
    selected: selected - completed,
    transport: transport - sources.self.turns - freshPeers,
  };
  assert.ok(
    Math.abs(unpaired.selected) <= 1 && Math.abs(unpaired.transport) <= 1,
    'selection boundary mismatch',
  );
  return {
    sources,
    reasons,
    following,
    afterSelf,
    unpaired,
    solo,
    paired,
    probesUsed,
    freshAfterEmpty,
  };
}
