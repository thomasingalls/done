import { test, expect } from 'vitest';
import { letter } from '../fixtures';
import { edit } from '../original';
import { world } from '../multiplayer/exchange';
import { event, project, orders, hash, type Fact } from './facts';

type Ballot = { who: string; conflict: string; pick: string };
function conflict(xs: Fact[]) {
  return hash(['resolve', ...xs.map((f) => f.id).sort()]);
}
function selection(votes: Ballot[]) {
  return (xs: Fact[]) => {
    const valid = votes.filter((v) => v.conflict === conflict(xs) && ['C', 'D'].includes(v.who));
    if (new Set(valid.map((v) => v.who)).size !== 2 || new Set(valid.map((v) => v.pick)).size !== 1)
      return;
    return xs.find((x) => x.id === valid[0]!.pick);
  };
}
test('6 · settle the exact known alternatives, retain both dependencies, reopen on new evidence', async () => {
  const w = await world(),
    { lineage, book, grant } = w.reader();
  const root = event(letter('.', 'base', 'A', 76));
  const a = letter('a', 'left'),
    b = letter('b', 'right');
  const l = event(a, root),
    r = event(b, root),
    z = event(letter('z', 'other', 'D', 77));
  const left = event(edit([a], 'B', 74, 'from-left', (d) => d.getText('body').insert(1, '!')));
  const right = event(edit([b], 'C', 75, 'from-right', (d) => d.getText('body').insert(1, '?')));
  const facts = [root, l, r, left, right, z];
  const encode = (v: Ballot) =>
    new TextEncoder().encode(JSON.stringify([lineage, v.who, v.conflict, v.pick]));
  async function cast(who: string, pick: Fact) {
    const v = { who, conflict: conflict([l, r]), pick: pick.id };
    const sig = await crypto.subtle.sign('Ed25519', w.sender(who).sign, encode(v));
    const ok = (q: Ballot) =>
      crypto.subtle.verify('Ed25519', book.get(who)!.publicKey, sig, encode(q));
    expect(await ok({ ...v, pick: root.id })).toBe(false);
    expect(await ok(v)).toBe(true);
    return v;
  }
  const c = await cast('C', l),
    d = await cast('D', l),
    opposed = await cast('D', r),
    self = await cast('A', l);
  const decide = (xs: Fact[], votes: Ballot[]) => project(grant, xs, { choose: selection(votes) });
  const accepted = decide(facts, [c, d]);
  expect(new Set(accepted.admitted)).toEqual(new Set([root, l, left, z]));
  expect(accepted.status.get(right.id)).toBe('disputed');
  let count = 0;
  for (const xs of orders(facts)) {
    const current = decide(xs, [d, c, d]);
    expect(current.state.bytes).toEqual(accepted.state.bytes);
    expect(current.status).toEqual(accepted.status);
    count++;
  }
  expect(count).toBe(720);
  for (const votes of [
    [c, c, self],
    [c, opposed],
    [c, d, opposed],
    [opposed, d, c],
  ]) {
    expect(new Set(decide(facts, votes).admitted)).toEqual(new Set([root, z]));
  }
  const third = event(letter('t', 'third'), root);
  expect(new Set(decide([...facts, third], [c, d]).admitted)).toEqual(new Set([root, z]));
  expect(project(grant, [root, r, right]).text).toContain('b?');
  expect(accepted.text).not.toContain('?');
});
