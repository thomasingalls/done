import { expect, test } from 'vitest';
import { authority, letter, erase, row } from './fixtures';
import { edit, type Original } from './original';
import { Replica, type Receipt } from './replica';
import { cut, probe, packet, localStatus, type Cut } from './retention';

const auth = authority();

function compare(c: Cut, base: Receipt[], r: Receipt, locals: Original[]) {
  const full = new Replica(auth);
  for (const entry of base) full.deliver(entry);
  const observations = locals.map((event) => {
    const sibling = new Replica(auth, [event]);
    for (const entry of base) sibling.deliver(entry);
    const old = sibling.localCopy();
    expect(old.originals).toEqual([event]);
    const candidate = localStatus(c, packet(event));
    const actual = old.shared[0] ? 'shared' : 'separate';
    if (candidate !== 'unresolved') expect(candidate).toBe(actual);
    return candidate;
  });
  const result = probe(auth, c, r.publisher, r.position, packet(r.source));
  const answer = result instanceof Uint8Array ? 'admitted' : result;
  full.deliver(r);
  const expected = full.status(r.publisher, r.position)!;
  if (answer !== 'unresolved') expect(answer).toBe(expected);
  if (result instanceof Uint8Array) expect(result).toEqual(full.shared().bytes);
  return { answer, expected, observations };
}

function worlds() {
  const a = letter('A');
  const b = letter('B');
  const cases: Receipt[][] = [];
  for (const alternative of [
    null,
    row(letter('B', 'competing', 'B')),
    row(b, 2),
    row(letter('A', 'retyped'), 2),
  ]) {
    for (const observed of alternative ? [a, alternative.source] : [a]) {
      cases.push([row(a), ...(alternative ? [alternative] : []), row(erase([observed]))]);
    }
  }
  // An equal immediate child with a different ancestral parent.
  const bang = (parent: Original) =>
    edit([parent], 'B', 74, '!', (d) => d.getText('body').insert(1, '!'));
  for (const target of [a, b])
    cases.push([row(a), row(bang(a)), row(erase([target, bang(target)], 1))]);
  const x = letter('😀'),
    y = letter('😁');
  const half = (item: Original) =>
    edit([item], 'A', 73, 'half', (d) => d.getText('body').delete(0, 1));
  for (const target of [x, y])
    cases.push([row(x), row(half(x), 2), row(erase([target, half(target)]))]);
  const a2 = letter('A', 'different');
  const other = letter('!', 'independent', 'B', 74);
  cases.push(
    [row(a), row(erase([a])), row(erase([a]), 2)],
    [row(a), row(a, 2), row(a2, 3)],
    [row(a), row(other), row(erase([b, other], 0, 2))],
  );
  const text = letter('a😀b');
  const mid = edit([text], 'B', 74, 'mid', (d) => d.getText('body').insert(1, '!'));
  cases.push([row(text), row(mid), row(erase([text, mid], 0, 5))]);
  return cases;
}

test('every clean subset and each single next proposal, even on a returning sibling', () => {
  const samples = worlds();
  for (const keep of [Infinity, 1, 0]) {
    let cuts = 0,
      probes = 0,
      uncertain = 0,
      undecidedCopies = 0,
      copies = 0;
    const counts: Record<string, number> = {};
    const withheld: Record<string, number> = {};
    for (const rows of samples)
      for (let m = 0; m < 2 ** rows.length; m++) {
        const before = rows.filter((_, i) => m & (1 << i));
        const ref = new Replica(auth);
        for (const r of before) ref.deliver(r);
        if (ref.shared().streams.some((s) => s.through !== s.rows.length)) continue;
        const snapshot = structuredClone(cut(auth, before, keep));
        cuts++;
        expect(cut(auth, [...before].reverse(), keep)).toEqual(snapshot);
        for (const r of rows.filter((e) => !before.includes(e))) {
          const locals = [rows[0]!.source, letter('A', 'sibling')];
          const { answer, observations, expected } = compare(snapshot, before, r, locals);
          const fresh = compare(snapshot, before, r, []).answer;
          expect(fresh).toBe(answer);
          probes++;
          counts[expected] = (counts[expected] ?? 0) + 1;
          if (answer === 'unresolved') {
            uncertain++;
            withheld[expected] = (withheld[expected] ?? 0) + 1;
            if (keep === 1)
              console.log(
                'missing from single-row window',
                samples.indexOf(rows),
                m,
                r.publisher,
                r.position,
                expected,
              );
          }
          copies += observations.length;
          undecidedCopies += observations.filter((o) => o === 'unresolved').length;
        }
      }
    console.log(
      JSON.stringify({
        keep: String(keep),
        worlds: samples.length,
        cuts,
        probes,
        counts,
        uncertain,
        withheld,
        copies,
        undecidedCopies,
      }),
    );
    expect([samples.length, cuts, probes, copies]).toEqual([15, 48, 87, 174]);
    expect([uncertain, undecidedCopies]).toEqual(
      keep === Infinity ? [0, 0] : keep === 1 ? [2, 4] : [34, 82],
    );
  }
});

test('the same retained view can require opposite decisions for the same suffix', () => {
  const a = letter('A', 'offered'),
    another = letter('A', 'restored');
  const del = row(erase([a]));
  // The newer writer is independent. Retaining its ancestry cannot name
  // the earlier writer. Both cases have the same grant and position count.
  const later = letter('x', 'other', 'A', 76);
  const histories = [
    [row(a), row(later, 2)],
    [row(another), row(later, 2)],
  ];
  const windows = histories.map((h) => cut(auth, h, 1));
  expect(windows[0]).toEqual(windows[1]);
  const verdicts = histories.map((h, i) => compare(windows[i]!, h, del, [a]));
  expect(verdicts.map((v) => v.expected)).toEqual(['admitted', 'disputed']);
  for (const v of verdicts)
    expect(v).toMatchObject({ answer: 'unresolved', observations: ['unresolved'] });
  expect(cut(auth, histories[0]!, Infinity)).not.toEqual(cut(auth, histories[1]!, Infinity));
  const missing = compare(cut(auth, [], 0), [], del, []);
  expect(missing.answer).toBe('waiting-evidence');
});

test('an evicted delete-only repeat and a new deletion cannot be treated as free', () => {
  const a = letter('AB');
  const first = erase([a]);
  const next = edit([a, first], 'C', 75, 'later', (d) => d.getText('body').insert(1, '!'));
  const base = [row(a), row(first), row(next, 2)];
  const other = erase([a], 1);
  const v = [first, other].map((source) => compare(cut(auth, base, 1), base, row(source, 3), []));
  expect(v.map((o) => o.expected)).toEqual(['repeat', 'admitted']);
  expect(v.map((o) => o.answer)).toEqual(['unresolved', 'unresolved']);
});

test('retaining a recent label still resolves a dependency on an evicted ancestor', () => {
  const a = letter('A'),
    b = letter('B');
  const step = (base: Original) =>
    edit([base], 'A', 73, 'next', (d) => d.getText('body').insert(1, '!'));
  const base = [row(a), row(step(a), 2)];
  const snapshot = cut(auth, base, 1);
  const verdicts = [a, b].map((parent) =>
    compare(snapshot, base, row(erase([parent, step(parent)], 1)), []),
  );
  expect(verdicts.map((v) => v.answer)).toEqual(['admitted', 'disputed']);
});
