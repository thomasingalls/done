"""Real groups, and one of them turns bad. By somebody who had not made the rule. groups.py seed seconds [case ...]

A document is begun by some people. They let others in, the bad one among them while he behaves. Some are silent, or dead: they never sign anything after they were let in. Mallory is put out by honest people who are
awake, and they confirm that, unless the case says that nobody did. Then Mallory lies. He tries many different lies, up to four late words each time, with a friend whom he invents: he lets in, puts out, takes back
what he had said, and says again what others had said. **What counts is the worst that he gets.** Then it is tried out, and not worked out, whether those who are honest and awake get their list back, in any of the ways
that the rule has: each of them says of everybody whether they are in, or they sign a list, or they say that all stay.
  1 nothing          none of his lies changed anything
  2 they mend it     something was open, or changed, and they got their list back
  3 they cannot      they go on with a new document"""
from rule import *
import random, sys, time, collections
def full(s): return (1 << len(s)) - 1
def row(s, ws):
    s = list(s)
    for b, k, w in ws: s.append(Say(b, k, w, full(s)))
    return s
def mend(s, f, c, awake, want, K=Rule):
    x = K(s, f, **c); b = sorted(x.maybe()); a = sorted(x.surely() & awake); l = tuple(sorted(want)); each = sorted(awake)
    def got(t): y = K(t, f, **c); return y.surely() == y.maybe() == want
    return got(row(s, [(p, 'O', q) for q in b if q not in want for p in a] + [(p, 'I', q) for q in l for p in a])) or got(row(s, [(p, 'L', l) for p in each])) or \
        got(row(s, [(p, 'I', q) for _ in range(c.get('takes', 1)) for q in b for p in each]))
def minds(r, s, inn, bad, silent, changed):
    on = [p for p in inn if p != bad and p not in silent]
    if len(on) < 2 or r.random() >= changed: return s
    p, q = r.sample(on, 2); return row(s, [(p, 'O', q), (p, 'I', q)])
def history(r, first, joins, silent, takes, owner, confirms=.4, after=2, changed=0, bad_first=None, K=Rule):
    """The document until Mallory is put out. `changed` is how often somebody honest said something about somebody and took it back. `bad_first` says whether he is the first to say who is let in, or the second."""
    c = dict(takes=takes, owner=owner); s = []; inn = list(first); bad = 'M'
    for q in joins:
        who = [p for p in inn if p not in silent]; r.shuffle(who); who = who[:min(takes, len(inn))]
        if bad_first is not None and bad in who: who.sort(key=lambda p: (p != bad) == bad_first)
        s = row(s, [(p, 'I', q) for p in who]); inn.append(q)
        s = row(s, [(p, 'N', None) for p in inn if p not in silent and p != bad and r.random() < .7] + [(bad, 'N', None)] * (r.random() < confirms))
        s = minds(r, s, inn, bad, silent, changed)
    if not joins: s = minds(r, s, inn, bad, silent, changed)
    awake = {p for p in inn if p not in silent and p != bad}; n = len(s); on = sorted(awake)
    if K(s, first, **c).surely() != set(inn): return None
    s = row(s, [(p, 'O', bad) for p in r.sample(on, min(len(on), 1 if owner in awake else takes))] + [(p, 'N', None) for _ in range(after) for p in on]); b = K(s, first, **c)
    return None if b.surely() != b.maybe() or bad in b.maybe() else (s, n, c, b, awake, inn)
def lie(r, s, n, inn):
    t = list(s); n0 = len(t); low = 0
    for j in r.sample(range(n), min(n, r.randint(0, 3))): low |= 1 << j | s[j].heard
    mine = [y for y in s[:n] if y.by == 'M' and y.kind != 'N']; theirs = [y for y in s[:n] if y.by != 'M' and y.kind != 'N']
    for i in range(r.randint(1, 4)):
        by = 'M' if i == 0 or r.random() < .7 else 'X'; z = r.random()
        if z < .35 and mine and by == 'M': y = r.choice(mine); k, w = 'O' if y.kind == 'I' else 'I', y.whom
        elif z < .5 and theirs: y = r.choice(theirs); k, w = y.kind, y.whom
        else: k = r.choice('OOI'); w = r.choice([p for p in inn if p != by] if k == 'O' else ['X', 'M'])
        t.append(Say(by, k, w, low | sum(1 << j for j in range(n0, len(t)))))
    return t
def worst(r, tries, K=Rule, **a):
    h = history(r, K=K, **a)
    if h is None: return None
    s, n, c, b, awake, inn = h; f = a['first']; res = '1 nothing', None; seen = set()
    for _ in range(tries):
        t = lie(r, s, n, inn); y = K(t, f, **c)
        if y.surely() == y.maybe() == b.surely() and y.owners() == b.owners(): continue
        key = frozenset((e.has, e.owner) for e in y.out)
        if key in seen: continue
        seen.add(key)
        if not mend(t, f, c, awake, b.surely(), K): return '3 they cannot', t
        res = '2 they mend it', t
    return res
def G(first, joins='', silent='', takes=1, owner=None, **k): return dict(first=first, joins=joins, silent=silent, takes=takes, owner=owner, **k)
CASES = {
 'one: Mallory began it':                                G('M', 'AB'),
 'one: Mallory and one more began it':                   G('AM', 'BC'),
 'one: the same, and he confirmed the others':          G('AM', 'BC', confirms=1),
 'one: three began it':                                  G('ABM', 'C'),
 'one: three, just put out, nobody confirmed':           G('ABM', after=0),
 'one: three, one away for a year':                     G('ABM', silent='B'),
 'one: four, one away for a year':                      G('ABMZ', silent='Z'),
 'one: five, two away for a year':                       G('ABMYZ', silent='YZ'),
 'two: Mallory began it':                                G('M', 'AB', takes=2),
 'two: Mallory and one more, he said it first':          G('AM', 'BC', takes=2, bad_first=True),
 'two: Mallory and one more, he said it second':         G('AM', 'BC', takes=2, bad_first=False),
 'two: the same, he said it first, all confirmed':       G('AM', 'BC', takes=2, bad_first=True, confirms=1),
 'two: three began it':                                  G('ABM', 'C', takes=2),
 'two: three, just put out, nobody confirmed':           G('ABM', 'C', takes=2, after=0),
 'two: the same, and somebody had changed their mind':   G('ABM', 'C', takes=2, after=0, changed=1),
 'two: four, one away for a year':                      G('ABMZ', silent='Z', takes=2),
 'two: five, two away for a year':                      G('ABMYZ', silent='YZ', takes=2),
 'two: the same, and somebody had once changed their mind': G('ABMYZ', silent='YZ', takes=2, changed=1),
 'owner there: two people':                              G('AM', owner='A'),
 'owner there: four people':                             G('AM', 'BC', owner='A'),
 'owner there: five, two away for a year':              G('ABMYZ', silent='YZ', owner='A'),
 'owner there, nobody confirmed':                        G('AM', 'BC', owner='A', after=0),
 'owner dead: two others':                               G('ABM', silent='A', owner='A'),
 'owner dead: three others':                             G('ABCM', silent='A', owner='A'),
 'owner dead: four others':                              G('ABCDM', silent='A', owner='A'),
 'owner dead: three others, takes two':                  G('ABCM', silent='A', owner='A', takes=2),
}
def run(seed, secs, which, K=Rule, tries=60, name=''):
    for w in which:
        T = collections.Counter(); t0 = time.time(); i = 0; ex = None
        while time.time() - t0 < secs / len(which):
            i += 1; x = worst(random.Random(seed * 1000003 + i), tries, K, **CASES[w])
            if x:
                T[x[0]] += 1
                if x[0][0] == '3' and (ex is None or len(x[1]) < len(ex)): ex = x[1]
        n = sum(T.values()); print(f'{w:56} {name}{n:6} documents   ' + '   '.join(f'{k}: {v} ({100 * v / n:.0f}%)' for k, v in sorted(T.items())), flush=True)
        if ex and '-v' in sys.argv: print('      ', ' | '.join(f"{y.by} {y.kind} {y.whom or ''} {','.join(map(str, bits(y.heard)))}" for y in ex))
if __name__ == '__main__':
    seed, secs = int(sys.argv[1]), float(sys.argv[2]); run(seed, secs, [a for a in sys.argv[3:] if a != '-v'] or list(CASES))
