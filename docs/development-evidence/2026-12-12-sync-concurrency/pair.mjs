// An explicit-state model of two outstanding operations on one Account owner.
// No application imports, timers, randomness, real data or external model checker.
import assert from 'node:assert/strict';

const lanes = ['S', 'R'];
const inputs = [];
for (const S of ['ack', 'lost', 'dropped', 'refusal'])
  for (const R of ['page', 'empty', 'unknown', 'expired', 'fork']) inputs.push({ S, R });

const [waiting, prepared, issued, returned, committed, settled, drained] = [0, 1, 2, 3, 4, 5, 6];
const start = {
  S: waiting,
  R: waiting,
  retired: false,
  released: false,
  sentAt: '',
  readAt: '',
  remote: 'undecided',
  // Ordered symbols stand for the exact decision/receipt bound to this pair.
  ledger: '',
  verified: '',
  display: false,
  through: 0,
  Sresult: '',
  Rresult: '',
  Sreport: 0,
  Rreport: 0,
};
const progress = (ledger) => Number(ledger.includes('A')) + Number(ledger.includes('P'));
const forked = (x) => x.ledger.includes('F');
const valid = (x) => !x.retired && !forked(x);
const pending = (x) => x.R === settled && x.ledger.includes('P');
const storageBusy = (x) => lanes.some((k) => x[k] === committed);
const advertisesQuiet = (x, variation) =>
  lanes.every((k) => x[k] === drained || (variation === 'quiet at settlement' && x[k] === settled));
const idle = (x) => lanes.every((l) => x[l] === drained);
const savedAt = (l) => (l === 'S' ? 'sentAt' : 'readAt');

function write(x, l, input, variation) {
  const receive = l === 'R';
  const symbol = receive
    ? ({ page: 'P', fork: 'F' }[input.R] ?? '')
    : input.S === 'ack' || (variation === 'credit lost reply' && input.S === 'lost')
      ? 'A'
      : input.S === 'refusal'
        ? 'D'
        : '';
  const captured = x[savedAt(l)];
  const ledger = (variation === 'reuse prepared witness' && symbol ? captured : x.ledger) + symbol;
  return ledger;
}

function readback(x, l, input, variation) {
  const count = progress(x.ledger);
  const peerAdvanced =
    variation === 'aggregate progress'
      ? count > progress(x.readAt)
      : x.ledger.includes('P') && !x.readAt.includes('P');
  const outcome =
    l === 'R'
      ? forked(x)
        ? 'blocked'
        : peerAdvanced
          ? 'progress'
          : input.R === 'empty'
            ? 'idle'
            : input.R
      : x.ledger.includes('A')
        ? 'progress'
        : x.ledger.includes('D')
          ? 'blocked'
          : 'unknown';
  return { verified: x.ledger, [l + 'result']: outcome, [l + 'report']: count, through: count };
}

// S and R in the immutable input describe potential outcomes, not advance knowledge at grant.
function* steps(x, input, variation, entry) {
  if (x.released) return;
  if (!x.retired) yield ['retire', { retired: true }];
  if (
    x.retired &&
    (idle(x) || (variation === 'release early' && lanes.some((k) => x[k] === issued)))
  )
    yield ['release', { released: true }];
  for (const l of lanes) {
    const phase = x[l];
    if (phase === drained) continue;
    // A stopped owner can always drain. Work on the wire may still commit remotely.
    if ((x.retired || (forked(x) && phase !== committed)) && phase !== issued)
      yield [l + '.abandon', { [l]: drained }];
    // In the narrower arm a send either joins an issued read, or waits until it drains.
    const mayStart = entry === 'either' || l === 'R' || x.R === issued || x.R === drained;
    if (phase === waiting && valid(x) && !pending(x) && !storageBusy(x) && mayStart)
      yield [l + '.prepare', { [l]: prepared, [savedAt(l)]: x.ledger }];
    if (phase === prepared && !pending(x) && (valid(x) || variation === 'no dispatch check'))
      yield [l + '.issue', { [l]: issued }];
    if (phase === issued) {
      const remote =
        input.S === 'ack' || input.S === 'lost'
          ? 'accepted'
          : input.S === 'refusal'
            ? 'refused'
            : 'undecided';
      yield [l + '.return', { [l]: returned, ...(l === 'S' ? { remote } : {}) }];
    }
    if (
      phase === returned &&
      !pending(x) &&
      !storageBusy(x) &&
      (valid(x) || variation === 'no owner recheck')
    ) {
      const ledger = write(x, l, input, variation);
      yield [
        l + '.commit',
        {
          [l]: committed,
          ledger,
          ...(variation === 'publish before readback' ? { through: progress(ledger) } : {}),
        },
      ];
    }
    // A fork blocks any new dispatch. Its own authenticated readback must still finish.
    if (phase === committed && (!x.retired || variation === 'late readback'))
      yield [l + '.readback', { [l]: settled, ...readback(x, l, input, variation) }];
    // This callback can arrive in either order. Never republish its old counters.
    if (phase === settled && (valid(x) || variation === 'no final application check')) {
      yield [
        l + '.finish',
        {
          [l]: drained,
          ...(l === 'R' && pending(x) ? { display: true } : {}),
          ...(variation === 'late report' ? { through: x[l + 'report'] } : {}),
        },
      ];
    }
  }
}

// Independent serial reference. A successful signed decision is distinct from a service
// acceptance whose reply is lost. No unrelated operation may change this operation's outcome.
const expected = {
  S: {
    ack: ['A', 'progress'],
    lost: ['', 'unknown'],
    dropped: ['', 'unknown'],
    refusal: ['D', 'blocked'],
  },
  R: {
    page: ['P', 'progress'],
    empty: ['', 'idle'],
    unknown: ['', 'unknown'],
    expired: ['', 'expired'],
    fork: ['F', 'blocked'],
  },
};
function violation(x, input, action, y, quiet) {
  const [l, step] = action.split('.');
  const current = !x.retired && !x.ledger.includes('F');
  if (step === 'issue' && !current) return 'dispatch after invalidation';
  if (step === 'commit' && !current) return 'decision after invalidation';
  let effect = '';
  if (step === 'commit') {
    effect = expected[l][input[l]][0];
    if (l === 'S' && y.ledger.includes('A') && x.remote !== 'accepted')
      return 'unbacked acceptance';
    if (l === 'S' && y.ledger.includes('A') && input.S === 'lost')
      return 'unanswered position decided';
  }
  if (step === 'readback') {
    if (x.retired) return 'readback beyond owner lifetime';
    if (y[l + 'result'] !== expected[l][input[l]][1]) return 'wrong ' + l + ' disposition';
  }
  if (y.verified !== (step === 'readback' ? x.ledger : x.verified)) return 'premature evidence';
  if (lanes.filter((k) => y[k] === committed).length > 1) return 'overlapping owner writes';
  if (y.ledger !== x.ledger + effect) return 'evidence differs from ordered replay';
  if (y.through !== [...y.verified].filter((r) => r === 'A' || r === 'P').length)
    return 'stale published count';
  if (
    y.display !== x.display &&
    (!current || !x.verified.includes('P') || step !== 'finish' || l !== 'R')
  )
    return 'publication without live, durable handoff';
  if (y.released && (!y.retired || lanes.some((k) => y[k] !== drained)))
    return 'release with outstanding slot';
  if (quiet && y.ledger.includes('P') && !y.display && !y.retired)
    return 'quiet with unpublished receipt';
  if (y.Sresult === 'unknown' && /[AD]/.test(y.ledger)) return 'unanswered position decided';
  return undefined;
}

function explore(entry, variation = 'owner') {
  const queue = [],
    seen = new Set(),
    hits = new Set();
  let edges = 0,
    terminals = 0;
  function offer(x, input, parent, action) {
    const key = JSON.stringify([input, x]);
    if (seen.has(key)) return;
    seen.add(key);
    queue.push({ x, input, parent, action });
  }
  for (const input of inputs) offer(start, input, null, 'start');
  // FIFO over all environments together gives a shortest counterexample in action count.
  for (const node of queue) {
    const { x, input } = node;
    if (x.S === issued && x.R === issued) hits.add('overlap');
    if (x.released && x.ledger !== x.verified) hits.add('commit without readback');
    if (x.retired && x.R === settled && x.verified.includes('P') && !x.display)
      hits.add('retire before apply');
    if (x.ledger === 'AP' || x.ledger === 'PA') hits.add(x.ledger);
    if (x.ledger === 'AF') hits.add('fork after accepted');
    if (forked(x) && x.remote === 'accepted' && !x.Sresult) hits.add('remote despite fork');
    if (x.retired && x.ledger.includes('P') && !x.display && x.released)
      hits.add('undisplayed at retirement');
    if (x.released && x.remote === 'accepted' && !x.Sresult) hits.add('late remote');
    if (x.Sresult === 'unknown' && x.remote === 'accepted' && x.display)
      hits.add('lost and displayed peer');
    let successors = 0;
    for (const [action, delta] of steps(x, input, variation, entry)) {
      const y = { ...x, ...delta };
      edges++;
      successors++;
      // Strict rank bounds all paths, including cancellation.
      const rank = (v) => v.S + v.R + Number(v.retired) + Number(v.released);
      assert.ok(rank(x) < rank(y) && rank(y) <= 14);
      const error = violation(x, input, action, y, advertisesQuiet(y, variation));
      if (error) {
        const trace = [action];
        for (let i = node; i.parent; i = i.parent) trace.unshift(i.action);
        return { error, input, trace: trace.join(' ') };
      }
      offer(y, input, node, action);
    }
    if (!successors) {
      assert.ok(x.released && idle(x), 'dead end before drain');
      terminals++;
    }
    if (!x.retired && valid(x) && !idle(x))
      assert.ok(successors > 1, 'only retirement can unblock active owner');
    if (!x.retired && idle(x) && !forked(x)) {
      assert.ok(x.Sresult && x.Rresult);
      assert.equal(x.display, input.R === 'page');
    }
  }
  assert.deepEqual(
    [...hits].sort(),
    [
      'AP',
      'PA',
      'commit without readback',
      'retire before apply',
      'fork after accepted',
      'late remote',
      'lost and displayed peer',
      'overlap',
      'remote despite fork',
      'undisplayed at retirement',
    ].sort(),
  );
  return { inputs: inputs.length, states: seen.size, edges, terminals, coverage: [...hits].sort() };
}

for (const entry of ['either', 'peer-first']) {
  const verified = explore(entry);
  assert.ok(!verified.error, JSON.stringify(verified));
  console.log(entry, JSON.stringify(verified));
  for (const [mode, reason] of Object.entries({
    'aggregate progress': 'wrong R disposition',
    'late report': 'stale published count',
    'credit lost reply': 'unanswered position decided',
    'publish before readback': 'stale published count',
    'late readback': 'readback beyond owner lifetime',
    'reuse prepared witness': 'evidence differs from ordered replay',
    'no dispatch check': 'dispatch after invalidation',
    'no owner recheck': 'decision after invalidation',
    'no final application check': 'publication without live, durable handoff',
    'quiet at settlement': 'quiet with unpublished receipt',
    'release early': 'release with outstanding slot',
  })) {
    const result = explore(entry, mode);
    assert.equal(result.error, reason, mode);
    console.log(mode, JSON.stringify(result));
  }
}
