// One send asking Window for durability while a prepared peer page arrives.
// A step is one indivisible local observation/effect. We only model healthy progress.
// The two FIFO entries are F (flush) and P (publish received page).
import assert from 'node:assert/strict';

function* steps(x, variation) {
  const { s, r, fifo } = x;
  const staged = r >= 1 && r < 6;
  const registered = r >= 2 && r < 6;
  const sendOwnsTail = variation === 'retain tail across barrier' && (s === 1 || s === 2);
  const ownsTail = r === 4 || r === 5 || sendOwnsTail;
  // A granted send needs a barrier. The callback may reach the Window before
  // or after the handoff registers. Never reorder two already posted messages.
  if (s === 0 && r === 0) yield ['send.needsBarrier', { s: 1 }];
  if (s === 0 && r === 6) yield ['send.serialFallback', { s: 1 }];
  if (s === 1 && !registered) yield ['window.queueFlush', { s: 2, fifo: fifo + 'F' }];
  if (
    s === 2 &&
    fifo.startsWith('F') &&
    !ownsTail &&
    !(variation === 'block all storage' && staged)
  )
    yield ['owner.flush', { s: 3, fifo: fifo.slice(1) }];
  if (s === 3 && !staged) yield ['send.continue', { s: 4 }];

  // Tasks on the Window journal FIFO
  // can be queued behind earlier local work until that work or its RPC settles.
  if (r === 0 && !sendOwnsTail) yield ['owner.commitReadback', { r: 1 }];
  if (r === 1) yield ['window.register', { r: 2 }];
  if (r === 2) yield ['window.queueRemote', { r: 3, fifo: fifo + 'P' }];
  if (r === 3 && fifo.startsWith('P')) yield ['owner.beginFinish', { r: 4 }];
  // Window application is a nested reply on the held queue head. Re-enqueuing
  // this call would wait for that very head to finish.
  if (r === 4 && (variation !== 'queue nested apply' || !fifo.length))
    yield ['window.apply', { r: 5 }];
  if (r === 5) yield ['owner.acknowledge', { r: 6, fifo: fifo.slice(1) }];
}

function check(variation) {
  const seen = new Set(),
    queue = [{ x: { s: 0, r: 0, fifo: '' }, trace: [] }],
    deadlocks = [];
  let edges = 0;
  let outside = false,
    both = false,
    drained = false;
  for (const { x, trace } of queue) {
    const key = JSON.stringify(x);
    if (seen.has(key)) continue;
    seen.add(key);
    if (x.fifo === 'FP') both = true;
    if (x.fifo === 'P' && x.s === 1) outside = true;
    const moves = [...steps(x, variation)];
    if (!moves.length) {
      if (x.s === 4 && x.r === 6 && !x.fifo) drained = true;
      else deadlocks.push({ x, trace });
    }
    for (const [name, delta] of moves) {
      const y = { ...x, ...delta };
      assert.ok(y.s + y.r > x.s + x.r && y.s + y.r <= 10);
      assert.ok(!y.fifo.includes('PF'));
      edges++;
      queue.push({ x: y, trace: trace.concat(name) });
    }
  }
  if (variation === 'owner') {
    assert.ok(outside && both && drained);
    assert.deepEqual(deadlocks, []);
  } else {
    assert.ok(deadlocks.length);
    if (variation === 'block all storage') assert.ok(deadlocks.some((d) => d.x.fifo === 'FP'));
  }
  console.log(variation, JSON.stringify({ states: seen.size, edges, deadlocks }));
}
for (const variation of [
  'owner',
  'block all storage',
  'retain tail across barrier',
  'queue nested apply',
])
  check(variation);
