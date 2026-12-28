import { test, expect } from 'vitest';
import { authority, letter } from '../fixtures';
import { edit } from '../original';
import { event, project, type Fact } from './facts';

// Post-authentication only. A refusal to buffer requires redelivery. A head
// waiting for a parent wakes on changed evidence, never from another poll.
function simulate(reserve: boolean) {
  const auth = authority();
  const a = letter('a'),
    b = letter('b', 'other', 'B', 74);
  const head = event(a),
    good = event(b);
  const dep = event(edit([b], 'C', 75, 'dependent', (d) => d.getText('body').insert(1, '!')));
  const twin = event(letter('y', 'restored', 'B', 74));
  const oversized = event(letter('x'.repeat(4096)));
  const future = Array.from({ length: 256 }, (_, i) =>
    event(
      edit([a], 'A', 73, 'alternative' + i, (d) => d.getText('body').insert(1, 'x')),
      head,
    ),
  );
  const pending = new Map<string, Fact>(),
    accepted: Fact[] = [],
    seen = new Map<string, number>();
  let work = 0,
    peak = 0,
    peakBytes = 0,
    turn = 0,
    retries = 0,
    step = 0;
  const width = (f: Fact) => Buffer.byteLength(JSON.stringify(f));
  function offer(f: Fact) {
    if (width(f) > 1024) return 'large';
    if (accepted.some((a) => a.id === f.id) || pending.has(f.id)) return 'known';
    const same = [...pending.values()].filter((g) => g.publisher === f.publisher);
    if (pending.size >= 6 || (reserve && same.length >= 2)) {
      retries++;
      return 'defer';
    }
    pending.set(f.id, f);
    peak = Math.max(peak, pending.size);
    peakBytes = Math.max(
      peakBytes,
      [...pending.values()].reduce((s, f) => s + width(f), 0),
    );
    return 'ok';
  }
  function tick() {
    const owner = auth.members[turn++ % 3];
    const f = [...pending.values()].find(
      (x) => x.publisher === owner && seen.get(x.id) !== accepted.length,
    );
    if (!f) return;
    seen.set(f.id, accepted.length);
    work++;
    const current = project(auth, [...accepted, f]);
    if (current.forks.has(f.publisher) || current.admitted.some((x) => x.id === f.id)) {
      accepted.push(f);
      pending.delete(f.id);
    }
  }
  expect(offer(oversized)).toBe('large');
  for (let i = 0; i < 32; i++) {
    for (const f of future.slice(i * 8, (i + 1) * 8)) offer(f);
    offer(dep);
    if (i >= 3) offer(good);
    tick();
    if (!step && accepted.includes(dep)) step = i + 1;
  }
  const result = { step, peak, peakBytes, work, retries };
  expect(accepted.includes(good)).toBe(reserve);
  if (reserve) {
    expect(step).toBe(6);
    expect(work).toBeLessThan(12);
    expect(project(auth, accepted).text).toBe('b!');
    expect(offer(twin)).toBe('ok');
    for (let i = 0; i < 3; i++) tick();
    expect(project(auth, accepted).forks.has('B')).toBe(true);
    expect(project(auth, accepted).text).toBe('');
  } else expect(step).toBe(0);
  return result;
}
test('8 · reserve post-authentication space per publisher and share processing turns', () => {
  console.log(JSON.stringify({ global: simulate(false), reserved: simulate(true) }));
});
